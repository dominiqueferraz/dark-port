import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/rail_builds.dart';

void main() {
  for (final (index, sheet) in slidingPlates.sheets.indexed) {
    test(
      '${sheet.number} replays both berths and keeps the build on Rewind',
      () {
        for (final route in railBuilds[index]) {
          final run = assembleRoute(sheet, route);
          play(run);
          expect(run.ending?.won, isTrue);
          expect((run.beat, run.solutionStars), (route.beats, route.stars));
          expect(run.shiftedPlates.contains(0), index == 0);
          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.shiftedPlates, isEmpty);
          expect(
            rewind.fittedToolAt(route.fits.single.$2),
            BuildTool.tripSwitch,
          );
          play(rewind);
          expect(
            (rewind.beat, rewind.solutionStars),
            (route.beats, route.stars),
          );
        }
      },
    );
  }

  test('same-beat arrivals trigger one slide after all pulses advance', () {
    for (final reverse in [false, true]) {
      final run = assembleRoute(
        slidingPlates.sheets.first,
        railBuilds.first.first,
      );
      final east = MazePulse(const Cell(3, 1), 0, 1)..tokens = 1;
      final west = MazePulse(const Cell(5, 1), 2, 0);
      final outside = MazePulse(const Cell(1, 1), 0, 1);
      run.pulses = reverse ? [outside, west, east] : [east, west, outside];
      run.step();
      expect(run.shiftedPlates, {0});
      expect(
        (east.position, east.digit, east.heading, east.tokens),
        (const Cell(4, 5), 1, 0, 1),
      );
      expect(
        (west.position, west.digit, west.heading),
        (const Cell(4, 5), 0, 2),
      );
      expect(outside.position, const Cell(2, 1));
    }
  });

  test('the switch rides the plate and trips on the returning 0', () {
    final run = assembleRoute(slidingPlates.sheets[1], railBuilds[1].first);
    final trips = <(int, Cell, int)>[];
    while (run.ending == null && run.beat < 30) {
      run.step();
      if (run.trippedPlates.isEmpty) continue;
      trips.add((run.digit, run.position, run.heading));
      expect(run.readerAt(run.position)?.part, FiberPart.tripSwitch);
      final other = run.position.y == 1 ? const Cell(4, 5) : const Cell(4, 1);
      expect(run.readerAt(other), isNull);
      expect(run.lanesAt(other), isNull);
    }
    expect(trips, [(1, const Cell(4, 5), 0), (0, const Cell(4, 1), 2)]);
  });
}
