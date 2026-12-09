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
          while (run.ending == null && run.beat < 20) {
            run.step();
            if (run.activatedFittings.any(
              (at) => run.readerAt(at)?.part == FiberPart.shutter,
            )) {
              admissions.add(run.beat);
            }
          }
          expect(admissions, [
            (index == 0 ? [5, 6] : [8, 12])[routeIndex],
          ]);
          expect(
            (run.ending, run.beat, run.solutionStars),
            (MazeEnding.lit, route.beats, route.stars),
          );
          expect(run.collectedTokens.length, routeIndex);
        }
      },
    );
  }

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
