import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/security/secure_screen.dart';
import '../../data/services/vault_auth.dart';
import 'pin_rules.dart';

/// Recovery-key based PIN reset. This never deletes or recreates vault data.
class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen(
      {super.key, required this.auth, required this.languageCode});

  final VaultAuth auth;
  final String languageCode;

  static Future<bool> open(
      BuildContext context, VaultAuth auth, String languageCode) async {
    return await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (_) =>
              ForgotPinScreen(auth: auth, languageCode: languageCode),
        )) ??
        false;
  }

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final _key = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _ur => widget.languageCode == 'ur';
  bool get _hi => widget.languageCode == 'hi';
  String get _title => _ur
      ? 'ریکوری کلید سے پن بحال کریں'
      : _hi
          ? 'रिकवरी कुंजी से पिन रीसेट करें'
          : 'Reset PIN with Recovery Key';
  String get _keyLabel => _ur
      ? 'ریکوری کلید'
      : _hi
          ? 'रिकवरी कुंजी'
          : 'Recovery Key';
  String get _pinLabel => _ur
      ? 'نیا پن'
      : _hi
          ? 'नया पिन'
          : 'New PIN';
  String get _confirmLabel => _ur
      ? 'نئے پن کی تصدیق'
      : _hi
          ? 'नए पिन की पुष्टि'
          : 'Confirm New PIN';
  String get _submitLabel => _ur
      ? 'پن تبدیل کریں'
      : _hi
          ? 'पिन बदलें'
          : 'Reset PIN';
  String get _invalidKey => _ur
      ? 'ریکوری کلید درست نہیں۔'
      : _hi
          ? 'रिकवरी कुंजी सही नहीं है।'
          : 'The Recovery Key is not valid.';
  String get _mismatch => _ur
      ? 'پن آپس میں نہیں ملتے۔'
      : _hi
          ? 'दोनों पिन मेल नहीं खाते।'
          : 'The PINs do not match.';
  String get _generic => _ur
      ? 'عمل مکمل نہیں ہو سکا۔ دوبارہ کوشش کریں۔'
      : _hi
          ? 'काम पूरा नहीं हुआ। फिर कोशिश करें।'
          : 'Could not reset the PIN. Please try again.';
  String get _policy => _ur
      ? 'پن 4 سے 6 ہندسوں کا ہو، تمام ہندسے ایک جیسے یا سلسلہ وار نہ ہوں۔'
      : _hi
          ? 'पिन 4 से 6 अंक का हो; सभी अंक समान या क्रमवार न हों।'
          : 'Use 4–6 digits; avoid identical or sequential digits.';

  @override
  void initState() {
    super.initState();
    SecureScreen.acquire();
  }

  @override
  void dispose() {
    _key.clear();
    _pin.clear();
    _confirm.clear();
    _key.dispose();
    _pin.dispose();
    _confirm.dispose();
    SecureScreen.release();
    super.dispose();
  }

  Future<void> _reset() async {
    if (_busy) return;
    final key = _key.text.trim();
    final pin = _pin.text;
    if (PinPolicy.validate(pin) != null) {
      setState(() => _error = _policy);
      return;
    }
    if (pin != _confirm.text) {
      setState(() => _error = _mismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await widget.auth.resetPinWithRecoveryKey(key, pin);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _busy = false;
          _error = _invalidKey;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _generic;
      });
    }
  }

  Widget _secretField(TextEditingController controller, String label,
          {bool digits = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: digits ? TextInputType.number : TextInputType.text,
          inputFormatters: digits
              ? [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6)
                ]
              : [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]'))],
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          enableInteractiveSelection: false,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(title: Text(_title)),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(_policy, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        _secretField(_key, _keyLabel),
                        _secretField(_pin, _pinLabel, digits: true),
                        _secretField(_confirm, _confirmLabel, digits: true),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                            onPressed: _busy ? null : _reset,
                            child: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Text(_submitLabel)),
                      ]),
                ),
              ),
            ),
          ),
        ),
      );
}
