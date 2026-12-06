import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

import 'group_builds.dart';

JunctionMaze assemble(int slot, MazeRoute route) {
  final run = JunctionMaze(sheet: puzzleSet.sheets[slot - 1]);
  for (final (tool, at, taps) in route.fits) {
    for (var t = 0; t < taps; t++) {
      expect(run.fit(at, tool), isTrue, reason: '1.$slot $tool at $at');
    }
  }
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
    if (run.clockInput case final input?) {
      clocks.add((run.clockTarget, input));
      before[run.clockTarget] += input;
    }
    expect(run.rotations, before);
  }
  expect(run.ending, isNotNull);
  return clocks;
}
