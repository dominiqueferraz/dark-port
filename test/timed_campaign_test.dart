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
      expect(run.dropFitting(route.fits.singleWhere((f) => f.$1 == BuildTool.delayCoil).$2, null), isTrue);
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
        final writes = <(int, int, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          final arrivals = [...run.pulses];
          run.step();
          for (final pulse in arrivals) {
            if (pulse.position == const Cell(4, 10)) {
              writes.add((run.beat, pulse.incoming!, pulse.digit));
            }
          }
          for (final p in run.pulses.where(
            (p) => p.position == const Cell(6, 6),
          )) {
            calls.add((run.beat, identical(p, original), p.tokens));
          }
        }
        expect(
          calls,
          switch (i) {
            0 => [(10, true, 0), (12, false, 0)],
            1 => [(11, false, 0), (15, true, 1)],
            _ => [(11, true, 0), (11, false, 0)],
          },
        );
        if (i == 2) expect(writes, [(17, 2, 0), (21, 0, 1)]);
      }
      final miss = assembleRoute(sheet, timedBuilds[sheet.slot - 1].first);
      expect(miss.dropFitting(const Cell(3, 4), null), isTrue);
      play(miss);
      expect(
        (miss.ending, miss.beat, miss.position),
        (MazeEnding.closedShutter, 11, const Cell(6, 6)),
      );
    },
  );

  test('Held Bearing turns a loaded XOR or carries T1 into its rear inlet', () {
    final sheet = timedPassages.sheets[9];
    const gate = Cell(8, 3);
    for (final (index, route) in timedBuilds[9].indexed) {
      final run = assembleRoute(sheet, route);
      final samples = <(int, String)>[];
      while (run.ending == null) {
        run.step();
        if (run.activatedFittings.contains(gate)) {
          samples.add((run.beat, run.gateReading(gate)));
        }
        if (run.clockReads.isNotEmpty) {
          expect(run.gateReading(gate), index == 0 ? '1 ·' : '· ·');
          if (index == 1) {
            final carrier = run.pulses.singleWhere((p) => p.tokens == 1);
            expect((carrier.position, carrier.heading), (const Cell(8, 2), 1));
          }
        }
      }
      expect(samples, index == 0 ? [(8, '1 ·'), (20, '· ·')] : [(12, '1 ·'), (21, '· ·')]);
    }
    final lateCarrier = assembleRoute(sheet, timedBuilds[9].first);
    expect(lateCarrier.fit(const Cell(3, 3), BuildTool.delayCoil), isTrue);
    play(lateCarrier);
    expect(
      (lateCarrier.ending, lateCarrier.beat, lateCarrier.position),
      (MazeEnding.closedShutter, 8, const Cell(7, 3)),
    );
    final early = assembleRoute(sheet, timedBuilds[9].last);
    expect(early.dropFitting(const Cell(3, 6), null), isTrue);
    play(early);
    expect((early.ending, early.beat, early.gateReading(gate)), (MazeEnding.gateBusy, 20, '· 1'));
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
      final sync = <int>[];
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        if (run.activatedFittings.contains(const Cell(9, 5))) sync.add(run.beat);
        if (run.activatedFittings.contains(const Cell(5, 5))) {
          arrivals.add((run.beat, run.gateReading(const Cell(5, 5))));
        }
      }
      expect(sync, [i == 0 ? 13 : 16]);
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

  test('Counterfoil reverses the dock carrier and the paired operand', () {
    final sheet = timedPassages.sheets.singleWhere(
      (s) => s.progressId == 'timed-counterfoil',
    );
    final routes = timedBuilds[sheet.slot - 1];
    for (final (index, route) in routes.indexed) {
      final run = assembleRoute(sheet, route);
      play(run);
      expect(run.dockReceipt, (beat: 13 + index, token: index == 1));
      expect(
        run.ending,
        index == 0 ? MazeEnding.recovered : MazeEnding.escorted,
      );
    }
    final wrong = assembleRoute(sheet, routes.last);
    expect(wrong.dropFitting(const Cell(6, 2), const Cell(2, 3)), isTrue);
    play(wrong);
    expect(
      (wrong.ending, wrong.dockReceipt, wrong.registerBit),
      (MazeEnding.missedCoincidence, null, 0),
    );
    expect(wrong.gateReading(const Cell(12, 7)), '0 0');
  });

  test(
    'Travelling Axle carries the same coil between both rotor crossings',
    () {
      final sheet = timedPassages.sheets[13];
      final run = assembleRoute(sheet, timedBuilds[13].first);
      final coilReads = <(int, Cell)>[];
      const coil = Cell(6, 7);
      while (run.ending == null && run.beat <= 26) {
        run.step();
        if (run.activatedFittings.contains(coil)) {
          coilReads.add((run.beat, run.fittingPosition(coil)));
        }
      }
      expect(coilReads, [(6, coil), (21, const Cell(8, 3))]);
      for (final (index, route) in timedBuilds[13].skip(1).indexed) {
        final run = assembleRoute(sheet, route);
        final reads = <(int, Cell)>[];
        final slides = <int>[];
        while (run.ending == null) {
          run.step();
          if (run.trippedPlates.contains(0)) slides.add(run.beat);
          for (final clock in run.clockReads) {
            reads.add((run.beat, clock.at));
          }
        }
        expect(slides, [index == 0 ? 9 : 10]);
        expect(reads, index == 0
            ? [(7, const Cell(3, 9)), (9, const Cell(4, 10))]
            : [(9, const Cell(7, 9)), (9, const Cell(4, 10))]);
        expect(run.collectedTokens.length, index);
      }
      final miss = assembleRoute(sheet, timedBuilds[13].last);
      reverseClock(miss, const Cell(7, 9));
      play(miss);
      expect(miss.ending?.won, isFalse);
    },
  );

  test(
    'Turn the Inlet assigns the same west contact to opposite gate inputs',
    () {
      final sheet = timedPassages.sheets.firstWhere(
        (s) => s.progressId == 'timed-turn-the-inlet',
      );
      for (final (i, route) in timedBuilds[sheet.slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final arrivals = <(int, String)>[], turns = <(int, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          if (run.activatedFittings.contains(const Cell(8, 4))) {
            arrivals.add((run.beat, run.gateReading(const Cell(8, 4))));
          }
          for (final clock in run.clockReads) {
            turns.add((run.beat, clock.turn));
          }
        }
        expect(
          arrivals,
          i == 0 ? [(8, '1 ·'), (15, '· ·')] : [(8, '· 1'), (24, '· ·')],
        );
        expect(turns, i == 0 ? [(8, -1)] : [(11, 1)]);
      }
      final early = assembleRoute(sheet, timedBuilds[sheet.slot - 1].first);
      expect(early.dropFitting(const Cell(3, 7), null), isTrue);
      play(early);
      expect((early.ending, early.beat, early.position),
          (MazeEnding.closedShutter, 25, const Cell(10, 1)));
    },
  );

  test(
    'Double Mooring needs its shutter back upstairs for the token return',
    () {
      final sheet = timedPassages.sheets.singleWhere(
        (s) => s.progressId == 'timed-double-mooring',
      );
      final routes = timedBuilds[sheet.slot - 1];
      for (final (i, r) in routes.indexed) {
        final run = assembleRoute(sheet, r);
        while (run.ending == null && run.beat < 7) {
          run.step();
        }
        expect(run.shiftedPlates, {1});
        expect(run.rotations.first, i == 0 ? 1 : -1);
        play(run);
        expect(run.shiftedPlates, i == 0 ? {1} : isEmpty);
      }
      final stranded = assembleRoute(sheet, routes.last);
      expect(stranded.dropFitting(const Cell(10, 1), null), isTrue);
      play(stranded);
      expect(
        (stranded.ending, stranded.openJoint),
        (MazeEnding.openEnd, const Cell(12, 2)),
      );
    },
  );

  test('Aperture exchanges which read sees the committed bit', () {
    final sheet = timedPassages.sheets[16];
    for (final (index, route) in timedBuilds[16].indexed) {
      final run = assembleRoute(sheet, route);
      final upper = <(int, int)>[];
      final lower = <(int, int)>[];
      while (run.ending == null && run.beat < 30) {
        run.step();
        for (final pulse in run.pulses) {
          if (pulse.position == const Cell(7, 1)) {
            upper.add((run.beat, pulse.digit));
          }
          if (pulse.position == const Cell(4, 4)) {
            lower.add((run.beat, pulse.digit));
          }
        }
      }
      expect(upper, [index == 0 ? (8, 1) : (7, 0)]);
      expect(lower, [index == 0 ? (7, 0) : (15, 1)]);
    }
    final miss = assembleRoute(sheet, timedBuilds[16].last);
    expect(miss.dropFitting(const Cell(6, 5), null), isTrue);
    play(miss);
    expect((miss.ending, miss.beat), (MazeEnding.closedShutter, 19));
  });

  test(
    'Sample Window orders the radio reference and both sides of the write',
    () {
      final sheet = timedPassages.sheets.firstWhere(
        (s) => s.progressId == 'timed-sample-window',
      );
      for (final (i, route) in timedBuilds[sheet.slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final samples = <(int, int)>[], output = <int>[];
        while (run.ending == null && run.beat <= route.beats) {
          final filled = run.outputFilled;
          run.step();
          for (final p in run.pulses) {
            if ({const Cell(5, 6), const Cell(4, 8)}.contains(p.position)) {
              samples.add((run.beat, p.digit));
            }
          }
          if (run.outputFilled > filled) output.add(run.beat);
        }
        expect(samples, i == 0 ? [(12, 1), (14, 0)] : [(17, 1), (18, 0)]);
        expect(output, i == 0 ? [15, 17, 22, 31] : [17, 19, 28, 35]);
      }
      for (final (missing, accepted) in [
        (const Cell(3, 1), 0),
        (const Cell(10, 2), 1),
      ]) {
        final miss = assembleRoute(sheet, timedBuilds[sheet.slot - 1].last);
        expect(miss.dropFitting(missing, null), isTrue);
        play(miss);
        expect(
          (miss.ending, miss.outputFilled),
          (MazeEnding.wrongOutput, accepted),
        );
      }
      final late = assembleRoute(sheet, timedBuilds[sheet.slot - 1].first);
      expect(late.dropFitting(const Cell(4, 7), const Cell(5, 8)), isTrue);
      play(late);
      expect((late.ending, late.outputFilled), (MazeEnding.wrongOutput, 3));
    },
  );

  test(
    'Last Impression needs the right value as well as equal travel times',
    () {
      final sheet = timedPassages.sheets.singleWhere(
        (s) => s.progressId == 'timed-last-impression',
      );
      for (final (i, route) in timedBuilds[sheet.slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final visited = {sheet.source};
        while (run.ending == null && run.beat < 50) {
          final travelers = [...run.pulses];
          run.step();
          for (final p in travelers) {
            visited.add(p.position);
          }
        }
        expect(visited.length, i == 0 ? 60 : 80);
        expect(run.collectedTokens.length, i + 1);
        final wrong = assembleRoute(sheet, route);
        expect(wrong.dropFitting(const Cell(9, 6), const Cell(6, 7)), isTrue);
        play(wrong);
        expect(
          (wrong.beat, wrong.ending, wrong.gateReading(const Cell(8, 4))),
          (i == 0 ? 31 : 42, MazeEnding.missedCoincidence, '1 0'),
        );
      }
    },
  );

  test(
    'Double Watch uses the same coil twice to serialize the OUT arrivals',
    () {
      final sheet = timedPassages.sheets[19];
      expect(sheet.plates.map((plate) => plate.side), [2, 2]);
      const splitter = Cell(2, 1);
      const coil = Cell(6, 2);
      const out = Cell(1, 5);
      for (final (index, route) in timedBuilds[19].indexed) {
        final run = assembleRoute(sheet, route);
        final visited = {sheet.source};
        final holds = <(int, Cell)>[];
        final writes = <int>[];
        final splits = <Cell>[];
        while (run.ending == null && run.beat < 60) {
          final previous = run.outputFilled;
          run.step();
          visited.addAll(run.pulses.map((pulse) => pulse.position));
          if (run.outputFilled != previous) {
            writes.add(run.beat);
            visited.add(out);
          }
          if (run.activatedFittings.contains(splitter)) {
            splits.add(run.fittingPosition(splitter));
          }
          if (run.activatedFittings.contains(coil)) {
            holds.add((run.beat, run.fittingPosition(coil)));
          }
        }
        expect(splits, [const Cell(2, 2)]);
        final offset = 10 * index;
        expect(holds, [(21 + offset, coil), (33 + offset, const Cell(6, 3))]);
        expect(writes, [42 + offset, 43 + offset]);
        expect(visited.length, index == 0 ? 62 : sheet.width * sheet.height);
      }
      final single = assembleRoute(sheet, timedBuilds[19].first);
      expect(single.dropFitting(coil, const Cell(5, 2)), isTrue);
      play(single);
      expect((single.ending, single.beat), (MazeEnding.outputBusy, 42));
      final early = assembleRoute(sheet, timedBuilds[19].first);
      expect(early.dropFitting(coil, null), isTrue);
      play(early);
      expect((early.ending, early.beat), (MazeEnding.wrongOutput, 41));
    },
  );

  test('Final Window times both SYNC inlets and the sliding return', () {
    final sheet = timedPassages.finale;
    const sync = Cell(8, 1), railHome = Cell(5, 2), returnSlot = Cell(5, 3);
    const shutter = Cell(6, 3);
    for (final (index, route) in timedBuilds.last.indexed) {
      final run = assembleRoute(sheet, route);
      while (run.ending == null && run.beat < route.beats) {
        run.step();
        if (run.beat == 14 + index) {
          expect((run.position, run.gateReading(sync)), (sync, '1 1'));
        }
        if (run.beat == 18 + index) {
          expect((run.position, run.heading, run.digit), (railHome, 2, 0));
          expect(run.dockReceipt, (beat: run.beat, token: true));
        }
        if (run.beat == 23 + index) {
          expect((run.position, run.heading, run.digit), (returnSlot, 0, 1));
          expect(run.shiftedPlates, {0});
        }
        if (run.beat == 24 + index) {
          expect(
            (run.position, run.digit, run.pulses.single.tokens),
            (shutter, 1, 1),
          );
        }
      }
      expect((run.ending, run.beat), (MazeEnding.escorted, route.beats));

      final unbalanced = assembleRoute(sheet, route);
      final coil = route.fits
          .singleWhere((fit) => fit.$1 == BuildTool.delayCoil)
          .$2;
      expect(unbalanced.dropFitting(coil, null), isTrue);
      play(unbalanced);
      expect(
        (unbalanced.ending, unbalanced.gateReading(sync)),
        (MazeEnding.missedCoincidence, index == 0 ? '1 ·' : '· 1'),
      );

      final mistimed = assembleRoute(sheet, route);
      expect(mistimed.fit(shutter, BuildTool.shutter), isTrue);
      play(mistimed);
      expect(
        (mistimed.ending, mistimed.position, mistimed.beat),
        (MazeEnding.closedShutter, shutter, 24 + index),
      );
    }
  });
}
