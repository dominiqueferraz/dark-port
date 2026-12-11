import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter_test/flutter_test.dart';

import 'support/branch_builds.dart';
import 'support/reference_builds.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/memory_builds.dart';
import 'support/rail_builds.dart';
import 'support/timed_builds.dart';
import 'support/material_builds.dart';

ReplayRoute coverageRoute(MazeSheet sheet) => radioBuilds[sheet.slot - 1]
    .where((r) => r.stars & 4 != 0)
    .reduce((a, b) => a.beats < b.beats ? a : b);

JunctionMaze fullRoute(MazeSheet sheet) {
  if (sheet.group >= 6) {
    final routes = (sheet.group == 7 ? materialBuilds : timedBuilds)[sheet.slot - 1];
    final route = sheet.coverageStar
        ? routes.firstWhere((route) => route.stars & 4 != 0)
        : routes.first;
    return assembleRoute(sheet, route);
  }
  if (sheet.group == 5) return assembleRoute(sheet, railBuilds[sheet.slot - 1].first);
  if (sheet.group == 4) return assembleRoute(sheet, memoryBuilds[sheet.slot - 1].first);
  if (sheet.group == 3) {
    final route = sheet.coverageStar
        ? coverageRoute(sheet)
        : radioBuilds[sheet.slot - 1].first;
    return assembleRoute(sheet, route);
  }
  return sheet.group == 1
      ? assemble(sheet.slot, routes[sheet.slot]!.first)
      : fitPieces(sheet, branchBuilds[sheet.slot - 1].first);
}

// Record the directed legs actually traveled, including arrivals consumed
// by a collector and completed radio hops.
List<(Cell, Cell)> traveledLegs(JunctionMaze run) {
  final legs = <(Cell, Cell)>[];
  while (run.ending == null && run.beat < 2500) {
    final departing = [for (final pulse in run.pulses) (pulse, pulse.position)];
    run.step();
    for (final (pulse, from) in departing) {
      if (pulse.position != from) legs.add((from, pulse.position));
    }
    for (final hop in run.radioHops) {
      legs.add((hop.from, hop.to));
    }
  }
  expect(run.ending, isNotNull, reason: run.sheet.title);
  return legs;
}

Iterable<JunctionMaze> routeEdits(MazeBuild build) sync* {
  final sheet = build.sheet;
  final reference = JunctionMaze.fromBuild(build);
  for (final at in sheet.junctions.keys) {
    final edit = JunctionMaze.fromBuild(build);
    for (var turn = 0; turn < 2; turn++) {
      expect(edit.turnJunction(at), isTrue);
      yield JunctionMaze.fromBuild(edit.build);
    }
  }
  for (final from in sheet.cells) {
    final tool = reference.fittedToolAt(from);
    if (tool == null) continue;
    final removed = JunctionMaze.fromBuild(build);
    expect(removed.dropFitting(from, null), isTrue);
    yield removed;
    final settings = fittingSettings(tool, sheet, from);
    final edit = JunctionMaze.fromBuild(build);
    for (var turn = 1; turn < settings; turn++) {
      expect(edit.fit(from, tool), isTrue);
      yield JunctionMaze.fromBuild(edit.build);
    }
    for (final to in sheet.cells) {
      if (to == from || !reference.canFit(to, tool, movingFrom: from)) continue;
      final moved = JunctionMaze.fromBuild(build);
      expect(moved.dropFitting(from, to), isTrue);
      expect(moved.fittedToolAt(to), tool);
      final count = fittingSettings(tool, sheet, to);
      for (var turn = 0; turn < count; turn++) {
        yield JunctionMaze.fromBuild(moved.build);
        if (turn + 1 < count) expect(moved.fit(to, tool), isTrue);
      }
    }
  }
}

void main() {
  test('crossings do not fill an otherwise empty fixed plate', () {
    final redundantPlates = [
      for (final sheet in allMazeSheets)
        for (final plate in sheet.plates)
          if (!plate.rotates &&
              plate.railOffset == null &&
              sheet.junctions.keys.where(plate.contains).length ==
                  plate.side * plate.side)
            '${sheet.number} ${sheet.title} at ${cellLabel(plate.origin)}',
    ];
    expect(redundantPlates, isEmpty);
  });

  for (final sheet in allMazeSheets) {
    test('${sheet.number} saves a bonus for an alternate build', () {
      final runs = referenceBuilds(sheet).toList();
      for (final run in runs) {
        play(run);
        expect(run.ending?.won, isTrue);
      }
      final fastest = runs.map((r) => r.beat).reduce((a, b) => a < b ? a : b);
      // A one-edit shortcut can collect more than either documented build.
      // Once a run passes the fastest reference time it cannot be a shortcut.
      // Coupled Return allows its par and token pickup on the same build.
      final sharesParAndToken = sheet.progressId == 'coupled-return';
      for (final reference in runs) {
        for (final run in [reference].followedBy(routeEdits(reference.build))) {
          while (run.ending == null && run.beat < fastest) {
            run.step();
          }
          final knownSharedPar = sharesParAndToken && run.beat == sheet.parBeats;
          if (run.beat <= fastest && !knownSharedPar) {
            expect(run.solutionStars & 7, isNot(7), reason: sheet.title);
          }
        }
      }
      expect(runs.fold(0, (marks, run) => marks | run.solutionStars), sheet.allStars);
    });

    test('${sheet.number} ${sheet.title} has a meaningful routing choice', () {
      final references = referenceBuilds(sheet).toList();
      final routes = [for (final run in references) traveledLegs(run)];
      expect(references.every((run) => run.ending?.won == true), isTrue);
      final first = routes.first;
      // An ordered trace also detects routes that take the same loops in a
      // different order, as on Second Switch.
      if (routes.skip(1).any((route) => !listEquals(first, route))) return;

      final legs = first.toSet();
      for (final reference in references) {
        for (final alternative in routeEdits(reference.build)) {
          if (traveledLegs(alternative).any((leg) => !legs.contains(leg))) return;
        }
      }
      fail('Changing the build must send a pulse down a different passage.');
    });
  }

  test('reversing active clocks spoils the standard reference deliveries', () {
    for (final sheet in allMazeSheets) {
      if (!sheet.stock.containsKey(BuildTool.clock)) continue;
      for (final (index, reference) in standardReferenceBuilds(sheet).indexed) {
        final run = JunctionMaze.fromBuild(reference.build);
        final active = <Cell>{};
        while (run.ending == null && run.beat < 2500) {
          run.step();
          active.addAll(
            run.clockReads
                .where((read) => read.turn != 0 && reference.build.readers.containsKey(read.at))
                .map((read) => read.at),
          );
        }
        expect(run.ending?.won, isTrue, reason: sheet.title);
        final clocks = active.toList();
        for (var mask = 1; mask < (1 << clocks.length); mask++) {
          final miss = JunctionMaze.fromBuild(reference.build);
          final reversed = <Cell>[];
          for (final (i, at) in clocks.indexed) {
            if ((mask & (1 << i)) == 0) continue;
            reverseClock(miss, at);
            reversed.add(at);
          }
          play(miss);
          expect(
            miss.ending!.won,
            isFalse,
            reason: '${sheet.title} build ${index + 1}, reversed ${reversed.map(cellLabel).join(', ')}',
          );
        }
      }
    }
  });

  test(
    'new tray mechanics use small builds and Token Bend teaches the fixed plate in one tip',
    () {
      final learned = <PuzzleLesson>{};
      for (final sheet in allMazeSheets) {
        final lessons = PuzzleLesson.forSheet(sheet);
        final newLessons = lessons.difference(learned);
        if (sheet.progressId == 'token-bend') {
          expect(newLessons, {PuzzleLesson.elbow, PuzzleLesson.fixedFrame});
          expect(PuzzleLesson.introPages(newLessons.toList()), [
            [PuzzleLesson.fixedFrame, PuzzleLesson.elbow],
          ]);
        }
        if (newLessons.isNotEmpty) {
          expect(sheet.stock, hasLength(1), reason: sheet.number);
          expect(
            sheet.stock.values.single,
            lessThanOrEqualTo(2),
            reason: sheet.number,
          );
          expect(sheet.plates.length, lessThanOrEqualTo(1), reason: sheet.number);
        }
        learned.addAll(lessons);
      }
      expect(learned, containsAll(PuzzleLesson.values));
    },
  );

  test('an alternative fully fitted introduction changes the delivery', () {
    // Each counterbuild spends the whole tray. The insert also has a faster win.
    const alternatives =
        <String, (List<(Cell, int)>, List<(Cell, int)>, MazeEnding, int, int)>{
          'timed-meet-in-the-middle': (
            [(Cell(3, 4), 2)],
            [(Cell(1, 2), 1), (Cell(3, 5), 2)],
            MazeEnding.missedCoincidence,
            12,
            0,
          ),
          'timed-open-beat': ([(Cell(5, 2), 2)], [], MazeEnding.closedShutter, 5, 0),
          'timed-one-beat-later': ([(Cell(3, 3), 1)], [(Cell(7, 2), 2)], MazeEnding.closedShutter, 13, 0),
          'rail-first-ferry': ([(Cell(1, 3), 1)], [], MazeEnding.openEnd, 2, 0),
          'memory-initial-value': ([(Cell(6, 1), 2)], [(Cell(6, 2), 1)], MazeEnding.wrongOutput, 5, 0),
          'memory-saved-bit': ([(Cell(1, 2), 1)], [], MazeEnding.openEnd, 5, 0),
          'memory-change-detector': ([(Cell(6, 2), 3)], [(Cell(3, 1), 1)], MazeEnding.blockedPort, 6, 0),
          'memory-permission': ([(Cell(2, 2), 1)], [(Cell(5, 0), 1)], MazeEnding.blockedPort, 6, 0),
          'memory-either-high': ([(Cell(5, 1), 3)], [], MazeEnding.blockedPort, 5, 0),
          'memory-hex-readout': (
            [(Cell(6, 3), 1)],
            [(Cell(3, 5), 2)],
            MazeEnding.wrongHex,
            15,
            0,
          ),
          'radio-listening-post': (
            [(Cell(8, 0), 1)],
            [(Cell(1, 2), 2), (Cell(10, 2), 2)],
            MazeEnding.lit,
            13,
            5,
          ),
          'radio-within-reach': (
            [(Cell(6, 0), 1)],
            [],
            MazeEnding.radioUnheard,
            10,
            0,
          ),
          'radio-aiming-line': (
            [(Cell(4, 3), 1)],
            [(Cell(1, 3), 1)],
            MazeEnding.radioUnheard,
            5,
            0,
          ),
          'radio-shared-channel': (
            [(Cell(3, 5), 1)],
            [],
            MazeEnding.radioCollision,
            7,
            0,
          ),
          'first-fiber': (
            [(Cell(2, 1), 1)],
            [],
            MazeEnding.lit,
            6,
            3,
          ),
          'token-bend': ([(Cell(0, 1), 1)], [], MazeEnding.lit, 5, 3),
          'quarter-turn': ([(Cell(6, 4), 1)], [], MazeEnding.openEnd, 15, 0),
          'four-ends': (
            [(Cell(2, 1), 1), (Cell(6, 2), 1)],
            [],
            MazeEnding.openEnd,
            20,
            0,
          ),
          'change-bit': (
            [(Cell(3, 1), 1)],
            [],
            MazeEnding.lit,
            9,
            1,
          ),
          'dock-receipt': (
            [(Cell(1, 1), 1), (Cell(6, 1), 1)],
            [],
            MazeEnding.missingReceipt,
            12,
            0,
          ),
          'first-write': (
            [(Cell(2, 1), 2), (Cell(4, 1), 3)],
            [],
            MazeEnding.outputFull,
            24,
            5,
          ),
          'two-arrivals': ([(Cell(1, 1), 4)], [], MazeEnding.outputFull, 5, 3),
          'needle-eye': ([(Cell(3, 1), 1)], [], MazeEnding.lit, 13, 3),
          'archive-receipt': (
            [(Cell(1, 1), 1), (Cell(4, 3), 2)],
            [],
            MazeEnding.missingToken,
            14,
            0,
          ),
          'materials-laser': ([(Cell(3,3),1)], [], MazeEnding.openEnd, 4, 0),
          'materials-detector': (
            [(Cell(9, 3), 1)],
            [(Cell(1, 1), 1)],
            MazeEnding.lit,
            19,
            5,
          ),
          'materials-mirror': ([(Cell(6,1),1)], [], MazeEnding.beamMiss, 6, 0),
          'materials-glassBlock': ([(Cell(5,3),1)], [(Cell(1,3),1)], MazeEnding.lit, 18, 5),
          'materials-glassWedge': ([(Cell(6,3),1)], [(Cell(3,5),2)], MazeEnding.lit, 21, 5),
          'materials-copperScreen': ([(Cell(5,2),1)], [], MazeEnding.wrongReceiver, 11, 0),
          'two-sources': ([(Cell(2, 1), 1)], [], MazeEnding.wrongSink, 4, 0),
          'one-arrow': ([(Cell(0, 1), 4)], [], MazeEnding.lit, 6, 3),
          'next-exit': ([(Cell(2, 2), 1)], [], MazeEnding.wrongReceiver, 9, 0),
          'read-the-bit': ([(Cell(2, 1), 1)], [], MazeEnding.blockedPort, 8, 0),
        };
    final learned = <PuzzleLesson>{};
    for (final sheet in allMazeSheets) {
      final newLessons = PuzzleLesson.forSheet(sheet).difference(learned);
      learned.addAll(newLessons);
      final alternative = alternatives[sheet.progressId];
      if (newLessons.isNotEmpty) {
        expect(alternative, isNotNull, reason: sheet.title);
      }
      if (alternative == null) continue;
      final (fits, junctions, ending, beats, stars) = alternative;
      final tool = sheet.stock.keys.single;
      expect(fits, hasLength(sheet.stock[tool]!));
      final run = fitPieces(sheet, [for (final (p, n) in fits) (tool, p, n)]);
      for (final (p, n) in junctions) {
        for (var i = 0; i < n; i++) {
          expect(run.turnJunction(p), isTrue);
        }
      }
      play(run);
      expect(
        (run.ending, run.beat, run.solutionStars),
        (ending, beats, stars),
        reason: sheet.title,
      );
      final reference = fullRoute(sheet);
      play(reference);
      expect(
        (run.ending, run.beat, run.solutionStars),
        isNot((reference.ending, reference.beat, reference.solutionStars)),
        reason: sheet.title,
      );
    }
  });

  test('a connected fork can spoil a closing delivery', () {
    // Start with the Full Coverage build and change one printed pairing.
    for (final (id, at, turns, ending) in [
      ('rim-circuit', const Cell(1, 1), 1, MazeEnding.missingReceipt),
      ('last-collection', const Cell(1, 2), 1, MazeEnding.wrongOutput),
      ('latch-loop', const Cell(2, 1), 1, MazeEnding.blockedPort),
      ('polarity-loop', const Cell(3, 2), 2, MazeEnding.missingReceipt),
      ('spiral-relay', const Cell(2, 3), 2, MazeEnding.missingToken),
      ('radio-return-band', const Cell(1, 2), 2, MazeEnding.wrongReceiver),
      ('radio-beat-exchange', const Cell(3, 2), 1, MazeEnding.radioCollision),
    ]) {
      final sheet = allMazeSheets.singleWhere((sheet) => sheet.progressId == id);
      final run = fullRoute(sheet);
      for (var i = 0; i < turns; i++) {
        expect(run.turnJunction(at), isTrue);
      }
      play(run);
      expect(run.ending, ending, reason: sheet.title);
    }
  });

  test('Last Broadcast routes the receipt through both radio links', () {
    final sheet = radioLinks.finale;
    for (final route in radioBuilds[sheet.slot - 1]) {
      final run = assembleRoute(sheet, route);
      final calls = <RadioHop>[];
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        calls.addAll(run.radioHops);
      }
      expect(calls, const [
        (from: Cell(12, 4), to: Cell(15, 3), digit: 0),
        (from: Cell(13, 0), to: Cell(16, 2), digit: 0),
      ]);
      expect(run.ending, MazeEnding.recovered);
      expect(run.dockReceipt!.beat, lessThan(run.beat));
    }

    final short = radioBuilds[sheet.slot - 1].singleWhere(
      (r) => r.beats == sheet.parBeats,
    );
    // On the short pairing, a clock on the coverage lead turns the insert
    // on the carrier's passage and sends the wrong bit to the dock.
    final lateClock = assembleRoute(sheet, short);
    expect(lateClock.dropFitting(const Cell(3, 0), const Cell(0, 5)), isTrue);
    play(lateClock);
    expect((lateClock.ending, lateClock.position, lateClock.beat),
        (MazeEnding.wrongDock, const Cell(13, 6), 54));
    expect(lateClock.dockReceipt, isNull);

    // Both shortcuts feed the archive too early at West's printed pairing.
    final early = fitPieces(sheet, short.fits);
    play(early);
    expect(early.ending, MazeEnding.locked);
    expect(early.dockReceipt, isNull);
  });

  test('Receipt Handoff’s coverage route needs the later trip switch', () {
    final sheet = slidingPlates.finale;
    final coverage = railBuilds[sheet.slot - 1].singleWhere((route) => route.stars & 4 != 0);
    final early = assembleRoute(sheet, coverage);
    expect(early.dropFitting(const Cell(15, 8), const Cell(16, 5)), isTrue);
    play(early);
    expect(early.shiftedPlates, {2});
    expect(early.ending, MazeEnding.openEnd);
    expect(early.openJoint, const Cell(13, 7));
    expect(early.dockReceipt, isNull);
  });

  for (final group in mazeGroups) {
    final construction = [
      ...group.construction,
      ...group.sheets.where((sheet) => const {
        'rail-traveling-bend',
        'rail-double-transfer',
        'rail-waiting-ferry',
      }.contains(sheet.progressId)),
    ];
    for (final sheet in construction) {
      test('${sheet.number} needs a player-built passage on each route', () {
        final layouts = <Set<Cell>>[];
        for (final reference in referenceBuilds(sheet)) {
          final stripped = JunctionMaze.fromBuild(reference.build);
          final fiber = {
            for (final at in sheet.cells)
              if (sheet.onPlate(at) &&
                  [BuildTool.straight, BuildTool.elbow, BuildTool.junction]
                      .contains(stripped.fittedToolAt(at)))
                at,
          };
          expect(fiber.length, greaterThanOrEqualTo(2));
          for (final at in fiber) {
            expect(stripped.dropFitting(at, null), isTrue);
          }
          play(stripped);
          expect(stripped.ending!.won, isFalse);
          layouts.add(fiber);
        }
        expect(layouts.skip(1).any((cells) => !setEquals(cells, layouts.first)), isTrue);
      });
    }
    for (final sheet in group.sheets.where((sheet) => sheet.coverageStar)) {
      test('${sheet.number} delivers across every cell of the playing field', () {
        final winner = referenceBuilds(sheet).firstWhere((run) {
          final replay = JunctionMaze.fromBuild(run.build);
          play(replay);
          return replay.solutionStars & 4 != 0;
        });
        final run = JunctionMaze.fromBuild(winner.build);
        final visited = {sheet.source};
        while (run.ending == null && run.beat < 2500) {
          // A collector consumes its arrival. Retain the arriving pulse to
          // count its last movement even when it leaves the live pulse list.
          final arriving = [...run.pulses];
          run.step();
          visited.addAll(arriving.map((pulse) => pulse.position));
          if (run.justLaunched) {
            visited.addAll(run.pulses.map((pulse) => pulse.position));
          }
          for (final flight in run.beamFlights) {
            visited.addAll(beamCells(flight.trace));
          }
          visited.addAll(
            run.radioHops
                .where((hop) => !run.radioCollisions.contains(hop.to))
                .map((hop) => hop.to),
          );
        }
        expect(run.ending?.won, isTrue);
        expect(visited, {
          for (var y = 0; y < sheet.height; y++)
            for (var x = 0; x < sheet.width; x++)
              if (!sheet.coverageVoids.contains(Cell(x, y))) Cell(x, y),
        });
        expect(run.solutionStars & 4, 4);
      });
    }

    if (group.number >= 6) continue;

    test(
      'both the plate and the insert must turn on the timed reference for ${group.finale.title}',
      () {
        final sheet = group.finale;
        final build = sheet.progressId == 'last-collection'
            ? assemble(29, routes[29]!.firstWhere((route) => route.beats == sheet.parBeats)).build
            : fullRoute(sheet).build;
        expect(sheet.plates.where((p) => p.rotates), hasLength(1));
        expect(sheet.rotors, hasLength(1));
        for (final target in sheet.clockTargets) {
          final run = JunctionMaze.fromBuild(build);
          final bearing = run.rotations[target];
          while (run.ending == null && run.beat < 2500) {
            run.step();
            run.rotations[target] = bearing;
          }
          expect(run.ending, isNotNull);
          expect(
            run.ending!.won,
            isFalse,
            reason: 'Held ${sheet.targetMark(target)}',
          );
        }
      },
    );

    test(
      'Group ${group.number} finale needs every earlier tray tool',
      () {
        final finale = group.finale;
        final run = fullRoute(finale);
        final taught = {
          for (final sheet in allMazeSheets.takeWhile(
            (sheet) => sheet != finale,
          ))
            ...sheet.stock.keys,
        };
        final fits = switch (finale.group) {
          1 => routes[finale.slot]!.first.fits,
          2 => branchBuilds[finale.slot - 1].first,
          3 => coverageRoute(finale).fits,
          4 => memoryBuilds[finale.slot - 1].first.fits,
          5 => railBuilds[finale.slot - 1].first.fits,
          _ => throw StateError('Missing finale build for group ${finale.group}'),
        };
        expect(fits.map((f) => f.$1).toSet(), taught);
        for (final tool in taught) {
          final miss = JunctionMaze.fromBuild(run.build);
          for (final (part, cell, _) in fits) {
            if (part == tool) expect(miss.dropFitting(cell, null), isTrue);
          }
          play(miss);
          expect(
            miss.ending?.won,
            isFalse,
            reason: '${finale.title} without ${tool.label}',
          );
        }
      },
    );
  }
}
