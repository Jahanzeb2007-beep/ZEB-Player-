import 'package:flutter/material.dart';

import '../../core/branding/zeb_logo.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/zeb_theme.dart';
import '../home/home_screen.dart';

/// Shown once, the very first time the app opens, before anything else -
/// including the library. Lets the user pick a language up front instead of
/// digging for it in Settings. "System default" is always first, so a user
/// who is happy with their phone's language can skip in one tap.
///
/// This picker only lists the languages ZEB Player actually has built-in
/// strings for today ([AppStrings.supportedLocales]). That is a deliberate,
/// honest choice over listing every language in the world and silently
/// falling back to English for most of them: more languages are added here
/// as their translations are written, the same way `ur` and `hi` were.
class LanguageOnboardingScreen extends StatelessWidget {
  const LanguageOnboardingScreen({super.key, required this.settings});

  final SettingsController settings;

  Future<void> _choose(BuildContext context, Locale? locale) async {
    await settings.setLocale(locale);
    await settings.completeLanguageOnboarding();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomeScreen(settings: settings)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Deliberately not using AppStrings.of(context) for the heading: at this
    // point no language has been chosen yet, so it is shown in the device's
    // own current locale/English, same as the rest of this one-time screen.
    final deviceCode = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final known = AppStrings.supportedLocales.any((l) => l.languageCode == deviceCode);
    final heading = known ? AppStrings(Locale(deviceCode)).chooseLanguage : 'Choose your language';

    return Theme(
      data: ZebTheme.dark(),
      child: Scaffold(
        backgroundColor: ZebColors.splashBackground,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              children: [
                const ZebLogo(size: 72, background: false),
                const SizedBox(height: 16),
                Text(heading,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                const SizedBox(height: 24),
                Expanded(
                  child: ListView(
                    children: [
                      _Tile(title: 'System default', onTap: () => _choose(context, null)),
                      const Divider(color: Colors.white24, height: 24),
                      for (final l in AppStrings.supportedLocales)
                        _Tile(
                          title: AppStrings.nativeNames[l.languageCode] ?? l.languageCode,
                          onTap: () => _choose(context, l),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You can change this later in Settings.',
                  style: const TextStyle(color: ZebColors.lavender, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white10,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 17)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }
}
