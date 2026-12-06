import 'dart:math' as math;
import 'dart:ui';

import 'junction_maze.dart';
import 'machine.dart' show Cell, headings;

/// Drawing coordinates in cell units. The routing model always advances one cell.
class MazeBoardLayout {
  MazeBoardLayout(this.sheet);
  final MazeSheet sheet;

  static const deviceScale = .90;
  static const socketWidth = .68;

  // Fit the largest occupied span once so switching sheets preserves cell size.
  static final Size fitSize = MazeSheet.all
      .map((sheet) => MazeBoardLayout(sheet).field.size)
      .reduce(
        (a, b) =>
            Size(math.max(a.width, b.width), math.max(a.height, b.height)),
      );

  Offset get plateOrigin =>
      Offset(sheet.origin.x.toDouble(), sheet.origin.y.toDouble());
  Offset localPoint(Cell cell) => Offset(cell.x.toDouble(), cell.y.toDouble());

  // The outer ring of the turntable carries connector stubs beyond the plate.
  late final RRect rim = _plateRim();

  RRect _plateRim() {
    final first = sheet.rotates ? 1.0 : 0.0;
    final last = sheet.side - 1 - first;
    final surface = Rect.fromLTRB(first, first, last, last).inflate(.55);
    return RRect.fromRectAndRadius(surface, const Radius.circular(.23));
  }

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
    final aOnPlate = sheet.onPlate(a), bOnPlate = sheet.onPlate(b);
    if (aOnPlate == bOnPlate) {
      final midpoint = (pa + pb) / 2;
      if (!sheet.rotates || !aOnPlate) return midpoint;
      // Loose ends stop inside the rim. Fixed connectors pass through it.
      final surface = rim.outerRect.shift(plateOrigin);
      final aInside = surface.contains(pa);
      if (aInside == surface.contains(pb)) return midpoint;
      final stub = aInside ? b : a;
      if (sheet.fixedPlate.containsKey(stub - sheet.origin)) return midpoint;
      return aInside ? pa + (pb - pa) * .21 : pb + (pa - pb) * .21;
    }
    final inside = aOnPlate ? a : b;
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
