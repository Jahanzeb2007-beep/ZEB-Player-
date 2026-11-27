import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/l10n/app_strings.dart';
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
          theme: ZebTheme.light(),
          darkTheme: ZebTheme.dark(),
          themeMode: settings.themeMode,
          // null = follow the device language (falls back to English).
          locale: settings.locale,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: SplashScreen(settings: settings),
        );
      },
    );
  }
}
