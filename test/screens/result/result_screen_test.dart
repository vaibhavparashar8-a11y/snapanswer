import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapanswer/screens/result/result_screen.dart';
import 'package:snapanswer/services/log_service.dart';
import 'package:snapanswer/services/ocr_service.dart';
import 'package:snapanswer/utils/user_messages.dart';

import '../../fakes/fake_ocr.dart';

void main() {
  setUp(() {
    LogService.testMode = true;
    OcrService.testError = null;
    OcrService.testBlocks = [
      fakeBlock(const [PageLine('QUIZ', col: 0, row: 0, height: 34)]),
      fakeBlock(const [
        PageLine('Which ocean is the largest on Earth?', col: 0, row: 2),
      ]),
      fakeBlock(const [PageLine('A) Pacific', col: 2, row: 3)]),
    ];
  });

  tearDown(() => OcrService.testBlocks = null);

  String fieldText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('ocrText')))
      .controller!
      .text;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ResultScreen(imagePath: '/x.jpg')),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('pre-ticks question + options and fills the text', (
    tester,
  ) async {
    await pump(tester);
    expect(
      tester.widget<CheckboxListTile>(find.byKey(const Key('block0'))).value,
      isFalse,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byKey(const Key('block1'))).value,
      isTrue,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byKey(const Key('block2'))).value,
      isTrue,
    );
    expect(
      fieldText(tester),
      'Which ocean is the largest on Earth?\nA) Pacific',
    );
  });

  testWidgets('one tap fixes the guess', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('block0')));
    await tester.pumpAndSettle();
    expect(fieldText(tester), startsWith('QUIZ\n'));
  });

  testWidgets('text stays editable', (tester) async {
    await pump(tester);
    await tester.enterText(
      find.byKey(const Key('ocrText')),
      'my fixed question',
    );
    await tester.pump();
    expect(fieldText(tester), 'my fixed question');
  });

  testWidgets('OCR failure shows the message and retry recovers', (
    tester,
  ) async {
    OcrService.testError = StateError('crash');
    await pump(tester);
    expect(find.text(UserMessages.ocrFailed), findsOneWidget);

    OcrService.testError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ocrText')), findsOneWidget);
  });
}
