part of 'camera_screen.dart';

/// Full-screen preview, cropped to fill (like the system camera).
class _Preview extends StatelessWidget {
  const _Preview({required this.camera});

  final CameraController camera;

  @override
  Widget build(BuildContext context) {
    final size = camera.value.previewSize;
    if (size == null) return CameraPreview(camera);
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        // previewSize is landscape; the phone is held in portrait.
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(camera),
        ),
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder({required this.error, required this.onRetry});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error;
    if (message == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.onCameraPreview),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.gapL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.no_photography_outlined,
              color: AppTheme.onCameraPreview,
              size: 48,
            ),
            const SizedBox(height: AppTheme.gapM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.onCameraPreview),
            ),
            const SizedBox(height: AppTheme.gapM),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.torchOn,
    required this.flashEnabled,
    required this.onToggleTorch,
  });

  final bool torchOn;
  final bool flashEnabled;
  final VoidCallback onToggleTorch;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.gapS),
          child: Row(
            children: <Widget>[
              const SizedBox(width: AppTheme.gapS),
              Text(
                'SnapAnswer',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppTheme.onCameraPreview),
              ),
              const Spacer(),
              IconButton(
                tooltip: torchOn ? 'Flash off' : 'Flash on',
                onPressed: flashEnabled ? onToggleTorch : null,
                color: AppTheme.onCameraPreview,
                icon: Icon(torchOn ? Icons.flash_on : Icons.flash_off),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.busy,
    required this.canCapture,
    required this.onCapture,
    required this.onGallery,
  });

  final bool busy;
  final bool canCapture;
  final VoidCallback onCapture;
  final VoidCallback onGallery;

  static const double _shutterSize = 76;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppTheme.cameraScrim),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.gapL),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: 'Pick from gallery',
                  iconSize: 28,
                  onPressed: busy ? null : onGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                ),
                Semantics(
                  button: true,
                  label: 'Take photo',
                  child: GestureDetector(
                    key: const Key('shutter'),
                    onTap: busy || !canCapture ? null : onCapture,
                    child: Container(
                      width: _shutterSize,
                      height: _shutterSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.onCameraPreview,
                          width: 5,
                        ),
                      ),
                      padding: const EdgeInsets.all(AppTheme.gapXs),
                      child: busy
                          ? const CircularProgressIndicator(
                              color: AppTheme.onCameraPreview,
                            )
                          : const DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.onCameraPreview,
                              ),
                            ),
                    ),
                  ),
                ),
                // Mirrors the gallery button so the shutter stays centred.
                const SizedBox(width: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
