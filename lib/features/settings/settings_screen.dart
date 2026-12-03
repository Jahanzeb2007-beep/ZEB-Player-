import '../../core/l10n/ui_strings.dart';
import '../advanced/advanced_video_screen.dart';
import '../vault/vault_media_screen.dart';
import '../../core/legal/privacy_policy.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/legal/third_party_notices.dart';
import '../../core/settings/settings_controller.dart';
import '../../data/services/vault_auth.dart';
import '../security/biometric_vault_auth.dart';
import '../security/change_pin_screen.dart';
import '../security/new_recovery_key_screen.dart';
import '../security/vault_access.dart';
import 'engine_tile.dart';
import 'player_settings.dart';

/// Settings home: a short, clean list of groups. Nothing is open on this page; every group opens
/// on its own page, so each option sits in its proper place.
///
/// Settings open without a PIN. Everything private asks for the Vault PIN at the moment it is
/// used (Private Vault, Change PIN, New Recovery Key, Biometric unlock). The PIN is created the
/// first time the user hides a video.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final t = UiStrings.of(context);
    final strings = AppStrings.of(context);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final themeName = switch (settings.themeMode) {
          ThemeMode.light => strings.themeLight,
          ThemeMode.dark => strings.themeDark,
          ThemeMode.system => strings.themeSystem,
        };
        final langName = settings.locale == null
            ? strings.languageSystem
            : (AppStrings.nativeNames[settings.locale!.languageCode] ??
                settings.locale!.languageCode);
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          children: [
            _GroupTile(
              icon: Icons.play_circle_outline_rounded,
              color: const Color(0xFFEF6C00),
              title: t.playerH,
              onTap: () => _open(
                  context,
                  _SubPage(
                      title: t.playerH,
                      child:
                          const PlayerSettings(section: PlayerSection.player))),
            ),
            _GroupTile(
              icon: Icons.tune_rounded,
              color: const Color(0xFF00897B),
              title: t.playbackH,
              onTap: () => _open(
                  context,
                  _SubPage(
                      title: t.playbackH,
                      child: const PlayerSettings(
                          section: PlayerSection.playback))),
            ),
            _GroupTile(
              icon: Icons.auto_fix_high,
              color: const Color(0xFF3949AB),
              title: 'Advanced',
              subtitle: 'Video picture enhancements and smart features',
              onTap: () => AdvancedVideoEntry.open(context),
            ),
            _GroupTile(
              icon: Icons.palette_outlined,
              color: const Color(0xFFD81B60),
              title: strings.appearance,
              subtitle: themeName,
              onTap: () => _open(context, _AppearancePage(settings: settings)),
            ),
            _GroupTile(
              icon: Icons.language_rounded,
              color: const Color(0xFF1E88E5),
              title: strings.language,
              subtitle: langName,
              onTap: () => _open(context, _LanguagePage(settings: settings)),
            ),
            _GroupTile(
              icon: Icons.lock_outline_rounded,
              color: const Color(0xFF546E7A),
              title: t.sec,
              onTap: () => _open(context, const _SecurityPage()),
            ),
            _GroupTile(
              icon: Icons.info_outline_rounded,
              color: const Color(0xFF6D4C41),
              title: 'About',
              onTap: () => _open(context, const _AboutPage()),
            ),
          ],
        );
      },
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile(
      {required this.icon,
      required this.color,
      required this.title,
      required this.onTap,
      this.subtitle});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (subtitle != null)
                        Text(subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                    ]),
              ),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A plain settings page with a back arrow.
class _SubPage extends StatelessWidget {
  const _SubPage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [child]),
        ),
      );
}

class _AppearancePage extends StatelessWidget {
  const _AppearancePage({required this.settings});
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => _SubPage(
        title: strings.appearance,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(strings.theme, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(strings.themeSystem),
                    icon: const Icon(Icons.brightness_auto)),
                ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(strings.themeLight),
                    icon: const Icon(Icons.light_mode)),
                ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(strings.themeDark),
                    icon: const Icon(Icons.dark_mode)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Every language lives here, with a search box. The tick shows the one in use.
class _LanguagePage extends StatefulWidget {
  const _LanguagePage({required this.settings});
  final SettingsController settings;

  @override
  State<_LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<_LanguagePage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final q = _q.trim().toLowerCase();
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        final rows = <Widget>[
          if (q.isEmpty || strings.languageSystem.toLowerCase().contains(q))
            _LanguageTile(
                title: strings.languageSystem,
                selected: s.locale == null,
                onTap: () => s.setLocale(null)),
          for (final l in AppStrings.supportedLocales)
            if (q.isEmpty ||
                (AppStrings.nativeNames[l.languageCode] ?? '')
                    .toLowerCase()
                    .contains(q) ||
                l.languageCode.toLowerCase().contains(q))
              _LanguageTile(
                title: AppStrings.nativeNames[l.languageCode] ?? l.languageCode,
                selected: s.locale?.languageCode == l.languageCode,
                onTap: () => s.setLocale(l),
              ),
        ];
        return Scaffold(
          appBar: AppBar(title: Text(strings.language)),
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: UiStrings.of(context).search,
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: rows)),
            ]),
          ),
        );
      },
    );
  }
}

/// Vault, PIN, recovery key, biometrics and the privacy policy.
class _SecurityPage extends StatelessWidget {
  const _SecurityPage();

  Future<void> _openVault(BuildContext context) async {
    final db = await VaultAccess.unlock(context);
    if (!context.mounted || db == null) return;
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
        builder: (_) => VaultMediaScreen(database: db)));
  }

  Future<void> _newRecoveryKey(BuildContext context) async {
    final db = await VaultAccess.unlock(context);
    if (!context.mounted || db == null) return;
    await NewRecoveryKeyScreen.open(context, VaultAuth(db));
  }

  Future<void> _changePin(BuildContext context) async {
    final db = await VaultAccess.unlock(context);
    if (!context.mounted || db == null) return;
    await ChangePinScreen.open(
        context, VaultAuth(db), Localizations.localeOf(context).languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final t = UiStrings.of(context);
    return _SubPage(
      title: t.sec,
      child: Column(children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lock_outline),
          title: Text(t.privateVault),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openVault(context),
        ),
        const BiometricUnlockSettingsTile(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.vpn_key_outlined),
          title: Text(t.newRecKey),
          subtitle: Text(t.newRecKeySub),
          onTap: () => _newRecoveryKey(context),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.pin_outlined),
          title: Text(t.changePin),
          subtitle: Text(t.changePinSub),
          onTap: () => _changePin(context),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.privacy_tip_outlined),
          title: Text(t.privacy),
          subtitle: Text(t.privacySub),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const PrivacyPolicyScreen())),
        ),
      ]),
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage();

  @override
  Widget build(BuildContext context) => const _SubPage(
        title: 'About',
        child: Column(children: [
          LicensesTile(),
          // Engine list + the YouTube link (EngineSettings shows both).
          EngineSettings(),
        ]),
      );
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
