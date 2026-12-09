import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/radio_builds.dart';

// On these optical sheets, the first edit that affects a pulse must lie on
// its attempted path. Restart from launch after each edit, including misses
// at open sockets and visits to fittings that have moved with a plate.
void checkOpticalBuilds(MazeBuild build, Set<Cell> edited, int limit) {
  final run = JunctionMaze.fromBuild(build);
  final contacts = <Cell>{};
  while (run.ending == null && run.beat < limit) {
    if (edited.length < 2) {
      for (final pulse in run.pulses) {
        final next = pulse.position + headings[pulse.heading];
        final owner = run.plateAt(next);
        contacts.add(owner < 0 ? next : run.launchCellAt(next, owner));
      }
    }
    run.step();
  }
  expect(run.ending?.won, isNot(true), reason: '${run.sheet.title} at $edited');
  for (final at in contacts.difference(edited)) {
    final sites = {...edited, at};
    if (run.sheet.junctions.containsKey(at)) {
      final edit = JunctionMaze.fromBuild(build);
      for (var turns = 1; turns <= 2; turns++) {
        edit.turnJunction(at);
        checkOpticalBuilds(edit.build, sites, limit);
      }
    }
    for (final tool in run.sheet.stock.keys) {
      final edit = JunctionMaze.fromBuild(build);
      if (!edit.canFit(at, tool)) continue;
      for (var i = 0; i < fittingSettings(tool, run.sheet, at); i++) {
        expect(edit.fit(at, tool), isTrue);
        checkOpticalBuilds(edit.build, sites, limit);
      }
    }
  }
}

void main() {
  for (final (sheet, longestReference) in [
    (puzzleSet.sheets[4], 54),
    (puzzleSet.sheets[5], 64),
    (puzzleSet.sheets[26], 23),
    (puzzleSet.sheets[28], 66),
    (branchingPassages.sheets[6], 41),
  ]) {
    test(
      '${sheet.number} cannot match a reference delivery with two edits',
      () {
        checkOpticalBuilds(
          JunctionMaze(sheet: sheet).build,
          {},
          longestReference,
        );
      },
    );
  }

  test('Return Crossing can reuse moving clocks on both plates', () {
    for (final (near, far, stars) in [(1, 3, 3), (2, 1, 5)]) {
      final run = fitPieces(puzzleSet.sheets[5], [
        (BuildTool.clock, const Cell(5, 3), 1),
        (BuildTool.clock, const Cell(14, 6), 3),
        (BuildTool.junction, const Cell(8, 6), near),
        (BuildTool.junction, const Cell(10, 6), far),
      ]);
      expect(play(run), [(0, 1), (0, 1), (1, 1), (1, 1), (0, 1)]);
      expect((run.beat, run.solutionStars), (64, stars));
    }
  });

  test(
    'Last Collection can split on the upper insert and wire both outlets',
    () {
      final sheet = puzzleSet.sheets[28];
      expect(
        JunctionMaze(sheet: sheet).canFit(const Cell(3, 1), BuildTool.copy),
        isFalse,
      );
      for (final (upper, lower, beats) in [
        (BuildTool.straight, BuildTool.elbow, 46),
        (BuildTool.elbow, BuildTool.straight, 52),
      ]) {
        final run = fitPieces(sheet, [
          (BuildTool.junction, const Cell(3, 2), 3),
          (upper, const Cell(9, 3), upper == BuildTool.straight ? 2 : 4),
          (lower, const Cell(9, 4), lower == BuildTool.straight ? 1 : 3),
          (BuildTool.copy, const Cell(6, 2), 1),
          (BuildTool.invert, const Cell(6, 1), 2),
        ]);
        play(run);
        expect((run.ending, run.beat), (MazeEnding.outputFull, beats));
      }
    },
  );

  test('radio builds send the right digit from the chosen transmitter', () {
    for (final (slot, short, long) in [
      (1, [(const Cell(4, 2), 1)], [(const Cell(4, 0), 1)]),
      (3, [(const Cell(4, 3), 1)], [(const Cell(4, 3), 0)]),
      (
        13,
        [(const Cell(5, 7), 1), (const Cell(9, 3), 1)],
        [(const Cell(2, 3), 0), (const Cell(9, 3), 1)],
      ),
      (
        15,
        [(const Cell(5, 2), 1), (const Cell(5, 6), 0), (const Cell(5, 6), 1)],
        [(const Cell(5, 2), 1), (const Cell(5, 6), 0), (const Cell(5, 6), 1)],
      ),
    ]) {
      final sheet = radioLinks.sheets[slot - 1];
      for (final (index, route) in radioBuilds[slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final calls = <(Cell, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          calls.addAll(
            run.outgoingRadio.map((wave) => (wave.from, wave.digit)),
          );
        }
        expect(run.ending?.won, isTrue, reason: sheet.title);
        expect(calls, index == 0 ? short : long, reason: sheet.title);

        // Change only the source pairing (or the relay pairing on Chain of
        // Custody). Keep the selected receiver, antenna and carrier intact.
        final at = route.junctions.first.$1;
        final wrong = JunctionMaze.fromBuild(run.build);
        for (var turns = 1; turns <= 2; turns++) {
          wrong.turnJunction(at);
          final replay = JunctionMaze.fromBuild(wrong.build);
          play(replay);
          expect(replay.ending!.won, isFalse, reason: sheet.title);
        }
      }
    }
  });

  test(
    'Channel Exchange routes launch and both replies through the same TX',
    () {
      final sheet = radioLinks.sheets[21];
      for (final (index, route) in radioBuilds[21].indexed) {
        final run = assembleRoute(sheet, route);
        final calls = <(Cell, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          for (final wave in run.outgoingRadio) {
            if (sheet.radioMounts[wave.from]!.channel == 'A') {
              calls.add((wave.from, wave.digit));
            }
          }
        }
        final tx = index == 0 ? const Cell(3, 4) : const Cell(1, 5);
        expect(calls, [(tx, 1), (tx, 0), (tx, 1)]);
        expect(run.ending, MazeEnding.lit);
      }
    },
  );
}
