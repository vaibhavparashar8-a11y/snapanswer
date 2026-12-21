import 'dart:math' as math;

import '../models/ocr_models.dart';

/// Pure functions that turn raw OCR lines (possibly sideways) into text that
/// reads like the page. No Flutter, no ML Kit — fully unit-tested.

/// Lines whose direction is within this many degrees of a candidate angle
/// vote for it.
const double _angleClusterDegrees = 15;

/// A vertical gap between rows bigger than this × median line height starts
/// a new paragraph (blank line).
const double paragraphGapFactor = 0.75;

/// Two lines whose vertical centres differ by less than this × median line
/// height are on the same row.
const double sameRowFactor = 0.5;

/// Upper bound on spaces inserted for one gap, so one stray far-right word
/// cannot push a line off screen.
const int maxGapSpaces = 40;

/// Direction of a line's top edge (corner 0 → corner 1), in degrees in image
/// coordinates (y grows downwards, so positive = clockwise). Null when the
/// corners are missing or degenerate.
double? lineAngleDegrees(OcrLine line) {
  if (line.corners.length < 2) return null;
  final dx = line.corners[1].x - line.corners[0].x;
  final dy = line.corners[1].y - line.corners[0].y;
  if (dx == 0 && dy == 0) return null;
  return math.atan2(dy, dx) * 180 / math.pi;
}

/// Signed smallest difference a − b in degrees, in (−180, 180].
double angleDiff(double a, double b) {
  var d = (a - b) % 360;
  if (d > 180) d -= 360;
  if (d <= -180) d += 360;
  return d;
}

/// The angle most of the text runs at, in (−180, 180].
///
/// Each line votes with weight = length of its top edge; the candidate with
/// the most weight within ±15° wins, then the winners are averaged. A few
/// stray sideways lines (a margin note, a page number) therefore do not tilt
/// the result. Returns 0 for no usable lines.
double dominantAngleDegrees(List<OcrLine> lines) {
  final angles = <double>[];
  final weights = <double>[];
  for (final line in lines) {
    final a = lineAngleDegrees(line);
    if (a == null) continue;
    final dx = line.corners[1].x - line.corners[0].x;
    final dy = line.corners[1].y - line.corners[0].y;
    angles.add(a);
    weights.add(math.sqrt(dx * dx + dy * dy));
  }
  if (angles.isEmpty) return 0;

  var bestIndex = 0;
  var bestScore = -1.0;
  for (var i = 0; i < angles.length; i++) {
    var score = 0.0;
    for (var j = 0; j < angles.length; j++) {
      if (angleDiff(angles[i], angles[j]).abs() <= _angleClusterDegrees) {
        score += weights[j];
      }
    }
    if (score > bestScore) {
      bestScore = score;
      bestIndex = i;
    }
  }

  // Weighted circular mean of the winning cluster.
  final anchor = angles[bestIndex];
  var sumX = 0.0;
  var sumY = 0.0;
  for (var j = 0; j < angles.length; j++) {
    if (angleDiff(angles[j], anchor).abs() <= _angleClusterDegrees) {
      final r = angles[j] * math.pi / 180;
      sumX += weights[j] * math.cos(r);
      sumY += weights[j] * math.sin(r);
    }
  }
  final mean = math.atan2(sumY, sumX) * 180 / math.pi;
  // Snap tiny tilts to exactly 0 to avoid noise in the common upright case.
  return mean.abs() < 0.5 ? 0 : mean;
}

/// Rotates [p] by −[angleDegrees] about the origin, so text running at
/// [angleDegrees] becomes horizontal (left to right).
OcrPoint rotateUpright(OcrPoint p, double angleDegrees) {
  final r = angleDegrees * math.pi / 180;
  final c = math.cos(r);
  final s = math.sin(r);
  return OcrPoint(p.x * c + p.y * s, -p.x * s + p.y * c);
}

/// Axis-aligned box of [corners] after rotating them upright.
UprightBox uprightBox(List<OcrPoint> corners, double angleDegrees) {
  var left = double.infinity;
  var top = double.infinity;
  var right = double.negativeInfinity;
  var bottom = double.negativeInfinity;
  for (final corner in corners) {
    final p = rotateUpright(corner, angleDegrees);
    left = math.min(left, p.x);
    top = math.min(top, p.y);
    right = math.max(right, p.x);
    bottom = math.max(bottom, p.y);
  }
  if (left == double.infinity) {
    return const UprightBox(left: 0, top: 0, right: 0, bottom: 0);
  }
  return UprightBox(left: left, top: top, right: right, bottom: bottom);
}

/// Median of [values]; 0 when empty.
double median(Iterable<double> values) {
  final sorted = values.toList()..sort();
  if (sorted.isEmpty) return 0;
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

/// Typical width of one character across [lines] (upright pixels).
double estimateCharWidth(List<UprightLine> lines) {
  final widths = <double>[
    for (final l in lines)
      if (l.text.trim().isNotEmpty && l.box.width > 0)
        l.box.width / l.text.length,
  ];
  final w = median(widths);
  return w > 0 ? w : 1;
}

/// Groups upright lines into rows (same vertical position), each row sorted
/// left to right, rows sorted top to bottom.
List<List<UprightLine>> groupRows(List<UprightLine> lines) {
  if (lines.isEmpty) return <List<UprightLine>>[];
  final lineHeight = median(lines.map((l) => l.box.height));
  final sorted = [...lines]
    ..sort((a, b) => a.box.centerY.compareTo(b.box.centerY));
  final rows = <List<UprightLine>>[];
  var rowCenter = 0.0;
  for (final line in sorted) {
    if (rows.isNotEmpty &&
        (line.box.centerY - rowCenter).abs() < sameRowFactor * lineHeight) {
      rows.last.add(line);
      rowCenter =
          rows.last.map((l) => l.box.centerY).reduce((a, b) => a + b) /
          rows.last.length;
    } else {
      rows.add(<UprightLine>[line]);
      rowCenter = line.box.centerY;
    }
  }
  for (final row in rows) {
    row.sort((a, b) => a.box.left.compareTo(b.box.left));
  }
  return rows;
}

/// Rebuilds the page layout as plain text: rows on separate lines, column
/// gaps and indents as spaces (one space ≈ one character width), and a blank
/// line where the vertical gap between rows looks like a paragraph break.
///
/// [originLeft] is the x that maps to column 0 (defaults to the leftmost
/// line); [charWidth] defaults to [estimateCharWidth].
String layoutLines(
  List<UprightLine> lines, {
  double? charWidth,
  double? originLeft,
}) {
  final usable = lines.where((l) => l.text.trim().isNotEmpty).toList();
  if (usable.isEmpty) return '';
  final cw = charWidth ?? estimateCharWidth(usable);
  final origin = originLeft ?? usable.map((l) => l.box.left).reduce(math.min);
  final lineHeight = median(usable.map((l) => l.box.height));
  final rows = groupRows(usable);

  final out = StringBuffer();
  double? previousBottom;
  for (final row in rows) {
    final rowTop = row.map((l) => l.box.top).reduce(math.min);
    final rowBottom = row.map((l) => l.box.bottom).reduce(math.max);
    if (previousBottom != null) {
      out.write('\n');
      if (rowTop - previousBottom > paragraphGapFactor * lineHeight) {
        out.write('\n');
      }
    }
    final rowText = StringBuffer();
    for (final line in row) {
      final targetColumn = ((line.box.left - origin) / cw).round();
      final current = rowText.length;
      final minimum = current == 0 ? 0 : current + 1;
      final column = math.max(
        minimum,
        math.min(targetColumn, current + maxGapSpaces),
      );
      rowText.write(' ' * (column - current));
      rowText.write(line.text.trim());
    }
    out.write(rowText.toString().trimRight());
    previousBottom = rowBottom;
  }
  return out.toString();
}

/// Turns ML Kit-style blocks into upright, laid-out text plus per-block
/// metadata used by the relevance guess. Blocks come back in reading order
/// (top to bottom, then left to right). Empty blocks are dropped.
OcrLayout buildLayout(List<OcrBlock> blocks) {
  final allLines = <OcrLine>[for (final b in blocks) ...b.lines];
  if (allLines.isEmpty) return OcrLayout.empty;

  final angle = dominantAngleDegrees(allLines);
  UprightLine upright(OcrLine l) =>
      UprightLine(l.text, uprightBox(l.corners, angle));

  final uprightAll = allLines.map(upright).toList();
  final charWidth = estimateCharWidth(uprightAll);
  final pageText = layoutLines(uprightAll, charWidth: charWidth);

  final pending = <({List<UprightLine> lines, UprightBox box})>[];
  for (final block in blocks) {
    final lines = block.lines
        .where((l) => l.text.trim().isNotEmpty)
        .map(upright)
        .toList();
    if (lines.isEmpty) continue;
    pending.add((
      lines: lines,
      box: UprightBox(
        left: lines.map((l) => l.box.left).reduce(math.min),
        top: lines.map((l) => l.box.top).reduce(math.min),
        right: lines.map((l) => l.box.right).reduce(math.max),
        bottom: lines.map((l) => l.box.bottom).reduce(math.max),
      ),
    ));
  }
  pending.sort((a, b) {
    final byTop = a.box.top.compareTo(b.box.top);
    return byTop != 0 ? byTop : a.box.left.compareTo(b.box.left);
  });

  final laidOut = <LaidOutBlock>[
    for (var i = 0; i < pending.length; i++)
      LaidOutBlock(
        index: i,
        text: layoutLines(
          pending[i].lines,
          charWidth: charWidth,
          originLeft: pending[i].box.left,
        ),
        box: pending[i].box,
        lineHeight: median(pending[i].lines.map((l) => l.box.height)),
        lineCount: groupRows(pending[i].lines).length,
      ),
  ];
  return OcrLayout(text: pageText, blocks: laidOut, angleDegrees: angle);
}
