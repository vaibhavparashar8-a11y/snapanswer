import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/utils/user_messages.dart';

void main() {
  test('camera error codes map to specific messages', () {
    expect(
      cameraErrorMessage('CameraAccessDenied'),
      UserMessages.cameraPermissionDenied,
    );
    expect(
      cameraErrorMessage('CameraAccessDeniedWithoutPrompt'),
      UserMessages.cameraPermissionDenied,
    );
    expect(cameraErrorMessage('noCamera'), UserMessages.noCamera);
    expect(cameraErrorMessage('somethingElse'), UserMessages.cameraFailed);
  });
}
