import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/memory_builds.dart';
import 'support/group_builds.dart';

void main() {
  test('a source blocks a returning bit even on a matching fiber', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(1))
      ..position = const Cell(4, 1)
      ..heading = 0;
    run.step();
    expect(run.ending, MazeEnding.openEnd);
    expect(run.openJoint, run.sheet.source);
    expect(run.position, const Cell(4, 1));
  });

  test('the exit must have the right bearing, digit and dock receipt', () {
    final quarterTurn = fitPieces(MazeSheet.atSlot(20), [
      (BuildTool.straight, const Cell(3, 3), 1),
      (BuildTool.clock, const Cell(5, 8), 2),
      (BuildTool.elbow, const Cell(7, 3), 3),
    ]);
    play(quarterTurn);
    expect(
      (quarterTurn.ending, quarterTurn.beat),
      (MazeEnding.wrongReceiver, 26),
    );

    final undocked = fitPieces(branchingPassages.sheets[10], [
      (BuildTool.turn, const Cell(3, 1), 3),
      (BuildTool.junction, const Cell(2, 1), 1),
    ]);
    play(undocked);
    expect((undocked.ending, undocked.beat), (MazeEnding.missingReceipt, 7));
  });

  test('the outer token unlocks the separate archive approach', () {
    final run = assemble(28, routes[28]!.first);
    expect(run.turnJunction(const Cell(4, 2)), isTrue);
    play(run);
    expect((run.ending, run.beat), (MazeEnding.recovered, 43));
    expect(run.collectedTokens, {const Cell(6, 0)});
    final clockless = fitPieces(run.sheet, [
      (BuildTool.invert, const Cell(5, 4), 1),
      (BuildTool.invert, const Cell(6, 3), 2),
      (BuildTool.junction, const Cell(5, 2), 3),
    ]);
    play(clockless);
    expect(clockless.ending, MazeEnding.wrongArchive);
  });

  test(
    'the beam and the two reply circuits broadcast the chosen launch digit',
    () {
      for (final (sheet, builds) in [
        (radioLinks.sheets[6], radioBuilds[6]),
        (radioLinks.sheets[18], radioBuilds[18]),
        (routeMemory.sheets[22], memoryBuilds[22]),
      ]) {
        for (final (index, build) in builds.indexed) {
          final run = assembleRoute(sheet, build);
          final calls = <(String, int)>[];
          while (run.ending == null && run.beat <= build.beats) {
            run.step();
            for (final wave in run.outgoingRadio) {
              calls.add((sheet.radioMounts[wave.from]!.channel, wave.digit));
            }
          }
          expect(run.ending?.won, isTrue);
          expect(calls, [
            ('A', index == 0 ? 1 : 0),
            if (sheet.slot != 7) ('B', 0),
          ]);
        }
      }
    },
  );

  test(
    'a shared dock listener hears both transmitters and each carrier hears one',
    () {
      final sheet = radioLinks.sheets[7];
      for (final (index, route) in radioBuilds[7].indexed) {
        final run = assembleRoute(sheet, route);
        final sender = index == 0 ? const Cell(5, 2) : const Cell(3, 3);
        final receiver = index == 0 ? const Cell(8, 4) : const Cell(4, 6);
        expect(run.radioPeers(sender).toSet(), {const Cell(2, 0), receiver});
        final other = index == 0 ? const Cell(3, 3) : const Cell(5, 2);
        expect(run.radioPeers(other).toSet(), {const Cell(2, 0)});
      }
    },
  );

  test('the East clock carries the bit onto its rotated outlet', () {
    for (final (near, far, stars) in [(0, 3, 3), (1, 1, 5)]) {
      final run = fitPieces(puzzleSet.sheets[5], [
        (BuildTool.clock, const Cell(6, 2), 1),
        (BuildTool.clock, const Cell(15, 5), 1),
        (BuildTool.junction, const Cell(8, 6), near),
        (BuildTool.junction, const Cell(10, 6), far),
      ]);
      final eastReads = <Cell>[];
      while (run.ending == null && run.beat < 70) {
        run.step();
        if (run.clockReads.any((read) => read.target == 1)) {
          eastReads.add(run.position);
        }
      }
      expect(eastReads, [const Cell(14, 8)]);
      expect((run.beat, run.solutionStars), (54, stars));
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
        (BuildTool.straight, BuildTool.elbow, 74),
        (BuildTool.elbow, BuildTool.straight, 80),
      ]) {
        final run = fitPieces(sheet, [
          (BuildTool.junction, const Cell(1, 1), 1),
          (BuildTool.junction, const Cell(3, 2), 3),
          (upper, const Cell(9, 3), upper == BuildTool.straight ? 2 : 4),
          (lower, const Cell(9, 4), lower == BuildTool.straight ? 1 : 3),
          (BuildTool.copy, const Cell(6, 2), 4),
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
        [(const Cell(5, 7), 1), (const Cell(8, 3), 1)],
        [(const Cell(2, 3), 0), (const Cell(8, 3), 1)],
      ),
      (
        15,
        [(const Cell(5, 2), 1), (const Cell(5, 6), 0), (const Cell(5, 6), 1)],
        [(const Cell(5, 2), 1), (const Cell(5, 6), 0), (const Cell(4, 7), 1)],
      ),
    ]) {
      final sheet = radioLinks.sheets[slot - 1];
      for (final (index, route) in radioBuilds[slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final calls = <(Cell, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          if (slot == 13 && run.clockReads.isNotEmpty) {
            // Both relays turn the plate before the token carrier enters N6.
            final carrier = run.pulses.singleWhere((p) => p.tokens == 1);
            expect((run.beat, carrier.position), index == 0
                ? (15, const Cell(11, 5))
                : (16, const Cell(12, 5)));
          }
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
      final sheet = radioLinks.sheets[25];
      for (final (index, route) in radioBuilds[25].indexed) {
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
