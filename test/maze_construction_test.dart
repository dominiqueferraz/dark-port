import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/branch_builds.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/memory_builds.dart';
import 'support/rail_builds.dart';

bool accepts(JunctionMaze run, Cell cell, int entry) =>
    run.lanesAt(cell)?.any((lane) => lane.a == entry || lane.b == entry) ??
    false;

// Follow one strand from a boundary cell to its exit or blind end.
(Cell, int)? tracePassage(
  JunctionMaze run,
  bool Function(Cell) contains,
  Cell cell,
  int entry, [
  List<Cell>? path,
]) {
  final visited = <(Cell, int)>{};
  while (contains(cell) && visited.add((cell, entry))) {
    path?.add(cell);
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
  return contains(cell) ? null : (cell, (entry + 2) % 4);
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
      bool inside(Cell q) =>
          (q.x - axle.x).abs() <= 1 && (q.y - axle.y).abs() <= 1;
      for (var spin = 0; spin < 4; spin++) {
        run.rotations[sheet.plates.length + rotor] = spin;
        final exit = tracePassage(run, inside, p, entry);
        if (exit == null) continue;
        for (final seat in sheet.rotorCells.entries.where(
          (e) => e.value == rotor,
        )) {
          reached.add(sheet.plates[k].origin + seat.key.local);
        }
        pending.add((exit.$1 - headings[exit.$2], exit.$2, turns));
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
    if (part?.reads(heading) == true &&
        [
          FiberPart.receiver,
          FiberPart.zeroReceiver,
          FiberPart.archive,
        ].contains(part?.part)) {
      continue;
    }
    final fixedClock = part?.part == FiberPart.clock && part!.reads(heading);
    final clockTargets = fixedClock
        ? [run.clockTargetAt(p)]
        : run.canFit(p, BuildTool.clock) ? sheet.clockTargetsAt(p) : const <int>[];
    final clockTurns = fixedClock ? [part.heading == heading ? 1 : -1] : [1, -1];
    for (final d in exits.where((d) => d >= 0)) {
      pending.add((p, d, turns));
      for (final clock in clockTargets.where((i) => i < sheet.plates.length)) {
        final shift = 2 * clock;
        for (final turn in clockTurns) {
          final rotated =
              (turns & ~(3 << shift)) |
              (((run.rotations[clock] + turn) % 4) << shift);
          pending.add((p, d, rotated));
        }
      }
    }
  }
  return reached;
}

class TurningSquare {
  TurningSquare(this.origin, this.side);
  final Cell origin;
  final int side;

  factory TurningSquare.at(JunctionMaze run, int target) {
    final plates = run.sheet.plates;
    if (target < plates.length) {
      return TurningSquare(plates[target].origin, plates[target].side);
    }
    final insert = run.sheet.rotors[target - plates.length];
    final axle = run.worldCell(insert.center, insert.plate);
    return TurningSquare(axle - const Cell(1, 1), 3);
  }

  bool contains(Cell p) =>
      p.x >= origin.x &&
      p.y >= origin.y &&
      p.x < origin.x + side &&
      p.y < origin.y + side;

  Iterable<(Cell, int)> get rim sync* {
    final last = side - 1;
    for (var offset = 0; offset < side; offset++) {
      yield (origin + Cell(last, offset), 0);
      yield (origin + Cell(offset, last), 1);
      yield (origin + Cell(0, offset), 2);
      yield (origin + Cell(offset, 0), 3);
    }
  }
}

List<int> movingTargets(MazeSheet sheet) => [
  for (final (i, plate) in sheet.plates.indexed)
    if (plate.rotates) i,
  for (var i = 0; i < sheet.rotors.length; i++) sheet.plates.length + i,
];

void main() {
  test('each turn changes plate routes and each insert has four distinct port maps', () {
    for (final sheet in puzzleSet.sheets) {
      for (final route in routes[sheet.slot]!) {
        final run = assemble(sheet.slot, route);
        for (final target in movingTargets(sheet)) {
          final square = TurningSquare.at(run, target);
          final insert = target >= sheet.plates.length;
          final start = run.rotations[target];
          final signatures = <String>{};
          for (var angle = 0; angle < 4; angle++) {
            run.rotations[target] = angle;
            final passages = <String>[];
            for (final (p, d) in square.rim) {
              if (!accepts(run, p, d)) continue;
              final path = <Cell>[];
              final exit = tracePassage(run, square.contains, p, d, path);
              // For inserts compare only port pairings. Whole plates also
              // carry the pulse along interior strands and into blind tips.
              passages.add('$p/$d=$exit/${insert ? '' : path}');
            }
            if (insert) expect(passages, hasLength(8));
            signatures.add(passages.join('|'));
          }
          run.rotations[target] = start;
          expect(
            signatures,
            hasLength(4),
            reason: '${sheet.number} target $target',
          );
        }
      }
    }
  });

  test('every bearing mates across the rim and carries a through passage', () {
    for (final sheet in allMazeSheets.where(
      (s) => movingTargets(s).isNotEmpty,
    )) {
      final targets = movingTargets(sheet);
      final builds = [
        JunctionMaze(sheet: sheet),
        if (sheet.group == 1)
          for (final route in routes[sheet.slot]!) assemble(sheet.slot, route)
        else if (sheet.group == 2)
          for (final fits in branchBuilds[sheet.slot - 1])
            fitPieces(sheet, fits)
        else
          for (final route in (sheet.group == 5 ? railBuilds : sheet.group == 4 ? memoryBuilds : radioBuilds)[sheet.slot - 1])
            assembleRoute(sheet, route),
      ];
      for (final (index, run) in builds.indexed) {
        // Two bits per moving part enumerate independent plate and insert
        // bearings, including all sixteen settings of the nested turntable.
        for (var state = 0; state < (1 << (2 * targets.length)); state++) {
          for (final (i, target) in targets.indexed) {
            run.rotations[target] = (state >> (2 * i)) & 3;
          }
          for (final target in targets) {
            final square = TurningSquare.at(run, target);
            var contacts = 0, through = 0;
            final reason =
                '${sheet.number}, target $target, turns ${run.rotations}';
            for (final (p, d) in square.rim) {
              final outside = p + headings[d];
              final mated = accepts(run, outside, (d + 2) % 4);
              expect(
                accepts(run, p, d),
                mated,
                reason: '$reason at ${cellLabel(p)} side $d',
              );
              if (!mated) continue;
              contacts++;
              final exit = tracePassage(run, square.contains, p, d);
              if (exit != null &&
                  exit.$1 != outside &&
                  accepts(run, exit.$1, (exit.$2 + 2) % 4)) {
                through++;
              }
            }
            if (index != 0) {
              expect(through, greaterThanOrEqualTo(2), reason: reason);
            }
            if (target >= sheet.plates.length) {
              expect(through, contacts, reason: reason);
            }
          }
        }
      }
    }
  });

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
      for (final p in PuzzleLesson.fixedCrossings(s)) {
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
      final openConstruction = routes[sheet.slot]!.length > 1 && sheet.stock.length > 1 && !sheet.coverageStar;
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
        final trace = <(Cell, int)>[];
        var bends = 0;
        while (run.ending == null && run.beat < 2500) {
          final heading = run.heading;
          run.step();
          if (sheet.stock.containsKey(BuildTool.copy)) {
            bends += run.pulses.where((p) => p.incoming != p.heading).length;
          } else if (!run.justLaunched && run.heading != heading) {
            bends++;
          }
          trace.add((run.position, run.digit));
        }
        expect(run.ending, route.ending);
        expect(bends, route.bends);
        if (openConstruction) expect(bends, greaterThanOrEqualTo(6));
        final choices = [
          ...route.junctions.map((j) => j.$1),
          ...fittedCrossings,
        ];
        if (sheet.slot == 6) expect(choices.length, greaterThanOrEqualTo(2));
        expect(
          paths.add(trace.join('/')),
          isTrue,
          reason: 'Duplicate itinerary on ${sheet.title}',
        );
        if (!openConstruction) continue;
        // Starting from a win, send the pulse down a different physical branch.
        if (sheet.slot == 5) {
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
        if (sheet.slot == 9 && route == routes[9]!.first) {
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
        if (sheet.slot == 15 && route == routes[15]![4]) {
          final miss = JunctionMaze.fromBuild(run.build);
          for (var i = 0; i < 3; i++) {
            expect(miss.fit(const Cell(1, 6), BuildTool.elbow), isTrue);
          }
          play(miss);
          expect(miss.position, const Cell(1, 5));
          expect(miss.openJoint, isNull);
          blind = miss.ending == MazeEnding.openEnd;
        }
        // A fitted bend or reversed clip can send the pulse to a capped
        // strand even on sheets without an adjustable four-port junction.
        if (!blind) {
          for (final (tool, cell, _) in route.fits) {
            final edit = JunctionMaze.fromBuild(run.build);
            if (tool == BuildTool.clock) {
              final unwired = JunctionMaze.fromBuild(run.build);
              unwired.dropFitting(cell, null);
              play(unwired);
              if (unwired.ending == MazeEnding.openEnd && unwired.openJoint == null) {
                blind = true;
                break;
              }
            }
            for (var turn = 0; turn < 3 && edit.fit(cell, tool); turn++) {
              final miss = JunctionMaze.fromBuild(edit.build);
              play(miss);
              if (miss.ending == MazeEnding.openEnd && miss.openJoint == null) {
                blind = true;
                break;
              }
            }
            if (blind) break;
          }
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
      // The original open construction boards each offer a capped detour.
      if (openConstruction) {
        expect(blind, isTrue, reason: 'No reachable blind passage on ${sheet.title}');
      }
    });
  }
}
