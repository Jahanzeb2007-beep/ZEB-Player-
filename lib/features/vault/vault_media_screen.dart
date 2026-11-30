import '../../core/l10n/ui_strings.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/db/vault_database.dart';
import '../../data/services/vault_media_service.dart';
import '../../data/services/vault_media_backup_service.dart';
import '../../data/services/vault_saf_backup_service.dart';
import '../../data/services/vault_recovery_phrase_service.dart';
import '../../data/services/backup_service.dart';

class VaultMediaScreen extends StatefulWidget {
  const VaultMediaScreen({super.key, required this.database});
  final VaultDatabase database;

  @override
  State<VaultMediaScreen> createState() => _VaultMediaScreenState();
}

class _VaultMediaScreenState extends State<VaultMediaScreen> {
  final _service = VaultMediaService();
  final _backupService = VaultMediaBackupService();
  final _saf = VaultSafBackupService();
  final _recovery = VaultRecoveryPhraseService();
  final Set<int> _busy = {};
  String? _error;
  bool _recovering = false;
  bool _backupBusy = false;

  Future<void> _recoverOrphans() async {
    if (_recovering) return;
    setState(() { _recovering = true; _error = null; });
    try {
      final count = await _service.recoverOrphanedMedia(widget.database);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(count == 0 ? 'No recoverable orphan files found' : 'Recovered $count encrypted file(s) into the Vault index')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'Recovery scan failed: $e');
    } finally {
      if (mounted) setState(() => _recovering = false);
    }
  }

  Future<String?> _askBackupPassword({required bool confirm}) async {
    final controller = TextEditingController();
    final confirmController = TextEditingController();
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: Text(confirm ? 'Create encrypted backup' : 'Unlock backup'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Use a strong password with at least 12 characters. Keep it safe; it cannot be recovered if lost.'),
          const SizedBox(height: 12),
          TextField(controller: controller, obscureText: true, decoration: const InputDecoration(labelText: 'Backup password')),
          if (confirm) TextField(controller: confirmController, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm password')),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (controller.text.length < 12) { refresh(() => error = 'Password must be at least 12 characters.'); return; }
            if (confirm && controller.text != confirmController.text) { refresh(() => error = 'Passwords do not match.'); return; }
            Navigator.pop(dialogContext, controller.text);
          }, child: const Text('Continue')),
        ],
      )),
    );
    controller.dispose();
    confirmController.dispose();
    return result;
  }

  Future<Directory> _backupRoot() async {
    final external = await getExternalStorageDirectory();
    if (external == null) throw StateError('External app storage is not available on this device.');
    final root = Directory(p.join(external.path, 'ZEBVaultBackups'));
    await root.create(recursive: true);
    return root;
  }

  Future<void> _createPortableBackup() async {
    if (_backupBusy) return;
    final password = await _askBackupPassword(confirm: true);
    if (password == null || !mounted) return;
    setState(() { _backupBusy = true; _error = null; });
    try {
      final root = await _backupRoot();
      final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(':', '-').replaceAll('.', '-');
      final destination = Directory(p.join(root.path, 'ZEB_Vault_$stamp'));
      final count = await _backupService.exportBackup(destination, widget.database, password);
      // Database 2 (User) + Database 3 (SQLCipher Vault) are separately encrypted
      // as a single authenticated container inside the same portable backup folder.
      await BackupService().export(File(p.join(destination.path, 'zeb_databases_2_3.zebdb')), password);
      try {
        final envelope = await _recovery.exportEnvelopeText();
        await File(p.join(destination.path, 'vault_recovery.zebr')).writeAsString(envelope, flush: true);
      } catch (_) { /* Recovery phrase is optional until the owner creates one. */ }
      final treeUri = await _saf.pickFolder();
      await _saf.exportDirectory(destination, treeUri);
      if (mounted) await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: const Text('Portable backup exported'),
        content: SelectableText('$count encrypted media item(s) plus encrypted User/Vault database backup exported to the folder you selected.\n\nKeep the backup password and recovery phrase separately. Do not delete the source until you verify the exported folder.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ));
    } catch (e) {
      if (mounted) setState(() => _error = 'Backup failed: $e');
    } finally { if (mounted) setState(() => _backupBusy = false); }
  }

  Future<void> _restorePortableBackup() async {
    if (_backupBusy) return;
    try {
      final treeUri = await _saf.pickFolder();
      if (!mounted) return;
      final selected = await _saf.importDirectory(treeUri);
      final manifest = File(p.join(selected.path, 'manifest.zebvm'));
      if (!await manifest.exists()) throw StateError('Selected folder does not contain a ZEB Vault media backup.');
      final password = await _askBackupPassword(confirm: false);
      if (password == null || !mounted) return;
      setState(() { _backupBusy = true; _error = null; });
      final count = await _backupService.restoreBackup(selected, widget.database, password);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restored $count encrypted media item(s). Database backup is also present as zeb_databases_2_3.zebdb; restore it only through the database restore flow after closing the app databases.')));
    } catch (e) {
      if (mounted) setState(() => _error = 'Backup restore failed: $e');
    } finally { if (mounted) setState(() => _backupBusy = false); }
  }

  Future<void> _createRecoveryPhrase() async {
    final current = await _askRecoveryPhrase('Current recovery phrase (leave empty only if none exists)', optional: true);
    if (current == null || !mounted) return;
    try {
      final phrase = await _recovery.createOrRotate(currentPhrase: current.isEmpty ? null : current);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: const Text('Save your new recovery phrase'),
        content: SelectableText('$phrase\n\nWrite this down and keep it offline. It is shown only now. Rotation changes the recovery wrapping phrase; it does not change the media encryption key. Keep vault_recovery.zebr together with this phrase.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('I saved it'))],
      ));
    } catch (e) { if (mounted) setState(() => _error = 'Recovery phrase operation failed: $e'); }
  }

  Future<void> _recoverKeysFromPortableFolder() async {
    try {
      final treeUri = await _saf.pickFolder();
      if (!mounted) return;
      final imported = await _saf.importDirectory(treeUri);
      final envelopeFile = File(p.join(imported.path, 'vault_recovery.zebr'));
      if (!await envelopeFile.exists()) throw StateError('The selected folder has no recovery envelope. Create a recovery phrase and export a fresh backup first.');
      final phrase = await _askRecoveryPhrase('Enter your recovery phrase');
      if (phrase == null || !mounted) return;
      await _recovery.importEnvelopeText(await envelopeFile.readAsString());
      await _recovery.recover(phrase, allowReplaceExistingKeys: false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recovery keys installed. Restart ZEB Player before opening the Vault database.')));
    } catch (e) { if (mounted) setState(() => _error = 'Key recovery failed: $e'); }
  }

  Future<String?> _askRecoveryPhrase(String title, {bool optional = false}) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: Text(title), content: TextField(controller: controller, obscureText: true, decoration: const InputDecoration(labelText: 'Recovery phrase')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Continue'))],
    ));
    controller.dispose();
    if (value == null) return null;
    return value;
  }

  Future<void> _restore(VaultItemRow item) async {
    setState(() { _busy.add(item.id); _error = null; });
    try {
      await _service.unhide(widget.database, item);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.displayName} restored to Movies/ZEB Player')),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(UiStrings.of(context).privateVault),
          actions: [
            PopupMenuButton<String>(
              enabled: !_backupBusy,
              tooltip: 'Vault backup and restore',
              onSelected: (value) { if (value == 'backup') { _createPortableBackup(); } else if (value == 'restore') { _restorePortableBackup(); } else if (value == 'recovery') { _createRecoveryPhrase(); } else { _recoverKeysFromPortableFolder(); } },
              itemBuilder: (context) {
                final t = UiStrings.of(context);
                return [
                  PopupMenuItem(value: 'backup', child: ListTile(leading: const Icon(Icons.backup_outlined), title: Text(t.vbackup))),
                  PopupMenuItem(value: 'restore', child: ListTile(leading: const Icon(Icons.settings_backup_restore), title: Text(t.vrestore))),
                  PopupMenuItem(value: 'recovery', child: ListTile(leading: const Icon(Icons.key_outlined), title: Text(t.vrecovery))),
                  PopupMenuItem(value: 'recover_keys', child: ListTile(leading: const Icon(Icons.vpn_key_outlined), title: Text(t.vkeys))),
                ];
              },
            ),
            if (_backupBusy) const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
            IconButton(
              tooltip: 'Recover encrypted files missing from the Vault list',
              onPressed: _recovering ? null : _recoverOrphans,
              icon: _recovering
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.health_and_safety_outlined),
            ),
          ],
        ),
        body: Column(children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Hidden videos are AES-256-GCM encrypted in this app’s private storage. Restore verifies and decrypts them. Use the shield button to recover authenticated orphan files. Backup export uses Android’s folder picker and includes encrypted User/Vault databases; the menu also manages a separate recovery phrase.'),
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
          Expanded(
            child: StreamBuilder<List<VaultItemRow>>(
              stream: widget.database.watchItems(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Could not read vault: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final items = snapshot.data!;
                if (items.isEmpty) return Center(child: Text(UiStrings.of(context).noHidden));
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      leading: const Icon(Icons.lock),
                      title: Text(item.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${(item.size / (1024 * 1024)).toStringAsFixed(1)} MB'),
                      trailing: _busy.contains(item.id)
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : IconButton(tooltip: UiStrings.of(context).restoreGallery, icon: const Icon(Icons.restore), onPressed: () => _restore(item)),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}
