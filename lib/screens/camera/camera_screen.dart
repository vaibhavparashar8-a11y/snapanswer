import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/image_picker_service.dart';
import '../../services/log_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/user_messages.dart';
import '../result/result_screen.dart';

part 'camera_controls.dart';

/// Home screen: live camera preview, shutter, flash toggle, gallery.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  String? _cameraError;
  bool _torchOn = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_startCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the camera when the app goes to the background; reopen after.
    if (state == AppLifecycleState.inactive) {
      final camera = _camera;
      _camera = null;
      _torchOn = false;
      unawaited(camera?.dispose());
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      unawaited(_startCamera());
    }
  }

  Future<void> _startCamera() async {
    setState(() => _cameraError = null);
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _cameraError = cameraErrorMessage('noCamera'));
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final camera = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await camera.initialize();
      if (!mounted) {
        unawaited(camera.dispose());
        return;
      }
      setState(() => _camera = camera);
    } on CameraException catch (e) {
      LogService.warning('Camera start failed: ${e.code}', e.description);
      if (!mounted) return;
      setState(() => _cameraError = cameraErrorMessage(e.code));
    }
  }

  Future<void> _toggleTorch() async {
    final camera = _camera;
    if (camera == null) return;
    final next = !_torchOn;
    try {
      await camera.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _torchOn = next);
    } on CameraException catch (e) {
      LogService.warning('Flash toggle failed: ${e.code}', e.description);
      if (!mounted) return;
      _showSnack(UserMessages.flashFailed);
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null || _busy || camera.value.isTakingPicture) return;
    setState(() => _busy = true);
    try {
      final file = await camera.takePicture();
      if (!mounted) return;
      await _openResult(file.path);
    } on CameraException catch (e) {
      LogService.error('Capture failed: ${e.code}', e.description);
      if (!mounted) return;
      _showSnack(UserMessages.captureFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final path = await ImagePickerService.pickFromGallery();
      if (!mounted || path == null) return;
      await _openResult(path);
    } on Exception catch (e, stack) {
      LogService.error('Gallery pick failed', e, stack);
      if (!mounted) return;
      _showSnack(UserMessages.galleryFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openResult(String imagePath) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(imagePath: imagePath),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.scrim,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (camera != null && camera.value.isInitialized)
            _Preview(camera: camera)
          else
            _CameraPlaceholder(error: _cameraError, onRetry: _startCamera),
          _TopBar(
            torchOn: _torchOn,
            flashEnabled: camera != null,
            onToggleTorch: _toggleTorch,
          ),
          _BottomControls(
            busy: _busy,
            canCapture: camera != null,
            onCapture: _capture,
            onGallery: _pickFromGallery,
          ),
        ],
      ),
    );
  }
}
