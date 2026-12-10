import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/material_builds.dart';
import 'support/maze_replay.dart';

void main() {
  for (final (index, sheet) in materialsLab.sheets.indexed) {
    test('${sheet.number} has distinct short and token routes', () {
      for (final route in materialBuilds[index]) {
        final run = assembleRoute(sheet, route);
        play(run);
        expect(
          (run.ending, run.beat, run.solutionStars),
          (MazeEnding.lit, route.beats, route.stars),
        );
      }
      final empty = JunctionMaze(sheet: sheet);
      play(empty);
      expect(empty.ending!.won, isFalse);
    });
  }
  test(
    'the detector emits a zero onto fiber on the beat after the laser fires',
    () {
      final run = assembleRoute(
        materialsLab.sheets[1],
        materialBuilds[1].first,
      );
      run.step();
      run.step();
      expect(
        (run.position, run.digit, run.pulses.single.emitting),
        (const Cell(2, 3), 0, true),
      );
      run.step();
      expect((run.position, run.digit), (const Cell(5, 3), 0));
      expect(run.beamFlights.single.trace.detector, run.position);
      run.step();
      expect((run.position, run.digit), (const Cell(5, 2), 0));
    },
  );
  test(
    'a bare radio path collides, a screened path decodes the other digit',
    () {
      final sheet = materialsLab.sheets.last;
      final empty = JunctionMaze(sheet: sheet);
      play(empty);
      expect(empty.ending, MazeEnding.radioCollision);
      for (final (i, route) in materialBuilds.last.indexed) {
        final run = assembleRoute(sheet, route);
        while (run.radioHops.isEmpty && run.ending == null) {
          run.step();
        }
        expect(run.radioHops.single.digit, i == 0 ? 1 : 0);
      }
      final mismatch = assembleRoute(sheet, materialBuilds.last.first);
      mismatch.turnJunction(const Cell(8, 3));
      play(mismatch);
      expect(mismatch.ending, MazeEnding.wrongReceiver);
    },
  );
  test(
    'both glass faces shift a parallel ray or deflect it toward the wedge base',
    () {
      for (final i in [3, 4]) {
        for (final (j, route) in materialBuilds[i].indexed) {
          final run = assembleRoute(materialsLab.sheets[i], route);
          final ray = run.traceBeam(const Cell(2, 3));
          expect(ray.detector?.y, j == 0 ? 2 : 4);
          expect(ray.points.length, 4);
          final exit = ray.points.last - ray.points[2];
          if (i == 3) {
            expect(exit.dy, closeTo(0, 1e-8));
            play(run);
            expect(run.turns, j == 0 ? 1 : 0);
          } else {
            expect(exit.dy.sign, j == 0 ? -1 : 1);
          }
        }
      }
    },
  );
}
