import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'sheet_style.dart';

/// A board's label and the geometry of the part it points to.
typedef DraftingPartCallout = ({
  String label,
  Offset anchor,
  double reach,
  Offset? preferredOffset,
  double Function(Offset direction)? reachAt,
});

/// Places part leaders and lettering in the space between marks on a sheet.
class DraftingAnnotations {
  DraftingAnnotations({
    required this.bounds,
    Iterable<Rect> obstacles = const [],
    this.traces = const [],
    this.leaderObstacles = const [],
  }) : _obstacles = obstacles.toList();

  final Rect bounds;
  final List<(Offset, Offset)> traces;
  final List<({Offset center, double radius})> leaderObstacles;
  final List<Rect> _obstacles;
  final List<Rect> _labels = [];
  final List<(Offset, Offset)> _leaders = [];

  Iterable<(Offset, Offset)> get _inkSpans sync* {
    yield* traces;
    yield* _leaders;
  }

  static final _directions = [
    for (final degrees in [
      -45,
      -135,
      135,
      45,
      -90,
      90,
      0,
      180,
      -22.5,
      -67.5,
      -112.5,
      -157.5,
      22.5,
      67.5,
      112.5,
      157.5,
    ])
      Offset.fromDirection(degrees * math.pi / 180),
  ];

  void reserve(Rect area) => _obstacles.add(area);

  bool hasRoom(Offset point, double clearance) =>
      bounds.deflate(clearance).contains(point) &&
      !_obstacles.any((area) => area.inflate(clearance).contains(point)) &&
      !_inkSpans.any(
        (span) =>
            distanceToDraftingSegment(point, span.$1, span.$2) < clearance + 1,
      );

  Rect? placeLabel(Size size, Iterable<Offset> centers) {
    for (final center in centers) {
      final label = Rect.fromCenter(
        center: center,
        width: size.width,
        height: size.height,
      );
      final clearance = label.inflate(3);
      if (!bounds.contains(clearance.topLeft) ||
          !bounds.contains(clearance.bottomRight) ||
          _obstacles.any(clearance.overlaps) ||
          _inkSpans.any((span) => _crossesRect(span.$1, span.$2, clearance))) {
        continue;
      }
      _labels.add(clearance);
      _obstacles.add(clearance);
      return label;
    }
    return null;
  }

  /// Places a label in clear space and reserves its short leader as ink.
  ({Rect label, Offset start, Offset end})? placeConnectedLabel(
    Size size, {
    required Offset anchor,
    required double reach,
    required Offset preferred,
  }) {
    for (final gap in [5.0, 9.0, 15.0, 22.0, 31.0]) {
      for (final direction in [preferred, ..._directions]) {
        final edge = math.min(
          size.width / (2 * direction.dx.abs()),
          size.height / (2 * direction.dy.abs()),
        );
        final start = anchor + direction * reach;
        final end = start + direction * gap;
        if (_obstacles.any(
          (area) => !area.contains(anchor) && _crossesRect(start, end, area),
        )) {
          continue;
        }
        final label = placeLabel(size, [end + direction * edge]);
        if (label == null) continue;
        _leaders.add((start, end));
        return (label: label, start: start, end: end);
      }
    }
    return null;
  }

  ({Offset center, double reach})? placeBalloon({
    required Offset anchor,
    required double radius,
    required double reach,
    required Iterable<double> gaps,
    Offset? preferredOffset,
    double Function(Offset direction)? reachAt,
  }) {
    for (final offset in [
      ?preferredOffset,
      for (final gap in gaps)
        for (final direction in _directions) direction * (reach + radius + gap),
    ]) {
      final center = anchor + offset;
      if (!hasRoom(center, radius + 2)) continue;
      if (offset.distance <= radius) continue;
      final direction = offset / offset.distance;
      final edge = reachAt?.call(direction) ?? reach;
      if (edge + radius >= offset.distance) continue;
      final start = anchor + direction * edge;
      final end = center - direction * radius;
      if (_labels.any((label) => _crossesRect(start, end, label)) ||
          leaderObstacles.any(
            (mark) =>
                distanceToDraftingSegment(mark.center, start, end) <
                mark.radius,
          )) {
        continue;
      }
      _obstacles.add(Rect.fromCircle(center: center, radius: radius));
      _leaders.add((start, end));
      return (center: center, reach: edge);
    }
    return null;
  }

  void paintPartCallouts(
    Canvas canvas,
    Iterable<DraftingPartCallout> parts, {
    required double radius,
    required List<double> gaps,
    required SheetStyle sheet,
  }) {
    for (final part in parts) {
      final balloon = placeBalloon(
        anchor: part.anchor,
        radius: radius,
        reach: part.reach,
        gaps: gaps,
        preferredOffset: part.preferredOffset,
        reachAt: part.reachAt,
      );
      if (balloon == null) continue;
      paintPartReference(
        canvas,
        label: part.label,
        anchor: part.anchor,
        center: balloon.center,
        reach: balloon.reach,
        radius: radius,
        sheet: sheet,
      );
    }
  }
}

bool _crossesRect(Offset from, Offset to, Rect rect) {
  if (math.max(from.dx, to.dx) < rect.left ||
      math.min(from.dx, to.dx) > rect.right ||
      math.max(from.dy, to.dy) < rect.top ||
      math.min(from.dy, to.dy) > rect.bottom) {
    return false;
  }
  final span = to - from;
  final sides = [
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ])
      span.dx * (corner.dy - from.dy) - span.dy * (corner.dx - from.dx),
  ];
  return sides.any((side) => side <= 0) && sides.any((side) => side >= 0);
}

double distanceToDraftingSegment(Offset point, Offset from, Offset to) {
  final span = to - from;
  if (span.distanceSquared == 0) return (point - from).distance;
  final delta = point - from;
  final t = ((delta.dx * span.dx + delta.dy * span.dy) / span.distanceSquared)
      .clamp(0.0, 1.0);
  return (point - (from + span * t)).distance;
}

/// Draws a circled reference with the sheet’s leader line.
void paintPartReference(
  Canvas canvas, {
  required String label,
  required Offset anchor,
  required Offset center,
  required double reach,
  required double radius,
  required SheetStyle sheet,
}) {
  final direction = (center - anchor) / (center - anchor).distance;
  final ink = Paint()
    ..color = sheet.fineRule
    ..strokeWidth = .65
    ..style = PaintingStyle.stroke;
  if (sheet.showsDraftingNotes) {
    canvas.drawLine(
      anchor + direction * reach,
      center - direction * radius,
      ink,
    );
  }
  final brass = sheet == SheetStyle.brass;
  final badgeRadius = brass ? radius * .8 : radius;
  canvas.drawCircle(
    center,
    badgeRadius,
    Paint()..color = brass ? const Color(0xff3b342a) : sheet.paper,
  );
  canvas.drawCircle(
    center,
    badgeRadius,
    ink
      ..color = brass ? sheet.fineRule : sheet.ink
      ..strokeWidth = .9,
  );
  paintLettering(
    canvas,
    label,
    center,
    size: badgeRadius * 1.3,
    color: sheet.ink,
  );
}

void paintDimensionLine(
  Canvas canvas,
  Offset start,
  Offset end,
  SheetStyle sheet,
) {
  final length = (end - start).distance;
  if (length < 1) return;
  final unit = (end - start) / length;
  final arrow = math.min(5.0, length * .25);
  canvas.drawLine(
    start,
    end,
    Paint()
      ..color = sheet.ink
      ..strokeWidth = .65,
  );
  final ink = Paint()..color = sheet.ink;
  for (final (tip, inward) in [(start, unit), (end, -unit)]) {
    final base = tip + inward * arrow;
    final side = Offset(-inward.dy, inward.dx) * (arrow * .33);
    canvas.drawPath(
      Path()..addPolygon([tip, base + side, base - side], true),
      ink,
    );
  }
}
