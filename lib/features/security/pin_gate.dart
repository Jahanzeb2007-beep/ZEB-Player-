import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/security/secure_screen.dart';
import '../../data/services/vault_auth.dart';
import 'biometric_vault_auth.dart';
import 'pin_rules.dart';
import 'db_pin_attempt_store.dart';

class PinGateLabels {
  const PinGateLabels({
    this.createPinTitle = 'Create PIN',
    this.confirmPinTitle = 'Confirm PIN',
    this.enterPinTitle = 'Enter PIN',
    this.pinsDoNotMatch = 'PINs do not match. Please try again.',
    this.wrongPin = 'Wrong PIN. Please try again.',
    this.tooManyAttempts = 'Try again in {time}',
    this.pinLengthError = 'PIN must contain 4 to 6 digits.',
    this.pinSameDigitsError = 'PIN cannot contain identical digits.',
    this.pinSequenceError =
        'PIN cannot be an ascending or descending sequence.',
    this.unlock = 'Unlock',
    this.continueLabel = 'Continue',
    this.recoveryKeyTitle = 'Your Recovery Key',
    this.recoveryKeyWarning =
        'Shown only once. Write it down and keep it safe. If you lose both your PIN and this key, hidden data cannot be recovered.',
    this.copy = 'Copy',
    this.copied = 'Copied',
    this.savedRecoveryKey = 'I have saved my Recovery Key',
    this.done = 'Done',
    this.forgotPin = 'Forgot PIN?',
    this.genericError = 'Something went wrong. Please try again.',
    this.biometricUnlock = 'Unlock with biometrics',
    this.enableBiometricTitle = 'Enable biometric unlock?',
    this.enableBiometricMessage =
        'Use your device fingerprint or face to unlock this Vault. Your PIN remains available as a fallback.',
    this.enableBiometric = 'Enable',
    this.notNow = 'Not now',
  });

  final String createPinTitle;
  final String confirmPinTitle;
  final String enterPinTitle;

  final String pinsDoNotMatch;
  final String wrongPin;
  final String tooManyAttempts;

  final String pinLengthError;
  final String pinSameDigitsError;
  final String pinSequenceError;

  final String unlock;
  final String continueLabel;

  final String recoveryKeyTitle;
  final String recoveryKeyWarning;
  final String copy;
  final String copied;
  final String savedRecoveryKey;
  final String done;

  final String forgotPin;
  final String genericError;
  final String biometricUnlock;
  final String enableBiometricTitle;
  final String enableBiometricMessage;
  final String enableBiometric;
  final String notNow;
}

Future<bool> showPinGate(
  BuildContext context, {
  required VaultAuth auth,
  PinAttemptStore? attemptStore,
  PinGateLabels labels = const PinGateLabels(),
  Future<bool> Function(BuildContext context)? onForgotPin,
}) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => _PinGatePage(
        auth: auth,
        attemptStore: attemptStore ?? InMemoryPinAttemptStore(),
        labels: labels,
        onForgotPin: onForgotPin,
      ),
    ),
  );

  return result ?? false;
}

enum _PinGateStage {
  loading,
  create,
  confirm,
  enter,
  recovery,
}

class _PinGatePage extends StatefulWidget {
  const _PinGatePage({
    required this.auth,
    required this.attemptStore,
    required this.labels,
    this.onForgotPin,
  });

  final VaultAuth auth;
  final PinAttemptStore attemptStore;
  final PinGateLabels labels;
  final Future<bool> Function(BuildContext context)? onForgotPin;

  @override
  State<_PinGatePage> createState() => _PinGatePageState();
}

class _PinGatePageState extends State<_PinGatePage> {
  final TextEditingController _pinController = TextEditingController();

  late final PinAttemptLimiter _limiter;
  final BiometricVaultAuth _biometricAuth = BiometricVaultAuth();

  _PinGateStage _stage = _PinGateStage.loading;

  String? _pendingPin;
  String? _recoveryKey;
  String? _errorMessage;

  Duration? _remainingLock;

  Timer? _countdownTimer;

  bool _busy = false;
  bool _recoverySaved = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;

  /// While the Recovery Key is on screen the owner must not be able to leave
  /// without ticking "I have saved it" (the key is shown only once).
  bool get _recoveryLocked =>
      _stage == _PinGateStage.recovery && _recoveryKey != null;

  @override
  void initState() {
    super.initState();

    _limiter =
        PinAttemptLimiter(widget.attemptStore, clock: NativePinSecurityClock());

    SecureScreen.acquire();
    _initialize();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();

    _pinController.clear();
    _pinController.dispose();

    _pendingPin = null;
    _recoveryKey = null;
    SecureScreen.release();

    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final hasPin = await widget.auth.hasPin();
      final biometricEnabled = await _biometricAuth.isEnabled;
      final biometricAvailable = await _biometricAuth.isAvailable;

      if (!mounted) return;
      _biometricEnabled = biometricEnabled;
      _biometricAvailable = biometricAvailable;

      if (!hasPin) {
        setState(() {
          _stage = _PinGateStage.create;
        });
        return;
      }

      final remaining = await _limiter.remainingLock();

      if (!mounted) return;

      setState(() {
        _stage = _PinGateStage.enter;
        _remainingLock = remaining;
      });

      if (remaining != null) {
        _startCountdown();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _stage = _PinGateStage.loading;
        _errorMessage =
            'Could not check whether a PIN exists. Retry to continue.';
      });
    }
  }

  String get _title {
    switch (_stage) {
      case _PinGateStage.create:
        return widget.labels.createPinTitle;

      case _PinGateStage.confirm:
        return widget.labels.confirmPinTitle;

      case _PinGateStage.enter:
        return widget.labels.enterPinTitle;

      case _PinGateStage.recovery:
        return widget.labels.recoveryKeyTitle;

      case _PinGateStage.loading:
        return '';
    }
  }

  String? _policyError(String? code) {
    switch (code) {
      case 'pin_length':
        return widget.labels.pinLengthError;

      case 'pin_same_digits':
        return widget.labels.pinSameDigitsError;

      case 'pin_sequence':
        return widget.labels.pinSequenceError;

      default:
        return null;
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();

    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateCountdown(),
    );
  }

  Future<void> _updateCountdown() async {
    try {
      final remaining = await _limiter.remainingLock();

      if (!mounted) return;

      setState(() {
        _remainingLock = remaining;
      });

      if (remaining == null) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = widget.labels.genericError;
      });

      _countdownTimer?.cancel();
      _countdownTimer = null;
    }
  }

  String _formatDuration(Duration duration) {
    final seconds = duration.inSeconds;

    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;

    if (minutes > 0) {
      return '$minutes:${remainingSeconds.toString().padLeft(2, '0')}';
    }

    return '${remainingSeconds}s';
  }

  String _lockMessage(Duration duration) {
    return widget.labels.tooManyAttempts.replaceFirst(
      '{time}',
      _formatDuration(duration),
    );
  }

  void _clearInput() {
    _pinController.clear();
  }

  Future<void> _offerBiometricEnrollment() async {
    if (!_biometricAvailable || _biometricEnabled || !mounted) return;
    final enable = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.labels.enableBiometricTitle),
        content: Text(widget.labels.enableBiometricMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(widget.labels.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(widget.labels.enableBiometric),
          ),
        ],
      ),
    );
    if (enable != true || !mounted) return;
    final enabled = await _biometricAuth.enable();
    if (!mounted) return;
    if (enabled) {
      setState(() => _biometricEnabled = true);
    }
  }

  Future<void> _unlockWithBiometrics() async {
    if (_busy || _remainingLock != null || !_biometricEnabled) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    final authenticated = await _biometricAuth.authenticate();
    if (!mounted) return;
    if (authenticated) {
      await _limiter.registerSuccess();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _errorMessage = widget.labels.wrongPin;
    });
  }

  Future<void> _submitPin() async {
    if (_busy || _remainingLock != null) return;

    final enteredPin = _pinController.text;

    if (enteredPin.isEmpty) return;

    _clearInput();

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    if (_stage == _PinGateStage.create) {
      final policyError = _policyError(
        PinPolicy.validate(enteredPin),
      );

      if (policyError != null) {
        if (!mounted) return;

        setState(() {
          _busy = false;
          _errorMessage = policyError;
        });

        return;
      }

      if (!mounted) return;

      setState(() {
        _pendingPin = enteredPin;
        _stage = _PinGateStage.confirm;
        _busy = false;
      });

      return;
    }

    if (_stage == _PinGateStage.confirm) {
      final policyError = _policyError(
        PinPolicy.validate(enteredPin),
      );

      if (policyError != null) {
        _pendingPin = null;

        if (!mounted) return;

        setState(() {
          _stage = _PinGateStage.create;
          _busy = false;
          _errorMessage = policyError;
        });

        return;
      }

      if (_pendingPin != enteredPin) {
        _pendingPin = null;

        if (!mounted) return;

        setState(() {
          _stage = _PinGateStage.create;
          _busy = false;
          _errorMessage = widget.labels.pinsDoNotMatch;
        });

        return;
      }

      try {
        await widget.auth.setPin(enteredPin);

        _pendingPin = null;

        if (!mounted) return;

        setState(() {
          _stage = _PinGateStage.recovery;
          _busy = false;
          _errorMessage = null;
        });

        await _createRecoveryKey();
      } catch (_) {
        _pendingPin = null;

        if (!mounted) return;

        // setPin failed: the PIN is not saved, so start again from "Create PIN".
        setState(() {
          _busy = false;
          _errorMessage = widget.labels.genericError;
          _stage = _PinGateStage.create;
        });
      }

      return;
    }

    if (_stage == _PinGateStage.enter) {
      try {
        // Count the attempt BEFORE the slow check, so closing the app while the
        // check is running cannot give free guesses. A correct PIN resets it.
        final lock = await _limiter.registerFailure();

        final verified = await widget.auth.verifyPin(enteredPin);

        if (!mounted) return;

        if (verified) {
          await _limiter.registerSuccess();

          if (!mounted) return;

          await _offerBiometricEnrollment();
          if (!mounted) return;
          Navigator.of(context).pop(true);
          return;
        }

        setState(() {
          _busy = false;
          _errorMessage = widget.labels.wrongPin;
          _remainingLock = lock;
        });

        if (lock != null) {
          _startCountdown();
        }
      } catch (_) {
        if (!mounted) return;

        setState(() {
          _busy = false;
          _errorMessage = widget.labels.genericError;
        });
      }
    }
  }

  Future<void> _createRecoveryKey() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final key = await widget.auth.createRecoveryKey();

      if (!mounted) return;

      setState(() {
        _recoveryKey = key;
        _recoverySaved = false;
        _busy = false;
        _stage = _PinGateStage.recovery;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _errorMessage = widget.labels.genericError;
      });
    }
  }

  Future<void> _forgotPin() async {
    final callback = widget.onForgotPin;

    if (callback == null || _busy) return;

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final recovered = await callback(context);

      if (!mounted) return;

      if (recovered) {
        await _limiter.registerSuccess();
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }

      setState(() {
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _errorMessage = widget.labels.genericError;
      });
    }
  }

  Future<void> _finishRecovery() async {
    if (!_recoverySaved || _recoveryKey == null || _busy) {
      return;
    }

    _recoveryKey = null;
    await _offerBiometricEnrollment();
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Widget _buildPinInput() {
    final theme = Theme.of(context);
    final locked = _remainingLock != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          enableInteractiveSelection: false,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          autofillHints: const <String>[],
          enabled: !_busy && !locked,
          onSubmitted: (_) => _submitPin(),
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: '••••••',
          ),
          style: theme.textTheme.headlineMedium?.copyWith(
            letterSpacing: 8,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (locked) ...[
          const SizedBox(height: 16),
          Text(
            _lockMessage(_remainingLock!),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy || locked ? null : _submitPin,
          child: _busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  _stage == _PinGateStage.enter
                      ? widget.labels.unlock
                      : widget.labels.continueLabel,
                ),
        ),
        if (_stage == _PinGateStage.enter && _biometricEnabled) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy || locked ? null : _unlockWithBiometrics,
            icon: const Icon(Icons.fingerprint),
            label: Text(widget.labels.biometricUnlock),
          ),
        ],
        if (_stage == _PinGateStage.enter && widget.onForgotPin != null) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: _busy ? null : _forgotPin,
            child: Text(widget.labels.forgotPin),
          ),
        ],
      ],
    );
  }

  Widget _buildRecoveryScreen() {
    final theme = Theme.of(context);
    final key = _recoveryKey;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.labels.recoveryKeyWarning,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        if (key != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
              ),
            ),
            child: SelectableText(
              key,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          if (key == null) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _createRecoveryKey,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : Text(widget.labels.continueLabel),
            ),
          ],
        ],
        const SizedBox(height: 20),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _recoverySaved,
          onChanged: key == null || _busy
              ? null
              : (value) {
                  setState(() {
                    _recoverySaved = value ?? false;
                  });
                },
          title: Text(widget.labels.savedRecoveryKey),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed:
              _recoverySaved && key != null && !_busy ? _finishRecovery : null,
          child: Text(widget.labels.done),
        ),
      ],
    );
  }

  Widget _buildContent() {
    switch (_stage) {
      case _PinGateStage.loading:
        return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_errorMessage == null)
            const CircularProgressIndicator()
          else ...[
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() {
                          _errorMessage = null;
                        });
                        _initialize();
                      },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry')),
          ],
        ]));

      case _PinGateStage.create:
      case _PinGateStage.confirm:
      case _PinGateStage.enter:
        return _buildPinInput();

      case _PinGateStage.recovery:
        return _buildRecoveryScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_recoveryLocked,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title),
          automaticallyImplyLeading: !_recoveryLocked,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                24,
                24,
                24,
                32,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 420,
                ),
                child: Card(
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _buildContent(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
