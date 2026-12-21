import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/models/ocr_models.dart';
import 'package:snapanswer/utils/ocr_layout.dart';
import 'package:snapanswer/utils/relevance.dart';

import '../fakes/fake_ocr.dart';

/// A typical exam photo: header, question, 4 options, footer page number,
/// and an unrelated sidebar in a second column.
List<OcrBlock> examPage() => [
  fakeBlock(const [PageLine('UNIT 3 TEST', col: 0, row: 0, height: 34)]),
  fakeBlock(const [
    PageLine('7. Which gas do plants absorb from the', col: 0, row: 2),
    PageLine('air during photosynthesis?', col: 0, row: 3),
  ]),
  fakeBlock(const [PageLine('A) Oxygen', col: 3, row: 4)]),
  fakeBlock(const [PageLine('B) Carbon dioxide', col: 3, row: 5)]),
  fakeBlock(const [PageLine('C) Nitrogen', col: 3, row: 6)]),
  fakeBlock(const [PageLine('D) Helium', col: 3, row: 7)]),
  fakeBlock(const [
    PageLine('Remember: show', col: 60, row: 2),
    PageLine('your working', col: 60, row: 3),
  ]),
  fakeBlock(const [PageLine('12', col: 20, row: 16, height: 14)]),
];

void main() {
  test('picks the question and all options, nothing else', () {
    final layout = buildLayout(examPage());
    final picked = guessRelevantBlocks(layout.blocks);
    final text = selectedText(layout.blocks, picked);

    expect(text, contains('Which gas'));
    for (final option in [
      'A) Oxygen',
      'B) Carbon dioxide',
      'C) Nitrogen',
      'D) Helium',
    ]) {
      expect(text, contains(option));
    }
    expect(text, isNot(contains('UNIT 3 TEST')));
    expect(text, isNot(contains('Remember')));
    expect(text, isNot(contains('12')));
  });

  test('works the same on a sideways photo', () {
    final upright = buildLayout(examPage());
    final sideways = buildLayout([
      for (final b in examPage())
        OcrBlock([
          for (final l in b.lines)
            OcrLine(l.text, [
              // rotate 90° clockwise about the origin
              for (final p in l.corners) OcrPoint(-p.y, p.x),
            ]),
        ]),
    ]);
    expect(
      selectedText(sideways.blocks, guessRelevantBlocks(sideways.blocks)),
      selectedText(upright.blocks, guessRelevantBlocks(upright.blocks)),
    );
  });

  test('options side by side under the question are included', () {
    final layout = buildLayout([
      fakeBlock(const [
        PageLine('What is 6 x 7? Choose the right answer.', col: 0, row: 0),
      ]),
      fakeBlock(const [PageLine('A) 42', col: 0, row: 1)]),
      fakeBlock(const [PageLine('B) 48', col: 20, row: 1)]),
    ]);
    expect(guessRelevantBlocks(layout.blocks), {0, 1, 2});
  });

  test('a far-away block of the same style is left out', () {
    final layout = buildLayout([
      fakeBlock(const [
        PageLine('Question one is the long one here?', col: 0, row: 0),
      ]),
      fakeBlock(const [PageLine('Unrelated note', col: 0, row: 12)]),
    ]);
    expect(guessRelevantBlocks(layout.blocks), {0});
  });

  test('single block and empty input', () {
    expect(guessRelevantBlocks(const []), isEmpty);
    final one = buildLayout([
      fakeBlock(const [PageLine('Only text', col: 0, row: 0)]),
    ]);
    expect(guessRelevantBlocks(one.blocks), {0});
  });

  test('selectedText keeps reading order and skips unselected', () {
    final layout = buildLayout(examPage());
    int indexOf(String t) => layout.blocks.indexWhere((b) => b.text == t);
    final a = indexOf('A) Oxygen');
    final b = indexOf('B) Carbon dioxide');
    expect(selectedText(layout.blocks, {b, a}), 'A) Oxygen\nB) Carbon dioxide');
    expect(selectedText(layout.blocks, {}), '');
  });
}
