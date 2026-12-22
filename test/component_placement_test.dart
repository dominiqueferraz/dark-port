import 'dart:io';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an elbow tries both connected bearings before open joints', () {
    const socket = Cell(1, 1);
    final sheet = MazeSheet(
      slot: 0,
      routeGoal: MazeRouteGoal.shortPassage,
      progressId: 'elbow-fit',
      title: 'Elbow fit',
      objective: '',
      initialTool: BuildTool.elbow,
      width: 3,
      height: 2,
      source: const Cell(0, 1),
      outside: {
        Cell(0, 1): [(a: 0, b: -1)],
        Cell(2, 1): [(a: 2, b: -1)],
        Cell(1, 0): [(a: 1, b: -1)],
      },
      fixtures: const [
        FiberReceiver(Cell(1, 0), 3, FiberPart.receiver),
      ],
      stock: const {BuildTool.elbow: 1},
      west: const MazePlate.field(),
      outsideSockets: {socket},
    );
    final run = JunctionMaze(sheet: sheet);
    for (final (bearing, next) in [
      (2, const Cell(1, 0)),
      (3, null),
      (0, null),
      (1, const Cell(1, 2)),
      (2, const Cell(1, 0)),
    ]) {
      expect(run.fit(socket, BuildTool.elbow, preferConnected: true), isTrue);
      expect(run.lanesAt(socket), [BuildTool.elbow.laneAt(bearing)]);
      final replay = JunctionMaze.fromBuild(run.build);
      replay.step();
      if (next == null) {
        expect(replay.openJoint, socket);
      } else {
        expect(replay.position + headings[replay.heading], next);
      }
    }
  });

  test('every campaign cell accepts its compatible tray parts', () {
    final failures = <String>[];
    final checkedTools = <BuildTool>{};
    var checks = 0;
    var compatiblePairs = 0;
    for (final sheet in allMazeSheets) {
      final opening = JunctionMaze(sheet: sheet);
      for (final tool in sheet.stock.keys.where(
        (tool) => sheet.stock[tool]! > 0,
      )) {
        checkedTools.add(tool);
        final compatible = sheet.cells
            .where((cell) => _compatible(opening, cell, tool))
            .toSet();
        checks += sheet.cells.length;
        compatiblePairs += compatible.length;
        for (final cell in sheet.cells) {
          final expected = compatible.contains(cell);
          final reason =
              '${sheet.number} ${sheet.title}, ${tool.label} at ${cellLabel(cell)}';
          if (opening.canFit(cell, tool) != expected) {
            failures.add(
              '$reason should ${expected ? 'accept' : 'reject'} placement',
            );
            continue;
          }
          if (!expected) continue;
          final run = JunctionMaze(sheet: sheet);
          if (!run.fit(cell, tool) ||
              run.fittedToolAt(cell) != tool ||
              run.build.remaining(tool) != opening.build.remaining(tool) - 1) {
            failures.add('$reason did not install one part');
            continue;
          }
          if (compatible.length == 1) continue;
          final other = compatible.firstWhere((site) => site != cell);
          if (!run.canFit(other, tool, movingFrom: cell) ||
              !run.dropFitting(cell, other) ||
              run.fittedToolAt(other) != tool ||
              run.fittedToolAt(cell) != null ||
              run.build.remaining(tool) != opening.build.remaining(tool) - 1) {
            failures.add('$reason did not move to ${cellLabel(other)}');
          }
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
    // SYNC is printed on the campaign boards.
    expect(
      checkedTools,
      containsAll(
        BuildTool.values.where((tool) => tool != BuildTool.coincidence),
      ),
    );
    if (const bool.fromEnvironment('REPORT_COMPONENT_PLACEMENT')) {
      stdout.writeln(
        '${allMazeSheets.length} sheets, ${checkedTools.length} parts, '
        '$checks cell–part checks, $compatiblePairs compatible placements.',
      );
    }
  });
}

bool _compatible(JunctionMaze opening, Cell cell, BuildTool tool) {
  final sheet = opening.sheet;
  final mount = sheet.materialMounts[cell];
  if (tool.material || mount != null) {
    return mount != null && !mount.fixed && mount.tool == tool;
  }
  final radio = sheet.radioMounts[cell];
  if (tool.radio || radio != null) return radio?.tool == tool;
  if (cell == sheet.launchJoin ||
      cell == sheet.source ||
      sheet.dispatches.any((dispatch) => dispatch.source == cell) ||
      sheet.fixedReaders.containsKey(cell) ||
      sheet.junctions.containsKey(cell)) {
    return false;
  }
  final socket = sheet.socketAt(cell);
  if (tool.part == null) {
    return socket != null &&
        (!sheet.crossingMounts.contains(cell) || tool == BuildTool.junction);
  }
  if (tool == BuildTool.shutter && sheet.shutterSockets.containsKey(cell)) {
    return true;
  }
  if (tool.fitsPlateSocket && sheet.isComponentSocket(cell)) return true;
  if (tool.routing || tool.gate) return sheet.routingSites.contains(cell);
  if (socket != null &&
      !(tool == BuildTool.copy && sheet.crossingMounts.contains(cell))) {
    return false;
  }
  final strands = opening.lanesAt(cell) ?? [];
  bool straight(FiberLane lane) => lane.a >= 0 && lane.b == (lane.a + 2) % 4;
  return tool == BuildTool.copy
      ? strands.length == 2 &&
            strands.every(straight) &&
            strands.first.a.isEven != strands.last.a.isEven
      : strands.length == 1 &&
            straight(strands.single) &&
            (tool != BuildTool.clock || sheet.clockTargets.isNotEmpty) &&
            (tool != BuildTool.tripSwitch || sheet.railTargets.isNotEmpty);
}
