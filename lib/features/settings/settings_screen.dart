import 'dart:async';
import '../../core/branding/pakistan_badge.dart';
import '../../core/branding/zeb_logo.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/l10n/zeb_extra_text.dart';
import '../../core/legal/terms_of_use.dart';
import '../../core/theme/zeb_motion.dart';
import '../../core/theme/zeb_theme.dart';
import '../../core/update/update_service.dart';
import '../player/player_extras.dart';
import '../../core/update/update_ui.dart';
import '../advanced/advanced_video_screen.dart';
import '../vault/vault_media_screen.dart';
import '../../core/legal/privacy_policy.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/settings/settings_controller.dart';
import '../../data/services/vault_auth.dart';
import '../security/biometric_vault_auth.dart';
import '../security/change_pin_screen.dart';
import '../security/new_recovery_key_screen.dart';
import '../security/vault_access.dart';
import 'player_settings.dart';
import '../share/share_screen.dart';
import '../share/share_text.dart';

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
    final x = ZebText.of(context);
    final strings = AppStrings.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        settings,
        ZebUpdateService.instance,
      ]),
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
        final upd = ZebUpdateService.instance;
        int n = 0;
        Widget item(Widget w) => ZebReveal(index: n++, child: w);
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          children: [
            item(_SettingsHero(settings: settings)),
            item(_SectionLabel(x.t('groupPlayback'))),
            item(
              _GroupTile(
                icon: Icons.play_circle_outline_rounded,
                color: const Color(0xFFEF6C00),
                title: t.playerH,
                onTap: () => _open(
                  context,
                  _SubPage(
                    title: t.playerH,
                    child: const PlayerSettings(section: PlayerSection.player),
                  ),
                ),
              ),
            ),
            item(
              _GroupTile(
                icon: Icons.touch_app_rounded,
                color: const Color(0xFF8E24AA),
                title: Localizations.localeOf(context).languageCode == 'ur'
                    ? 'مزید پلیئر آپشنز'
                    : (Localizations.localeOf(context).languageCode == 'hi'
                          ? 'और प्लेयर विकल्प'
                          : 'More player options'),
                onTap: () => _open(
                  context,
                  const _SubPage(
                    title: 'ZEB Player',
                    child: PlayerExtrasSettings(),
                  ),
                ),
              ),
            ),
            item(
              _GroupTile(
                icon: Icons.tune_rounded,
                color: const Color(0xFF00897B),
                title: t.playbackH,
                onTap: () => _open(
                  context,
                  _SubPage(
                    title: t.playbackH,
                    child: const PlayerSettings(
                      section: PlayerSection.playback,
                    ),
                  ),
                ),
              ),
            ),
            item(
              _GroupTile(
                icon: Icons.bolt,
                color: const Color(0xFF039BE5),
                title: ShareText.of(context, 'title'),
                subtitle: ShareText.of(context, 'settingsSub'),
                onTap: () => _open(context, const ShareScreen()),
              ),
            ),
            item(
              _GroupTile(
                icon: Icons.auto_fix_high,
                color: const Color(0xFF3949AB),
                title: 'Advanced',
                subtitle: 'Video picture enhancements and smart features',
                onTap: () => AdvancedVideoEntry.open(context),
              ),
            ),
            item(_SectionLabel(x.t('groupPersonal'))),
            item(
              _GroupTile(
                icon: Icons.palette_outlined,
                color: const Color(0xFFD81B60),
                title: strings.appearance,
                subtitle: themeName,
                onTap: () =>
                    _open(context, _AppearancePage(settings: settings)),
              ),
            ),
            item(
              _GroupTile(
                icon: Icons.language_rounded,
                color: const Color(0xFF1E88E5),
                title: strings.language,
                subtitle: langName,
                onTap: () => _open(context, _LanguagePage(settings: settings)),
              ),
            ),
            item(_SectionLabel(x.t('groupPrivacy'))),
            item(
              _GroupTile(
                icon: Icons.lock_outline_rounded,
                color: const Color(0xFF546E7A),
                title: t.sec,
                onTap: () => _open(context, const _SecurityPage()),
              ),
            ),
            item(_SectionLabel(x.t('groupApp'))),
            if (!kZebStoreBuild)
              item(
                _GroupTile(
                  icon: Icons.system_update_alt_rounded,
                  color: const Color(0xFF43A047),
                  title: x.t('softwareUpdate'),
                  subtitle: upd.hasUpdate
                      ? '${x.t('updateAvailable')}: ${upd.info?.versionName ?? ''}'
                      : (upd.installedName.isEmpty
                            ? x.t('checkForUpdates')
                            : '${x.t('installedVersion')}: ${upd.installedName}'),
                  dot: upd.hasUpdate,
                  onTap: () =>
                      _open(context, ZebUpdatePage(settings: settings)),
                ),
              ),
            item(
              _GroupTile(
                icon: Icons.info_outline_rounded,
                color: const Color(0xFF6D4C41),
                title: 'About',
                subtitle: x.t('aboutApp'),
                onTap: () => _open(context, const _AboutPage()),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Premium header card of the Settings page.
class _SettingsHero extends StatefulWidget {
  const _SettingsHero({required this.settings});
  final SettingsController settings;

  @override
  State<_SettingsHero> createState() => _SettingsHeroState();
}

class _SettingsHeroState extends State<_SettingsHero> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ZebUpdateService.instance.loadInstalled().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = ZebText.of(context);
    final v = ZebUpdateService.instance.installedName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: <Color>[
              ZebColors.indigoDeep,
              ZebColors.indigo,
              ZebColors.violet,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: ZebColors.indigo.withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            const ZebLogo(size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'ZEB Player',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    v.isEmpty ? x.t('tagline') : 'v$v  ·  ${x.t('tagline')}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnDarkBadge extends StatelessWidget {
  const _OnDarkBadge();

  @override
  Widget build(BuildContext context) {
    final x = ZebText.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const PakistanFlag(width: 20),
          const SizedBox(width: 6),
          Text(
            x.t('madeInPk'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(6, 14, 6, 8),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.dot = false,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final bool dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ZebPressable(
        child: Material(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: LinearGradient(
                        colors: [
                          color.withValues(alpha: 0.30),
                          color.withValues(alpha: 0.12),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (dot)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE53935),
                        shape: BoxShape.circle,
                      ),
                    ),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left
                        : Icons.chevron_right,
                  ),
                ],
              ),
            ),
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
        children: [child],
      ),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.theme, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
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
            ),
            const SizedBox(height: 22),
            Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? 'ایپ کا رنگ'
                  : (Localizations.localeOf(context).languageCode == 'hi'
                        ? 'ऐप का रंग'
                        : 'App colour'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                for (final Color? c in <Color?>[
                  null,
                  const Color(0xFF1E88E5),
                  const Color(0xFF00897B),
                  const Color(0xFF43A047),
                  const Color(0xFFEF6C00),
                  const Color(0xFFE53935),
                  const Color(0xFFD81B60),
                  const Color(0xFF8E24AA),
                  const Color(0xFF546E7A),
                ])
                  GestureDetector(
                    onTap: () => settings.setAccent(c),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c ?? const Color(0xFF7C5CFF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 3,
                          color: (settings.accent?.toARGB32() == c?.toARGB32())
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.transparent,
                        ),
                      ),
                      child: (settings.accent?.toARGB32() == c?.toARGB32())
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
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
              onTap: () => s.setLocale(null),
            ),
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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: UiStrings.of(context).search,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: rows,
                  ),
                ),
              ],
            ),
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
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => VaultMediaScreen(database: db)),
    );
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
      context,
      VaultAuth(db),
      Localizations.localeOf(context).languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = UiStrings.of(context);
    return _SubPage(
      title: t.sec,
      child: Column(
        children: [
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
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyPolicyScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutPage extends StatefulWidget {
  const _AboutPage();

  @override
  State<_AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<_AboutPage> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ZebUpdateService.instance.loadInstalled().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = ZebText.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final u = ZebUpdateService.instance;
    final version = u.installedName.isEmpty
        ? ''
        : '${u.installedName} (${u.installedBuild})';
    int n = 0;
    Widget item(Widget w) => ZebReveal(index: n++, child: w);

    Widget feature(IconData icon, String key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                x.t(key),
                style: text.bodyMedium?.copyWith(height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );

    Widget docTile(
      IconData icon,
      String title,
      String sub,
      VoidCallback onTap,
    ) => ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 12),
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(sub),
      trailing: Icon(
        Directionality.of(context) == TextDirection.rtl
            ? Icons.chevron_left
            : Icons.chevron_right,
      ),
      onTap: onTap,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            item(
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 26,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: <Color>[
                      ZebColors.indigoDeep,
                      ZebColors.indigo,
                      ZebColors.violet,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const ZebLogo(size: 84),
                    const SizedBox(height: 14),
                    const Text(
                      'ZEB Player',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      x.t('tagline'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                      ),
                    ),
                    if (version.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${x.t('installedVersion')}: $version',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const _OnDarkBadge(),
                  ],
                ),
              ),
            ),
            item(_SectionLabel(x.t('whatItDoes'))),
            item(
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Column(
                    children: [
                      feature(Icons.play_circle_outline_rounded, 'f1'),
                      feature(Icons.music_note_rounded, 'f2'),
                      feature(Icons.cast_rounded, 'f3'),
                      feature(Icons.public_rounded, 'f4'),
                      feature(Icons.lock_outline_rounded, 'f5'),
                      feature(Icons.auto_fix_high_rounded, 'f6'),
                      feature(Icons.subtitles_outlined, 'f7'),
                      feature(Icons.translate_rounded, 'f8'),
                      feature(Icons.shield_outlined, 'f9'),
                    ],
                  ),
                ),
              ),
            ),
            item(_SectionLabel(x.t('documents'))),
            item(
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    docTile(
                      Icons.privacy_tip_outlined,
                      UiStrings.of(context).privacy,
                      UiStrings.of(context).privacySub,
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    docTile(
                      Icons.description_outlined,
                      x.t('terms'),
                      x.t('termsSub'),
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TermsOfUseScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    // Honest list: ZEB Player does use open-source components, so their licences are shown here.
                    docTile(
                      Icons.gavel_outlined,
                      x.t('openSource'),
                      x.t('openSourceSub'),
                      () => showLicensePage(
                        context: context,
                        applicationName: 'ZEB Player',
                        applicationVersion: u.installedName,
                        applicationIcon: const Padding(
                          padding: EdgeInsets.all(12),
                          child: ZebLogo(size: 56),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            item(
              Padding(
                padding: const EdgeInsets.only(top: 22, bottom: 4),
                child: Column(
                  children: <Widget>[
                    Text(
                      '© 2026 ZEB Player',
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (version.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        'v$version',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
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
    unawaited(_read());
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? 'Biometric Vault unlock enabled.'
                  : 'Biometric setup was not completed. Your PIN is unchanged.',
            ),
          ),
        );
      } else {
        await _auth.disable();
        if (!mounted) return;
        setState(() => _enabled = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric Vault unlock disabled.')),
        );
      }
    } on Object catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update biometric unlock. Please try again.',
            ),
          ),
        );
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
