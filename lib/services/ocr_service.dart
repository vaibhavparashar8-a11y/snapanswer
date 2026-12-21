import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_models.dart';

/// On-device text recognition with Google ML Kit (Latin script).
///
/// Test seam: set [testBlocks] (or [testError]) and ML Kit is never touched.
abstract final class OcrService {
  /// When non-null, [recognize] returns these instead of running ML Kit.
  static List<OcrBlock>? testBlocks;

  /// When non-null, [recognize] throws this (after [testBlocks] is checked).
  static Object? testError;

  /// Recognises text in the image file at [imagePath]. EXIF rotation is
  /// handled by ML Kit; sideways *text* is handled later by the layout util.
  static Future<List<OcrBlock>> recognize(String imagePath) async {
    final error = testError;
    if (error != null) throw error;
    final fake = testBlocks;
    if (fake != null) return fake;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return <OcrBlock>[
        for (final block in result.blocks)
          OcrBlock(<OcrLine>[
            for (final line in block.lines)
              OcrLine(line.text, <OcrPoint>[
                for (final p in line.cornerPoints)
                  OcrPoint(p.x.toDouble(), p.y.toDouble()),
              ]),
          ]),
      ];
    } finally {
      await recognizer.close();
    }
  }
}
