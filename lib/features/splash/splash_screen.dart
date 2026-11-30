import 'package:flutter/material.dart';

import '../../core/settings/settings_controller.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_flow.dart';

/// Opens the app at once: the native launch screen is the only splash, with no timer.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // Chosen once, so finishing onboarding does not swap the page underneath it.
  late final Widget _first = widget.settings.languageOnboarded
      ? HomeScreen(settings: widget.settings)
      : OnboardingFlow(settings: widget.settings);

  @override
  Widget build(BuildContext context) => _first;
}
