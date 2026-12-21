import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/image_picker_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the status and navigation bars (Android 15+ default).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Gallery goes through the Android photo picker: no storage permission.
  ImagePickerService.useAndroidPhotoPicker();
  runApp(const SnapAnswerApp());
}
