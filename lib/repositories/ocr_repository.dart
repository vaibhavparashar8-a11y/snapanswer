import '../models/ocr_models.dart';
import '../services/ocr_service.dart';
import '../utils/ocr_layout.dart';

/// Turns a photo into laid-out text.
abstract interface class OcrRepository {
  Future<OcrLayout> scan(String imagePath);
}

/// Real implementation: ML Kit via [OcrService] + the pure layout util.
class MlKitOcrRepository implements OcrRepository {
  const MlKitOcrRepository();

  @override
  Future<OcrLayout> scan(String imagePath) async =>
      buildLayout(await OcrService.recognize(imagePath));
}
