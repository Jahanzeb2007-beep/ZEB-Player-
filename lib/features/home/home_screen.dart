import '../onboarding/onboarding_text.dart';
import '../onboarding/storage_choices.dart';
import 'package:flutter/material.dart';

import '../../core/branding/pakistan_badge.dart';
import '../../core/branding/zeb_logo.dart';
import '../../core/update/update_ui.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/settings/settings_controller.dart';
import '../library/library_screen.dart';
import '../music/ui/music_home.dart';
import '../music/domain/services/music_strings.dart';
import '../owner_info/owner_info_fixed_page.dart';
import '../settings/settings_screen.dart';
import '../streaming/new_stream_screen.dart';

/// App shell. The Library, Music and Settings tabs are real screens. Only the Network tab
/// still shows a "coming soon" page; it is filled in by the streaming stage.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  // The Music tab is built from app start (kept alive offstage) so its library, background
  // analysis and playback controller are ready before the user ever opens the tab.
  final bool _musicOpened = true;

  @override
  void initState() {
    super.initState();
    // A new SD card / USB drive was inserted since last time: ask once (YES / NO).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final code = OnboardingText.code(
        Localizations.localeOf(context).languageCode,
      );
      await ExternalStorageChoices.askAboutNew(context, code);
    });
    // A few seconds after the home screen is up, look for a new version (small card, closes by itself).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ZebUpdateBanner.runStartupCheck(context, widget.settings).ignore();
    });
  }

  /// Seven taps on the ZEB brand open the fixed, read-only Owner Info. No password; not
  /// connected to the PIN or the Vault.
  Future<void> _openOwnerInfo() async {
    try {
      await openOwnerInfo(context);
    } on Object catch (_) {
      // Nothing is shown: the hidden page must not reveal anything.
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final pages = <Widget>[
      const LibraryScreen(),
      const NewStreamScreen(), // Network tab: paste a link, play it
      // Built only while open: Settings asks for the PIN when it is created.
      if (_index == 2)
        SettingsScreen(settings: widget.settings)
      else
        const SizedBox.shrink(),
      if (_musicOpened || _index == 3)
        const MusicHome()
      else
        const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: ZebBrand(onSevenTaps: _openOwnerInfo),
        actions: <Widget>[
          ListenableBuilder(
            listenable: widget.settings,
            builder: (BuildContext context, _) =>
                widget.settings.showPakistanBadge
                ? const Padding(
                    padding: EdgeInsetsDirectional.only(end: 14),
                    child: PakistanBadge(compact: true),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.video_library_outlined),
            selectedIcon: const Icon(Icons.video_library),
            label: strings.library,
          ),
          NavigationDestination(
            icon: const Icon(Icons.public_outlined),
            selectedIcon: const Icon(Icons.public),
            label: strings.network,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: strings.settings,
          ),
          NavigationDestination(
            icon: const Icon(Icons.music_note_outlined),
            selectedIcon: const Icon(Icons.music_note_rounded),
            label: MusicStrings.of(context).t('musicTab'),
          ),
        ],
      ),
    );
  }
}
