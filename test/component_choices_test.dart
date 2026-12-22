import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/branch_builds.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/memory_builds.dart';
import 'support/rail_builds.dart';
import 'support/timed_builds.dart';
import 'support/material_builds.dart';

typedef _Build = (List<FitAction>, List<(Cell, int)>);

List<_Build> _builds(MazeSheet sheet) => sheet.group == 1
    ? [for (final r in routes[sheet.slot]!) (r.fits, r.junctions)]
    : sheet.group == 7
    ? [for (final r in materialBuilds[sheet.slot - 1]) (r.fits, r.junctions)]
    : sheet.group == 6
    ? [for (final r in timedBuilds[sheet.slot - 1]) (r.fits, r.junctions)]
    : sheet.group == 5
    ? [for (final r in railBuilds[sheet.slot - 1]) (r.fits, r.junctions)]
    : sheet.group == 4
    ? [for (final r in memoryBuilds[sheet.slot - 1]) (r.fits, r.junctions)]
    : sheet.group == 3
    ? [for (final r in radioBuilds[sheet.slot - 1]) (r.fits, r.junctions)]
    : [for (final fits in branchBuilds[sheet.slot - 1]) (fits, [])];

JunctionMaze _assemble(MazeSheet sheet, _Build route) {
  final run = fitPieces(sheet, route.$1);
  for (final (cell, turns) in route.$2) {
    for (var i = 0; i < turns; i++) {
      expect(run.turnJunction(cell), isTrue);
    }
  }
  return run;
}

// Only player-visible pulse and delivery events count. An installed part or
// an altered junction setting alone cannot distinguish two replays.
String _beat(JunctionMaze run) {
  run.step();
  return [
    for (final p in run.pulses) (p.position, p.heading, p.digit, p.tokens),
    run.ending,
    run.outputFilled,
    run.dockReceipt,
    run.solutionStars,
  ].join('/');
}

bool _changesRoute(JunctionMaze alternative, List<String> delivery) {
  for (final beat in delivery) {
    if (_beat(alternative) != beat) return true;
  }
  return false;
}

Set<int> _leads(JunctionMaze run, Cell cell) {
  final sheet = run.sheet;
  final owner = sheet.plateIndex(cell);
  final plate = owner < 0 ? null : sheet.plates[owner];
  final directions = <int>{};
  final bearings = plate?.rotates == true ? 4 : 1;
  for (var turn = 0; turn < bearings; turn++) {
    if (plate != null) run.rotations[owner] = turn;
    final at = plate == null ? cell : run.worldCell(cell - plate.origin, owner);
    for (var d = 0; d < headings.length; d++) {
      final next = at + headings[d];
      final k = sheet.plateIndex(next);
      final printed = k < 0
          ? next
          : sheet.plates[k].origin + run.localCell(next, k);
      final entry = (d + 2) % 4;
      if (sheet.socketAt(printed) != null ||
          (run.lanesAt(next) ?? []).any(
            (lane) => lane.a == entry || lane.b == entry,
          )) {
        directions.add((d - turn) % 4);
      }
    }
  }
  if (plate != null) run.rotations[owner] = 0;
  return directions;
}

void main() {
  test('Quarter Turn accepts either clock turn on every straight mount', () {
    final sheet = MazeSheet.atSlot(3);
    final legal = <String>{};
    final wins = <(String, bool), (int, int)>{};
    for (final cell in sheet.cells) {
      final build = JunctionMaze(sheet: sheet);
      if (!build.fit(cell, BuildTool.clock)) continue;
      final mark = cellLabel(cell);
      legal.add(mark);
      for (final clockwise in [true, false]) {
        final run = JunctionMaze.fromBuild(build.build);
        play(run);
        if (run.ending!.won) {
          wins[(mark, clockwise)] = (run.beat, run.solutionStars);
        }
        expect(build.fit(cell, BuildTool.clock), isTrue);
      }
    }
    expect(legal, {'A2', 'A3', 'B4', 'C4', 'D2', 'F4', 'D5', 'G5', 'E6', 'F6'});
    expect(wins, {
      for (final mark in ['A2', 'A3', 'B4']) (mark, true): (10, 3),
      for (final mark in ['F4', 'G5', 'E6', 'F6']) (mark, false): (30, 5),
      for (final mark in ['C4', 'D5']) (mark, false): (20, 1),
    });
  });

  test('an insert carries its clip and arrow when it and its host turn', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(25));
    const mount = Cell(6, 6);
    expect(run.fit(mount, BuildTool.invert), isTrue);
    final heading = run.readerAt(mount)!.heading;
    run.rotations.setAll(0, [1, 1]);
    // G7 turns around the G8 axle, then around the H8 plate center.
    const moved = Cell(7, 7);
    expect(run.fittingPosition(mount), moved);
    expect(run.readerAt(mount), isNull);
    expect(run.readerAt(moved)!.heading, (heading + 2) % 4);
    run.heading = (heading + 2) % 4;
    run.position = moved - headings[run.heading];
    run.step();
    expect((run.position, run.digit), (moved, 0));
    expect(JunctionMaze.fromBuild(run.build).readerAt(mount)!.heading, heading);
  });

  test('a rotating clock fires its selected target from its new cell', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(25));
    const mount = Cell(6, 6);
    for (var tap = 0; tap < 3; tap++) {
      expect(run.fit(mount, BuildTool.clock), isTrue);
    }
    run.rotations.setAll(0, [1, 1]);
    final at = run.fittingPosition(mount);
    expect(run.clockTargetAt(at), 1);
    expect(run.clockMarkAt(at), 'A');
    run.heading = run.readerAt(at)!.heading;
    run.position = at - headings[run.heading];
    run.step();
    expect(run.rotations, [1, 2]);
  });

  test('a switch on a new fiber can call either rail and keeps its setting when moved', () {
    final run = JunctionMaze(sheet: slidingPlates.sheets[4]);
    const first = Cell(11, 2), next = Cell(11, 3);
    expect(run.sheet.switchSites.containsKey(first), isFalse);
    expect(run.fit(first, BuildTool.tripSwitch), isTrue);
    expect(run.switchTargetAt(first), 0);
    expect(run.fit(first, BuildTool.tripSwitch), isTrue);
    expect(run.switchTargetAt(first), 1);
    expect(run.dropFitting(first, next), isTrue);
    expect(run.switchTargetAt(next), 1);
    run.position = first;
    run.heading = 1;
    run.step();
    expect(run.shiftedPlates, {1});
  });

  for (final sheet in allMazeSheets) {
    test('${sheet.number} gives its fittings a routing decision', () {
      final builds = _builds(sheet);
      final consequential = <Cell>{};
      final readFixtures = <Cell>{};
      final socketUses = <Cell, Set<(BuildTool, int)>>{};
      final leads = <Cell, Set<int>>{};
      for (final route in builds) {
        final run = _assemble(sheet, route);
        final delivery = <String>[];
        while (run.ending == null && run.beat < 2500) {
          final arriving = [...run.pulses];
          delivery.add(_beat(run));
          for (final pulse in arriving) {
            final fixture = sheet.fixedReaders[pulse.position];
            final heading = pulse.incoming;
            if (fixture != null &&
                heading != null &&
                (fixture.reads(heading) ||
                    (fixture.part == FiberPart.copy &&
                        fixture.heading.isEven != heading.isEven))) {
              readFixtures.add(fixture.at);
            }
          }
        }
        expect(run.ending?.won, isTrue);
        for (final (tool, cell, turns) in route.$1) {
          if (sheet.junctions.containsKey(cell)) continue;
          final edit = JunctionMaze.fromBuild(run.build);
          expect(edit.dropFitting(cell, null), isTrue);
          expect(
            _changesRoute(edit, delivery),
            isTrue,
            reason:
                '${tool.label} at ${cellLabel(cell)} changes no pulse or delivery',
          );
          if (tool.part != null || tool.radio || tool.material) continue;
          (socketUses[cell] ??= {}).add((tool, turns));
          (leads[cell] ??= {}).addAll(
            _leads(JunctionMaze.fromBuild(run.build), cell),
          );
        }
        for (final cell in sheet.junctions.keys.where(
          (p) => !consequential.contains(p),
        )) {
          final edit = JunctionMaze.fromBuild(run.build);
          for (var turn = 1; turn <= 2; turn++) {
            edit.turnJunction(cell);
            if (_changesRoute(JunctionMaze.fromBuild(edit.build), delivery)) {
              consequential.add(cell);
              break;
            }
          }
        }
      }
      // A tempting branch must deliver when only the guard is removed.
      final shortcut = switch (sheet.progressId) {
        'change-of-shift' => (
          const [Cell(7, 1)],
          fitPieces(sheet, const [(BuildTool.junction, Cell(5, 1), 2)]),
          30, 1,
        ),
        'timed-waiting-room' => (
          const [Cell(7, 4)],
          _assemble(sheet, const ([], [(Cell(2, 3), 1)])),
          16, 3,
        ),
        'materials-reciprocity' => (
          const [Cell(0, 1), Cell(12, 1)],
          _assemble(sheet, const ([
            (BuildTool.glassBlock, Cell(4, 1), 1),
            (BuildTool.mirror, Cell(6, 1), 1),
            (BuildTool.turn, Cell(8, 2), 3),
            (BuildTool.delayCoil, Cell(9, 0), 1),
          ], [(Cell(8, 0), 2)])),
          38, 5,
        ),
        'materials-afterimage' => (
          const [Cell(14, 6)],
          _assemble(sheet, const ([(BuildTool.detector, Cell(14, 4), 1)], [(Cell(1, 2), 2)])),
          22, 3,
        ),
        _ => null,
      };
      if (shortcut != null) {
        final (guards, miss, beats, stars) = shortcut;
        play(miss);
        expect(miss.ending?.won, isFalse);
        final removed = [for (final at in guards) sheet.fixedReaders.remove(at)!];
        try {
          final bypass = JunctionMaze.fromBuild(miss.build);
          play(bypass);
          expect((bypass.beat, bypass.solutionStars), (beats, stars));
        } finally {
          for (final guard in removed) {
            sheet.fixedReaders[guard.at] = guard;
          }
        }
        readFixtures.addAll(guards);
      }
      // These inverters guard shortcuts. Removing them lets the build win
      // without clocking the corresponding plate or insert.
      final guard = switch (sheet.progressId) {
        'rim-circuit' => (0, const Cell(4, 2), const [Cell(3, 3), Cell(2, 3)]),
        'relay-copies' => (4, const Cell(2, 4), const [Cell(13, 0)]),
        _ => null,
      };
      if (guard != null) {
        final (route, clock, inverters) = guard;
        final miss = _assemble(sheet, builds[route]);
        expect(miss.dropFitting(clock, null), isTrue);
        play(miss);
        expect(
          miss.ending,
          sheet.outputTarget.isEmpty ? MazeEnding.blockedPort : MazeEnding.wrongOutput,
        );
        final fixtures = [for (final at in inverters) sheet.fixedReaders.remove(at)!];
        try {
          final bypass = JunctionMaze.fromBuild(miss.build);
          play(bypass);
          expect(
            bypass.ending,
            sheet.outputTarget.isEmpty ? MazeEnding.lit : MazeEnding.outputFull,
          );
        } finally {
          for (final fixture in fixtures) {
            sheet.fixedReaders[fixture.at] = fixture;
          }
        }
        readFixtures.addAll(inverters);
      }
      expect(
        sheet.fixtures
            .where((fixture) => !sheet.onPlate(fixture.at))
            .map((fixture) => fixture.at)
            .toSet()
            .difference(readFixtures),
        isEmpty,
        reason: 'Every stationary fixture must read a delivery or guard a real shortcut',
      );
      expect(
        sheet.junctions.keys.toSet().difference(consequential),
        isEmpty,
        reason: 'Print the fibers of a junction whose setting never affects a route',
      );
      for (final entry in socketUses.entries) {
        final cell = entry.key;
        final optional = builds.any((b) => b.$1.every((f) => f.$2 != cell));
        expect(
          optional || entry.value.length > 1 || leads[cell]!.length >= 3,
          isTrue,
          reason: 'Print the obligatory connection at ${cellLabel(cell)}',
        );
      }
    });
  }
}
