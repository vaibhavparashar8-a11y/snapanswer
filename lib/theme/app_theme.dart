import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

/// Every colour, radius, spacing and text style used by the app.
///
/// Rule (see CLAUDE.md): widgets never hard-code a `Color`; they read from
/// `Theme.of(context)` or from the constants here.
abstract final class AppTheme {
  /// Brand seed used when the device offers no dynamic (Material You) colour.
  static const Color seed = Color(0xFF3D5AFE);

  /// Colour of the camera shutter ring and other on-preview chrome. The camera
  /// preview is always dark, so this does not follow light/dark mode.
  static const Color onCameraPreview = Color(0xFFFFFFFF);

  /// Scrim drawn over the camera preview behind controls.
  static const Color cameraScrim = Color(0x66000000);

  // Radii.
  static const double radiusSmall = 8;
  static const double radiusMedium = 16;
  static const double radiusLarge = 28;

  // Spacing.
  static const double gapXs = 4;
  static const double gapS = 8;
  static const double gapM = 16;
  static const double gapL = 24;
  static const double gapXl = 32;

  /// Monospace style used for the OCR text so columns line up.
  static const TextStyle ocrText = TextStyle(
    fontFamily: 'monospace',
    fontSize: 14,
    height: 1.35,
  );

  /// Light theme. [dynamic] comes from the wallpaper on Android 12+.
  static ThemeData light([ColorScheme? dynamic]) =>
      _build(dynamic?.harmonized() ?? ColorScheme.fromSeed(seedColor: seed));

  /// Dark theme. [dynamic] comes from the wallpaper on Android 12+.
  static ThemeData dark([ColorScheme? dynamic]) => _build(
    dynamic?.harmonized() ??
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
  );

  static ThemeData _build(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Android predictive back: the previous route peeks while swiping back.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusMedium)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusLarge),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusSmall)),
        ),
      ),
    );
  }
}
