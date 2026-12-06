import 'dart:ui';

import 'junction_maze.dart';
import 'machine.dart' show Cell, headings;

/// Drawing coordinates in cell units. The routing model always advances one cell.
class MazeBoardLayout {
  MazeBoardLayout(this.sheet);
  final MazeSheet sheet;

  // Use a compact hardware strip beyond each turntable edge. Keep the
  // editable grid at its full pitch and use the shorter pitch for return bends.
  double get deviceScale => sheet.rotates ? .82 : 1;

  Offset point(Cell cell) {
    if (!sheet.rotates) return Offset(cell.x.toDouble(), cell.y.toDouble());
    double axis(int value, int first) {
      final last = first + sheet.side - 1;
      if (value < first) return first - 2.39 - (first - 1 - value) * .45;
      if (value > last) return last + 2.39 + (value - last - 1) * .45;
      return value.toDouble();
    }

    return Offset(axis(cell.x, sheet.origin.x), axis(cell.y, sheet.origin.y));
  }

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
        rim.outerRect.shift(point(sheet.origin)).inflate(.17),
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
    final center = switch (inward) {
      0 => Offset(bounds.left, local.y.toDouble()),
      1 => Offset(local.x.toDouble(), bounds.top),
      2 => Offset(bounds.right, local.y.toDouble()),
      _ => Offset(local.x.toDouble(), bounds.bottom),
    };
    return Rect.fromCenter(center: center, width: .70, height: .70);
  }

  /// The turntable's fiber tips meet the stationary leads beyond the swept rim.
  /// Both sides use this endpoint, including the animated pulse.
  Offset joint(Cell a, Cell b) {
    final pa = point(a), pb = point(b);
    if (sheet.onPlate(a) == sheet.onPlate(b)) return (pa + pb) / 2;
    final direction = Offset((b.x - a.x).toDouble(), (b.y - a.y).toDouble());
    final reach = sheet.rotates ? 1.99 : .5;
    return sheet.onPlate(a) ? pa + direction * reach : pb - direction * reach;
  }

  Path plateLanePath(Cell local, FiberLane lane) =>
      lanePath(sheet.origin + local, lane).shift(-point(sheet.origin));

  Path lanePath(Cell cell, FiberLane lane) {
    final center = point(cell);
    Offset end(int d) => d < 0 ? center : joint(cell, cell + headings[d]);
    final a = end(lane.a), b = end(lane.b);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
  }
}
