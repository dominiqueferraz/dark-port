import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/timed_builds.dart';

void main() {
  for (final (index, sheet) in timedPassages.sheets.indexed) {
    test(
      '${sheet.number} admits both reference builds on their shutter beats',
      () {
        for (final (routeIndex, route) in timedBuilds[index].indexed) {
          final run = assembleRoute(sheet, route);
          final admissions = <int>[];
          while (run.ending == null && run.beat <= route.beats) {
            run.step();
            if (run.activatedFittings.any(
              (at) => run.readerAt(at)?.part == FiberPart.shutter,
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
          ];
          expect(admissions, shutterBeats[index][routeIndex]);
          expect(
            (run.ending, run.beat, run.solutionStars),
            (MazeEnding.lit, route.beats, route.stars),
          );
          expect(run.collectedTokens.length, routeIndex);
        }
      },
    );
  }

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
        expect(run.fit(const Cell(5, 4), BuildTool.delayCoil), isTrue);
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

  test('opposing pulses spend one extra beat each in the same coil', () {
    const coil = Cell(5, 2);
    final run = assembleRoute(timedPassages.sheets[1], timedBuilds[1].first);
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
