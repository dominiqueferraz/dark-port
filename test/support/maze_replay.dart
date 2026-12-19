import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart' show JunctionMazeRoom, clipDirectionNames;
import 'package:dark_port/maze_grid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Semantics;
import 'package:flutter_test/flutter_test.dart';

import 'group_builds.dart';

// Enumerate distinct launch states. A straight has only two distinct bearings,
// and rotating an omnidirectional antenna never changes its coverage.
int fittingSettings(BuildTool tool, MazeSheet sheet, Cell at) => switch (tool) {
  BuildTool.laser || BuildTool.detector || BuildTool.copperScreen => 1,
  BuildTool.mirror || BuildTool.glassBlock || BuildTool.glassWedge => 2,
  BuildTool.tripSwitch => sheet.railTargets.length,
  BuildTool.transceiver || BuildTool.omniAntenna => 1,
  BuildTool.straight || BuildTool.shutter => 2,
  BuildTool.delayCoil => 1,
  BuildTool.invert || BuildTool.read || BuildTool.write =>
    sheet.isComponentSocket(at) ? 4 : 2,
  BuildTool.junction => 3,
  BuildTool.clock => 2 * sheet.clockTargetsAt(at).length,
  BuildTool.elbow ||
  BuildTool.and || BuildTool.or || BuildTool.xor || BuildTool.coincidence ||
  BuildTool.turn ||
  BuildTool.toggle ||
  BuildTool.sorter ||
  BuildTool.copy ||
  BuildTool.directionalAntenna => 4,
};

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
      before[read.target] += read.turn;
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

Future<void> replayFit(
  WidgetTester tester,
  FitAction action, {
  bool alreadyFitted = false,
}) async {
  final (tool, cell, taps) = action;
  final target = find.byKey(ValueKey('fit-${cell.x}-${cell.y}'));
  if (!alreadyFitted) {
    final tile = find.byKey(ValueKey('tool-${tool.name}'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pump();
    await tester.tap(target);
    await tester.pump();
  }
  final headingCount = tool.fiberOrientationNames.length;
  final board = find.ancestor(of: target, matching: find.byType(JunctionMazeRoom));
  final isSocketComponent = tool.fitsPlateSocket &&
      tester.widget<JunctionMazeRoom>(board).sheet.isComponentSocket(cell);
  if (headingCount > 0 || isSocketComponent) {
    // References record clockwise steps from east. On-screen taps favor
    // connected bearings, so replay the recorded orientation by its value.
    final part = find.ancestor(of: target, matching: find.byType(Semantics)).first;
    String? value() => tester.widget<Semantics>(part).properties.value;
    final names = headingCount > 0 ? tool.fiberOrientationNames : clipDirectionNames;
    final expected = names[(taps - 1) % names.length];
    for (var i = 0; i < names.length && value() != expected; i++) {
      await tester.tap(target);
      await tester.pump();
    }
    expect(value(), expected, reason: '$tool orientation at $cell');
    return;
  }
  for (var i = 1; i < taps; i++) {
    await tester.tap(target);
    await tester.pump();
  }
}

void reverseClock(JunctionMaze run, Cell at) {
  final clip = run.readerAt(at)!;
  final target = run.clockTargetAt(at);
  for (var i = 0; i < 2 * run.sheet.clockTargets.length; i++) {
    expect(run.fit(at, BuildTool.clock), isTrue);
    if (run.readerAt(at)!.clockwise != clip.clockwise &&
        run.clockTargetAt(at) == target) {
      return;
    }
  }
  fail('Could not reverse CLK at ${cellLabel(at)}');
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
