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

  String _lastSelectedText = '';

  void _onScanChanged() {
    // Ticking/unticking rebuilds the editable text from the ticked blocks;
    // manual edits survive until the next tick change.
    if (_scan.status == ScanStatus.done &&
        _scan.selectedText != _lastSelectedText) {
      _lastSelectedText = _scan.selectedText;
      _text.text = _lastSelectedText;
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
          ScanStatus.done => _SelectionView(scan: _scan, text: _text),
        },
      ),
    );
  }
}

/// Tick boxes for each block + the editable text that will be sent.
class _SelectionView extends StatelessWidget {
  const _SelectionView({required this.scan, required this.text});

  final ScanController scan;
  final TextEditingController text;

  @override
  Widget build(BuildContext context) {
    final blocks = scan.layout.blocks;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppTheme.gapM),
      children: <Widget>[
        Text(
          'Ticked parts are sent. Tap to fix the guess.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: AppTheme.gapS),
        for (final block in blocks)
          Card(
            margin: const EdgeInsets.only(bottom: AppTheme.gapS),
            child: CheckboxListTile(
              key: Key('block${block.index}'),
              value: scan.selected.contains(block.index),
              onChanged: (_) => scan.toggleBlock(block.index),
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              title: Text(
                block.text,
                style: AppTheme.ocrText,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const SizedBox(height: AppTheme.gapM),
        TextField(
          key: const Key('ocrText'),
          controller: text,
          minLines: 4,
          maxLines: 14,
          style: AppTheme.ocrText,
          decoration: const InputDecoration(
            labelText: 'Question to send (editable)',
          ),
        ),
      ],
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
