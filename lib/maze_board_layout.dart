import 'dart:ui';

import 'junction_maze.dart';
import 'machine.dart' show Cell, headings;

/// Drawing coordinates in cell units. The routing model always advances one cell.
class MazeBoardLayout {
  MazeBoardLayout(this.sheet);
  final MazeSheet sheet;

  double get deviceScale => sheet.rotates ? .82 : 1;
  Offset get plateOrigin =>
      Offset(sheet.origin.x.toDouble(), sheet.origin.y.toDouble());
  double get _radius => (sheet.side - 1) / 2;

  // The rim has no playable squares. Spread the routing sockets across the
  // surface and give the last fixed cell just enough length for its ferrule.
  Offset localPoint(Cell cell) {
    final delta = Offset(cell.x - _radius, cell.y - _radius);
    final middle = Offset(_radius, _radius);
    double axis(double d) {
      final n = d.abs();
      if (n < _radius) return d * 1.63;
      if (n == _radius) return d.sign * (_radius + 1.15);
      return d.sign * (_radius + 2.39 + (n - _radius - 1) * .45);
    }

    if (!sheet.rotates) {
      // The fixed lessons have only bare fiber between their sockets and terminals.
      double fixedAxis(double d) {
        if (d.abs() <= _radius ||
            sheet.stock.containsKey(BuildTool.clock) ||
            sheet.stock.containsKey(BuildTool.invert)) {
          return d;
        }
        return d.sign * (_radius + 1.02 + .36 * (d.abs() - _radius));
      }

      return middle + Offset(fixedAxis(delta.dx), fixedAxis(delta.dy));
    }
    var offset = Offset(axis(delta.dx), axis(delta.dy));
    if (delta.dx.abs() < _radius && delta.dy.abs() < _radius) {
      // Keep the corner sockets inside the rounded face as it turns.
      final safeRadius = rim.width / 2 - .96;
      if (offset.distance > safeRadius) offset *= safeRadius / offset.distance;
    }
    return middle + offset;
  }

  Offset point(Cell cell) => plateOrigin + localPoint(cell - sheet.origin);

  // Leave some plate visible beyond the complete socket face on fixed sheets.
  // The turntable already has a row of fixed fibers around its editable sockets.
  late final RRect rim = RRect.fromRectAndRadius(
    Rect.fromLTRB(
      0,
      0,
      sheet.side - 1.0,
      sheet.side - 1.0,
    ).inflate(sheet.rotates ? 1.72 : .85),
    Radius.circular(sheet.rotates ? 4.5 : .23),
  );

  // Fit the occupied sheet so trimming an exterior return gives its space back
  // to the routing plate. Keep enough paper beyond the outermost fitting.
  late final Rect field = sheet.outside.keys
      .fold<Rect>(
        rim.outerRect.shift(plateOrigin).inflate(.17),
        (area, cell) => area.expandToInclude(
          Rect.fromCircle(
            center: point(cell),
            radius: sheet.rotates ? .30 : .65,
          ),
        ),
      )
      .expandToInclude(
        Rect.fromCircle(
          center: point(sheet.source),
          radius: sheet.rotates ? .51 : .80,
        ),
      );

  /// Break the outline on either side of each entering or leaving fiber.
  late final List<Rect> rimOpenings = [
    for (final entry in sheet.outside.entries)
      for (final lane in entry.value)
        for (final d in [lane.a, lane.b])
          if (d >= 0 && sheet.onPlate(entry.key + headings[d]))
            _opening(entry.key + headings[d] - sheet.origin, d),
  ];

  Rect _opening(Cell local, int inward) {
    final bounds = rim.outerRect;
    final port = localPoint(local);
    final center = switch (inward) {
      0 => Offset(bounds.left, port.dy),
      1 => Offset(port.dx, bounds.top),
      2 => Offset(bounds.right, port.dy),
      _ => Offset(port.dx, bounds.bottom),
    };
    return Rect.fromCenter(center: center, width: .70, height: .70);
  }

  /// The turntable's fiber tips meet the stationary leads beyond the swept rim.
  /// Both sides use this endpoint, including the animated pulse.
  Offset joint(Cell a, Cell b) {
    final pa = point(a), pb = point(b);
    if (sheet.onPlate(a) == sheet.onPlate(b)) return (pa + pb) / 2;
    final direction = Offset((b.x - a.x).toDouble(), (b.y - a.y).toDouble());
    final reach = sheet.rotates ? .84 : .5;
    return sheet.onPlate(a) ? pa + direction * reach : pb - direction * reach;
  }

  Path plateLanePath(Cell local, FiberLane lane) =>
      lanePath(sheet.origin + local, lane).shift(-plateOrigin);

  Path lanePath(Cell cell, FiberLane lane) {
    final center = point(cell);
    Offset end(int d) => d < 0 ? center : joint(cell, cell + headings[d]);
    final a = end(lane.a), b = end(lane.b);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
  }
}
