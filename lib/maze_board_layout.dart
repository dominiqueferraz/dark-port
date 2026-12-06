import 'dart:math' as math;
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
  Offset localPoint(Cell cell) => Offset(cell.x.toDouble(), cell.y.toDouble());

  late final RRect rim = RRect.fromRectAndRadius(
    Rect.fromLTWH(-.49, -.49, sheet.side - .02, sheet.side - .02),
    const Radius.circular(.23),
  );

  // The outermost point of a rounded square during a quarter turn.
  late final double _sweep =
      math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;

  Offset point(Cell cell) {
    final center = localPoint(cell);
    if (!sheet.rotates || sheet.onPlate(cell)) return center;
    // Translate each stationary return as a unit. The plate and the return
    // both retain their original cell pitch.
    final local = cell - sheet.origin;
    final spacing = math.max(0.0, _sweep + .66 - (sheet.side + 1) / 2);
    int side(int n) => n < 0 ? -1 : (n >= sheet.side ? 1 : 0);
    return center + Offset(side(local.x) * spacing, side(local.y) * spacing);
  }

  double socketWidth(Cell local) =>
      local.x == 0 ||
          local.y == 0 ||
          local.x == sheet.side - 1 ||
          local.y == sheet.side - 1
      ? .68
      : .89;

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
    final inside = sheet.onPlate(a) ? a : b;
    final outside = inside == a ? b : a;
    final direction = headings.indexOf(outside - inside);
    final entry = (direction + 2) % 4;
    final mates =
        sheet.outside[outside]?.any(
          (lane) => lane.a == entry || lane.b == entry,
        ) ??
        false;
    final port = point(inside);
    final outward = localPoint(headings[direction]);
    if (!mates) return port + outward * .21;
    if (!sheet.rotates) return port + outward * .5;
    // End the stationary lead just outside the corner's swept circle.
    final offset = port - plateOrigin - rim.center;
    final along = direction.isEven ? offset.dy : offset.dx;
    final clear = _sweep + .20;
    final reach =
        math.sqrt(clear * clear - along * along) - (sheet.side - 1) / 2;
    return port + outward * reach;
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
