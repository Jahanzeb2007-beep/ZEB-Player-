import '../../core/l10n/ui_strings.dart';
import 'package:flutter/material.dart';

import '../../core/security/secure_screen.dart';
import '../../data/services/vault_auth.dart';

/// Creates a replacement Recovery Key. VaultAuth stores only its verifier, so
/// generating a new key immediately invalidates the previous key.
class NewRecoveryKeyScreen extends StatefulWidget {
  const NewRecoveryKeyScreen({super.key, required this.auth});

  final VaultAuth auth;

  static Future<void> open(BuildContext context, VaultAuth auth) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => NewRecoveryKeyScreen(auth: auth),
    ));
  }

  @override
  State<NewRecoveryKeyScreen> createState() => _NewRecoveryKeyScreenState();
}

class _NewRecoveryKeyScreenState extends State<NewRecoveryKeyScreen> {
  String? _key;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prepareAndCreate();
  }

  @override
  void dispose() {
    _key = null;
    SecureScreen.release();
    super.dispose();
  }

  Future<void> _prepareAndCreate() async {
    await SecureScreen.acquire();
    if (!mounted) return;
    await _create();
  }

  Future<void> _create() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await widget.auth.createRecoveryKey();
      if (!mounted) return;
      setState(() {
        _key = value;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not create a new Recovery Key. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        child: Scaffold(
          appBar: AppBar(title: Text(UiStrings.of(context).newRecKey)),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Your previous Recovery Key is now invalid. This new key is shown only on this screen. Write it down and store it somewhere private.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        if (_busy)
                          const Center(child: CircularProgressIndicator()),
                        if (_key != null)
                          SelectableText(
                            _key!,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 2,
                                ),
                          ),
                        if (_error != null)
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 24),
                        if (_key == null)
                          FilledButton(
                              onPressed: _busy ? null : _create,
                              child: const Text('Retry'))
                        else
                          FilledButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('I have saved it')),
                      ]),
                ),
              ),
            ),
          ),
        ),
      );
}
