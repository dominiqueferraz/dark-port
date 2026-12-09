import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/branch_builds.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/memory_builds.dart';
import 'support/rail_builds.dart';

typedef _Build = (List<FitAction>, List<(Cell, int)>);

List<_Build> _builds(MazeSheet sheet) => sheet.group == 1
    ? [for (final r in routes[sheet.slot]!) (r.fits, r.junctions)]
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
          if (tool.part != null || tool.radio) continue;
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
      // These inverters guard shortcuts. Removing one lets the build win
      // without clocking the corresponding plate or insert.
      final guard = switch (sheet.progressId) {
        'relay-copies' => (4, const Cell(2, 4), const Cell(13, 0)),
        'borrowed-turn' => (0, const Cell(7, 2), const Cell(10, 2)),
        'memory-split-verdict' => (0, const Cell(7, 5), const Cell(10, 5)),
        _ => null,
      };
      if (guard != null) {
        final (route, clock, inverter) = guard;
        final miss = _assemble(sheet, builds[route]);
        expect(miss.dropFitting(clock, null), isTrue);
        play(miss);
        expect(
          miss.ending,
          sheet.outputTarget.isEmpty ? MazeEnding.wrongReceiver : MazeEnding.wrongOutput,
        );
        final fixture = sheet.fixedReaders.remove(inverter)!;
        try {
          final bypass = JunctionMaze.fromBuild(miss.build);
          play(bypass);
          expect(
            bypass.ending,
            sheet.outputTarget.isEmpty ? MazeEnding.lit : MazeEnding.outputFull,
          );
        } finally {
          sheet.fixedReaders[inverter] = fixture;
        }
        readFixtures.add(inverter);
      }
      expect(
        sheet.fixedReaders.keys.toSet().difference(readFixtures),
        isEmpty,
        reason: 'Every printed station must read a delivery or guard a real shortcut',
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
