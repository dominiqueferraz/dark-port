import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'branch_builds.dart';
import 'double_spiral_builds.dart';
import 'expanded_final_state_builds.dart';
import 'group_builds.dart';
import 'maze_replay.dart';
import 'memory_builds.dart';
import 'radio_builds.dart';
import 'rail_builds.dart';
import 'timed_builds.dart';
import 'material_builds.dart';

Iterable<JunctionMaze> referenceBuilds(MazeSheet sheet) sync* {
  yield* standardReferenceBuilds(sheet);
  for (final route in expandedFinalStateBuilds[sheet.progressId] ?? const []) {
    yield assembleRoute(sheet, route);
  }
}

Iterable<JunctionMaze> standardReferenceBuilds(MazeSheet sheet) sync* {
  if (sheet == doubleSpiral) {
    yield fitPieces(sheet, doubleSpiralDelivery);
    yield fitPieces(sheet, doubleSpiralShortcut);
    yield fitPieces(sheet, [
      for (final fit in doubleSpiralDelivery)
        if (fit.$1 == BuildTool.clock)
          (BuildTool.clock, const Cell(9, 2), 3)
        else
          fit,
    ]);
  } else if (sheet.group == 1) {
    for (final route in routes[sheet.slot]!) {
      yield assemble(sheet.slot, route);
    }
  } else if (sheet.group == 2) {
    for (final fits in branchBuilds[sheet.slot - 1]) {
      yield fitPieces(sheet, fits);
    }
  } else {
    final builds = switch (sheet.group) {
      3 => radioBuilds,
      4 => memoryBuilds,
      5 => railBuilds,
      6 => timedBuilds,
      7 => materialBuilds,
      _ => throw StateError('Missing reference builds for ${sheet.title}'),
    };
    for (final route in builds[sheet.slot - 1]) {
      yield assembleRoute(sheet, route);
    }
  }
}
