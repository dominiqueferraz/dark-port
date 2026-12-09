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
          final stopped = Set.of(run.shiftedPlates);
          for (final (tool, position, _) in route.fits) {
            if (tool != BuildTool.tripSwitch) continue;
            final missing = JunctionMaze.fromBuild(run.build);
            expect(missing.dropFitting(position, null), isTrue);
            play(missing);
            expect(
              missing.ending?.won,
              isFalse,
              reason: 'Missing switch at $position',
            );
          }

          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.shiftedPlates, isEmpty);
          for (final (tool, position, _) in route.fits) {
            expect(rewind.fittedToolAt(position), tool);
          }
          play(rewind);
          expect(rewind.shiftedPlates, stopped);
          expect(
            (rewind.beat, rewind.solutionStars),
            (route.beats, route.stars),
          );
        }
      },
    );
  }

  test('an occupied plate stops the run in either pulse order', () {
    for (final reverse in [false, true]) {
      final run = assembleRoute(
        slidingPlates.sheets.first,
        railBuilds.first.first,
      );
      final signal = MazePulse(const Cell(6, 3), 0, 0);
      final cargo = MazePulse(const Cell(3, 3), 0, 1)..tokens = 1;
      run.pulses = reverse ? [signal, cargo] : [cargo, signal];
      run.step();
      expect(run.ending, MazeEnding.occupiedPlate);
      expect(run.shiftedPlates, isEmpty);
      expect(
        (cargo.position, cargo.digit, cargo.tokens),
        (const Cell(4, 3), 1, 1),
      );
    }
  });

  test('two simultaneous requests move an empty plate once', () {
    final run = assembleRoute(
      slidingPlates.sheets.first,
      railBuilds.first.first,
    );
    run.pulses = [
      MazePulse(const Cell(6, 3), 0, 1),
      MazePulse(const Cell(8, 3), 2, 0),
    ];
    run.step();
    expect(run.ending, isNull);
    expect(run.shiftedPlates, {0});
    expect(run.pulses.map((p) => p.position), everyElement(const Cell(7, 3)));
  });

  test('a pulse can clear the rim on the switching beat', () {
    final run = assembleRoute(
      slidingPlates.sheets.first,
      railBuilds.first.first,
    );
    final cargo = MazePulse(const Cell(5, 3), 0, 1);
    run.pulses = [cargo, MazePulse(const Cell(8, 3), 2, 0)];
    run.step();
    expect(run.ending, isNull);
    expect(run.shiftedPlates, {0});
    expect(cargo.position, const Cell(6, 3));
  });

  test(
    'Call Ahead needs both the empty slide and the independent insert turn',
    () {
      final sheet = slidingPlates.sheets[3];
      final route = railBuilds[3].first;
      final run = assembleRoute(sheet, route);
      final axle = sheet.rotors.single;
      final bearing = sheet.plates.length;
      final start = run.worldCell(axle.center, axle.plate);
      while (run.shiftedPlates.isEmpty && run.ending == null) {
        run.step();
      }
      expect(
        run.worldCell(axle.center, axle.plate),
        start + sheet.plates.single.railOffset!,
      );
      expect(run.rotations[bearing], axle.openingTurns);
      play(run);
      expect(run.rotations[bearing], axle.openingTurns + 1);
      expect(run.ending, MazeEnding.lit);
      for (final (tool, at, _) in route.fits.where(
        (f) => f.$1 != BuildTool.junction,
      )) {
        final missing = JunctionMaze.fromBuild(run.build);
        expect(missing.dropFitting(at, null), isTrue);
        play(missing);
        expect(missing.ending?.won, isFalse, reason: tool.name);
      }
    },
  );
}
