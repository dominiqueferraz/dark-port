import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/timed_builds.dart';

void main() {
  for (final (index, sheet) in timedPassages.sheets.take(6).indexed) {
    test(
      '${sheet.number} admits both reference builds on their shutter beats',
      () {
        for (final (routeIndex, route) in timedBuilds[index].indexed) {
          final run = assembleRoute(sheet, route);
          final admissions = <int>[];
          while (run.ending == null && run.beat <= route.beats) {
            run.step();
            if (run.activatedFittings.any(
              (at) =>
                  (run.build.readers[at] ?? sheet.fixedReaders[at])?.part ==
                  FiberPart.shutter,
            )) {
              admissions.add(run.beat);
            }
          }
          const shutterBeats = [
            [
              [5],
              [6],
            ],
            [
              [8],
              [12],
            ],
            [
              [3, 10],
              [3, 28],
            ],
            [
              [14],
              [22],
            ],
            [
              [20],
              [24],
            ],
            [
              [12, 15, 19],
              [14, 15, 22],
            ],
          ];
          expect(admissions, shutterBeats[index][routeIndex]);
          expect(
            (run.ending, run.beat, run.solutionStars),
            (
              sheet.outputTarget.isEmpty
                  ? MazeEnding.lit
                  : MazeEnding.outputFull,
              route.beats,
              route.stars,
            ),
          );
          expect(run.collectedTokens.length, routeIndex);
        }
      },
    );
  }

  test('SYNC consumes only one 1 per inlet in a beat and combines tokens', () {
    final sheet = timedPassages.sheets[3];
    const gate = Cell(7, 6);
    MazePulse rear(int digit) =>
        MazePulse(const Cell(6, 6), 0, digit)..tokens = 2;
    MazePulse side(int digit) =>
        MazePulse(const Cell(7, 5), 1, digit)..tokens = 1;

    for (final (inputs, reading, emits) in [
      ([rear(1), side(1)], '1 1', true),
      ([side(1), rear(1)], '1 1', true),
      ([rear(1), side(0)], '1 0', false),
      ([rear(0), side(1)], '0 1', false),
      ([rear(1), side(1), rear(1)], '× 1', false),
      ([side(1), side(1)], '· ×', false),
    ]) {
      final run = JunctionMaze(sheet: sheet)..pulses = inputs;
      run.step();
      expect(run.gateReading(gate), reading);
      if (emits) {
        final bit = run.pulses.single;
        expect(
          (bit.position, bit.heading, bit.digit, bit.tokens),
          (gate, 0, 1, 3),
        );
        run.step();
        expect(run.gateReading(gate), '· ·');
      } else {
        expect(run.pulses, isEmpty);
        expect(run.ending, MazeEnding.missedCoincidence);
      }
      expect(JunctionMaze.fromBuild(run.build).gateReading(gate), '· ·');
    }
  });

  test(
    'Meet in the Middle swaps the original inlet and expires early arrivals',
    () {
      final sheet = timedPassages.sheets[3];
      const gate = Cell(7, 6);
      for (final (index, route) in timedBuilds[3].indexed) {
        final run = assembleRoute(sheet, route);
        final original = run.pulses.single;
        final meet = index == 0 ? 12 : 20;
        while (run.beat < meet - 1 && run.ending == null) {
          run.step();
        }
        expect((
          original.heading,
          original.tokens,
        ), index == 0 ? (1, 0) : (0, 1));
        run.step();
        expect(run.gateReading(gate), '1 1');
        expect(
          (run.pulses.single.position, run.pulses.single.tokens),
          (gate, index),
        );

        final early = assembleRoute(sheet, route);
        expect(early.turnJunction(const Cell(3, 5)), isTrue);
        expect(early.turnJunction(const Cell(3, 5)), isTrue);
        while (early.beat < meet - 1 && early.ending == null) {
          early.step();
        }
        expect(early.gateReading(gate), '1 ·');
        early.step();
        expect(
          (early.ending, early.gateReading(gate)),
          (MazeEnding.missedCoincidence, '· 1'),
        );
      }
    },
  );

  test(
    'Catch Up moves the empty deck one beat before entry on either route',
    () {
      final sheet = timedPassages.sheets[4];
      for (final (index, route) in timedBuilds[4].indexed) {
        final run = assembleRoute(sheet, route);
        final carrier = run.pulses.single;
        final slide = index == 0 ? 7 : 10;
        while (run.beat < slide && run.ending == null) {
          run.step();
        }
        expect(run.trippedPlates, {0});
        expect(run.shiftedPlates, {0});
        expect(carrier.position, const Cell(6, 2));
        run.step();
        expect(carrier.position, const Cell(7, 2));
      }
      final early = assembleRoute(sheet, timedBuilds[4].first);
      expect(early.dropFitting(const Cell(5, 2), null), isTrue);
      play(early);
      expect(
        (early.beat, early.ending, early.openJoint),
        (6, MazeEnding.openEnd, const Cell(7, 2)),
      );

      final lateWrite = assembleRoute(sheet, timedBuilds[4].last);
      expect(
        lateWrite.dropFitting(const Cell(13, 7), const Cell(3, 2)),
        isTrue,
      );
      while (lateWrite.beat < 6 && lateWrite.ending == null) {
        lateWrite.step();
      }
      expect(lateWrite.registerBit, 1);
      expect(
        lateWrite.pulses
            .singleWhere((p) => p.position == const Cell(0, 4))
            .digit,
        0,
      );

      final earlyExit = assembleRoute(sheet, timedBuilds[4].last);
      expect(earlyExit.dropFitting(const Cell(13, 7), null), isTrue);
      play(earlyExit);
      expect(
        (earlyExit.beat, earlyExit.ending),
        (23, MazeEnding.closedShutter),
      );
    },
  );

  test('Clear Air reverses the calls while OUT still records 0 then 1', () {
    final sheet = timedPassages.sheets[5];
    for (final (index, route) in timedBuilds[5].indexed) {
      final run = assembleRoute(sheet, route);
      final heard = <(int, int)>[], written = <(int, int)>[];
      final crossings = <(int, int, bool)>[];
      while (run.ending == null && run.beat <= route.beats) {
        final filled = run.outputFilled;
        final arrivals = [...run.pulses];
        run.step();
        for (final hop in run.radioHops) {
          expect(run.radioCollisions, isEmpty);
          heard.add((run.beat, hop.digit));
          expect(run.pulses.singleWhere((p) => p.position == hop.to).tokens, 0);
        }
        if (run.activatedFittings.contains(const Cell(14, 3))) {
          final at = run.fittingPosition(const Cell(14, 3));
          crossings.add((
            run.beat,
            arrivals.singleWhere((p) => p.position == at).digit,
            run.shiftedPlates.contains(0),
          ));
        }
        if (run.outputFilled > filled) {
          written.add((
            run.beat,
            arrivals.singleWhere((p) => p.position == const Cell(17, 3)).digit,
          ));
        }
      }
      expect(heard, index == 0 ? [(9, 1), (10, 0)] : [(9, 0), (12, 1)]);
      expect(written, index == 0 ? [(18, 0), (26, 1)] : [(17, 0), (29, 1)]);
      expect(
        crossings,
        index == 0
            ? [(15, 0, false), (19, 1, true)]
            : [(14, 0, false), (22, 1, true)],
      );
    }
    final collision = assembleRoute(sheet, timedBuilds[5].first);
    expect(collision.dropFitting(const Cell(4, 0), null), isTrue);
    play(collision);
    expect((collision.ending, collision.beat), (MazeEnding.radioCollision, 9));
    expect(collision.radioCollisions, {const Cell(9, 3)});
  });

  test(
    'Two Shutters changes which side the carrier leaves on the clock beat',
    () {
      final sheet = timedPassages.sheets[2];
      for (final (index, route) in timedBuilds[2].indexed) {
        final run = assembleRoute(sheet, route);
        final carrier = run.pulses.single;
        final clockBeat = index == 0 ? 6 : 7;
        while (run.ending == null && run.beat < clockBeat - 1) {
          run.step();
        }
        if (index == 0) {
          expect(
            (carrier.position, carrier.heldInCoil),
            (const Cell(6, 3), true),
          );
        } else {
          expect(
            (carrier.position, carrier.heldInCoil),
            (const Cell(7, 3), false),
          );
        }
        run.step();
        expect(run.clockReads.single.turn, 1);
        expect(run.turns, 1);
        expect((
          carrier.position,
          carrier.heading,
        ), index == 0 ? (const Cell(7, 2), 1) : (const Cell(8, 3), 0));
        run.step();
        expect(
          carrier.position,
          index == 0 ? const Cell(7, 3) : const Cell(9, 3),
        );
        play(run);
        expect(carrier.tokens, index);
      }
    },
  );

  test('Two Shutters stops a mistimed pulse at each of its three checks', () {
    final sheet = timedPassages.sheets[2];
    // Delaying both branches makes the carrier late at the entrance shutter.
    final earlyCoil = fitPieces(sheet, [
      (BuildTool.delayCoil, const Cell(2, 3), 1),
    ]);
    play(earlyCoil);
    expect(
      (earlyCoil.ending, earlyCoil.beat, earlyCoil.position),
      (MazeEnding.closedShutter, 4, const Cell(4, 3)),
    );

    // With neither pulse held, the plate closes its east passage under the bit.
    final noCoil = JunctionMaze(sheet: sheet);
    play(noCoil);
    expect(
      (noCoil.ending, noCoil.turns, noCoil.openJoint),
      (MazeEnding.openEnd, 1, const Cell(8, 3)),
    );

    // The clock now fires in time for the outer route, but its bypass skips
    // the printed coil. The bit crosses the turned plate and reaches H7 on odd.
    final bypass = fitPieces(sheet, timedBuilds[2].last.fits);
    play(bypass);
    expect(
      (bypass.ending, bypass.beat, bypass.position),
      (MazeEnding.closedShutter, 21, const Cell(7, 6)),
    );
  });

  test('each route rejects a one-beat mismatch at its shutter', () {
    for (final (i, route) in timedBuilds.first.indexed) {
      final run = assembleRoute(timedPassages.sheets.first, route);
      final shutter = route.fits.single.$2;
      expect(run.fit(shutter, BuildTool.shutter), isTrue);
      play(run);
      expect(
        (run.ending, run.position, run.beat),
        (MazeEnding.closedShutter, shutter, [5, 6][i]),
      );
    }
    for (final (i, route) in timedBuilds[1].indexed) {
      final run = assembleRoute(timedPassages.sheets[1], route);
      if (i == 0) {
        expect(run.dropFitting(const Cell(5, 2), null), isTrue);
      } else {
        expect(run.fit(const Cell(3, 3), BuildTool.delayCoil), isTrue);
      }
      play(run);
      expect(
        (run.ending, run.position, run.beat),
        (MazeEnding.closedShutter, const Cell(3, 1), [7, 13][i]),
      );
    }
  });

  test(
    'a moved shutter retains its setting and rewind restarts at beat zero',
    () {
      final sheet = timedPassages.sheets.first;
      final run = assembleRoute(sheet, timedBuilds.first.last);
      const upper = Cell(4, 0), direct = Cell(5, 2);
      expect(run.dropFitting(upper, direct), isTrue);
      expect(run.readerAt(direct)!.opensOnOdd, isFalse);
      run.turnJunction(const Cell(2, 2));
      run.turnJunction(const Cell(2, 2));
      play(run);
      expect(
        (run.ending, run.beat, run.position),
        (MazeEnding.closedShutter, 5, direct),
      );
      final rewind = JunctionMaze.fromBuild(run.build);
      expect((rewind.beat, rewind.readerAt(direct)!.opensOnOdd), (0, false));
      expect(rewind.fit(direct, BuildTool.shutter), isTrue);
      play(rewind);
      expect((rewind.ending, rewind.beat), (MazeEnding.lit, 8));
    },
  );

  test(
    'One Beat Later clocks open the short passage before its first write',
    () {
      final sheet = timedPassages.sheets[1];
      for (final (index, route) in timedBuilds[1].indexed) {
        final run = assembleRoute(sheet, route);
        final writes = <(int, int, int)>[];
        final held = <Cell>[];
        while (run.ending == null && run.beat < 15) {
          final arriving = [...run.pulses];
          run.step();
          if (run.beat == 2) {
            expect((run.clockReads.single.input, run.rotations.first), (1, 1));
          }
          for (final pulse in arriving) {
            if (pulse.heldInCoil) held.add(pulse.position);
            if (pulse.position == const Cell(3, 0)) {
              writes.add((run.beat, pulse.incoming!, pulse.digit));
            }
          }
        }
        expect(held, [index == 0 ? const Cell(5, 2) : const Cell(4, 4)]);
        expect(writes, [(8, 2, 1), (route.beats, 3, 1)]);
      }
    },
  );

  test('opposing pulses spend one extra beat each in the same coil', () {
    const coil = Cell(5, 2);
    final run = assembleRoute(timedPassages.sheets[1], timedBuilds[1].first);
    // Open the clocked passage before introducing the two test pulses.
    run.step();
    run.step();
    run.step();
    final left = MazePulse(const Cell(4, 2), 0, 0)..tokens = 2;
    final right = MazePulse(const Cell(6, 2), 2, 1)..tokens = 1;
    run.pulses = [left, right];
    run.step();
    expect(run.activatedFittings, contains(coil));
    for (final p in run.pulses) {
      expect((p.position, p.heldInCoil), (coil, true));
    }
    final rewind = JunctionMaze.fromBuild(run.build);
    expect(rewind.pulses.single.heldInCoil, isFalse);
    expect(rewind.fittedToolAt(coil), BuildTool.delayCoil);
    run.step();
    expect(run.activatedFittings, isEmpty);
    expect(run.pulses.map((p) => (p.position, p.heldInCoil)), [
      (coil, false),
      (coil, false),
    ]);
    run.step();
    expect((left.position, left.digit, left.tokens), (const Cell(6, 2), 0, 2));
    expect(
      (right.position, right.digit, right.tokens),
      (const Cell(4, 2), 1, 1),
    );
  });

  test('an odd-length lap reaches the shutter on its closed beat', () {
    const shutter = Cell(2, 1);
    final sheet = MazeSheet(
      group: 6,
      slot: 1,
      title: 'Loop',
      progressId: 'test-loop',
      objective: '',
      routeGoal: MazeRouteGoal.shortPassage,
      parBeats: 12,
      initialTool: BuildTool.delayCoil,
      stock: const {},
      width: 3,
      height: 3,
      source: const Cell(0, 0),
      west: const MazePlate.field(),
      outside: {
        Cell(0, 0): [(a: 1, b: 0)],
        Cell(1, 0): [(a: 2, b: 0)],
        Cell(2, 0): [(a: 2, b: 1)],
        shutter: [(a: 3, b: 1)],
        Cell(2, 2): [(a: 3, b: 2)],
        Cell(1, 2): [(a: 0, b: 2)],
        Cell(0, 2): [(a: 0, b: 3)],
        Cell(0, 1): [(a: 1, b: 3)],
      },
      fixtures: const [
        FiberReceiver(shutter, 1, FiberPart.shutter),
        FiberReceiver(Cell(1, 2), 2, FiberPart.delayCoil),
      ],
    );
    final run = JunctionMaze(sheet: sheet);
    play(run);
    expect(
      (run.ending, run.beat, run.position),
      (MazeEnding.closedShutter, 12, shutter),
    );
  });
}
