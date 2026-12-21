import 'package:flutter/foundation.dart';

/// A point in image pixel coordinates. Plain data, no Flutter/ML Kit types,
/// so the layout logic stays pure and testable.
@immutable
class OcrPoint {
  const OcrPoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is OcrPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'OcrPoint($x, $y)';
}

/// One recognised line of text.
///
/// [corners] are in ML Kit order: top-left, top-right, bottom-right,
/// bottom-left *of the text itself* — so for sideways text "top-left" is not
/// the image's top-left. This is what lets us find the text angle.
@immutable
class OcrLine {
  const OcrLine(this.text, this.corners);

  final String text;
  final List<OcrPoint> corners;
}

/// A group of lines ML Kit considers one paragraph/block.
@immutable
class OcrBlock {
  const OcrBlock(this.lines);

  final List<OcrLine> lines;

  String get text => lines.map((l) => l.text).join('\n');
}

/// An axis-aligned box in the *upright* (rotation-corrected) frame.
@immutable
class UprightBox {
  const UprightBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get centerY => (top + bottom) / 2;
}

/// A line after rotation correction.
@immutable
class UprightLine {
  const UprightLine(this.text, this.box);

  final String text;
  final UprightBox box;
}

/// A block after rotation correction, with its laid-out text.
@immutable
class LaidOutBlock {
  const LaidOutBlock({
    required this.index,
    required this.text,
    required this.box,
    required this.lineHeight,
    required this.lineCount,
  });

  /// Position in reading order (top to bottom, then left to right).
  final int index;

  /// Text of this block with its internal layout rebuilt.
  final String text;

  /// Bounding box of the whole block in the upright frame.
  final UprightBox box;

  /// Median line height inside the block (upright pixels).
  final double lineHeight;

  final int lineCount;
}

/// Full OCR result after layout: one string for the page plus the blocks.
@immutable
class OcrLayout {
  const OcrLayout({
    required this.text,
    required this.blocks,
    required this.angleDegrees,
  });

  static const OcrLayout empty = OcrLayout(
    text: '',
    blocks: <LaidOutBlock>[],
    angleDegrees: 0,
  );

  final String text;
  final List<LaidOutBlock> blocks;

  /// Dominant text angle that was corrected (0 = already upright).
  final double angleDegrees;

  bool get isEmpty => blocks.isEmpty;
}
