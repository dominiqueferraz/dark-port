import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/group_builds.dart';
import 'support/maze_replay.dart';

bool accepts(JunctionMaze run, Cell cell, int entry) =>
    run.lanesAt(cell)?.any((lane) => lane.a == entry || lane.b == entry) ??
    false;

// Enter the moving plate through a mated rim contact. Count it as a through
// passage only if the pulse comes back out through a different mated contact.
Cell? otherContact(JunctionMaze run, MazePlate plate, Cell cell, int entry) {
  final visited = <(Cell, int)>{};
  while (plate.contains(cell) && visited.add((cell, entry))) {
    final lane = run
        .lanesAt(cell)
        ?.where((l) => l.a == entry || l.b == entry)
        .firstOrNull;
    if (lane == null) return null;
    final exit = lane.a == entry ? lane.b : lane.a;
    if (exit < 0) return null;
    cell += headings[exit];
    entry = (exit + 2) % 4;
  }
  return !plate.contains(cell) && accepts(run, cell, entry) ? cell : null;
}

// Explore physical connections from the launch ports. At sockets and junctions
// consider every legal pairing. Exact builds and digit-dependent wins are
// replayed separately. This check detects disconnected islands of drawn fiber.
Set<Cell> connectedCells(MazeSheet sheet, Map<Cell, Set<int>> arrivals) {
  final run = JunctionMaze(sheet: sheet);
  final reached = <Cell>{};
  final pending = <(Cell, int, int)>[];
  // A sibling can clock a plate independently of the strand being traced.
  // Include joint plate orientations observed in the split sheets’ real builds.
  final launchTurns = {0};
  if (sheet.stock.containsKey(BuildTool.copy) &&
      sheet.stock.containsKey(BuildTool.clock)) {
    for (final route in routes[sheet.slot]!) {
      final replay = assemble(sheet.slot, route);
      while (replay.ending == null && replay.beat <= route.beats) {
        replay.step();
        var turns = 0;
        for (final (i, r)
            in replay.rotations.take(sheet.plates.length).indexed) {
          turns |= (r % 4) << (2 * i);
        }
        launchTurns.add(turns);
      }
    }
  }
  void launch(Cell cell, int heading) {
    reached.add(cell);
    for (final turns in launchTurns) {
      pending.add((cell, heading, turns));
    }
  }

  if (sheet.dispatches.isEmpty) {
    launch(sheet.source, sheet.sourceHeading);
  } else {
    for (final d in sheet.dispatches) {
      launch(d.source, d.heading);
    }
  }
  final seen = <(Cell, int, int)>{};
  while (pending.isNotEmpty) {
    final state = pending.removeLast();
    if (!seen.add(state)) continue;
    final (from, heading, turns) = state;
    for (var i = 0; i < sheet.plates.length; i++) {
      run.rotations[i] = (turns >> (2 * i)) & 3;
    }
    final p = from + headings[heading];
    final k = sheet.plateIndex(p);
    final local = k < 0 ? p : run.localCell(p, k);
    final chart = k < 0 ? p : sheet.plates[k].origin + local;
    final entry = (heading + 2) % 4;
    final rotor = sheet.rotorCells[(plate: k, local: local)];
    if (rotor != null) {
      final axle = run.worldCell(sheet.rotors[rotor].center, k);
      if (p != axle + headings[entry]) continue;
      for (final seat in sheet.rotorCells.entries.where(
        (e) => e.value == rotor,
      )) {
        reached.add(sheet.plates[k].origin + seat.key.local);
      }
      for (final exit in [(entry + 1) % 4, (entry + 3) % 4]) {
        pending.add((axle + headings[exit], exit, turns));
      }
      continue;
    }
    final adjustable =
        sheet.junctions.containsKey(chart) || sheet.socketAt(chart) != null;
    final exits = <int>{};
    final canSplit = run.canFit(p, BuildTool.copy);
    if (adjustable || canSplit) {
      exits.addAll([
        for (var d = 0; d < 4; d++)
          if (d != entry) d,
      ]);
    } else {
      for (final lane in run.lanesAt(p) ?? const <FiberLane>[]) {
        if (lane.a == entry) exits.add(lane.b);
        if (lane.b == entry) exits.add(lane.a);
      }
    }
    if (exits.isEmpty) continue;
    reached.add(chart);
    final localHeading = (heading - (k < 0 ? 0 : run.rotations[k])) % 4;
    (arrivals[chart] ??= {}).add(localHeading % 2);
    if (canSplit) {
      // Either side of the through strand can be the outgoing copy.
      arrivals[chart]!.add(1 - localHeading % 2);
    }
    final part = sheet.fixedReaders[p];
    if (part?.heading == heading &&
        [
          FiberPart.receiver,
          FiberPart.zeroReceiver,
          FiberPart.archive,
        ].contains(part?.part)) {
      continue;
    }
    final clock =
        sheet.clockSites?[p] ??
        (part?.part == FiberPart.clock || run.canFit(p, BuildTool.clock)
            ? 0
            : null);
    for (final d in exits.where((d) => d >= 0)) {
      pending.add((p, d, turns));
      if (clock != null &&
          clock < sheet.plates.length &&
          sheet.plates[clock].rotates) {
        final shift = 2 * clock;
        final rotated =
            (turns & ~(3 << shift)) |
            (((run.rotations[clock] + 1) % 4) << shift);
        pending.add((p, d, rotated));
      }
    }
  }
  return reached;
}

void main() {
  test('the tracks on every sheet are reachable from its source', () {
    for (final s in puzzleSet.sheets) {
      final cells = {
        ...s.outside.keys,
        ...s.outsideSockets,
        ...s.junctions.keys,
        for (final plate in s.plates)
          for (final p in [...plate.fixedPlate.keys, ...plate.sockets])
            plate.origin + p,
        for (final seat in s.rotorCells.keys)
          s.plates[seat.plate].origin + seat.local,
      };
      final arrivals = <Cell, Set<int>>{};
      final accessible = connectedCells(s, arrivals);
      final bridges = {
        for (final e in s.outside.entries)
          if (e.value.length == 2) e.key,
        for (final plate in s.plates)
          for (final e in plate.fixedPlate.entries)
            if (e.value.length == 2) plate.origin + e.key,
      };
      for (final p in bridges) {
        expect(arrivals[p], {
          0,
          1,
        }, reason: '${s.number} bridge ${cellLabel(p)}');
      }
      expect(
        cells.difference(accessible),
        isEmpty,
        reason: 'Disconnected tracks on ${s.number}',
      );
    }
  });

  for (final sheet in puzzleSet.sheets) {
    test('${sheet.number} has usable contacts, route choices and blind passages', () {
      final paths = <String>{};
      var blind = false;
      for (final route in routes[sheet.slot]!) {
        final run = assemble(sheet.slot, route);
        final fittedCrossings = [
          for (final (tool, cell, _) in route.fits)
            if (tool == BuildTool.junction) cell,
        ];
        for (final p in [...sheet.junctions.keys, ...fittedCrossings]) {
          for (var d = 0; d < 4; d++) {
            final q = p + headings[d];
            expect(
              sheet.socketAt(q) != null || accepts(run, q, (d + 2) % 4),
              isTrue,
              reason: '${sheet.title} ${cellLabel(p)} contact $d',
            );
          }
        }
        for (final (i, plate) in sheet.plates.indexed) {
          if (!plate.rotates) continue;
          for (var turn = 0; turn < 4; turn++) {
            run.rotations[i] = turn;
            final through = <Cell>{};
            for (final local in plate.fixedPlate.keys) {
              final p = run.worldCell(local, i);
              for (var d = 0; d < 4; d++) {
                final outside = p + headings[d];
                if (plate.contains(outside) ||
                    !accepts(run, outside, (d + 2) % 4) ||
                    !accepts(run, p, d)) {
                  continue;
                }
                final other = otherContact(run, plate, p, d);
                if (other != null && other != outside) through.add(outside);
              }
            }
            expect(through.length, switch (sheet.slot) {
              2 when i == 0 && turn == 3 => 0,
              3 => route == routes[3]!.first ? 6 : 8,
              4 || 5 => 4,
              7 when turn == 2 && route == routes[7]![4] => 2,
              7 when turn != 1 => 0,
              _ => 2,
            }, reason: '${sheet.title} plate $i at $turn quarter turns');
          }
          run.rotations[i] = 0;
        }
        for (final (i, rotor) in sheet.rotors.indexed) {
          final target = sheet.plates.length + i;
          final start = run.rotations[target];
          final axle = run.worldCell(rotor.center, rotor.plate);
          for (var turn = 0; turn < 4; turn++) {
            run.rotations[target] = turn;
            for (var d = 0; d < 4; d++) {
              final port = axle + headings[d];
              expect(accepts(run, port, d), isTrue);
              expect(accepts(run, port + headings[d], (d + 2) % 4), isTrue);
            }
          }
          run.rotations[target] = start;
        }
        final trace = <Cell>[];
        var bends = 0;
        while (run.ending == null && run.beat < 2500) {
          final heading = run.heading;
          run.step();
          if (sheet.stock.containsKey(BuildTool.copy)) {
            bends += run.pulses.where((p) => p.incoming != p.heading).length;
          } else if (!run.justLaunched && run.heading != heading) {
            bends++;
          }
          trace.add(run.position);
        }
        expect(run.ending, route.ending);
        expect(bends, route.bends);
        expect(bends, greaterThanOrEqualTo(6));
        final choices = [
          ...route.junctions.map((j) => j.$1),
          ...fittedCrossings,
        ];
        if (sheet.slot == 2) expect(choices.length, greaterThanOrEqualTo(2));
        expect(
          paths.add(trace.join('/')),
          isTrue,
          reason: 'Duplicate itinerary on ${sheet.title}',
        );
        // Starting from a win, send the pulse down a different physical branch.
        if (sheet.slot == 1) {
          final miss = JunctionMaze(sheet: sheet);
          for (var i = 0; i < 3; i++) {
            expect(miss.fit(const Cell(8, 3), BuildTool.elbow), isTrue);
          }
          expect(miss.fit(const Cell(7, 2), BuildTool.straight), isTrue);
          play(miss);
          expect(miss.position, const Cell(6, 2));
          expect(miss.openJoint, isNull);
          blind = miss.ending == MazeEnding.openEnd;
        }
        if (sheet.slot == 3 && route == routes[3]!.first) {
          final miss = JunctionMaze.fromBuild(run.build);
          for (var i = 0; i < 2; i++) {
            expect(miss.fit(const Cell(8, 6), BuildTool.elbow), isTrue);
            expect(miss.fit(const Cell(8, 7), BuildTool.straight), isTrue);
          }
          play(miss);
          expect(miss.position, const Cell(8, 8));
          expect(miss.openJoint, isNull);
          blind = miss.ending == MazeEnding.openEnd;
        }
        if (sheet.slot == 7 && route == routes[7]![4]) {
          final miss = JunctionMaze.fromBuild(run.build);
          for (var i = 0; i < 3; i++) {
            expect(miss.fit(const Cell(1, 6), BuildTool.elbow), isTrue);
          }
          play(miss);
          expect(miss.position, const Cell(1, 5));
          expect(miss.openJoint, isNull);
          blind = miss.ending == MazeEnding.openEnd;
        }
        if (blind) continue;
        for (final p in choices) {
          for (var n = 1; n <= 2; n++) {
            final miss = JunctionMaze.fromBuild(run.build);
            for (var j = 0; j < n; j++) {
              miss.turnJunction(p);
            }
            int? atChoice;
            while (miss.ending == null && miss.beat < 2500) {
              miss.step();
              final k = sheet.plateIndex(miss.position);
              final launch = k < 0
                  ? miss.position
                  : sheet.plates[k].origin + miss.localCell(miss.position, k);
              if (launch == p) atChoice ??= miss.beat;
            }
            if (atChoice != null &&
                miss.ending == MazeEnding.openEnd &&
                miss.openJoint == null &&
                miss.beat - atChoice >= 3) {
              blind = true;
              break;
            }
          }
          if (blind) break;
        }
      }
      expect(
        blind,
        isTrue,
        reason: 'No reachable blind passage on ${sheet.title}',
      );
    });
  }
}
