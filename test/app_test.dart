import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/app.dart';
import 'package:snapanswer/screens/camera/camera_screen.dart';

import 'fakes/fake_camera_platform.dart';

void main() {
  testWidgets('app starts on the camera screen', (tester) async {
    CameraPlatform.instance = FakeCameraPlatform();
    await tester.pumpWidget(const SnapAnswerApp());
    await tester.pumpAndSettle();
    expect(find.byType(CameraScreen), findsOneWidget);
  });
}
