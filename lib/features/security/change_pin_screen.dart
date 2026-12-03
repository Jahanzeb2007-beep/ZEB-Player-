import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/security/secure_screen.dart';
import '../../data/services/vault_auth.dart';
import 'pin_rules.dart';

/// A reusable Change PIN screen. Call [open] from the Vault/security settings.
class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen(
      {super.key, required this.auth, required this.languageCode});
  final VaultAuth auth;
  final String languageCode;

  static Future<bool> open(
          BuildContext context, VaultAuth auth, String languageCode) async =>
      await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => ChangePinScreen(auth: auth, languageCode: languageCode),
      )) ??
      false;

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _oldPin = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _ur => widget.languageCode == 'ur';
  bool get _hi => widget.languageCode == 'hi';
  String get _title => _ur
      ? 'پن تبدیل کریں'
      : _hi
          ? 'पिन बदलें'
          : 'Change PIN';
  String get _oldLabel => _ur
      ? 'موجودہ پن'
      : _hi
          ? 'मौजूदा पिन'
          : 'Current PIN';
  String get _newLabel => _ur
      ? 'نیا پن'
      : _hi
          ? 'नया पिन'
          : 'New PIN';
  String get _confirmLabel => _ur
      ? 'نئے پن کی تصدیق'
      : _hi
          ? 'नए पिन की पुष्टि'
          : 'Confirm New PIN';
  String get _saveLabel => _ur
      ? 'محفوظ کریں'
      : _hi
          ? 'सेव करें'
          : 'Save';
  String get _wrong => _ur
      ? 'موجودہ پن درست نہیں۔'
      : _hi
          ? 'मौजूदा पिन सही नहीं है।'
          : 'Current PIN is incorrect.';
  String get _mismatch => _ur
      ? 'نئے پن آپس میں نہیں ملتے۔'
      : _hi
          ? 'नए पिन मेल नहीं खाते।'
          : 'New PINs do not match.';
  String get _policy => _ur
      ? 'پن 4 سے 6 ہندسوں کا ہو، تمام ہندسے ایک جیسے یا سلسلہ وار نہ ہوں۔'
      : _hi
          ? 'पिन 4 से 6 अंक का हो; सभी अंक समान या क्रमवार न हों।'
          : 'Use 4–6 digits; avoid identical or sequential digits.';
  String get _generic => _ur
      ? 'پن تبدیل نہیں ہو سکا۔ دوبارہ کوشش کریں۔'
      : _hi
          ? 'पिन नहीं बदला जा सका। फिर कोशिश करें।'
          : 'Could not change the PIN. Please try again.';

  @override
  void initState() {
    super.initState();
    SecureScreen.acquire();
  }

  @override
  void dispose() {
    _oldPin.clear();
    _newPin.clear();
    _confirmPin.clear();
    _oldPin.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    SecureScreen.release();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (PinPolicy.validate(_newPin.text) != null) {
      setState(() => _error = _policy);
      return;
    }
    if (_newPin.text != _confirmPin.text) {
      setState(() => _error = _mismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await widget.auth.changePin(_oldPin.text, _newPin.text);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _busy = false;
          _error = _wrong;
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

  Widget _field(TextEditingController controller, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6)
          ],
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
                    _field(_oldPin, _oldLabel),
                    _field(_newPin, _newLabel),
                    _field(_confirmPin, _confirmLabel),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                        onPressed: _busy ? null : _save,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Text(_saveLabel)),
                  ],
                )),
          ))),
        ),
      );
}
