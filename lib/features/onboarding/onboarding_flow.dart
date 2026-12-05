import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/branding/zeb_logo.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/languages.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/zeb_theme.dart';
import '../home/home_screen.dart';
import 'language_onboarding_screen.dart';
import 'onboarding_text.dart';
import 'storage_choices.dart';
import '../../core/stability/ignored_error.dart';

/// First-run pages, shown once, in this order:
///   1. Welcome   2. Language   3. Permission level (none / media / all files)
///   4. Allow access to manage all files (opens the phone settings by itself)
///   5. New external storage (SD card) - only when a card is inserted
///   6. Theme     -> Home
/// Every page can be skipped or answered; nothing is forced, but the two storage
/// questions (4 and 5) are always asked.
enum OnboardingStep { welcome, language, permission, allFiles, sdCard, theme }

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.settings});
  final SettingsController settings;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow>
    with WidgetsBindingObserver {
  static const _sys = MethodChannel('zeb/system');
  static const _bg = ZebColors.splashBackground;
  static const _accent = Color(0xFFFF8800);

  OnboardingStep step = OnboardingStep.welcome;
  int permLevel = 1; // 0 none, 1 media, 2 all files
  bool waitingForSettings = false, busy = false;
  bool? allFilesGranted;
  int sdkInt = 21;
  List<ExternalVolume> sdQueue = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_readAccess());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from the phone's "All files access" screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && waitingForSettings) {
      waitingForSettings = false;
      unawaited(_readAccess());
    }
  }

  Future<void> _readAccess() async {
    try {
      final m = await _sys.invokeMethod<Map<dynamic, dynamic>>('storageAccess');
      if (!mounted || m == null) return;
      setState(() {
        sdkInt = (m['sdk'] as num?)?.toInt() ?? 21;
        allFilesGranted = m['allFiles'] == true;
      });
    } on Object catch (caught) {
      ignoredError('onboarding_flow._readAccess', caught);
    }
  }

  String get _lang {
    final chosen = widget.settings.locale?.languageCode;
    final device =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return OnboardingText.code(chosen ?? device);
  }

  String get _rtlCode =>
      widget.settings.locale?.languageCode ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;

  void _go(OnboardingStep s) => setState(() => step = s);

  Future<void> _afterPermission() async {
    await _readAccess();
    if (!mounted) return;
    // Already granted (or Android 10 and older, where there is no separate switch): nothing to ask.
    if (allFilesGranted == true && sdkInt >= 30) {
      await _afterAllFiles();
      return;
    }
    _go(OnboardingStep.allFiles);
  }

  Future<void> _afterAllFiles() async {
    final fresh = await ExternalStorageChoices.unasked();
    if (!mounted) return;
    if (fresh.isEmpty) {
      _go(OnboardingStep.theme);
      return;
    }
    setState(() {
      sdQueue = fresh;
      step = OnboardingStep.sdCard;
    });
  }

  Future<void> _permissionNext() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (permLevel >= 1) await _sys.invokeMethod<bool>('requestMedia');
    } on Object catch (caught) {
      ignoredError('onboarding_flow._permissionNext', caught);
    }
    if (!mounted) return;
    setState(() => busy = false);
    await _afterPermission();
  }

  Future<void> _allFilesOk() async {
    if (busy) return;
    if (sdkInt >= 30) {
      waitingForSettings = true; // phone settings open automatically
      bool opened = false;
      try {
        opened = await _sys.invokeMethod<bool>('openAllFilesAccess') ?? false;
      } on Object catch (caught) {
        ignoredError('onboarding_flow._allFilesOk', caught);
      }
      if (!opened) waitingForSettings = false;
    } else {
      if (!mounted) return;
      setState(() => busy = true);
      try {
        await _sys.invokeMethod<bool>('requestMedia');
      } on Object catch (caught) {
        ignoredError('onboarding_flow._allFilesOk', caught);
      }
      if (!mounted) return;
      setState(() => busy = false);
      await _readAccess();
    }
  }

  Future<void> _sdAnswer(bool include) async {
    if (sdQueue.isEmpty) {
      _go(OnboardingStep.theme);
      return;
    }
    final v = sdQueue.first;
    await ExternalStorageChoices.record(v, include: include);
    if (include) {
      try {
        await _sys.invokeMethod<bool>('requestMedia');
      } on Object catch (caught) {
        ignoredError('onboarding_flow._sdAnswer', caught);
      }
    }
    if (!mounted) return;
    setState(() => sdQueue = sdQueue.sublist(1));
    if (sdQueue.isEmpty) _go(OnboardingStep.theme);
  }

  Future<void> _finish() async {
    await widget.settings.completeLanguageOnboarding();
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(settings: widget.settings),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ UI

  Widget _page({required Widget body, required List<Widget> buttons}) =>
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            children: [
              Expanded(child: body),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final b in buttons)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: b,
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _skip(VoidCallback onTap) => TextButton(
    onPressed: onTap,
    child: Text(
      OnboardingText.skip(_lang),
      style: const TextStyle(
        color: _accent,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
      ),
    ),
  );

  Widget _primary(String label, VoidCallback? onTap) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: _accent,
      foregroundColor: Colors.white,
      minimumSize: const Size(120, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    onPressed: onTap,
    child: Text(
      label,
      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.4),
    ),
  );

  Widget _title(String t) => Text(
    t,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 26,
      fontWeight: FontWeight.w600,
    ),
  );
  Widget _sub(String t, {Color color = Colors.white70}) => Text(
    t,
    textAlign: TextAlign.center,
    style: TextStyle(color: color, fontSize: 17, height: 1.35),
  );

  Widget _welcome() {
    final tagline = AppStrings(Locale(_lang)).tagline;
    return _page(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ZebLogo(size: 110, background: false),
          const SizedBox(height: 28),
          _title(OnboardingText.welcome(_lang)),
          const SizedBox(height: 10),
          _sub(tagline),
        ],
      ),
      buttons: [
        _skip(() => _go(OnboardingStep.language)),
        _primary(
          OnboardingText.next(_lang),
          () => _go(OnboardingStep.language),
        ),
      ],
    );
  }

  Widget _choiceCard(int level, IconData icon) {
    final on = permLevel == level;
    return GestureDetector(
      onTap: () => setState(() => permLevel = level),
      child: Container(
        width: 96,
        height: 120,
        decoration: BoxDecoration(
          color: on ? const Color(0xFF2A3744) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: on ? Border.all(color: Colors.white24) : null,
        ),
        child: Icon(icon, size: 56, color: on ? _accent : Colors.white),
      ),
    );
  }

  Widget _permission() {
    final msg = [
      OnboardingText.permNone,
      OnboardingText.permMedia,
      OnboardingText.permAll,
    ][permLevel](_lang);
    return _page(
      body: Column(
        children: [
          const Spacer(),
          _title(OnboardingText.permTitle(_lang)),
          const SizedBox(height: 10),
          _sub(OnboardingText.permSub(_lang)),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _choiceCard(0, Icons.gpp_bad_outlined),
              _choiceCard(1, Icons.video_library_outlined),
              _choiceCard(2, Icons.folder_special_outlined),
            ],
          ),
          const SizedBox(height: 28),
          _sub(msg, color: _accent),
          const Spacer(flex: 2),
        ],
      ),
      buttons: [
        _skip(_afterPermission),
        _primary(OnboardingText.next(_lang), busy ? null : _permissionNext),
      ],
    );
  }

  Widget _allFiles() {
    final granted = allFilesGranted == true;
    return _page(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            granted ? Icons.verified_user_outlined : Icons.folder_open_outlined,
            size: 72,
            color: _accent,
          ),
          const SizedBox(height: 24),
          _title(OnboardingText.allTitle(_lang)),
          const SizedBox(height: 14),
          _sub(OnboardingText.allBody(_lang)),
          const SizedBox(height: 18),
          if (allFilesGranted != null)
            _sub(
              granted
                  ? OnboardingText.allGranted(_lang)
                  : OnboardingText.allNotYet(_lang),
              color: granted ? Colors.greenAccent : _accent,
            ),
        ],
      ),
      buttons: granted
          ? [_primary(OnboardingText.next(_lang), _afterAllFiles)]
          : [
              _skip(_afterAllFiles),
              _primary(OnboardingText.ok(_lang), busy ? null : _allFilesOk),
            ],
    );
  }

  Widget _sdCard() {
    final v = sdQueue.isEmpty ? null : sdQueue.first;
    return _page(
      body: Center(
        child: Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  OnboardingText.sdTitle(_lang),
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  OnboardingText.sdBody(_lang, v?.label ?? 'SD card'),
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 17,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _sdAnswer(false),
                      child: Text(
                        OnboardingText.no(_lang),
                        style: const TextStyle(
                          color: Color(0xFFE65100),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _sdAnswer(true),
                      child: Text(
                        OnboardingText.yes(_lang),
                        style: const TextStyle(
                          color: Color(0xFFE65100),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      buttons: const [],
    );
  }

  Widget _themePreview(ThemeMode mode) {
    Widget phone(bool dark) => Container(
      color: dark ? const Color(0xFF2B2B2B) : Colors.white,
      child: Column(
        children: [
          Container(
            height: 14,
            color: dark ? const Color(0xFFFFA000) : const Color(0xFFFF6D00),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              child: Row(
                children: [
                  for (var j = 0; j < 2; j++)
                    Expanded(
                      child: Container(
                        height: 22,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        color: dark
                            ? const Color(0xFF444444)
                            : const Color(0xFFE0E0E0),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
    final on = widget.settings.themeMode == mode;
    return GestureDetector(
      onTap: () => widget.settings.setThemeMode(mode),
      child: Container(
        width: 100,
        height: 150,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: on ? const Color(0xFF2A3744) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: on ? Border.all(color: Colors.white24) : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: mode == ThemeMode.system
              ? Row(
                  children: [
                    Expanded(child: phone(false)),
                    Expanded(child: phone(true)),
                  ],
                )
              : phone(mode == ThemeMode.dark),
        ),
      ),
    );
  }

  Widget _theme() => _page(
    body: Column(
      children: [
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _themePreview(ThemeMode.system),
            _themePreview(ThemeMode.light),
            _themePreview(ThemeMode.dark),
          ],
        ),
        const SizedBox(height: 40),
        _title(OnboardingText.themeTitle(_lang)),
        const SizedBox(height: 10),
        _sub(OnboardingText.themeSub(_lang)),
        const Spacer(flex: 2),
      ],
    ),
    buttons: [_skip(_finish), _primary(OnboardingText.done(_lang), _finish)],
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final Widget content = switch (step) {
          OnboardingStep.welcome => _welcome(),
          OnboardingStep.language => LanguageOnboardingScreen(
            settings: widget.settings,
            skipLabel: OnboardingText.skip(_lang),
            onChosen: () => _go(OnboardingStep.permission),
          ),
          OnboardingStep.permission => _permission(),
          OnboardingStep.allFiles => _allFiles(),
          OnboardingStep.sdCard => _sdCard(),
          OnboardingStep.theme => _theme(),
        };
        return Theme(
          data: ZebTheme.dark(),
          child: Directionality(
            textDirection: isRtlCode(_rtlCode)
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                systemNavigationBarColor: _bg,
                systemNavigationBarIconBrightness: Brightness.light,
              ),
              child: step == OnboardingStep.language
                  ? content
                  : Scaffold(
                      backgroundColor: _bg,
                      body: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: KeyedSubtree(
                          key: ValueKey(step),
                          child: content,
                        ),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}
