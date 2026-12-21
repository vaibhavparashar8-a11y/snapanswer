import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/scan_controller.dart';
import '../../repositories/ocr_repository.dart';
import '../../theme/app_theme.dart';

/// Shows the text read from one photo. Renders [ScanController] state only.
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.imagePath,
    this.repository = const MlKitOcrRepository(),
  });

  final String imagePath;
  final OcrRepository repository;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final ScanController _scan = ScanController(
    repository: widget.repository,
  );
  final TextEditingController _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scan.addListener(_onScanChanged);
    unawaited(_scan.scan(widget.imagePath));
  }

  @override
  void dispose() {
    _scan
      ..removeListener(_onScanChanged)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _onScanChanged() {
    if (_scan.status == ScanStatus.done) {
      _text.text = _scan.layout.text;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Text')),
      body: SafeArea(
        child: switch (_scan.status) {
          ScanStatus.idle || ScanStatus.scanning => const _Scanning(),
          ScanStatus.error => _ScanError(
            message: _scan.errorMessage ?? '',
            onRetry: _scan.retry,
          ),
          ScanStatus.done => Padding(
            padding: const EdgeInsets.all(AppTheme.gapM),
            child: TextField(
              key: const Key('ocrText'),
              controller: _text,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: AppTheme.ocrText,
              decoration: const InputDecoration(
                labelText: 'Recognised text (editable)',
              ),
            ),
          ),
        },
      ),
    );
  }
}

class _Scanning extends StatelessWidget {
  const _Scanning();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CircularProgressIndicator(),
          SizedBox(height: AppTheme.gapM),
          Text('Reading text…'),
        ],
      ),
    );
  }
}

class _ScanError extends StatelessWidget {
  const _ScanError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.gapL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.text_fields,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.gapM),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppTheme.gapM),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Retake'),
                ),
                const SizedBox(width: AppTheme.gapS),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
