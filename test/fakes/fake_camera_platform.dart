import 'dart:async';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// In-memory camera: no device, no channels. Records what the app asked for.
class FakeCameraPlatform extends CameraPlatform
    with MockPlatformInterfaceMixin {
  FakeCameraPlatform({
    this.cameras = _defaultCameras,
    this.initError,
    this.picturePath = '/fake/photo.jpg',
  });

  static const List<CameraDescription> _defaultCameras = <CameraDescription>[
    CameraDescription(
      name: 'back',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
  ];

  final List<CameraDescription> cameras;

  /// Thrown from initializeCamera (e.g. a denied permission).
  final CameraException? initError;
  final String picturePath;

  final List<FlashMode> flashModes = <FlashMode>[];
  int picturesTaken = 0;
  int disposed = 0;

  final StreamController<CameraInitializedEvent> _initialized =
      StreamController<CameraInitializedEvent>.broadcast();

  // Never emits: CameraController awaits `.first`, which must not fail.
  final StreamController<CameraErrorEvent> _errors =
      StreamController<CameraErrorEvent>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async => cameras;

  @override
  Future<int> createCameraWithSettings(
    CameraDescription d,
    MediaSettings? s,
  ) async => 1;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    final error = initError;
    if (error != null) throw error;
    scheduleMicrotask(
      () => _initialized.add(
        const CameraInitializedEvent(
          1,
          1920,
          1080,
          ExposureMode.auto,
          true,
          FocusMode.auto,
          true,
        ),
      ),
    );
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      _initialized.stream;

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) => _errors.stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream<DeviceOrientationChangedEvent>.empty();

  @override
  Widget buildPreview(int cameraId) =>
      const ColoredBox(key: Key('fakePreview'), color: Color(0xFF000000));

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async =>
      flashModes.add(mode);

  @override
  Future<XFile> takePicture(int cameraId) async {
    picturesTaken++;
    return XFile(picturePath);
  }

  @override
  Future<void> dispose(int cameraId) async => disposed++;
}
