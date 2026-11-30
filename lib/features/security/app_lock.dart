import '../../core/l10n/ui_strings.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vault_access.dart';

/// Device-local app-lock preference. The PIN itself remains in the encrypted
/// Vault database and is never copied into preferences.
class AppLockPreference {
  AppLockPreference._();

  static const String key = 'zeb.security.app_lock.enabled.v1';

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? false;
  }

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, enabled);
  }
}

/// The app opens straight away: no PIN or biometric screen before the home page.
/// (The PIN / fingerprint now protects only the Secure Vault and the Owner Info page, which
/// ask for it themselves.) Kept as a thin pass-through so older code keeps compiling.
class AppLockGuard extends StatelessWidget {
  const AppLockGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Settings row. Enabling or disabling app lock always requires a successful
/// Vault unlock, preventing an unauthenticated user from changing the switch.
class AppLockSettingsTile extends StatefulWidget {
  const AppLockSettingsTile({super.key});

  @override
  State<AppLockSettingsTile> createState() => _AppLockSettingsTileState();
}

class _AppLockSettingsTileState extends State<AppLockSettingsTile> {
  bool _enabled = false;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final value = await AppLockPreference.isEnabled();
      if (mounted) setState(() { _enabled = value; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _change(bool value) async {
    if (_busy || _loading) return;
    setState(() => _busy = true);
    try {
      final db = await VaultAccess.unlock(context);
      if (!mounted) return;
      if (db == null) return;
      await AppLockPreference.setEnabled(value);
      if (!mounted) return;
      setState(() => _enabled = value);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(value ? 'App lock enabled.' : 'App lock disabled.'),
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update app lock. Please try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.lock_outline),
      title: Text(UiStrings.of(context).appLock),
      subtitle: Text(UiStrings.of(context).appLockSub),
      value: _enabled,
      onChanged: _loading || _busy ? null : _change,
    );
  }
}
