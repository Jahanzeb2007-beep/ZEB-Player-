import '../../core/l10n/ui_strings.dart';
import '../advanced/advanced_video_screen.dart';
import '../vault/vault_media_screen.dart';
import '../../core/legal/privacy_policy.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/legal/third_party_notices.dart';
import '../../core/settings/settings_controller.dart';
import '../../data/services/vault_auth.dart';
import '../security/app_lock.dart';
import '../security/biometric_vault_auth.dart';
import '../security/change_pin_screen.dart';
import '../security/new_recovery_key_screen.dart';
import '../security/vault_access.dart';
import 'player_settings.dart';

/// Settings are protected by the existing Vault PIN gate.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Settings open without a PIN. Everything private asks for the Vault PIN at the moment it is used
  // (Private Vault, Change PIN, New Recovery Key, App Lock, Biometric unlock). The PIN is created the
  // first time the user hides a video.
  bool _checking = false;
  bool _authorized = true;
  bool _prompting = false;

  Future<void> _authorize() async {
    if (_prompting || !mounted) return;
    _prompting = true;
    try {
      final db = await VaultAccess.unlock(context);
      if (!mounted) return;
      setState(() {
        _authorized = db != null;
        _checking = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _authorized = false;
        _checking = false;
      });
    } finally {
      _prompting = false;
    }
  }

  Future<void> _openVault() async {
    final db = await VaultAccess.unlock(context);
    if (!mounted || db == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => VaultMediaScreen(database: db)),
    );
  }

  Future<void> _newRecoveryKey() async {
    final db = await VaultAccess.unlock(context);
    if (!mounted || db == null) return;
    await NewRecoveryKeyScreen.open(context, VaultAuth(db));
  }

  Future<void> _changePin() async {
    final db = await VaultAccess.unlock(context);
    if (!mounted || db == null) return;
    await ChangePinScreen.open(
      context,
      VaultAuth(db),
      Localizations.localeOf(context).languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_authorized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.admin_panel_settings_outlined, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Settings are protected. Verify your Vault PIN to continue.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _authorize,
              icon: const Icon(Icons.lock_open),
              label: const Text('Verify and open Settings'),
            ),
          ]),
        ),
      );
    }

    final settings = widget.settings;
    final strings = AppStrings.of(context);
    final headline = Theme.of(context).textTheme.titleMedium;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const PlayerSettings(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.auto_fix_high),
              title: const Text('Advanced'),
              subtitle: const Text('Video picture enhancements'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => AdvancedVideoEntry.open(context),
            ),
            const SizedBox(height: 20),
            Text(UiStrings.of(context).sec, style: headline),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: Text(UiStrings.of(context).privateVault),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openVault,
            ),
            const AppLockSettingsTile(),
            const BiometricUnlockSettingsTile(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.vpn_key_outlined),
              title: Text(UiStrings.of(context).newRecKey),
              subtitle: Text(UiStrings.of(context).newRecKeySub),
              onTap: _newRecoveryKey,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.pin_outlined),
              title: Text(UiStrings.of(context).changePin),
              subtitle: Text(UiStrings.of(context).changePinSub),
              onTap: _changePin,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(UiStrings.of(context).privacy),
              subtitle: Text(UiStrings.of(context).privacySub),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen())),
            ),
            Text(strings.appearance, style: headline),
            const SizedBox(height: 8),
            Text(strings.theme),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(strings.themeSystem),
                  icon: const Icon(Icons.brightness_auto),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(strings.themeLight),
                  icon: const Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(strings.themeDark),
                  icon: const Icon(Icons.dark_mode),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
            const SizedBox(height: 28),
            Text(strings.language, style: headline),
            const SizedBox(height: 8),
            _LanguageTile(
              title: strings.languageSystem,
              selected: settings.locale == null,
              onTap: () => settings.setLocale(null),
            ),
            for (final l in AppStrings.supportedLocales)
              _LanguageTile(
                title: AppStrings.nativeNames[l.languageCode] ?? l.languageCode,
                selected: settings.locale?.languageCode == l.languageCode,
                onTap: () => settings.setLocale(l),
              ),
            const SizedBox(height: 28),
            const LicensesTile(),
          ],
        );
      },
    );
  }
}

class BiometricUnlockSettingsTile extends StatefulWidget {
  const BiometricUnlockSettingsTile({super.key});

  @override
  State<BiometricUnlockSettingsTile> createState() =>
      _BiometricUnlockSettingsTileState();
}

class _BiometricUnlockSettingsTileState
    extends State<BiometricUnlockSettingsTile> {
  final BiometricVaultAuth _auth = BiometricVaultAuth();
  bool _available = false;
  bool _enabled = false;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final available = await _auth.isAvailable;
    final enabled = available && await _auth.isEnabled;
    if (!mounted) return;
    setState(() {
      _available = available;
      _enabled = enabled;
      _loading = false;
    });
  }

  Future<void> _change(bool value) async {
    if (_busy || _loading) return;
    setState(() => _busy = true);
    try {
      if (value) {
        final db = await VaultAccess.unlock(context);
        if (!mounted || db == null) return;
        final enabled = await _auth.enable();
        if (!mounted) return;
        setState(() => _enabled = enabled);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            enabled
                ? 'Biometric Vault unlock enabled.'
                : 'Biometric setup was not completed. Your PIN is unchanged.',
          ),
        ));
      } else {
        await _auth.disable();
        if (!mounted) return;
        setState(() => _enabled = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Biometric Vault unlock disabled.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not update biometric unlock. Please try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_available) return const SizedBox.shrink();
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.fingerprint),
      title: Text(UiStrings.of(context).bioUnlock),
      subtitle: Text(UiStrings.of(context).bioUnlockSub),
      value: _enabled,
      onChanged: _loading || _busy ? null : _change,
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: selected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : null,
      selected: selected,
      onTap: onTap,
    );
  }
}
