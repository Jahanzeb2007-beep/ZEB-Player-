import 'package:flutter/material.dart';

import '../../data/app_databases.dart';
import '../../data/db/vault_database.dart';
import '../../data/services/vault_auth.dart';
import 'db_pin_attempt_store.dart';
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
    final db = await AppDatabases.instance.openVault();

    if (!context.mounted) return null;

    final ok = await showPinGate(
      context,
      auth: VaultAuth(db),
      attemptStore: DbPinAttemptStore(db),
      labels: pinGateLabelsFor(code),
    );

    if (!ok) return null;
    return db;
  }
}
