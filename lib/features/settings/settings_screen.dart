import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/legal/third_party_notices.dart';
import '../../core/settings/settings_controller.dart';
import 'player_settings.dart';

/// Appearance and language settings. More sections (player engine, audio,
/// subtitles, security) are added in later build stages.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final headline = Theme.of(context).textTheme.titleMedium;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const PlayerSettings(),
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
