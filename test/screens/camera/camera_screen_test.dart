import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapanswer/screens/camera/camera_screen.dart';
import 'package:snapanswer/screens/result/result_screen.dart';
import 'package:snapanswer/services/image_picker_service.dart';
import 'package:snapanswer/services/log_service.dart';
import 'package:snapanswer/services/ocr_service.dart';
import 'package:snapanswer/utils/user_messages.dart';

import '../../fakes/fake_camera_platform.dart';
import '../../fakes/fake_ocr.dart';

void main() {
  late FakeCameraPlatform camera;

  setUp(() {
    LogService.testMode = true;
    camera = FakeCameraPlatform();
    CameraPlatform.instance = camera;
    OcrService.testBlocks = [
      fakeBlock(const [PageLine('What is 2 + 2?', col: 0, row: 0)]),
    ];
    OcrService.testError = null;
    ImagePickerService.testPickedPath = null;
  });

  Future<void> pumpCamera(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CameraScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the live preview once the camera starts', (tester) async {
    await pumpCamera(tester);
    expect(find.byKey(const Key('fakePreview')), findsOneWidget);
  });

  testWidgets('shutter takes a photo and shows the recognised text', (
    tester,
  ) async {
    await pumpCamera(tester);
    await tester.tap(find.byKey(const Key('shutter')));
    await tester.pumpAndSettle();

    expect(camera.picturesTaken, 1);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('What is 2 + 2?'), findsOneWidget);
  });

  testWidgets('flash button toggles the torch on and off', (tester) async {
    await pumpCamera(tester);
    await tester.tap(find.byTooltip('Flash on'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Flash off'));
    await tester.pumpAndSettle();
    expect(camera.flashModes, [FlashMode.torch, FlashMode.off]);
  });

  testWidgets('denied permission shows a specific message and retry', (
    tester,
  ) async {
    CameraPlatform.instance = FakeCameraPlatform(
      initError: CameraException('CameraAccessDenied', 'denied'),
    );
    await pumpCamera(tester);
    expect(find.text(UserMessages.cameraPermissionDenied), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('no camera on the device is reported', (tester) async {
    CameraPlatform.instance = FakeCameraPlatform(cameras: const []);
    await pumpCamera(tester);
    expect(find.text(UserMessages.noCamera), findsOneWidget);
  });

  testWidgets('gallery pick opens the result screen', (tester) async {
    ImagePickerService.testPickedPath = '/fake/gallery.jpg';
    await pumpCamera(tester);
    await tester.tap(find.byTooltip('Pick from gallery'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
  });

  testWidgets('cancelled gallery pick stays on the camera', (tester) async {
    ImagePickerService.testPickedPath = '';
    await pumpCamera(tester);
    await tester.tap(find.byTooltip('Pick from gallery'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsNothing);
  });
}
