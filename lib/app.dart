import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/camera/camera_screen.dart';
import 'theme/app_theme.dart';

/// Root widget: Material 3 with dynamic colour and system dark mode.
class SnapAnswerApp extends StatelessWidget {
  const SnapAnswerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp(
          title: 'SnapAnswer',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(lightDynamic),
          darkTheme: AppTheme.dark(darkDynamic),
          home: const CameraScreen(),
        );
      },
    );
  }
}
