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

/// Reference beats, in the same order as the launch builds on each sheet.
const beats = {
  2: [19, 17],
  4: [26, 26],
  5: [22, 22],
  6: [22, 26],
  7: [34, 42],
  8: [45, 45],
  9: [38, 46],
  10: [61, 61],
  11: [38, 40],
  12: [46, 54],
  13: [50, 54],
  14: [50, 88],
  16: [82, 98],
  17: [76, 90],
  18: [64, 68],
  19: [79, 87, 99],
  20: [164, 168, 170, 174],
};

JunctionMaze assemble(int slot, List<FitAction> actions, [int route = 0]) {
  final run = JunctionMaze(sheet: puzzleSet.sheets[slot - 1]);
  for (final (tool, at, taps) in actions) {
    for (var t = 0; t < taps; t++) {
      expect(run.fit(at, tool), isTrue, reason: '1.$slot $tool at $at');
    }
  }
  for (final (index, count) in (rotorBuilds[slot]?[route] ?? <int>[]).indexed) {
    for (var i = 0; i < count; i++) {
      expect(run.turnRotor(index), isTrue);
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

  test('completion follows the authored sheet when slots change', () {
    final ids = {for (final s in puzzleSet.sheets) s.progressId: s.title};
    expect(ids.length, 20);
    expect(ids['1.2'], 'Underpass');
    expect(ids['1.8'], 'Switchback');
    expect(ids['1.20'], 'Return passage');
    expect(puzzleSet.sheets.last.progressId, 'night');
    expect(cellLabel(const Cell(28, 4)), 'AC5');
  });

  for (final entry in groupBuilds.entries) {
    final slot = entry.key;
    test(
      '1.$slot completes every reference build and marks a broken joint',
      () {
        for (final (i, actions) in entry.value.indexed) {
          final run = assemble(slot, actions, i);
          final clocks = play(run);
          expect(run.ending!.won, isTrue);
          expect(run.beat, beats[slot]![i]);
          if (slot == 10) expect(clocks, [(0, 0), (0, 1)]);
          if (slot == 17) expect(clocks, [(0, 1), (1, 1), (0, 1)]);
          if (slot == 7 || slot == 8) expect(run.dockReceipt!.token, i == 1);
          if (slot == 16) expect(run.dockReceipt!.token, i == 0);
          if (run.sheet.dispatches.isNotEmpty) {
            expect(
              run.litSinks.toList(),
              run.sheet.dispatches.map((d) => d.sink),
            );
            expect(run.ending, MazeEnding.allLit);
          }

          final edit = JunctionMaze.fromBuild(run.build);
          expect(edit.rotations, [
            for (final _ in run.sheet.plates) 0,
            ...run.build.rotorTurns,
          ]);
          expect(edit.beat, 0);
          expect(edit.token, isFalse);
          expect(edit.dockReceipt, isNull);
          expect(edit.fit(actions.first.$2, BuildTool.lift), isTrue);
          play(edit);
          expect(edit.ending, MazeEnding.openEnd);
          expect(edit.openJoint, isNotNull);
        }
      },
    );
  }

  test(
    'clock lessons with R1 have no stationary connection to the receiver',
    () {
      for (final slot in [6, 9, 11, 12]) {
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
        for (final launch in sheet.dispatches) launch.source,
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
          if (plate.contains(p)) {
            expect(plate.rotates, isFalse);
            expect(
              sheet.rotorCells[(
                plate: sheet.plates.indexOf(plate),
                local: p - plate.origin,
              )],
              isNull,
            );
            continue;
          }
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
    final build = groupBuilds[4]!.first;
    final reversed = assemble(4, build);
    reversed.fit(build.last.$2, BuildTool.invert);
    play(reversed);
    expect(reversed.ending, MazeEnding.wrongReceiver);

    final late = assemble(4, build);
    late.fit(build.last.$2, BuildTool.lift);
    const afterDock = Cell(1, 8);
    late.fit(afterDock, BuildTool.invert);
    late.fit(afterDock, BuildTool.invert);
    play(late);
    expect(late.digit, 0);
    expect(late.ending, MazeEnding.missingReceipt);
  });

  test('all sixteen orientation pairs preserve both plates’ local lanes', () {
    for (final sheet in puzzleSet.sheets.where(
      (sheet) => sheet.east != null && sheet.rotors.isEmpty,
    )) {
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

  test('a delivery to the wrong sink preserves only earlier receipts', () {
    final run = assemble(19, groupBuilds[19]!.first);
    run.turnRotor(0);
    play(run);
    expect(run.ending, MazeEnding.wrongSink);
    expect(run.sourceIndex, 1);
    expect(run.litSinks, {run.sheet.dispatches.first.sink});
    final edit = JunctionMaze.fromBuild(run.build);
    expect(edit.litSinks, isEmpty);
    expect(edit.sourceIndex, 0);
    expect(edit.position, edit.sheet.dispatches.first.source);
    expect(edit.rotations, [0, 0, 0, 2, 1, 1]);
  });

  test('Loop exchange requires the return clock in every launch pairing', () {
    const mount = Cell(6, 5);
    for (final (i, actions) in groupBuilds[18]!.indexed) {
      final run = assemble(18, actions, i);
      for (var mask = 0; mask < 8; mask++) {
        for (var clock = 0; clock < 3; clock++) {
          final edit = JunctionMaze.fromBuild(run.build);
          edit.fit(mount, BuildTool.lift);
          for (var n = 0; n < clock; n++) {
            edit.fit(mount, BuildTool.clock);
          }
          for (var j = 0; j < 3; j++) {
            if (mask & (1 << j) == 0) edit.turnRotor(j);
          }
          final readings = play(edit);
          final win = clock == 1 && mask == 7;
          expect(edit.ending!.won, win);
          if (win) expect(readings, [(4, 1), (4, 1)]);
        }
      }
    }
  });

  test('every initial insert changes a delivery on Night shift', () {
    for (var i = 0; i < 4; i++) {
      final run = assemble(20, groupBuilds[20]!.first);
      run.turnRotor(i);
      play(run);
      expect(run.ending!.won, isFalse, reason: 'Insert $i');
    }
    final run = assemble(20, groupBuilds[20]!.first);
    final visits = <(int, Cell), int>{};
    while (run.ending == null) {
      run.step();
      final key = (run.sourceIndex, run.position);
      visits[key] = (visits[key] ?? 0) + 1;
      expect(run.turnRotor(0), isFalse);
      if (run.litSinks.length < 4) expect(run.ending, isNull);
    }
    expect(visits[(3, const Cell(16, 7))], 3);
    expect(run.rotations.take(3), [0, 0, 0]);
  });

  test('a 0 on the last West pass leaves home out of reach', () {
    for (final actions in groupBuilds[17]!) {
      final run = assemble(17, actions);
      expect(run.fit(actions.last.$2, BuildTool.lift), isTrue);
      expect(play(run), containsAllInOrder([(0, 1), (1, 1), (0, 0)]));
      expect(run.ending!.won, isFalse);
      expect(run.rotations, [1, 1]);
    }
  });

  for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
    testWidgets(
      'reference routes play through the ${style.name} theme on every sheet',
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
            for (final (j, count)
                in (rotorBuilds[entry.key]?[i] ?? <int>[]).indexed) {
              for (var n = 0; n < count; n++) {
                await t.tap(
                  find.byKey(ValueKey('rotor-${String.fromCharCode(65 + j)}')),
                );
                await t.pump();
              }
            }
            await t.tap(find.byTooltip('Play'));
            await t.pump();
            expect(find.text('Beat 1'), findsOneWidget);
            final result = find.byKey(const ValueKey('maze-board-result'));
            for (
              var tick = 0;
              tick < 240 && result.evaluate().isEmpty;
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
