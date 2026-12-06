import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/group_builds.dart';

/// Reference beats, in the same order as the two launch builds on each sheet.
const beats = {
  3: [26, 26],
  4: [34, 42],
  5: [22, 22],
  6: [22, 26],
  7: [61, 61],
  9: [64, 64],
  10: [38, 46],
  11: [54, 52],
  12: [64, 56],
  13: [38, 40],
  14: [62, 52],
  15: [46, 54],
  16: [50, 88],
  17: [59, 61],
  18: [56, 86],
  19: [82, 98],
  20: [76, 90],
};

JunctionMaze assemble(int slot, List<FitAction> actions) {
  final run = JunctionMaze(sheet: puzzleSet.sheets[slot - 1]);
  for (final (tool, at, taps) in actions) {
    for (var t = 0; t < taps; t++) {
      expect(run.fit(at, tool), isTrue, reason: '1.$slot $tool at $at');
    }
  }
  return run;
}

List<(int, int)> play(JunctionMaze run) {
  final clocks = <(int, int)>[];
  while (run.ending == null && run.beat < 200) {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);

  test('the set runs from 1.1 to 1.20 in order', () {
    expect(puzzleSet.sheets.map((sheet) => sheet.number), [
      for (var i = 1; i <= 20; i++) '1.$i',
    ]);
  });

  for (final entry in groupBuilds.entries) {
    final slot = entry.key;
    test('1.$slot completes both launch builds and marks a broken joint', () {
      for (final (i, actions) in entry.value.indexed) {
        final run = assemble(slot, actions);
        final clocks = play(run);
        expect(run.ending!.won, isTrue);
        expect(run.beat, beats[slot]![i]);
        if (slot == 7) expect(clocks, [(0, 0), (0, 1)]);
        if (slot == 14) expect(clocks, [if (i == 0) (0, 0), (1, 1)]);
        if (slot == 17) expect(clocks, [(1, 1), (0, 1)]);
        if (slot == 18) expect(clocks, [(0, 1), (1, 1), (1, 1)]);
        if (slot == 20) expect(clocks, [(0, 1), (1, 1), (0, 1)]);
        if (slot == 4) expect(run.dockReceipt!.token, i == 1);
        if (slot == 19) expect(run.dockReceipt!.token, i == 0);

        final edit = JunctionMaze.fromBuild(run.build);
        expect(edit.rotations, everyElement(0));
        expect(edit.beat, 0);
        expect(edit.token, isFalse);
        expect(edit.dockReceipt, isNull);
        expect(edit.fit(actions.first.$2, BuildTool.lift), isTrue);
        play(edit);
        expect(edit.ending, MazeEnding.openEnd);
        expect(edit.openJoint, isNotNull);
      }
    });
  }

  test(
    'clock lessons with R1 have no stationary connection to the receiver',
    () {
      for (final slot in [6, 10, 12, 13, 15, 17, 18]) {
        // Only sockets reached by the pulse can change a stationary route.
        void trace(MazeBuild build) {
          final run = JunctionMaze.fromBuild(build);
          play(run);
          expect(run.ending!.won, isFalse, reason: 'Stationary win on 1.$slot');
          final gap = run.openJoint;
          if (gap == null) return;
          final socket = run.sheet.socketAt(gap);
          if (socket == null || build.toolAt(socket) != null) return;
          for (final tool in [BuildTool.straight, BuildTool.elbow]) {
            final edit = JunctionMaze.fromBuild(build);
            final orientations = tool == BuildTool.straight ? 2 : 4;
            for (var i = 0; i < orientations; i++) {
              if (!edit.fit(gap, tool)) break;
              final entry = (run.heading + 2) % 4;
              if (edit
                  .lanesAt(gap)!
                  .any((lane) => lane.a == entry || lane.b == entry)) {
                trace(edit.build);
              }
            }
          }
        }

        trace(MazeBuild(puzzleSet.sheets[slot - 1]));
      }
    },
  );

  test('fixed and loose devices clear every plate in the set', () {
    for (final sheet in puzzleSet.sheets) {
      final run = JunctionMaze(sheet: sheet);
      final devices = {
        sheet.source,
        for (final part in sheet.fixtures) part.at,
        for (final point in sheet.outside.keys)
          if (run.canFit(point, BuildTool.clock) ||
              run.canFit(point, BuildTool.invert))
            point,
      };
      for (final plate in sheet.plates) {
        final layout = MazeBoardLayout(sheet, plate: plate);
        final rim = layout.rim;
        for (final p in devices) {
          final center = layout.point(p) - layout.plateOrigin;
          final reason = '${sheet.number} ${plate.origin} fitting $p';
          if (plate.rotates) {
            final sweep =
                math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;
            expect(
              (center - rim.center).distance - sweep,
              greaterThan(.62),
              reason: reason,
            );
          } else {
            expect(
              rim.outerRect.inflate(.875).contains(center),
              isFalse,
              reason: reason,
            );
          }
        }
      }
    }
  });

  test('R0 needs the correct digit and the dock receipt', () {
    final build = groupBuilds[3]!.first;
    final reversed = assemble(3, build);
    reversed.fit(build.last.$2, BuildTool.invert);
    play(reversed);
    expect(reversed.ending, MazeEnding.wrongReceiver);

    final late = assemble(3, build);
    late.fit(build.last.$2, BuildTool.lift);
    const afterDock = Cell(1, 8);
    late.fit(afterDock, BuildTool.invert);
    late.fit(afterDock, BuildTool.invert);
    play(late);
    expect(late.digit, 0);
    expect(late.ending, MazeEnding.missingReceipt);
  });

  test('all sixteen orientation pairs preserve both plates’ local lanes', () {
    for (final sheet in puzzleSet.sheets.where((sheet) => sheet.east != null)) {
      final slot = int.parse(sheet.number.split('.').last);
      final run = assemble(slot, groupBuilds[slot]!.first);
      for (var west = 0; west < 4; west++) {
        for (var east = 0; east < 4; east++) {
          run.rotations.setAll(0, [west, east]);
          for (final (i, plate) in sheet.plates.indexed) {
            for (var y = 0; y < plate.side; y++) {
              for (var x = 0; x < plate.side; x++) {
                final local = Cell(x, y);
                final world = run.worldCell(local, i);
                expect(run.localCell(world, i), local);
                final lanes =
                    run.build.tiles[(plate: i, local: local)] ??
                    plate.fixedPlate[local];
                final rotation = run.rotations[i];
                expect(
                  run.lanesAt(world),
                  lanes == null
                      ? null
                      : [
                          for (final lane in lanes)
                            (
                              a: (lane.a + rotation) % 4,
                              b: (lane.b + rotation) % 4,
                            ),
                        ],
                );
              }
            }
          }
        }
      }
    }
  });

  test(
    'Late pickup ends at A with an empty carrier if its clock is reversed',
    () {
      final run = assemble(11, groupBuilds[11]!.first);
      final clip = run.build.readers.values.singleWhere(
        (r) => r.part == FiberPart.clock,
      );
      run.fit(clip.at, BuildTool.clock);
      play(run);
      expect(run.ending, MazeEnding.missingToken);
    },
  );

  test('a 0 on the last West pass leaves home out of reach', () {
    for (final actions in groupBuilds[20]!) {
      final run = assemble(20, actions);
      expect(run.fit(actions.last.$2, BuildTool.lift), isTrue);
      expect(play(run), containsAllInOrder([(0, 1), (1, 1), (0, 0)]));
      expect(run.ending!.won, isFalse);
      expect(run.rotations, [1, 1]);
    }
  });

  for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
    testWidgets(
      'both new routes play through the ${style.name} theme on every sheet',
      (t) async {
        await t.binding.setSurfaceSize(const Size(667, 375));
        addTearDown(() => t.binding.setSurfaceSize(null));
        for (final entry in groupBuilds.entries) {
          final sheet = puzzleSet.sheets[entry.key - 1];
          for (final (i, actions) in entry.value.indexed) {
            var wins = 0;
            await t.pumpWidget(
              MaterialApp(
                home: SheetLook(
                  choice: SheetLookChoice(style: style),
                  child: JunctionMazeRoom(
                    key: ValueKey((sheet, i)),
                    sheet: sheet,
                    onCompleted: () => wins++,
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
            for (final (tool, at, taps) in actions) {
              final choice = find.byKey(ValueKey('tool-${tool.name}'));
              await t.ensureVisible(choice);
              await t.tap(choice);
              await t.pump();
              for (var turn = 0; turn < taps; turn++) {
                await t.tap(find.byKey(ValueKey('fit-${at.x}-${at.y}')));
                await t.pump();
              }
            }
            await t.tap(find.byTooltip('Play'));
            final result = find.byKey(const ValueKey('maze-board-result'));
            for (
              var tick = 0;
              tick < 150 && result.evaluate().isEmpty;
              tick++
            ) {
              await t.pump(const Duration(milliseconds: 115));
            }
            expect(wins, 1, reason: '${sheet.number} build ${i + 1}');
            expect(find.text('Beat ${beats[entry.key]![i]}'), findsOneWidget);
            await t.tap(find.byTooltip('Edit launch build'));
            await t.pumpAndSettle();
            expect(find.text('Beat 0'), findsOneWidget);
          }
        }
      },
    );
  }
}
