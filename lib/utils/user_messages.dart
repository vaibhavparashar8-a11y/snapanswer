/// User-facing messages shared across screens. Specific and actionable.
abstract final class UserMessages {
  static const String noTextFound =
      'No text found. Move closer, hold steady and make sure the page is well lit.';
  static const String ocrFailed =
      "Couldn't read this photo. Try taking it again.";
  static const String cameraPermissionDenied =
      'Camera permission is off. Allow it in Settings → Apps → SnapAnswer → Permissions.';
  static const String noCamera = 'No camera found on this device.';
  static const String cameraFailed =
      "Camera didn't start. Close other camera apps and try again.";
  static const String captureFailed = "Couldn't take the photo. Try again.";
  static const String galleryFailed =
      "Couldn't open that image. Pick another one.";
  static const String flashFailed = 'Flash is not available on this camera.';
}

/// Maps a camera plugin error code to a user-facing message.
String cameraErrorMessage(String code) => switch (code) {
  'CameraAccessDenied' ||
  'CameraAccessDeniedWithoutPrompt' ||
  'CameraAccessRestricted' ||
  'cameraPermission' => UserMessages.cameraPermissionDenied,
  'noCamera' => UserMessages.noCamera,
  _ => UserMessages.cameraFailed,
};
