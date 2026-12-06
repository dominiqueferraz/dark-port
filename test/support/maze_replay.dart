import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

import 'group_builds.dart';

JunctionMaze assemble(int slot, MazeRoute route) {
  final run = fitPieces(MazeSheet.atSlot(slot), route.fits);
  for (final (at, taps) in route.junctions) {
    for (var j = 0; j < taps; j++) {
      expect(run.turnJunction(at), isTrue);
    }
  }
  for (final (index, count) in route.inserts.indexed) {
    for (var i = 0; i < count; i++) {
      expect(run.turnRotor(index), isTrue);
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
      expect(run.fit(at, tool), isTrue, reason: '${sheet.number} $tool at $at');
    }
  }
  return run;
}
