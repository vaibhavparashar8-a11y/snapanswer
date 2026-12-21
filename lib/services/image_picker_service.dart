import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

/// Picks a photo from the gallery through the Android photo picker (no
/// storage permission needed).
///
/// Test seam: set [testPickedPath] (use '' to simulate "cancelled").
abstract final class ImagePickerService {
  static String? testPickedPath;

  /// Call once at startup: makes image_picker use the system photo picker.
  static void useAndroidPhotoPicker() {
    final platform = ImagePickerPlatform.instance;
    if (platform is ImagePickerAndroid) {
      platform.useAndroidPhotoPicker = true;
    }
  }

  /// Path of the chosen image, or null if the user cancelled.
  static Future<String?> pickFromGallery() async {
    final fake = testPickedPath;
    if (fake != null) return fake.isEmpty ? null : fake;
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    return file?.path;
  }
}
