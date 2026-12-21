import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapanswer/theme/app_theme.dart';

void main() {
  test('light and dark themes use Material 3 with matching brightness', () {
    expect(AppTheme.light().useMaterial3, isTrue);
    expect(AppTheme.light().colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark().colorScheme.brightness, Brightness.dark);
  });

  test('uses a dynamic scheme when the device provides one', () {
    final dynamicScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00FF00),
    );
    final theme = AppTheme.light(dynamicScheme);
    expect(
      theme.colorScheme.primary,
      isNot(AppTheme.light().colorScheme.primary),
    );
  });

  test('enables predictive back transitions on Android', () {
    expect(
      AppTheme.light().pageTransitionsTheme.builders[TargetPlatform.android],
      isA<PredictiveBackPageTransitionsBuilder>(),
    );
  });
}
