import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/material_builds.dart';
import 'support/maze_replay.dart';

void main() {
  test('Final Exposure pairs the sampled bit with the correct receipt', () {
    final sheet = materialsLab.finale;
    const upper = Cell(7, 3), lower = Cell(6, 4), gate = Cell(9, 3);
    const shutter = Cell(2, 4);
    for (final (index, route) in materialBuilds.last.indexed) {
      final run = assembleRoute(sheet, route);
      final samples = <(Cell?, int)>[];
      final radioBits = <(Cell, Cell, int)>[];
      while (run.ending == null && run.beat < route.beats) {
        run.step();
        for (final flight in run.beamFlights) {
          samples.add((flight.trace.detector, flight.pulse.digit));
        }
        for (final hop in run.radioHops) {
          radioBits.add((hop.from, hop.to, hop.digit));
        }
        if (index == 1 && run.beat == 51) expect(run.gateReading(gate), '1 ·');
        if (index == 1 && run.beat == 63) {
          expect((run.position, run.digit), (gate, 1));
        }
      }
      expect(samples, [index == 0 ? (lower, 1) : (upper, 0)]);
      expect(
        radioBits,
        index == 0 ? isEmpty : [(const Cell(0, 5), const Cell(3, 5), 0)],
      );
      expect(run.dockReceipt, (beat: index == 0 ? 9 : 78, token: index != 0));
      expect(
        run.ending,
        index == 0 ? MazeEnding.recovered : MazeEnding.escorted,
      );

      final mistimed = assembleRoute(sheet, route);
      expect(mistimed.fit(shutter, BuildTool.shutter), isTrue);
      play(mistimed);
      expect(
        (mistimed.ending, mistimed.position, mistimed.beat),
        (MazeEnding.closedShutter, shutter, index == 0 ? 11 : 80),
      );
    }

    final wrongOperand = assembleRoute(sheet, materialBuilds.last.last);
    expect(wrongOperand.dropFitting(const Cell(5, 5), null), isTrue);
    play(wrongOperand);
    expect(
      (wrongOperand.ending, wrongOperand.beat, wrongOperand.dockReceipt),
      (MazeEnding.locked, 86, null),
    );
  });

  test('the glass and its outline stay in one cell at either tilt', () {
    for (final tool in [BuildTool.glassBlock, BuildTool.glassWedge]) {
      for (final tilt in [0, 1]) {
        for (final corner in materialFace(tool, tilt)) {
          expect(corner.dx.abs() + .03, lessThan(.5));
          expect(corner.dy.abs() + .03, lessThan(.5));
        }
      }
    }
  });
  test('beam coverage counts crossed cells and skips corner-only contact', () {
    Set<Cell> hits(List<Offset> points) =>
        beamCells((points: points, detector: null)).toSet();
    expect(hits([Offset.zero, const Offset(2, 2)]), {
      const Cell(0, 0),
      const Cell(1, 1),
      const Cell(2, 2),
    });
    expect(hits([const Offset(2, 2), const Offset(0, 2), Offset.zero]), {
      const Cell(2, 2),
      const Cell(1, 2),
      const Cell(0, 2),
      const Cell(0, 1),
      const Cell(0, 0),
    });
  });
  for (final (index, sheet) in materialsLab.sheets.indexed) {
    test('${sheet.number} delivers its par and alternate routes', () {
      for (final route in materialBuilds[index]) {
        final run = assembleRoute(sheet, route);
        play(run);
        expect(
          (run.ending?.won, run.beat, run.solutionStars),
          (true, route.beats, route.stars),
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
      while (!run.pulses.single.emitting) {
        expect(run.ending, isNull);
        run.step();
      }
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
      final sheet = materialsLab.sheets[5];
      final empty = JunctionMaze(sheet: sheet);
      play(empty);
      expect(empty.ending, MazeEnding.radioCollision);
      for (final (i, route) in materialBuilds[5].indexed) {
        final run = assembleRoute(sheet, route);
        while (run.radioHops.isEmpty && run.ending == null) {
          run.step();
        }
        expect(run.radioHops.single.digit, i == 0 ? 1 : 0);
      }
      final mismatch = assembleRoute(sheet, materialBuilds[5].first);
      mismatch.turnJunction(const Cell(8, 3));
      play(mismatch);
      expect(mismatch.ending, MazeEnding.wrongReceiver);
    },
  );
  test('swapping the launch digits in Differential loses the dock receipt', () {
    final sheet = materialsLab.sheets[10];
    for (final (i, route) in materialBuilds[10].indexed) {
      final crossed = assembleRoute(sheet, route);
      final fork = const Cell(2, 1);
      final other = assembleRoute(sheet, materialBuilds[10][1 - i]);
      while (crossed.junctionSetting(fork) != other.junctionSetting(fork)) {
        expect(crossed.turnJunction(fork), isTrue);
      }
      play(crossed);
      expect(crossed.dockReceipt, isNull);
      expect(
        (crossed.ending, crossed.beat),
        (MazeEnding.missingReceipt, i == 0 ? 19 : 21),
      );
    }
  });
  test('First to Air needs the mirror on the selected laser path', () {
    final sheet = materialsLab.sheets[14];
    for (final (i, route) in materialBuilds[14].indexed) {
      final crossed = assembleRoute(sheet, route);
      final mirror = route.fits
          .singleWhere((fit) => fit.$1 == BuildTool.mirror)
          .$2;
      expect(crossed.fit(mirror, BuildTool.mirror), isTrue);
      play(crossed);
      expect(
        (crossed.ending, crossed.beat),
        (MazeEnding.wrongOutput, i == 0 ? 23 : 21),
      );
    }
  });
  test('Witness Glass lets a different carrier register the receipt', () {
    final sheet = materialsLab.sheets[15];
    for (final (i, route) in materialBuilds[15].indexed) {
      final run = assembleRoute(sheet, route);
      play(run);
      expect(run.dockReceipt, (beat: i == 0 ? 9 : 23, token: i != 0));
      expect(run.ending, i == 0 ? MazeEnding.recovered : MazeEnding.escorted);
    }
  });
  test(
    'both glass faces shift a parallel ray or deflect it toward the wedge base',
    () {
      for (final i in [3, 4]) {
        for (final (j, route) in materialBuilds[i].indexed) {
          final run = assembleRoute(materialsLab.sheets[i], route);
          final ray = run.traceBeam(
            i == 3 ? const Cell(3, 3) : const Cell(4, 3),
          );
          expect(ray.detector?.y, (i == 3) == (j == 0) ? 4 : 2);
          expect(ray.points.length, 4);
          final exit = ray.points.last - ray.points[2];
          if (i == 3) {
            expect(exit.dy, closeTo(0, 1e-8));
            play(run);
            expect(run.turns, j == 0 ? 0 : 1);
          } else {
            expect(exit.dy.sign, j == 0 ? -1 : 1);
          }
        }
      }
    },
  );
}
