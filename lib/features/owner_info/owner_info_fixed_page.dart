import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/security/secure_screen.dart';
import '../../core/stability/zeb_log.dart';
import 'authorship_record.dart';
import 'owner_gate.dart';
import 'owner_info_config.dart';

/// Opens the hidden Owner Info: a quiet password box first, then the fixed page.
/// A wrong password (or a closed door) just closes the box: no message, no hint.
Future<void> openOwnerInfo(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const _PasswordBox(),
  );
  if (ok != true || !context.mounted) return;
  await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const OwnerInfoFixedPage()));
}

class _PasswordBox extends StatefulWidget {
  const _PasswordBox();
  @override
  State<_PasswordBox> createState() => _PasswordBoxState();
}

class _PasswordBoxState extends State<_PasswordBox> {
  final _c = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SecureScreen.acquire();
  }

  @override
  void dispose() {
    _c.clear();
    _c.dispose();
    SecureScreen.release();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final typed = _c.text;
    setState(() => _busy = true);
    final ok = await OwnerGate.verify(typed);
    if (mounted) Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: _busy
          ? const SizedBox(height: 56, child: Center(child: CircularProgressIndicator()))
          : TextField(
              controller: _c,
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              onSubmitted: (_) => _submit(),
            ),
      actions: _busy ? const [] : [FilledButton(onPressed: _submit, child: const Text('OK'))],
    );
  }
}

/// Read-only Owner Info. Nothing can be typed, added or changed here: the authorship record is
/// fixed inside the app, and the health log only shows what the silent self-healing did.
class OwnerInfoFixedPage extends StatefulWidget {
  const OwnerInfoFixedPage({super.key});
  @override
  State<OwnerInfoFixedPage> createState() => _OwnerInfoFixedPageState();
}

class _OwnerInfoFixedPageState extends State<OwnerInfoFixedPage> {
  List<String> _log = const [];
  bool _logLoaded = false;

  @override
  void initState() {
    super.initState();
    SecureScreen.acquire();
    _loadLog();
  }

  @override
  void dispose() {
    SecureScreen.release();
    super.dispose();
  }

  Future<void> _loadLog() async {
    final l = await ZebLog.lines();
    if (mounted) setState(() { _log = l; _logLoaded = true; });
  }

  Widget _authorshipCard(ThemeData theme) {
    final rows = AuthorshipRecord.read();
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Authorship Record', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            if (rows == null)
              Text('The authorship record could not be verified.', style: TextStyle(color: theme.colorScheme.error))
            else
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r[0], style: theme.textTheme.labelSmall),
                      SelectableText(r.length > 1 ? r[1] : '', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _logCard(ThemeData theme) {
    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Health log', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('What the silent self-healing did on this phone. Stays on the phone.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 10),
            if (!_logLoaded)
              const LinearProgressIndicator()
            else if (_log.isEmpty)
              Text('Nothing to report.', style: theme.textTheme.bodyMedium)
            else
              SelectableText(_log.join('\n'), style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: _log.isEmpty ? null : () => Clipboard.setData(ClipboardData(text: _log.join('\n'))),
                  child: const Text('Copy'),
                ),
                TextButton(
                  onPressed: _log.isEmpty
                      ? null
                      : () async {
                          await ZebLog.clear();
                          await _loadLog();
                        },
                  child: const Text('Clear'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Info')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _authorshipCard(theme),
              const SizedBox(height: 16),
              _logCard(theme),
              if (kOwnerCopyrightLine.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(kOwnerCopyrightLine, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
