import 'package:flutter/material.dart';

import 'core/l10n/app_strings.dart';
import 'core/l10n/fallback_delegates.dart';
import 'core/l10n/languages.dart';
import 'core/settings/settings_controller.dart';
import 'core/theme/zeb_theme.dart';
import 'features/splash/splash_screen.dart';

class ZebApp extends StatelessWidget {
  const ZebApp({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'ZEB Player',
          debugShowCheckedModeBanner: false,
          theme: ZebTheme.light(accent: settings.accent),
          darkTheme: ZebTheme.dark(accent: settings.accent),
          themeMode: settings.themeMode,
          // null = follow the device language (falls back to English).
          locale: settings.locale,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: [
            AppStrings.delegate,
            ...kFlutterFallbackDelegates,
          ],
          // The chosen language decides the layout direction for the WHOLE app, including
          // languages Flutter itself has no right-to-left data for (Sorani Kurdish, Uyghur,
          // Dhivehi, ...). Urdu, Arabic, Persian, Pashto, Sindhi and Hebrew are mirrored.
          builder: (context, child) {
            final code = Localizations.localeOf(context).languageCode;
            return Directionality(
              textDirection: isRtlCode(code)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SplashScreen(settings: settings),
        );
      },
    );
  }
}
