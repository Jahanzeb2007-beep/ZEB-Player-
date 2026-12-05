import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/branding/zeb_logo.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/languages.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/zeb_theme.dart';
import '../home/home_screen.dart';

/// Shown once, the very first time the app opens, before anything else. The user picks
/// one of 96 languages (searchable, each written in its own script). The choice is applied
/// immediately: all app text switches to that language and, for right-to-left languages such
/// as Urdu, the whole layout flips. It can be changed later in Settings.
///
/// "System default" is always first, so someone happy with the phone's language can skip
/// in one tap.
class LanguageOnboardingScreen extends StatefulWidget {
  const LanguageOnboardingScreen({
    super.key,
    required this.settings,
    this.onChosen,
    this.skipLabel,
  });

  final SettingsController settings;

  /// When set (first-run flow), the screen calls this after the choice instead of
  /// opening Home itself, and shows a SKIP button (= keep the phone's language).
  final VoidCallback? onChosen;
  final String? skipLabel;

  @override
  State<LanguageOnboardingScreen> createState() =>
      _LanguageOnboardingScreenState();
}

class _LanguageOnboardingScreenState extends State<LanguageOnboardingScreen> {
  String query = '';

  Future<void> _choose(Locale? locale) async {
    await widget.settings.setLocale(locale);
    if (widget.onChosen != null) {
      if (mounted) widget.onChosen!();
      return;
    }
    await widget.settings.completeLanguageOnboarding();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeScreen(settings: widget.settings),
        ),
      ),
    );
  }

  bool _matches(AppLanguage l, String q) {
    if (q.isEmpty) return true;
    final s = q.toLowerCase();
    return l.nativeName.toLowerCase().contains(s) ||
        l.englishName.toLowerCase().contains(s) ||
        l.code.toLowerCase() == s;
  }

  @override
  Widget build(BuildContext context) {
    // No language is chosen yet, so the heading uses the phone's own language when we have
    // text for it, otherwise English.
    final deviceCode =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final known = AppStrings.translatedCodes.contains(deviceCode);
    final strings = AppStrings(Locale(known ? deviceCode : 'en'));
    final shown = [
      for (final l in kLanguages)
        if (_matches(l, query.trim())) l,
    ];

    return Theme(
      data: ZebTheme.dark(),
      child: Directionality(
        textDirection: known && isRtlCode(deviceCode)
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: ZebColors.splashBackground,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: ZebColors.splashBackground,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Column(
                  children: [
                    const ZebLogo(size: 64, background: false),
                    const SizedBox(height: 12),
                    Text(
                      strings.chooseLanguage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (v) => setState(() => query = v),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: strings.searchLanguage,
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.white54,
                        ),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount:
                            shown.length + (query.trim().isEmpty ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (query.trim().isEmpty && i == 0) {
                            return _Tile(
                              title: strings.languageSystem,
                              onTap: () => _choose(null),
                            );
                          }
                          final l = shown[query.trim().isEmpty ? i - 1 : i];
                          return _Tile(
                            title: l.nativeName,
                            subtitle: l.nativeName == l.englishName
                                ? null
                                : l.englishName,
                            onTap: () => _choose(Locale(l.code)),
                          );
                        },
                      ),
                    ),
                    if (widget.onChosen != null && widget.skipLabel != null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => _choose(null),
                          child: Text(
                            widget.skipLabel!,
                            style: const TextStyle(
                              color: Colors.orangeAccent,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          strings.noLanguageFound,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.onTap, this.subtitle});
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white10,
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white54),
        onTap: onTap,
      ),
    );
  }
}
