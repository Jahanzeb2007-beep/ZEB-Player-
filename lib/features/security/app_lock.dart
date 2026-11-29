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

/// Guards the whole app. A lock is requested when the app returns from the
/// background and on cold start when the preference is enabled. System
/// biometric dialogs used by the PIN gate do not recursively trigger a lock.
class AppLockGuard extends StatefulWidget {
  const AppLockGuard({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGuard> createState() => _AppLockGuardState();
}

class _AppLockGuardState extends State<AppLockGuard>
    with WidgetsBindingObserver {
  bool _enabled = false;
  bool _locked = false;
  bool _loading = true;
  bool _prompting = false;
  bool _lockOnResume = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final enabled = await AppLockPreference.isEnabled();
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _locked = enabled;
        _loading = false;
      });
      if (enabled) _unlock();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'App lock could not be initialized.';
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_prompting) return;
    if (state == AppLifecycleState.paused) {
      unawaited(_refreshPreferenceBeforeBackground());
    } else if (state == AppLifecycleState.resumed && _lockOnResume) {
      _lockOnResume = false;
      if (mounted) {
        setState(() => _locked = true);
        _unlock();
      }
    }
  }

  Future<void> _refreshPreferenceBeforeBackground() async {
    try {
      final enabled = await AppLockPreference.isEnabled();
      if (!mounted) return;
      _enabled = enabled;
      if (enabled) _lockOnResume = true;
    } catch (_) {
      // Fail closed only when the preference was already enabled.
      if (_enabled) _lockOnResume = true;
    }
  }

  Future<void> _unlock() async {
    if (!_enabled || _prompting || !mounted) return;
    _prompting = true;
    try {
      // VaultAccess uses the same encrypted PIN gate as the Secure Vault,
      // including the biometric shortcut when the owner has enabled it.
      final db = await VaultAccess.unlock(context);
      if (!mounted) return;
      if (db != null) {
        setState(() {
          _locked = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to open the secure lock screen.');
    } finally {
      _prompting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.expand();
    if (!_enabled || !_locked) return widget.child;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF101318)),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 56, color: Colors.white),
                  const SizedBox(height: 16),
                  const Text(
                    'ZEB Player is locked',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 22,
                      fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Unlock with your Vault PIN or enabled biometrics to continue.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.redAccent),
                      textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _prompting ? null : _unlock,
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Unlock'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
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
      title: const Text('App Lock'),
      subtitle: const Text('Require your Vault PIN or biometrics when reopening ZEB Player.'),
      value: _enabled,
      onChanged: _loading || _busy ? null : _change,
    );
  }
}
