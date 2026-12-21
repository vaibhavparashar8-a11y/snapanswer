import 'dart:math' as math;

import 'package:snapanswer/models/ocr_models.dart';

/// Character width and line height used by synthetic pages.
const double kCharWidth = 10;
const double kLineHeight = 20;

/// A line placed on an upright page at column [col] / row [row] (in
/// characters / line units), optionally with a custom [height].
class PageLine {
  const PageLine(
    this.text, {
    required this.col,
    required this.row,
    this.height = kLineHeight,
  });

  final String text;
  final double col;
  final double row;
  final double height;
}

/// Builds an [OcrLine] as ML Kit would report it for a photo where the page
/// was rotated by [angleDegrees] (clockwise in image coordinates). Corners
/// stay in text-relative order TL, TR, BR, BL.
OcrLine fakeLine(
  PageLine p, {
  double angleDegrees = 0,
  double offsetX = 1000,
  double offsetY = 1000,
}) {
  final left = p.col * kCharWidth;
  final top = p.row * kLineHeight * 1.5;
  final right = left + p.text.length * kCharWidth;
  final bottom = top + p.height;
  final r = angleDegrees * math.pi / 180;
  OcrPoint rot(double x, double y) => OcrPoint(
    x * math.cos(r) - y * math.sin(r) + offsetX,
    x * math.sin(r) + y * math.cos(r) + offsetY,
  );
  return OcrLine(p.text, <OcrPoint>[
    rot(left, top),
    rot(right, top),
    rot(right, bottom),
    rot(left, bottom),
  ]);
}

/// A block of [lines] rotated by [angleDegrees].
OcrBlock fakeBlock(List<PageLine> lines, {double angleDegrees = 0}) => OcrBlock(
  <OcrLine>[for (final l in lines) fakeLine(l, angleDegrees: angleDegrees)],
);
