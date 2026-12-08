import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'group_builds.dart';

JunctionMaze assemble(int slot, MazeRoute route) {
  final run = fitPieces(MazeSheet.atSlot(slot), route.fits);
  for (final (at, taps) in route.junctions) {
    for (var j = 0; j < taps; j++) {
      expect(run.turnJunction(at), isTrue);
    }
  }
  return run;
}

List<(int, int)> play(JunctionMaze run) {
  final clocks = <(int, int)>[];
  while (run.ending == null && run.beat < 2500) {
    final before = [...run.rotations];
    run.step();
    for (final read in run.clockReads) {
      clocks.add((read.target, read.input));
      before[read.target] += read.input;
    }
    expect(run.rotations, before);
  }
  expect(run.ending, isNotNull);
  return clocks;
}

JunctionMaze fitPieces(MazeSheet sheet, List<FitAction> fits) {
  final run = JunctionMaze(sheet: sheet);
  for (final (tool, at, taps) in fits) {
    for (var i = 0; i < taps; i++) {
      final changed = tool == BuildTool.junction && sheet.junctions.containsKey(at)
          ? run.turnJunction(at)
          : run.fit(at, tool);
      expect(changed, isTrue, reason: '${sheet.number} $tool at $at');
    }
  }
  return run;
}

typedef ReplayRoute = ({
  List<FitAction> fits,
  List<(Cell, int)> junctions,
  int beats,
  int stars,
});

JunctionMaze assembleRoute(MazeSheet sheet, ReplayRoute route) {
  final run = fitPieces(sheet, route.fits);
  for (final (cell, taps) in route.junctions) {
    for (var n = 0; n < taps; n++) {
      expect(run.turnJunction(cell), isTrue);
    }
  }
  return run;
}
