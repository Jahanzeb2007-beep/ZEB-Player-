import '../onboarding/onboarding_text.dart';
import '../onboarding/storage_choices.dart';
import 'package:flutter/material.dart';

import '../../core/branding/zeb_logo.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/settings/settings_controller.dart';
import '../library/library_screen.dart';
import '../owner_info/owner_info_page.dart';
import '../security/security_labels.dart';
import '../security/vault_access.dart';
import '../settings/settings_screen.dart';

/// App shell. The Library and Network tabs are placeholders in this build
/// stage; they are filled in by the player and streaming stages.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // A new SD card / USB drive was inserted since last time: ask once (YES / NO).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final code = OnboardingText.code(Localizations.localeOf(context).languageCode);
      await ExternalStorageChoices.askAboutNew(context, code);
    });
  }

  /// Seven taps on the ZEB brand: PIN screen first, then the hidden Owner Info page.
  Future<void> _openOwnerInfo() async {
    try {
      final db = await VaultAccess.unlock(context);
      if (db == null || !mounted) return;

      final code = Localizations.localeOf(context).languageCode;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => OwnerInfoPage(db: db, labels: ownerInfoLabelsFor(code)),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      final code = Localizations.localeOf(context).languageCode;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pinGateLabelsFor(code).genericError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final pages = <Widget>[
      const LibraryScreen(),
      _ComingSoon(message: strings.comingSoon),
      // Built only while open: Settings asks for the PIN when it is created.
      if (_index == 2) SettingsScreen(settings: widget.settings) else const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: ZebBrand(onSevenTaps: _openOwnerInfo),
      ),
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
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
        ],
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ZebLogo(size: 88),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
