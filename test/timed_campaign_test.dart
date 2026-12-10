import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/timed_builds.dart';

void main() {
  for (final sheet in timedPassages.sheets.skip(6)) {
    test('${sheet.number} replays the documented timing routes', () {
      final routes = timedBuilds[sheet.slot - 1];
      var awards = 0;
      for (final route in routes) {
        final run = assembleRoute(sheet, route);
        final timedParts = <FiberPart>{};
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          for (final cell in run.activatedFittings) {
            final part =
                (run.build.readers[cell] ?? sheet.fixedReaders[cell])?.part;
            if (part != null) timedParts.add(part);
          }
        }
        expect(
          timedParts.intersection({
            FiberPart.shutter,
            FiberPart.delayCoil,
            FiberPart.coincidence,
          }),
          isNotEmpty,
        );
        expect(
          (run.ending?.won, run.beat, run.solutionStars),
          (true, route.beats, route.stars),
        );
        awards |= run.solutionStars;
      }
      expect(awards, sheet.allStars);
    });
  }

  test(
    'Two Ways Home loses the early radio arrival before its token partner',
    () {
      final sheet = timedPassages.sheets.singleWhere(
        (s) => s.progressId == 'timed-two-ways-home',
      );
      final run = assembleRoute(sheet, timedBuilds[sheet.slot - 1].last);
      expect(run.dropFitting(const Cell(8, 2), null), isTrue);
      while (run.ending == null && run.beat < 14) {
        run.step();
      }
      expect(run.gateReading(const Cell(10, 4)), '· 1');
      expect(run.pulses.single.tokens, 1);
      run.step();
      expect(
        (run.ending, run.gateReading(const Cell(10, 4))),
        (MazeEnding.missedCoincidence, '1 ·'),
      );
    },
  );

  test('Late Transfer delays the command or the carrier at the same rim', () {
    final sheet = timedPassages.sheets[7];
    for (final (index, route) in timedBuilds[7].indexed) {
      final run = assembleRoute(sheet, route);
      expect(run.dropFitting(route.fits.single.$2, null), isTrue);
      play(run);
      expect(
        run.ending,
        index == 0 ? MazeEnding.openEnd : MazeEnding.occupiedPlate,
      );
    }
  });

  test(
    'Second Through reverses the order of the calls at the same shutter',
    () {
      final sheet = timedPassages.sheets.firstWhere(
        (s) => s.progressId == 'timed-second-through',
      );
      for (final (i, route) in timedBuilds[sheet.slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final original = run.pulses.single;
        final calls = <(int, bool, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          for (final p in run.pulses.where(
            (p) => p.position == const Cell(5, 5),
          )) {
            calls.add((run.beat, identical(p, original), p.tokens));
          }
        }
        expect(
          calls,
          i == 0
              ? [(8, true, 0), (10, false, 0)]
              : [(9, false, 0), (13, true, 1)],
        );
      }
      final miss = assembleRoute(sheet, timedBuilds[sheet.slot - 1].first);
      expect(miss.dropFitting(const Cell(3, 4), null), isTrue);
      play(miss);
      expect(
        (miss.ending, miss.beat, miss.position),
        (MazeEnding.closedShutter, 9, const Cell(5, 5)),
      );
    },
  );

  test('Held Bearing turns XOR after sampling the rear on the token build', () {
    final sheet = timedPassages.sheets.singleWhere(
      (s) => s.progressId == 'timed-held-bearing',
    );
    final run = assembleRoute(sheet, timedBuilds[sheet.slot - 1].last);
    while (run.ending == null && run.beat < 10) {
      run.step();
    }
    expect(run.gateReading(const Cell(8, 3)), '1 ·');
    expect(run.rotations.first, 1);
    final early = assembleRoute(sheet, timedBuilds[sheet.slot - 1].last);
    expect(early.dropFitting(const Cell(3, 6), null), isTrue);
    play(early);
    expect(early.ending, MazeEnding.gateBusy);
    expect(early.gateReading(const Cell(8, 3)), '· 1');
  });

  test('Escrow preserves the identity of the bit that earned the receipt', () {
    final sheet = timedPassages.sheets[10];
    for (final (index, route) in timedBuilds[10].indexed) {
      final run = assembleRoute(sheet, route);
      play(run);
      expect(run.dockReceipt, (beat: index == 0 ? 10 : 11, token: index == 1));
      expect(
        run.ending,
        index == 0 ? MazeEnding.recovered : MazeEnding.escorted,
      );
    }
    final zero = assembleRoute(sheet, timedBuilds[10].last);
    expect(zero.dropFitting(const Cell(3, 1), null), isTrue);
    play(zero);
    expect(zero.ending, MazeEnding.wrongArchive);
  });

  test('Waiting Room swaps which AND operand waits for the pair', () {
    final sheet = timedPassages.sheets.firstWhere(
      (s) => s.progressId == 'timed-waiting-room',
    );
    for (final (i, route) in timedBuilds[sheet.slot - 1].indexed) {
      final run = assembleRoute(sheet, route);
      final arrivals = <(int, String)>[];
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        if (run.activatedFittings.contains(const Cell(5, 5))) {
          arrivals.add((run.beat, run.gateReading(const Cell(5, 5))));
        }
      }
      expect(
        arrivals,
        i == 0 ? [(8, '1 ·'), (9, '· ·')] : [(9, '· 1'), (12, '· ·')],
      );
    }
    final miss = assembleRoute(sheet, timedBuilds[sheet.slot - 1].first);
    expect(miss.dropFitting(const Cell(7, 2), const Cell(3, 5)), isTrue);
    play(miss);
    expect((miss.ending, miss.beat), (MazeEnding.missedCoincidence, 13));
  });
}
