import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/radio_builds.dart';

void main() {
  test(
    'Radio Links follows the existing campaign with independent progress',
    () {
      expect(mazeGroups.map((group) => group.number), [1, 2, 3, 4, 5, 6, 7]);
      expect(radioLinks.sheets.map((sheet) => sheet.number), [
        for (var n = 1; n <= 30; n++) '3.$n',
      ]);
      expect(
        allMazeSheets.map((sheet) => sheet.progressId).toSet(),
        hasLength(allMazeSheets.length),
      );
    },
  );

  for (final (index, sheet) in radioLinks.sheets.indexed) {
    test('${sheet.number} ${sheet.title} earns its stars through radio', () {
      var stars = 0;
      for (final route in radioBuilds[index]) {
        final run = assembleRoute(sheet, route);
        final hops = <RadioHop>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          hops.addAll(run.radioHops);
        }
        expect(run.ending?.won, isTrue);
        expect(run.beat, route.beats);
        expect(run.solutionStars, route.stars);
        expect(hops, isNotEmpty);
        stars |= run.solutionStars;
        final rewind = JunctionMaze.fromBuild(run.build);
        play(rewind);
        expect(rewind.solutionStars, run.solutionStars);
        expect(rewind.beat, run.beat);

        final miss = JunctionMaze.fromBuild(run.build);
        final (tool, cell, _) = route.fits.first;
        expect(miss.dropFitting(cell, null), isTrue, reason: tool.label);
        play(miss);
        expect(miss.ending?.won, isFalse);
      }
      expect(stars & 7, 7);
    });
  }

  test('A transmitted 0 arrives one beat later with an empty carrier', () {
    final run = assembleRoute(radioLinks.sheets[5], radioBuilds[5][1]);
    for (var i = 0; i < 10; i++) {
      run.step();
    }
    expect(run.beat, 10);
    expect(run.radioInFlight, isTrue);
    expect(run.pulses, isEmpty);
    expect(run.collectedTokens, {const Cell(3, 3)});
    final rewind = JunctionMaze.fromBuild(run.build);
    expect(rewind.radioInFlight, isFalse);
    expect(rewind.build.remaining(BuildTool.transceiver), 0);
    run.step();
    expect(run.beat, 11);
    expect(run.radioHops.single.digit, 0);
    expect(run.pulses.single.position, const Cell(10, 1));
    expect(run.pulses.single.tokens, 0);
    expect(run.pulses.single.incoming, isNull);
  });

  test('Coverage requires the same channel and reach in both directions', () {
    final run = fitPieces(radioLinks.sheets[3], radioBuilds[3].first.fits);
    expect(run.radioPeers(const Cell(4, 5)), [const Cell(7, 4)]);
    expect(run.radioPeers(const Cell(4, 1)), [const Cell(7, 2)]);
    final near = JunctionMaze(sheet: radioLinks.sheets[1]);
    expect(near.fit(const Cell(6, 0), BuildTool.omniAntenna), isTrue);
    play(near);
    expect(near.ending, MazeEnding.radioUnheard);
    expect(near.position, const Cell(6, 0));

    const antenna = RadioAntenna.directional;
    expect(antenna.covers(const Cell(7, 0), 0), isTrue);
    expect(antenna.covers(const Cell(8, 0), 0), isFalse);
    expect(antenna.covers(const Cell(4, 4), 0), isTrue);
    expect(antenna.covers(const Cell(3, 4), 0), isFalse);
    expect(antenna.covers(const Cell(-4, 0), 0), isFalse);
  });

  test('One RX loses both simultaneous arrivals and shows the collision', () {
    final miss = JunctionMaze(sheet: radioLinks.sheets[4]);
    expect(miss.fit(const Cell(3, 5), BuildTool.transceiver), isTrue);
    play(miss);
    expect(miss.ending, MazeEnding.radioCollision);
    expect(miss.radioHops.map((hop) => hop.digit), [1, 1]);
    expect(miss.radioCollisions, {const Cell(6, 3)});
    expect(miss.outputFilled, 0);
  });

  test(
    'Remote Turn stops the early carrier before it reenters the source',
    () {
      final run = fitPieces(radioLinks.sheets[8], radioBuilds[8].last.fits);
      expect(run.turnJunction(const Cell(4, 6)), isTrue);
      expect(run.turnJunction(const Cell(6, 6)), isTrue);
      expect(run.turnJunction(const Cell(6, 6)), isTrue);
      while (run.beat < 9 && run.ending == null) {
        run.step();
      }
      expect(run.clockReads.single.turn, 1);
      expect((run.position, run.heading), (const Cell(9, 6), 2));
      play(run);
      expect((run.ending, run.position, run.beat),
          (MazeEnding.openEnd, const Cell(1, 6), 17));
      expect(run.openJoint, run.sheet.source);
      expect(run.dockReceipt, (beat: 11, token: false));
    },
  );

  test(
    'B turns the fitted north–south passage before A crosses it westbound',
    () {
      for (final slot in [10, 29]) {
        final sheet = radioLinks.sheets[slot - 1];
        for (final route in radioBuilds[slot - 1]) {
          final run = assembleRoute(sheet, route);
          final calls = <String, int>{};
          final crossings = <(int, int, int)>[];
          while (run.ending == null) {
            run.step();
            for (final wave in run.outgoingRadio) {
              calls[sheet.radioMounts[wave.from]!.channel] = wave.digit;
            }
            for (final pulse in run.pulses) {
              if (pulse.position == const Cell(13, 11)) {
                crossings.add((pulse.digit, pulse.heading, run.turns));
              }
            }
          }
          expect(calls, {'A': slot == 10 ? 0 : 1, 'B': 1});
          expect(crossings, [(1, 1, 0), (0, 2, 1)]);
        }
      }
    },
  );

  test('Second Call holds West, turns East by relay, then turns West', () {
    for (final route in radioBuilds[13]) {
      final run = assembleRoute(radioLinks.sheets[13], route);
      final calls = <(String, int)>[];
      final clocks = <(int, int, int)>[];
      while (run.ending == null) {
        run.step();
        for (final hop in run.radioHops) {
          calls.add((run.sheet.radioMounts[hop.to]!.channel, hop.digit));
        }
        for (final read in run.clockReads) {
          clocks.add((run.beat, read.target, read.input));
        }
      }
      expect(calls, [('A', 1), ('B', 0), ('A', 0)]);
      expect(clocks, [(10, 0, 0), (18, 1, 1), (24, 0, 1)]);
      expect(run.dockReceipt?.beat, 22);
    }
  });

  test('Split Horizon separates two simultaneous calls by antenna aim', () {
    final sheet = radioLinks.sheets[17];
    final route = radioBuilds[17].first;
    final separate = assembleRoute(sheet, route);
    while (!separate.radioInFlight) {
      separate.step();
    }
    separate.step();
    expect(separate.radioHops.map((hop) => (hop.to, hop.digit)), [
      (const Cell(4, 4), 1),
      (const Cell(6, 7), 0),
    ]);
    expect(separate.radioCollisions, isEmpty);

    final overlap = assembleRoute(sheet, route);
    for (var turn = 0; turn < 3; turn++) {
      expect(
        overlap.fit(const Cell(2, 7), BuildTool.directionalAntenna),
        isTrue,
      );
    }
    play(overlap);
    expect(overlap.ending, MazeEnding.radioCollision);
    expect(overlap.radioCollisions, {const Cell(4, 4)});
  });

  test('Channel Exchange needs both B listeners before the last A call', () {
    for (final route in radioBuilds[25]) {
      final run = assembleRoute(radioLinks.sheets[25], route);
      final calls = <List<(String, int)>>[];
      final clocks = <(int, int)>[];
      while (run.ending == null) {
        run.step();
        if (run.radioHops.isNotEmpty) {
          calls.add([
            for (final hop in run.radioHops)
              (run.sheet.radioMounts[hop.to]!.channel, hop.digit),
          ]);
        }
        for (final read in run.clockReads) {
          clocks.add((read.target, read.input));
        }
      }
      expect(calls, [
        [('A', 1)],
        [('B', 1), ('B', 1)],
        [('C', 0)],
        [('A', 0)],
        [('B', 0), ('B', 0)],
        [('C', 1)],
        [('A', 1)],
      ]);
      expect(clocks, [(0, 1), (1, 1), (2, 1), (0, 0), (1, 0), (2, 0), (0, 1)]);
      expect(run.ending, MazeEnding.lit);
    }
  });

  test(
    'Selective Hearing can lose one call while the other RX still launches',
    () {
      final sheet = radioLinks.sheets[23];
      final run = assembleRoute(sheet, radioBuilds[23].first);
      const upper = Cell(8, 2), lower = Cell(8, 6);
      // Turn the upper receiver from south back to west. Both TX are now in its sector.
      expect(run.fit(upper, BuildTool.directionalAntenna), isTrue);
      while (!run.radioInFlight && run.ending == null) {
        run.step();
      }
      run.step();
      expect(run.radioCollisions, {upper});
      expect(run.pulses.map((p) => (p.position, p.digit)), [(lower, 1)]);
      play(run);
      expect(run.turns, 0);
      expect(run.ending, MazeEnding.openEnd);
    },
  );

  test(
    'Quiet Crossing needs a collision at the shared RX for either route',
    () {
      final sheet = radioLinks.sheets[24];
      const shared = Cell(10, 5);
      for (final route in radioBuilds[24]) {
        final run = assembleRoute(sheet, route);
        while (!run.radioInFlight && run.ending == null) {
          run.step();
        }
        run.step();
        expect(run.radioCollisions, {shared});
        expect(run.pulses.map((p) => (p.position, p.digit)).toSet(), {
          (const Cell(14, 2), 1),
          (const Cell(14, 8), 1),
        });
        play(run);
        expect(run.dockReceipt, isNotNull);
        expect(run.ending, MazeEnding.lit);
      }

      // Shorten only the upper feed. Two distinct arrivals leak onto the dock lead.
      final mixed = fitPieces(sheet, radioBuilds[24].first.fits);
      final leaked = <int>[];
      while (mixed.ending == null) {
        mixed.step();
        expect(mixed.radioCollisions, isEmpty);
        if (mixed.pulses.any((p) => p.position == shared)) {
          leaked.add(mixed.beat);
        }
      }
      expect(leaked, [14, 18]);
      expect(mixed.ending, MazeEnding.wrongDock);
    },
  );

  test(
    'Beat Exchange loses both calls when the two transmitter leads tie',
    () {
      final sheet = radioLinks.sheets[22];
      final full = radioBuilds[22].first;
      final run = assembleRoute(sheet, (
        fits: full.fits,
        junctions: [(const Cell(3, 2), 1)],
        beats: 15,
        stars: 0,
      ));
      play(run);
      expect(run.beat, 15);
      expect(run.ending, MazeEnding.radioCollision);
      expect(run.radioCollisions, {const Cell(7, 2)});
      expect(run.outputFilled, 0);
    },
  );

  test('Moving a radio fitting updates stock and leaves the destination role intact', () {
    final run = JunctionMaze(sheet: radioLinks.sheets[1]);
    expect(run.fit(const Cell(6, 0), BuildTool.omniAntenna), isTrue);
    expect(run.dropFitting(const Cell(6, 0), const Cell(6, 3)), isTrue);
    expect(run.build.remaining(BuildTool.omniAntenna), 0);
    expect(run.antennaAt(const Cell(6, 0)), isNull);
    expect(run.radioPeers(const Cell(6, 3)), [const Cell(10, 3)]);
    expect(run.dropFitting(const Cell(6, 3), const Cell(10, 3)), isTrue);
    expect(run.build.remaining(BuildTool.omniAntenna), 1);
    expect(run.antennaAt(const Cell(10, 3)), RadioAntenna.omni);
    expect(run.build.hasEdits, isFalse);
  });
}
