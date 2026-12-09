import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'group_builds.dart';
import 'maze_replay.dart';

// The first and last cells are printed leads. Fit every intervening socket
// along the polyline, counting taps from the tool's opening orientation.
List<FitAction> passage(List<(int, int)> corners) {
  final points = [Cell(corners.first.$1, corners.first.$2)];
  for (final (x, y) in corners.skip(1)) {
    final delta = Cell(x, y) - points.last;
    assert((delta.x == 0) != (delta.y == 0));
    final step = Cell(delta.x.sign, delta.y.sign);
    for (var n = delta.x.abs() + delta.y.abs(); n > 0; n--) {
      points.add(points.last + step);
    }
  }
  final fits = <FitAction>[];
  for (var i = 1; i < points.length - 1; i++) {
    final at = points[i];
    final a = headings.indexOf(points[i - 1] - at);
    final b = headings.indexOf(points[i + 1] - at);
    if ((a + 2) % 4 == b) {
      fits.add((BuildTool.straight, at, a % 2 + 1));
    } else {
      fits.add((BuildTool.elbow, at, ((a + 1) % 4 == b ? a : b) + 1));
    }
  }
  return fits;
}

ReplayRoute withPassages(
  ReplayRoute route,
  List<FitAction> fiber, {
  int extraBeats = 0,
  int? stars,
}) => (
  fits: [...route.fits, ...fiber],
  junctions: route.junctions,
  beats: route.beats + extraBeats,
  stars: stars ?? route.stars,
);
