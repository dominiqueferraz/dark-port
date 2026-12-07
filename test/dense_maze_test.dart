import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('one crossing can be moved among eight live mounts', () {
    final run = JunctionMaze(sheet: doubleSpiral);
    final mounts = doubleSpiral.crossingMounts.toList();
    expect(mounts, hasLength(8));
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

  JunctionMaze configure({bool shortcut = false}) {
    final run = fitPieces(doubleSpiral, [
      (BuildTool.copy, const Cell(1, 2), 3),
      (BuildTool.invert, const Cell(6, 4), 1),
      (BuildTool.turn, const Cell(2, 2), 2),
      (BuildTool.sorter, const Cell(8, 2), 1),
      if (!shortcut) (BuildTool.clock, const Cell(0, 7), 1),
      if (shortcut) (BuildTool.junction, const Cell(10, 2), 2),
    ]);
    return run;
  }

  test(
    'the token carrier and the empty copy take different exits of one Sorter',
    () {
      final run = configure();
      final clocks = <(int, int, int)>[];
      final sorter = <(int, int, int, int)>[];
      while (run.ending == null && run.beat < 150) {
        run.step();
        for (final read in run.clockReads) {
          clocks.add((run.beat, read.target, read.input));
        }
        for (final p in run.pulses.where(
          (p) => p.position == const Cell(8, 2),
        )) {
          sorter.add((run.beat, p.digit, p.tokens, p.heading));
        }
        if (run.beat == 34) {
          expect(run.pulses.map((p) => (p.digit, p.tokens)), [(1, 1), (1, 0)]);
        }
      }
      expect(clocks, [(1, 2, 1), (22, 3, 1)]);
      expect(sorter, [(49, 1, 1, 1), (91, 0, 0, 0)]);
      expect(run.dockReceipt, (beat: 95, token: false));
      expect(run.ending, MazeEnding.recovered);
      expect(run.beat, 119);
      expect(run.solutionStars, 5);
      expect(run.rotations, [0, 0, 3, 1]);
      expect(JunctionMaze.fromBuild(run.build).rotations, [0, 0, 2, 0]);
    },
  );

  test(
    'the crossing can cut the dock trip enough to rescue an early carrier',
    () {
      final run = configure(shortcut: true);
      final near = JunctionMaze.fromBuild(run.build);
      expect(near.dropFitting(const Cell(10, 2), null), isTrue);
      expect(near.lanesAt(const Cell(10, 2)), junctionPassages.first);
      play(near);
      expect(near.ending, MazeEnding.locked);
      expect(near.dockReceipt, isNull);
      expect((near.beat, near.digit, near.token), (89, 1, true));
      play(run);
      expect(run.dockReceipt, (beat: 85, token: false));
      expect(
        (run.beat, run.ending, run.solutionStars),
        (89, MazeEnding.recovered, 3),
      );
    },
  );

  test('a downstream Copy can send a 0 back through the same Sorter', () {
    final run = configure();
    expect(run.dropFitting(const Cell(1, 2), const Cell(7, 4)), isTrue);
    expect(run.dropFitting(const Cell(6, 4), const Cell(0, 1)), isTrue);
    final readings = <(int, int)>[];
    int? splitBeat;
    final copyArrivals = <int>[];
    while (run.ending == null && run.beat < 150) {
      for (final p in run.pulses) {
        if (p.position + headings[p.heading] == const Cell(7, 4)) {
          copyArrivals.add(run.beat + 1);
        }
      }
      run.step();
      if (run.pulses.length == 2) splitBeat ??= run.beat;
      for (final p in run.pulses.where((p) => p.position == const Cell(8, 2))) {
        readings.add((run.beat, p.digit));
      }
    }
    expect(readings, [(49, 1), (79, 0)]);
    expect(splitBeat, 52);
    expect(copyArrivals, [52]);
    expect(run.dockReceipt, (beat: 83, token: false));
    expect((run.beat, run.ending), (119, MazeEnding.recovered));
  });

  test('a CLK on crossing fibers blocks front and side arrivals for both digits', () {
    const at = Cell(1, 5);
    for (final digit in [0, 1]) {
      for (final heading in [0, 1, 2, 3]) {
        // Recreate the former east-facing clock on the four-way source lead.
        final run = JunctionMaze(sheet: doubleSpiral);
        run.build.readers[at] = const FiberReceiver(at, 0, FiberPart.clock);
        run.pulses = [MazePulse(at - headings[heading], heading, digit)];
        final before = [...run.rotations];
        run.step();
        expect(run.position, at);
        if (heading == 0) {
          expect(run.ending, isNull);
          expect(run.clockReads.single.input, digit);
        } else {
          expect(run.ending, MazeEnding.blockedPort);
          expect(run.pulses, isEmpty);
          expect(run.clockReads, isEmpty);
          expect(run.rotations, before);
        }
      }
    }
  });

  test('reversing B’s CLK stops the carrier on its first arrival', () {
    final run = configure();
    expect(run.fit(const Cell(0, 7), BuildTool.clock), isTrue);
    expect(play(run), [(2, 1)]);
    expect((run.beat, run.position, run.ending),
        (22, const Cell(0, 7), MazeEnding.blockedPort));
    expect(run.rotations, [0, 0, 3, 0]);
  });

  test('every loose clip changes the full-coverage solve', () {
    for (final at in const [Cell(1, 2), Cell(6, 4), Cell(2, 2), Cell(8, 2), Cell(0, 7)]) {
      final run = configure();
      expect(run.dropFitting(at, null), isTrue);
      play(run);
      expect(run.ending!.won, isFalse, reason: cellLabel(at));
    }
  });

  test('the terminal dock consumes a 0 and rejects a 1', () {
    for (final digit in [0, 1]) {
      final run = configure();
      run.pulses = [MazePulse(const Cell(11, 2), 0, digit)];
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
      final carrier = MazePulse(const Cell(11, 8), 0, 1)..tokens = 1;
      final key = MazePulse(const Cell(11, 2), 0, 0);
      run.pulses = dockFirst ? [key, carrier] : [carrier, key];
      run.step();
      expect(run.ending, MazeEnding.locked);
    }
  });
}
