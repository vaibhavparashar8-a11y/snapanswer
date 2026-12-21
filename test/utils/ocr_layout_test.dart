import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/models/ocr_models.dart';
import 'package:snapanswer/utils/ocr_layout.dart';

import '../fakes/fake_ocr.dart';

void main() {
  group('dominantAngleDegrees', () {
    test('is 0 for upright text and for no lines', () {
      expect(dominantAngleDegrees(<OcrLine>[]), 0);
      expect(
        dominantAngleDegrees([
          fakeLine(const PageLine('Hello', col: 0, row: 0)),
        ]),
        0,
      );
    });

    for (final angle in <double>[90, -90, 180, 7, -12]) {
      test('finds $angle° rotation', () {
        final lines = [
          fakeLine(
            const PageLine('What is the capital', col: 0, row: 0),
            angleDegrees: angle,
          ),
          fakeLine(
            const PageLine('of France?', col: 0, row: 1),
            angleDegrees: angle,
          ),
        ];
        expect(
          angleDiff(dominantAngleDegrees(lines), angle).abs(),
          lessThan(0.01),
        );
      });
    }

    test('a stray sideways line does not tilt the result', () {
      final lines = [
        for (var i = 0; i < 5; i++)
          fakeLine(
            PageLine('A long line of body text $i', col: 0, row: i.toDouble()),
          ),
        fakeLine(const PageLine('p. 12', col: 0, row: 0), angleDegrees: 90),
      ];
      expect(dominantAngleDegrees(lines), 0);
    });

    test('handles the ±180° wrap-around', () {
      final lines = [
        fakeLine(
          const PageLine('upside down text', col: 0, row: 0),
          angleDegrees: 178,
        ),
        fakeLine(
          const PageLine('upside down text', col: 0, row: 1),
          angleDegrees: -178,
        ),
      ];
      expect(dominantAngleDegrees(lines).abs(), closeTo(180, 0.01));
    });
  });

  group('layoutLines', () {
    List<UprightLine> upright(List<PageLine> lines) => [
      for (final l in lines)
        UprightLine(
          l.text,
          uprightBox(fakeLine(l, offsetX: 0, offsetY: 0).corners, 0),
        ),
    ];

    test('keeps rows, indents and column gaps', () {
      final text = layoutLines(
        upright(const [
          PageLine('Q1. Pick one:', col: 0, row: 0),
          PageLine('A) Paris', col: 4, row: 1),
          PageLine('B) Rome', col: 20, row: 1),
        ]),
      );
      expect(text, 'Q1. Pick one:\n    A) Paris        B) Rome');
    });

    test('merges words on the same row reported out of order', () {
      final text = layoutLines(
        upright(const [
          PageLine('world', col: 6, row: 0),
          PageLine('Hello', col: 0, row: 0),
        ]),
      );
      expect(text, 'Hello world');
    });

    test('inserts a blank line between paragraphs', () {
      final text = layoutLines(
        upright(const [
          PageLine('First paragraph', col: 0, row: 0),
          PageLine('still first', col: 0, row: 1),
          PageLine('Second paragraph', col: 0, row: 3),
        ]),
      );
      expect(text, 'First paragraph\nstill first\n\nSecond paragraph');
    });

    test('ignores blank lines and returns empty for nothing', () {
      expect(layoutLines(<UprightLine>[]), '');
      expect(layoutLines(upright(const [PageLine('   ', col: 0, row: 0)])), '');
    });

    test('caps huge gaps', () {
      final text = layoutLines(
        upright(const [
          PageLine('a', col: 0, row: 0),
          PageLine('b', col: 500, row: 0),
        ]),
      );
      expect(text.length, lessThanOrEqualTo(2 + maxGapSpaces));
    });
  });

  group('buildLayout', () {
    const page = [
      PageLine('Which planet is largest?', col: 0, row: 0),
      PageLine('A) Mars', col: 2, row: 1),
      PageLine('B) Jupiter', col: 2, row: 2),
    ];

    test('sideways photo reads the same as an upright one', () {
      final upright = buildLayout([fakeBlock(page)]);
      for (final angle in <double>[90, -90, 180]) {
        final rotated = buildLayout([fakeBlock(page, angleDegrees: angle)]);
        expect(rotated.text, upright.text, reason: 'angle $angle');
      }
      expect(upright.text, 'Which planet is largest?\n  A) Mars\n  B) Jupiter');
    });

    test('returns blocks in reading order with metadata', () {
      final layout = buildLayout([
        fakeBlock(const [PageLine('Footer note', col: 0, row: 10)]),
        fakeBlock(page),
      ]);
      expect(layout.blocks, hasLength(2));
      expect(layout.blocks.first.text, startsWith('Which planet'));
      expect(layout.blocks.first.lineCount, 3);
      expect(layout.blocks.first.lineHeight, kLineHeight);
      expect(layout.blocks.last.index, 1);
    });

    test('empty input gives the empty layout', () {
      expect(buildLayout(<OcrBlock>[]).isEmpty, isTrue);
      expect(buildLayout([const OcrBlock(<OcrLine>[])]).text, '');
    });
  });
}
