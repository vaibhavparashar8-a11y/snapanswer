import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Placeholder home. Replaced by the camera screen in the next PR.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SnapAnswer')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.gapL),
            child: Text(
              'Snap a question, get the answer.',
              style: textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
