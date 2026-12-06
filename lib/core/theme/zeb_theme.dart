import 'package:flutter/material.dart';

/// ZEB brand colours (same values as the logo).
class ZebColors {
  ZebColors._();

  static const violet = Color(0xFF7C5CFF);
  static const indigo = Color(0xFF5B2EE0);
  static const indigoDeep = Color(0xFF1A1464);
  static const splashBackground = Color(0xFF0E0B3D);
  static const lavender = Color(0xFFD9D2FF);
  static const cyan = Color(0xFF2CE6C8);
  static const sky = Color(0xFF18B7FF);

  /// Near-black used for the OLED-friendly dark theme.
  static const oled = Color(0xFF07070D);
  static const paper = Color(0xFFF7F6FC);
}

class ZebTheme {
  ZebTheme._();

  static ThemeData light({Color? accent}) => _build(Brightness.light, accent);
  static ThemeData dark({Color? accent}) => _build(Brightness.dark, accent);

  static ThemeData _build(Brightness brightness, [Color? accent]) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent ?? ZebColors.indigo,
          brightness: brightness,
        ).copyWith(
          primary: accent ?? (isDark ? ZebColors.violet : ZebColors.indigo),
          onPrimary: Colors.white,
          secondary: isDark ? ZebColors.cyan : const Color(0xFF00A88F),
          surface: isDark ? ZebColors.oled : ZebColors.paper,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      // Premium feel without extra cost: smooth page changes, soft rounded sheets and dialogs.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: 0.20),
        thumbColor: scheme.primary,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF0E0E18) : Colors.white,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
      ),
    );
  }
}
