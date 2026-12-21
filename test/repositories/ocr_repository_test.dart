import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/repositories/ocr_repository.dart';
import 'package:snapanswer/services/ocr_service.dart';

import '../fakes/fake_ocr.dart';

void main() {
  tearDown(() => OcrService.testBlocks = null);

  test('MlKitOcrRepository lays out sideways OCR blocks upright', () async {
    OcrService.testBlocks = [
      fakeBlock(const [
        PageLine('Capital of France?', col: 0, row: 0),
        PageLine('A) Paris', col: 2, row: 1),
      ], angleDegrees: 90),
    ];
    final layout = await const MlKitOcrRepository().scan('/x.jpg');
    expect(layout.text, 'Capital of France?\n  A) Paris');
    expect(layout.angleDegrees, closeTo(90, 0.01));
  });
}
