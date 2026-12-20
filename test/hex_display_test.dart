import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/puzzle_objective.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/maze_replay.dart';
import 'support/memory_builds.dart';

const at = Cell(5, 3);

MazePulse into(int travel, int digit) =>
    MazePulse(at - headings[travel], travel, digit);

void main() {
  test('the four inlets display every digit from 0 through F', () {
    const expected = '0123456789ABCDEF';
    final display = hexReadout.fixedReaders[at]!;
    expect(display.inlets.map(display.hexWeight), [8, 4, 2, 1]);
    for (final (value, text) in expected.split('').indexed) {
      final run = JunctionMaze(sheet: hexReadout);
      // Arrive together in the reverse of input weight order.
      run.pulses = [
        for (final travel in display.inlets.reversed)
          into(travel, value & display.hexWeight(travel) == 0 ? 0 : 1),
      ];
      expect(run.hexValue(at), isNull);
      run.step();
      expect(hexDigit(run.hexValue(at)!), text);
      expect(
        run.ending,
        value == 0xB ? MazeEnding.hexMatched : MazeEnding.wrongHex,
      );
    }
  });

  test(
    'zero fills an input, later arrivals replace bits and rewind clears',
    () {
      final run = JunctionMaze(sheet: hexReadout)
        ..pulses = [
          into(1, 1),
          into(2, 1),
          into(3, 1),
          into(0, 1),
          MazePulse(const Cell(7, 3), 2, 0),
        ];
      run.step();
      expect(run.hexValue(at), 0xF);
      expect(run.ending, isNull);
      run.step();
      expect(run.hexInput(at, 1), 0);
      expect(run.hexValue(at), 0xB);
      expect(run.ending, MazeEnding.hexMatched);

      final rewind = JunctionMaze.fromBuild(run.build);
      expect(rewind.hexValue(at), isNull);
      expect(
        [for (var i = 0; i < 4; i++) rewind.hexInput(at, i)],
        [null, null, null, null],
      );
    },
  );

  testWidgets('each display goal lights only while its own reading matches', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      final run = JunctionMaze(sheet: twinTotals);
      final first = twinTotals.hexTargets.entries.first;
      run.pulses.clear();
      for (final device in twinTotals.hexTargets.keys) {
        final display = twinTotals.fixedReaders[device]!;
        final value = device == first.key ? first.value : 0;
        for (final travel in display.inlets) {
          run.pulses.add(
            MazePulse(
              device - headings[travel],
              travel,
              value & display.hexWeight(travel) == 0 ? 0 : 1,
            ),
          );
        }
      }
      run.step();
      Future<List<Color?>> colors(JunctionMaze state) async {
        await t.pumpWidget(
          MaterialApp(
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: PuzzleObjective(state),
            ),
          ),
        );
        final tiles = find.descendant(
          of: find.byType(DisplayGoalDigit),
          matching: find.byType(DecoratedBox),
        );
        return t
            .widgetList<DecoratedBox>(tiles)
            .map((w) => (w.decoration as BoxDecoration).color)
            .toList();
      }

      expect(await colors(run), [style.signalInk, Colors.black]);
      expect(await colors(JunctionMaze.fromBuild(run.build)), [
        Colors.black,
        Colors.black,
      ]);
    }
  });

  test('a missing input leaves the display blank, and a same-input collision fails', () {
    final partial = JunctionMaze(sheet: hexReadout)..pulses = [into(0, 0)];
    partial.step();
    expect(partial.hexInput(at, 3), 0);
    expect(partial.hexValue(at), isNull);
    expect(partial.ending, MazeEnding.hexShort);

    final collision = JunctionMaze(sheet: hexReadout)
      ..pulses = [into(1, 1), into(3, 0), into(1, 0)];
    collision.step();
    expect(collision.hexInput(at, 0), isNull);
    expect(collision.hexInput(at, 2), isNull);
    expect(collision.ending, MazeEnding.hexBusy);
  });

  test('the southern detour carries T1 and NOT determines the 4 input', () {
    for (final route in memoryBuilds[hexReadout.slot - 1]) {
      final run = assembleRoute(hexReadout, route);
      while (run.ending == null && !run.activatedFittings.contains(at)) {
        run.step();
      }
      expect(run.hexInput(at, 3), 1);
      expect(run.hexValue(at), isNull);
      play(run);
      expect(run.hexValue(at), 0xB);
      expect(run.collectedTokens.isNotEmpty, route.stars == 5);

      final noNot = JunctionMaze.fromBuild(run.build);
      expect(noNot.dropFitting(const Cell(6, 3), null), isTrue);
      play(noNot);
      expect(noNot.hexValue(at), 0xF);
      expect(noNot.ending, MazeEnding.wrongHex);
    }
  });

  test(
    'paired targets are evaluated independently, including same-beat arrivals',
    () {
      const a = Cell(5, 5), b = Cell(18, 5);
      JunctionMaze deliver(int? second) {
        final run = JunctionMaze(sheet: twinTotals);
        run.pulses = [
          for (final (cell, value) in [(a, 0xD), (b, second)])
            if (value != null)
              for (final travel in twinTotals.fixedReaders[cell]!.inlets)
                MazePulse(
                  cell - headings[travel],
                  travel,
                  value & twinTotals.fixedReaders[cell]!.hexWeight(travel) == 0
                      ? 0
                      : 1,
                ),
        ];
        run.step();
        expect(run.hexValue(a), 0xD);
        expect(run.hexValue(b), second);
        return run;
      }

      expect(deliver(4).ending, MazeEnding.hexMatched);
      final wrong = deliver(5);
      expect((wrong.ending, wrong.position), (MazeEnding.wrongHex, b));
      final missing = deliver(null);
      expect((missing.ending, missing.position), (MazeEnding.hexShort, b));
    },
  );

  test('Stored Pattern sorts the restored 1 toward the display', () {
    for (final route in memoryBuilds[storedPattern.slot - 1]) {
      final miss = assembleRoute(storedPattern, route);
      expect(miss.dropFitting(const Cell(6, 3), null), isTrue);
      play(miss);
      expect(miss.hexInput(const Cell(7, 3), 1), isNull);
      expect((miss.position, miss.digit), (const Cell(12, 1), 0));
      expect(miss.ending, MazeEnding.openEnd);
    }
  });

  test(
    'Twin Totals can pair simultaneous inputs or wait for the side input',
    () {
      const gate = Cell(11, 5);
      for (final (index, route) in memoryBuilds[twinTotals.slot - 1].indexed) {
        final run = assembleRoute(twinTotals, route);
        final arrivals = <(int, int, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          for (final pulse in run.pulses) {
            if (pulse.position + headings[pulse.heading] == gate) {
              arrivals.add((run.beat + 1, pulse.heading, pulse.digit));
            }
          }
          run.step();
        }
        expect(arrivals, [
          (8, 0, 1),
          (index == 0 ? 8 : 14, index == 0 ? 1 : 3, 1),
        ]);
        expect(run.ending, MazeEnding.hexMatched);
      }
    },
  );

  test('swapping the gates changes both Twin Totals readings', () {
    const a = Cell(5, 6), b = Cell(11, 5);
    for (final route in memoryBuilds[twinTotals.slot - 1]) {
      final swapped = assembleRoute(twinTotals, route);
      expect(swapped.dropFitting(a, null), isTrue);
      expect(swapped.dropFitting(b, null), isTrue);
      for (var i = 0; i < 4; i++) {
        expect(swapped.fit(a, BuildTool.xor), isTrue);
      }
      expect(swapped.fit(b, BuildTool.and), isTrue);
      play(swapped);
      expect(swapped.hexValue(const Cell(5, 5)), 0xF);
      expect(swapped.hexValue(const Cell(18, 5)), 0xB);
      expect(swapped.ending, MazeEnding.wrongHex);
    }
  });

  test('both radio routes read the new value of M after receiving a 1', () {
    const displayA = Cell(6, 3), displayB = Cell(18, 3);
    for (final (index, route) in memoryBuilds[radioReadouts.slot - 1].indexed) {
      final run = assembleRoute(radioReadouts, route);
      final hops = <(int, RadioHop)>[];
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        hops.addAll(run.radioHops.map((hop) => (run.beat, hop)));
      }
      expect(hops, [
        (
          index == 0 ? 14 : 16,
          (from: Cell(8, index == 0 ? 7 : 5), to: const Cell(11, 7), digit: 1),
        ),
      ]);
      expect((run.hexValue(displayA), run.hexValue(displayB)), (0xA, 4));
      expect(run.ending, MazeEnding.hexMatched);

      // Reading immediately after RX looks equivalent, but the west
      // display has not overwritten M yet. Both routes divert the stale 1.
      final early = JunctionMaze.fromBuild(run.build);
      const lead = Cell(11, 5);
      expect(early.dropFitting(const Cell(12, 3), lead), isTrue);
      expect(early.fit(lead, BuildTool.read), isTrue);
      expect(early.readerAt(lead)!.heading, 3);
      play(early);
      expect((early.ending, early.position, early.digit, early.beat),
          (MazeEnding.openEnd, const Cell(13, 4), 1, index == 0 ? 21 : 23));

      final stale = JunctionMaze.fromBuild(run.build);
      expect(stale.dropFitting(const Cell(7, 3), null), isTrue);
      play(stale);
      expect(stale.hexValue(displayB), isNull);
      expect((stale.position, stale.digit), (const Cell(13, 4), 1));
      expect(stale.ending, MazeEnding.openEnd);
    }
  });

  test(
    'Radio Readouts locks Display B while A shows the wrong complete digit',
    () {
      const a = Cell(6, 3), b = Cell(18, 3);
      for (final route in memoryBuilds[radioReadouts.slot - 1]) {
        final run = assembleRoute(radioReadouts, route);
        expect(run.dropFitting(const Cell(5, 3), null), isTrue);
        play(run);
        expect(run.hexValue(a), 0xB);
        expect(run.hexValue(b), isNull);
        expect(
          (run.ending, run.position, run.digit),
          (MazeEnding.hexLocked, b, 0),
        );
      }
    },
  );

  test('Display A must meet its goal on an earlier beat to unlock B', () {
    const a = Cell(6, 3), b = Cell(18, 3);
    JunctionMaze launch(Cell receiverLead) =>
        JunctionMaze(sheet: radioReadouts)
          ..pulses = [
            MazePulse(receiverLead, 0, 0),
            for (final travel in radioReadouts.fixedReaders[a]!.inlets)
              MazePulse(a - headings[travel], travel, travel.isOdd ? 1 : 0),
          ];

    final sameBeat = launch(const Cell(17, 3));
    sameBeat.step();
    expect((sameBeat.ending, sameBeat.position), (MazeEnding.hexLocked, b));

    final later = launch(const Cell(16, 3));
    expect(later.displayLocked(b), isTrue);
    later.step();
    expect(later.hexValue(a), 0xA);
    expect(later.displayLocked(b), isFalse);
    later.step();
    expect(later.hexInput(b, 3), 0);
    expect(later.ending, MazeEnding.hexShort);
  });
}
