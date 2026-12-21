import 'dart:math' as math;

import '../models/ocr_models.dart';

/// Pure "which blocks are the question + its options?" guess.
///
/// Heuristic:
/// 1. **Anchor** = the block with the most (non-space) characters — on an
///    exam/quiz photo that is almost always the question itself.
/// 2. **Grow** the selection repeatedly with any block that
///    - is in the same column (≥ [minColumnOverlap] of its width lies within
///      the selection's horizontal span),
///    - has a similar line height (within [lineHeightTolerance] of the
///      anchor's), so headings, footnotes and page numbers stay out, and
///    - is close vertically (gap ≤ [maxGapLines] × anchor line height).
///
/// Growing repeatedly lets a chain of options A, B, C, D join one by one.

const double minColumnOverlap = 0.5;
const double lineHeightTolerance = 0.35;
const double maxGapLines = 2.5;

int _visibleChars(String s) => s.replaceAll(RegExp(r'\s'), '').length;

/// Indexes (into [blocks]) of the blocks that look like the question and its
/// options. Empty only when [blocks] is empty.
Set<int> guessRelevantBlocks(List<LaidOutBlock> blocks) {
  if (blocks.isEmpty) return <int>{};

  var anchor = 0;
  for (var i = 1; i < blocks.length; i++) {
    if (_visibleChars(blocks[i].text) > _visibleChars(blocks[anchor].text)) {
      anchor = i;
    }
  }
  final anchorHeight = blocks[anchor].lineHeight;
  final maxGap = maxGapLines * anchorHeight;

  final selected = <int>{anchor};
  var left = blocks[anchor].box.left;
  var right = blocks[anchor].box.right;
  var top = blocks[anchor].box.top;
  var bottom = blocks[anchor].box.bottom;

  var grew = true;
  while (grew) {
    grew = false;
    for (var i = 0; i < blocks.length; i++) {
      if (selected.contains(i)) continue;
      final box = blocks[i].box;

      final overlap = math.min(box.right, right) - math.max(box.left, left);
      final inColumn = box.width <= 0
          ? false
          : overlap / box.width >= minColumnOverlap;

      final similarHeight =
          anchorHeight <= 0 ||
          (blocks[i].lineHeight - anchorHeight).abs() <=
              lineHeightTolerance * anchorHeight;

      final gap = box.top >= bottom
          ? box.top - bottom
          : (box.bottom <= top ? top - box.bottom : 0.0);
      final close = gap <= maxGap;

      if (inColumn && similarHeight && close) {
        selected.add(i);
        left = math.min(left, box.left);
        right = math.max(right, box.right);
        top = math.min(top, box.top);
        bottom = math.max(bottom, box.bottom);
        grew = true;
      }
    }
  }
  return selected;
}

/// Text of the [selected] blocks in reading order, one block per paragraph.
String selectedText(List<LaidOutBlock> blocks, Set<int> selected) => <String>[
  for (var i = 0; i < blocks.length; i++)
    if (selected.contains(i) && blocks[i].text.trim().isNotEmpty)
      blocks[i].text,
].join('\n');
