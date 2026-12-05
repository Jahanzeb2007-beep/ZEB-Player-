import 'package:flutter/material.dart';

import '../../data/app_databases.dart';
import '../../data/db/vault_key_store.dart';
import '../../data/services/vault_recovery_phrase_service.dart';
import '../../data/services/backup_service.dart';
import '../../data/services/vault_saf_backup_service.dart';
import 'package:path/path.dart' as p;
import 'dart:io';
import '../../data/db/vault_database.dart';
import '../../data/services/vault_auth.dart';
import 'db_pin_attempt_store.dart';
import 'forgot_pin_screen.dart';
import 'pin_gate.dart';
import 'security_labels.dart';

/// The one door to the Secure Vault. Everything private (Owner Info now, hidden
/// folders later) must go through [unlock] so the PIN is always asked.
class VaultAccess {
  VaultAccess._();

  /// Returns the open vault database after the owner passes the PIN screen,
  /// or null if the owner leaves the screen. Throws if the vault cannot be opened.
  static Future<VaultDatabase?> unlock(BuildContext context) async {
    final code = Localizations.localeOf(context).languageCode;
    VaultDatabase db;
    try {
      db = await AppDatabases.instance.openVault();
    } on VaultKeyMissingException {
      if (!context.mounted) return null;
      final restored = await _offerKeyRecovery(context);
      if (!restored || !context.mounted) return null;
      db = await AppDatabases.instance.openVault();
    }

    if (!context.mounted) return null;

    final ok = await showPinGate(
      context,
      auth: VaultAuth(db),
      attemptStore: DbPinAttemptStore(db),
      labels: pinGateLabelsFor(code),
      onForgotPin: (gateContext) =>
          ForgotPinScreen.open(gateContext, VaultAuth(db), code),
    );

    if (!ok) return null;
    return db;
  }

  static Future<bool> _offerKeyRecovery(BuildContext context) async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vault key is missing'),
        content: const Text(
          'The existing encrypted Vault files were found, but the device key is unavailable. Nothing will be deleted or replaced. Restore access with your Recovery Phrase or import an encrypted backup folder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'phrase'),
            child: const Text('Recovery Phrase'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'folder'),
            child: const Text('Encrypted backup folder (SAF)'),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null || choice == 'cancel') return false;
    try {
      final recovery = VaultRecoveryPhraseService();
      if (choice == 'folder') {
        final saf = VaultSafBackupService();
        final uri = await saf.pickFolder();
        final imported = await saf.importDirectory(uri);
        final envelope = File(p.join(imported.path, 'vault_recovery.zebr'));
        final databaseBackup = File(
          p.join(imported.path, 'zeb_databases_2_3.zebdb'),
        );

        if (await envelope.exists()) {
          await recovery.importEnvelopeText(await envelope.readAsString());
          if (!context.mounted) return false;
          final phrase = await _askRecoveryPhrase(context);
          if (phrase == null || phrase.isEmpty || !context.mounted)
            return false;
          await recovery.recover(phrase, allowReplaceExistingKeys: false);
        } else if (await databaseBackup.exists()) {
          if (!context.mounted) return false;
          final confirmed = await _confirmDatabaseReplacement(context);
          if (!confirmed || !context.mounted) return false;
          final password = await _askBackupPassword(context);
          if (password == null || !context.mounted) return false;
          await BackupService().restore(databaseBackup, password);
        } else {
          throw StateError(
            'The selected folder contains neither vault_recovery.zebr nor zeb_databases_2_3.zebdb.',
          );
        }

        // Database replacement is deliberately a separate, optional confirmation.
        // The normal phrase path only reinstalls key material and preserves live files.
        if (await databaseBackup.exists() &&
            await envelope.exists() &&
            context.mounted) {
          final replace = await _confirmDatabaseReplacement(context);
          if (replace && context.mounted) {
            final password = await _askBackupPassword(context);
            if (password == null || !context.mounted) return true;
            await BackupService().restore(databaseBackup, password);
          }
        }
      } else {
        final phrase = await _askRecoveryPhrase(context);
        if (phrase == null || phrase.isEmpty || !context.mounted) return false;
        await recovery.recover(phrase, allowReplaceExistingKeys: false);
      }
      return true;
    } on Object catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Vault recovery failed: $e')));
      }
      return false;
    }
  }

  static Future<bool> _confirmDatabaseReplacement(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Replace live databases?'),
            content: const Text(
              'This is a separate restore step. It will replace the current User and Vault database files with the encrypted backup. Any changes made after that backup may be lost. Existing database files and their WAL/SHM sidecars will be replaced only after you explicitly confirm here. Cancel keeps the current database files unchanged.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Keep current files'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirm database replacement'),
              ),
            ],
          ),
        ) ??
        false;
  }

  static Future<String?> _askBackupPassword(BuildContext context) async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Backup password'),
          content: TextField(
            controller: controller,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Password used for this backup',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Restore backup'),
            ),
          ],
        ),
      );
    } finally {
      controller.clear();
      controller.dispose();
    }
  }

  static Future<String?> _askRecoveryPhrase(BuildContext context) async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Enter Recovery Phrase'),
          content: TextField(
            controller: controller,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Recovery Phrase'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Restore key'),
            ),
          ],
        ),
      );
    } finally {
      controller.clear();
      controller.dispose();
    }
  }
}
