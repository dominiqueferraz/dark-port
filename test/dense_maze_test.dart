import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/double_spiral_builds.dart';
import 'support/maze_replay.dart';

void main() {
  test('Double Spiral has real fiber in every cell at every bearing', () {
    final run = JunctionMaze(sheet: doubleSpiral);
    expect(doubleSpiral.rotors, hasLength(2));
    for (var a = 0; a < 4; a++) {
      for (var b = 0; b < 4; b++) {
        run.rotations[2] = a;
        run.rotations[3] = b;
        for (var y = 0; y < doubleSpiral.height; y++) {
          for (var x = 0; x < doubleSpiral.width; x++) {
            final cell = Cell(x, y);
            final lanes = run.lanesAt(cell);
            expect(lanes, isNotEmpty, reason: cellLabel(cell));
            for (final lane in lanes!) {
              for (final d in [lane.a, lane.b].where((d) => d >= 0)) {
                final peer = run.lanesAt(cell + headings[d])!;
                final entry = (d + 2) % 4;
                expect(
                  peer.any((l) => l.a == entry || l.b == entry),
                  isTrue,
                  reason: 'Unpaired fiber at ${cellLabel(cell)}, heading $d',
                );
              }
            }
          }
        }
      }
    }
  });

  test('one crossing can be moved among live mounts', () {
    final run = JunctionMaze(sheet: doubleSpiral);
    final mounts = doubleSpiral.crossingMounts.toList();
    expect(mounts.length, greaterThanOrEqualTo(3));
    for (final mount in mounts) {
      expect(run.canFit(mount, BuildTool.junction), isTrue);
      expect(run.lanesAt(mount), junctionPassages.first);
    }
    expect(run.fit(mounts.first, BuildTool.junction), isTrue);
    expect(run.fit(mounts.first, BuildTool.junction), isTrue);
    expect(run.fit(mounts.last, BuildTool.junction), isFalse);
    expect(run.dropFitting(mounts.first, mounts.last), isTrue);
    expect(run.lanesAt(mounts.first), junctionPassages.first);
    expect(run.lanesAt(mounts.last), junctionPassages[1]);
  });

  JunctionMaze configure({bool shortcut = false}) => fitPieces(
    doubleSpiral,
    shortcut ? doubleSpiralShortcut : doubleSpiralDelivery,
  );

  test(
    'the copy turns B between two carrier visits and unlocks the archive',
    () {
      final run = configure();
      final original = run.pulses.single;
      final clock = <(int, int, bool)>[];
      final sorter = <(int, int)>[];
      final toggle = <(int, int)>[];
      final bearings = <int>{};
      var splitBeat = 0;
      while (run.ending == null && run.beat < 100) {
        for (final pulse in run.pulses) {
          final next = pulse.position + headings[pulse.heading];
          if (pulse == original && doubleSpiral.east!.contains(next)) {
            bearings.add(run.rotations.last % 4);
          }
          switch (run.readerAt(next)?.part) {
            case FiberPart.copy:
              splitBeat = run.beat + 1;
            case FiberPart.clock:
              clock.add((run.beat + 1, pulse.digit, pulse == original));
            case FiberPart.sorter:
              sorter.add((run.beat + 1, pulse.digit));
            case FiberPart.toggle:
              toggle.add((run.beat + 1, pulse.digit));
            default:
              break;
          }
        }
        run.step();
      }
      expect(splitBeat, 12);
      expect(clock, [(4, 1, true), (25, 1, false)]);
      expect(bearings, {
        doubleSpiral.rotors.last.openingTurns,
        (doubleSpiral.rotors.last.openingTurns + 1) % 4,
      });
      expect(sorter, [(16, 1), (44, 0)]);
      expect(toggle, [(53, 0), (61, 1)]);
      expect(run.dockReceipt, (beat: 54, token: false));
      expect(
        (run.beat, run.ending, original.tokens),
        (63, MazeEnding.recovered, 1),
      );
      expect(run.solutionStars, 5);
    },
  );

  test('one crossing earns Short Passage with the same clock and receiver sequence', () {
    final run = configure(shortcut: true);
    expect(play(run), [(2, 1), (3, 1)]);
    expect(run.dockReceipt, (beat: 54, token: false));
    expect(
      (run.beat, run.ending, run.solutionStars),
      (57, MazeEnding.recovered, 3),
    );
  });

  test('inverting the copy before CLK leaves B in its opening position', () {
    final run = configure();
    const outbound = Cell(1, 1), returning = Cell(0, 1);
    expect(run.dropFitting(outbound, null), isTrue);
    expect(run.dropFitting(returning, null), isTrue);
    expect(run.fit(outbound, BuildTool.invert), isTrue);
    expect(run.fit(outbound, BuildTool.invert), isTrue);
    expect(run.fit(returning, BuildTool.clock), isTrue);

    expect(play(run), [(2, 1), (3, 0)]);
    expect(run.rotations.last, doubleSpiral.rotors.last.openingTurns);
    expect(
      (run.position, run.ending),
      (const Cell(6, 3), MazeEnding.blockedPort),
    );
  });

  test(
    'the two elbow pairings by the receivers lose for different reasons',
    () {
      const crossing = Cell(10, 4);
      for (final (taps, ending) in [
        (2, MazeEnding.missingToken),
        (3, MazeEnding.wrongDock),
      ]) {
        final run = configure();
        for (var i = 0; i < taps; i++) {
          expect(run.fit(crossing, BuildTool.junction), isTrue);
        }
        play(run);
        expect(run.ending, ending);
        if (ending == MazeEnding.missingToken) {
          expect(run.dockReceipt, (beat: 54, token: false));
          expect(run.token, isFalse);
        } else {
          expect(run.dockReceipt, isNull);
          expect(run.digit, 1);
        }
      }
    },
  );

  test(
    'CLK keeps its selected turn from both ends and rejects side arrivals',
    () {
      const at = Cell(4, 3);
      for (final digit in [0, 1]) {
        for (final heading in [0, 1, 2, 3]) {
          // Exercise all four incoming fibers with a CLK on the horizontal strand.
          final run = JunctionMaze(sheet: doubleSpiral);
          run.build.readers[at] = const FiberReceiver(at, 0, FiberPart.clock);
          run.pulses = [MazePulse(at - headings[heading], heading, digit)];
          final before = [...run.rotations];
          run.step();
          expect(run.position, at);
          if (heading.isEven) {
            expect(run.ending, isNull);
            expect(run.clockReads.single.input, digit);
            expect(run.pulses.single.digit, digit);
            final turn = digit;
            expect(run.clockReads.single.turn, turn);
            before[run.clockTarget] += turn;
            expect(run.rotations, before);
          } else {
            expect(run.ending, MazeEnding.blockedPort);
            expect(run.pulses, isEmpty);
            expect(run.clockReads, isEmpty);
            expect(run.rotations, before);
          }
        }
      }
    },
  );

  test('a reversed B clock diverts the copy by turning the disc counterclockwise', () {
    final run = configure();
    const clock = Cell(1, 1);
    reverseClock(run, clock);
    while (run.beat < 25) {
      run.step();
    }
    expect(run.clockReads.single.turn, -1);
    expect(run.rotations.last, doubleSpiral.rotors.last.openingTurns - 1);
    expect(run.ending, isNull);
    play(run);
    expect(run.ending, MazeEnding.blockedPort);
    expect(run.position, isNot(clock));
  });

  test('opposite arrivals at one CLK add two turns and both bits continue', () {
    const at = Cell(4, 3);
    final run = JunctionMaze(sheet: doubleSpiral);
    run.build.readers[at] = const FiberReceiver(at, 0, FiberPart.clock);
    run.pulses = [
      for (final direction in [0, 2])
        MazePulse(at - headings[direction], direction, 1),
    ];
    final before = [...run.rotations];
    run.step();
    expect(run.clockReads.map((read) => read.turn), [1, 1]);
    before[run.clockTarget] += 2;
    expect(run.rotations, before);
    expect(run.pulses.map((pulse) => (pulse.heading, pulse.digit)), [(0, 1), (2, 1)]);
  });

  test('the full-coverage delivery depends on every fitted clip', () {
    for (final (_, at, _) in doubleSpiralDelivery) {
      final run = configure();
      expect(run.dropFitting(at, null), isTrue);
      play(run);
      expect(run.ending!.won, isFalse, reason: cellLabel(at));
    }
  });

  test('the terminal dock consumes a 0 and rejects a 1', () {
    for (final digit in [0, 1]) {
      final run = configure();
      run.pulses = [MazePulse(const Cell(11, 5), 0, digit)];
      run.step();
      expect(
        run.ending,
        digit == 0 ? MazeEnding.archiveShort : MazeEnding.wrongDock,
      );
    }
  });

  test('arriving at the dock on the archive beat is too late in either pulse order', () {
    for (final dockFirst in [false, true]) {
      final run = configure();
      final carrier = MazePulse(const Cell(11, 6), 0, 1)..tokens = 1;
      final key = MazePulse(const Cell(11, 5), 0, 0);
      run.pulses = dockFirst ? [key, carrier] : [carrier, key];
      run.step();
      expect(run.ending, MazeEnding.locked);
    }
  });
}
