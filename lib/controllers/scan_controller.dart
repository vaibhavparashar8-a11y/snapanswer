import 'package:flutter/foundation.dart';

import '../models/ocr_models.dart';
import '../repositories/ocr_repository.dart';
import '../services/log_service.dart';
import '../utils/relevance.dart' as relevance;
import '../utils/relevance.dart' show guessRelevantBlocks;
import '../utils/user_messages.dart';

enum ScanStatus { idle, scanning, done, error }

/// State of one photo → text run. No Firebase, no widgets.
class ScanController extends ChangeNotifier {
  ScanController({this._repository = const MlKitOcrRepository()});

  final OcrRepository _repository;

  ScanStatus _status = ScanStatus.idle;
  OcrLayout _layout = OcrLayout.empty;
  String? _errorMessage;
  String? _imagePath;
  Set<int> _selected = <int>{};
  bool _disposed = false;

  ScanStatus get status => _status;
  OcrLayout get layout => _layout;
  String? get errorMessage => _errorMessage;
  String? get imagePath => _imagePath;

  /// Indexes of [OcrLayout.blocks] currently ticked.
  Set<int> get selected => Set<int>.unmodifiable(_selected);

  /// Text of the ticked blocks, in reading order.
  String get selectedText => relevance.selectedText(_layout.blocks, _selected);

  /// Ticks or unticks block [index].
  void toggleBlock(int index) {
    if (index < 0 || index >= _layout.blocks.length) return;
    if (!_selected.remove(index)) _selected.add(index);
    _notify();
  }

  /// Runs OCR on [imagePath]. Never throws: failures become [ScanStatus.error]
  /// with a user-facing [errorMessage].
  Future<void> scan(String imagePath) async {
    _imagePath = imagePath;
    _status = ScanStatus.scanning;
    _errorMessage = null;
    _selected = <int>{};
    _notify();
    try {
      final layout = await _repository.scan(imagePath);
      if (_disposed) return;
      _layout = layout;
      _selected = guessRelevantBlocks(layout.blocks);
      if (layout.isEmpty) {
        _status = ScanStatus.error;
        _errorMessage = UserMessages.noTextFound;
      } else {
        _status = ScanStatus.done;
      }
    } on Object catch (e, stack) {
      LogService.error('OCR failed', e, stack);
      if (_disposed) return;
      _status = ScanStatus.error;
      _errorMessage = UserMessages.ocrFailed;
    }
    _notify();
  }

  /// Runs the last scan again (after an error).
  Future<void> retry() async {
    final path = _imagePath;
    if (path != null) await scan(path);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
