import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/memory_builds.dart';

void main() {
  test('Dispatch Matrix can restore 1 on either side of the radio gap', () {
    final sheet = routeMemory.sheets[25];
    for (final (index, rx, bit) in [
      (0, const Cell(16, 4), 1),
      (1, const Cell(15, 0), 0),
    ]) {
      final run = assembleRoute(sheet, memoryBuilds[25][index]);
      final arrivals = <(Cell, int)>[];
      while (run.ending == null && run.beat < memoryBuilds[25][index].beats) {
        run.step();
        for (final hop in run.radioHops) {
          arrivals.add((hop.to, hop.digit));
        }
      }
      expect(arrivals, [(rx, bit)]);
      expect(run.ending?.won, isTrue);
    }
  });

  for (final sheet in routeMemory.sheets.take(5)) {
    test(
      '${sheet.number} requires a routing decision with any legal fitting',
      () {
        final tool = sheet.stock.keys.single;
        expect(sheet.stock[tool], 1);
        final empty = JunctionMaze(sheet: sheet);
        play(empty);
        expect(empty.ending!.won, isFalse);
        var legal = 0;
        for (var y = 0; y < sheet.height; y++) {
          for (var x = 0; x < sheet.width; x++) {
            final at = Cell(x, y);
            final build = JunctionMaze(sheet: sheet);
            if (!build.canFit(at, tool)) continue;
            for (var turn = 0; turn < (tool.fourHeadings ? 4 : 2); turn++) {
              expect(build.fit(at, tool), isTrue);
              final run = JunctionMaze.fromBuild(build.build);
              play(run);
              expect(
                run.ending!.won,
                isFalse,
                reason: '${tool.label} at $at, turn $turn',
              );
              legal++;
            }
          }
        }
        expect(legal, greaterThan(1));
      },
    );
  }

  test(
    'fully fitted routes still depend on dock, branch and clock choices',
    () {
      for (final (slot, at, ending) in [
        (5, const Cell(2, 2), MazeEnding.gateBusy),
        (10, const Cell(6, 8), MazeEnding.wrongDock),
        (25, const Cell(14, 4), MazeEnding.locked),
      ]) {
        final run = assembleRoute(
          routeMemory.sheets[slot - 1],
          memoryBuilds[slot - 1].first,
        );
        expect(run.turnJunction(at), isTrue);
        play(run);
        expect(run.ending, ending, reason: run.sheet.number);
      }
      final undocked = fitPieces(
        routeMemory.sheets[6],
        memoryBuilds[6].first.fits,
      );
      play(undocked);
      expect(undocked.ending, MazeEnding.missingReceipt);
      final handoff = assembleRoute(
        routeMemory.sheets[7],
        memoryBuilds[7].last,
      );
      expect(handoff.dropFitting(const Cell(8, 4), null), isTrue);
      expect(handoff.fit(const Cell(9, 2), BuildTool.write), isTrue);
      play(handoff);
      expect(handoff.ending, MazeEnding.wrongReceiver);
      final swapped = assembleRoute(
        routeMemory.sheets[12],
        memoryBuilds[12].first,
      );
      const sum = Cell(16, 0), carry = Cell(14, 4);
      expect(swapped.dropFitting(sum, null), isTrue);
      expect(swapped.dropFitting(carry, null), isTrue);
      expect(swapped.fit(sum, BuildTool.and), isTrue);
      expect(swapped.fit(carry, BuildTool.xor), isTrue);
      play(swapped);
      expect(swapped.ending, MazeEnding.wrongOutput);
      expect(swapped.outputFilled, 0);
      final bothZero = assembleRoute(routeMemory.sheets[5], memoryBuilds[5].first);
      expect(bothZero.fit(const Cell(1, 2), BuildTool.read), isTrue);
      play(bothZero);
      expect(bothZero.ending, MazeEnding.wrongReceiver);
    },
  );

  test('the later sheets need each moving bearing on both routes', () {
    for (final sheet in routeMemory.sheets.where((s) => s.slot >= 12 && s.slot < routeMemory.finale.slot)) {
      for (final route in memoryBuilds[sheet.slot - 1]) {
        for (final target in sheet.clockTargets) {
          final run = assembleRoute(sheet, route);
          final held = run.rotations[target];
          while (run.ending == null && run.beat < 2500) {
            run.step();
            run.rotations[target] = held;
          }
          expect(
            run.ending?.won,
            isFalse,
            reason:
                '${sheet.title}, ${route.beats} beats, held ${sheet.targetMark(target)}',
          );
        }
      }
    }
  });

  test('changing the sample or the clock lead breaks a fitted delivery', () {
    // Move one correctly oriented clip while keeping all the other fittings.
    for (final (slot, tool, from, to, taps, ending) in [
      (
        14,
        BuildTool.read,
        const Cell(6, 0),
        const Cell(2, 4),
        1,
        MazeEnding.openEnd,
      ),
      (
        16,
        BuildTool.clock,
        const Cell(2, 4),
        const Cell(6, 2),
        1,
        MazeEnding.openEnd,
      ),
      (
        15,
        BuildTool.write,
        const Cell(1, 6),
        const Cell(3, 4),
        1,
        MazeEnding.wrongReceiver,
      ),
      (
        12,
        BuildTool.write,
        const Cell(8, 4),
        const Cell(6, 4),
        1,
        MazeEnding.wrongOutput,
      ),
      (
        19,
        BuildTool.write,
        const Cell(3, 1),
        const Cell(1, 9),
        1,
        MazeEnding.wrongReceiver,
      ),
      (
        23,
        BuildTool.read,
        const Cell(2, 4),
        const Cell(2, 8),
        1,
        MazeEnding.openEnd,
      ),
      (
        21,
        BuildTool.read,
        const Cell(10, 15),
        const Cell(1, 11),
        1,
        MazeEnding.openEnd,
      ),
      (
        24,
        BuildTool.read,
        const Cell(8, 1),
        const Cell(10, 3),
        1,
        MazeEnding.missingReceipt,
      ),
    ]) {
      final sheet = routeMemory.sheets[slot - 1];
      final run = assembleRoute(sheet, memoryBuilds[slot - 1].first);
      expect(run.dropFitting(from, null), isTrue);
      for (var i = 0; i < taps; i++) {
        expect(run.fit(to, tool), isTrue);
      }
      play(run);
      expect(run.ending, ending, reason: sheet.title);
    }
  });

  test('the selected launch passage must match the post-XOR outlet', () {
    const launch = Cell(1, 2), outlet = Cell(13, 5);
    for (final slot in [17, 27]) {
      final sheet = routeMemory.sheets[slot - 1];
      for (final (index, route) in memoryBuilds[slot - 1].indexed) {
        final run = assembleRoute(sheet, route);
        final mismatched = JunctionMaze.fromBuild(run.build);
        final open = JunctionMaze.fromBuild(run.build);
        expect(open.dropFitting(launch, null), isTrue);
        play(open);
        expect(open.ending, MazeEnding.openEnd);

        // Change only the last elbow to the other route's receiving path.
        final other = memoryBuilds[slot - 1][1 - index];
        final taps = other.fits.singleWhere((fit) => fit.$2 == outlet).$3;
        expect(mismatched.dropFitting(outlet, null), isTrue);
        for (var i = 0; i < taps; i++) {
          expect(mismatched.fit(outlet, BuildTool.elbow), isTrue);
        }
        play(mismatched);
        expect(mismatched.ending, MazeEnding.wrongReceiver, reason: sheet.title);

        final calls = <(int, int)>[];
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          calls.addAll(run.outgoingRadio.map((w) => (w.digit, run.registerBit)));
        }
        expect(calls, index == 0 ? [(0, 1)] : [(1, 0)]);
        expect((run.ending, run.beat, run.solutionStars), (MazeEnding.lit, route.beats, route.stars));
      }
    }
  });

  test(
    'receiver coverage, clock targets and gate assignment change the result',
    () {
      JunctionMaze shortRoute(int slot) => assembleRoute(
        routeMemory.sheets[slot - 1],
        memoryBuilds[slot - 1].first,
      );

      // Keep the assembled fibers and change only which RX hears the call.
      const tx = Cell(4, 2);
      for (final slot in [17, 27]) {
        final sheet = routeMemory.sheets[slot - 1];
        for (final route in memoryBuilds[slot - 1]) {
          final both = assembleRoute(sheet, route);
          final single = JunctionMaze.fromBuild(both.build);
          expect(both.radioPeers(tx).toSet(), {const Cell(7, 0), const Cell(7, 5)});
          play(both);
          expect((both.ending, both.beat), (MazeEnding.lit, route.beats));
          expect(single.fit(tx, BuildTool.directionalAntenna), isTrue);
          expect(single.radioPeers(tx), [const Cell(7, 5)]);
          play(single);
          expect(single.ending, MazeEnding.gateWaiting, reason: sheet.title);
        }
      }

      final onePlate = shortRoute(20);
      // Keep the input facing west and target the other plate.
      for (var i = 0; i < 2; i++) {
        expect(onePlate.fit(const Cell(5, 0), BuildTool.clock), isTrue);
      }
      play(onePlate);
      expect(onePlate.ending, MazeEnding.openEnd);

      final swapped = shortRoute(22);
      const pilot = Cell(7, 1), carry = Cell(9, 5);
      expect(swapped.dropFitting(pilot, null), isTrue);
      expect(swapped.dropFitting(carry, null), isTrue);
      expect(swapped.fit(pilot, BuildTool.and), isTrue);
      expect(swapped.fit(carry, BuildTool.xor), isTrue);
      play(swapped);
      expect(swapped.ending, MazeEnding.wrongDock);
    },
  );

  test(
    'all earlier parts, terminals and board mechanics return in Group 4',
    () {
      final previous = mazeGroups.take(3).expand((g) => g.sheets);
      final earlier = previous.expand(PuzzleLesson.forSheet).toSet()
        ..remove(PuzzleLesson.introduction);
      expect(
        routeMemory.sheets.expand(PuzzleLesson.forSheet).toSet(),
        containsAll(earlier),
      );
      final revisited = <FiberPart>{};
      for (final (i, sheet) in routeMemory.sheets.indexed) {
        for (final route in memoryBuilds[i]) {
          final run = assembleRoute(sheet, route);
          while (run.ending == null && run.beat <= route.beats) {
            final arriving = [...run.pulses];
            run.step();
            for (final p in arriving) {
              final part = run.readerAt(p.position);
              final heading = p.incoming;
              if (part == null || heading == null) continue;
              if (part.reads(heading) ||
                  (part.part == FiberPart.copy &&
                      part.heading.isEven != heading.isEven)) {
                revisited.add(part.part);
              }
            }
          }
          expect(run.ending?.won, isTrue, reason: sheet.number);
        }
      }
      expect(
        revisited,
        containsAll(
          previous.expand((s) => s.fixtures).map((f) => f.part).toSet(),
        ),
      );
    },
  );

  test(
    'Second Shift hands the plate position and stored bit to source two',
    () {
      final sheet = routeMemory.sheets[7];
      for (final route in memoryBuilds[7]) {
        final run = assembleRoute(sheet, route);
        final hops = <(int, String, int)>{};
        while (run.ending == null && run.beat <= route.beats) {
          run.step();
          if (run.sourceIndex == 1) {
            expect(run.registerBit, 1);
            expect(run.rotations.single, 1);
          }
          for (final hop in run.radioHops) {
            hops.add((
              run.sourceIndex,
              sheet.radioMounts[hop.from]!.channel,
              hop.digit,
            ));
          }
        }
        expect(hops, {(0, 'A', 1), (1, 'B', 0)});
        expect(run.ending, MazeEnding.allLit);
      }
    },
  );

  test('One Behind reports the old bit on each overwrite', () {
    final sheet = routeMemory.sheets[8];
    for (final (index, route) in memoryBuilds[8].indexed) {
      final sample = index == 0 ? const Cell(4, 3) : const Cell(7, 4);
      final run = assembleRoute(sheet, route);
      final writes = <int>[];
      final reads = <int>[];
      while (run.ending == null && run.beat <= route.beats) {
        final samples = run.pulses.any((p) =>
            p.position + headings[p.heading] == sample);
        run.step();
        if (run.activatedFittings.contains(index == 0 ? const Cell(5, 2) : const Cell(7, 0))) {
          writes.add(run.registerBit);
        }
        if (samples) {
          reads.add(
            run.pulses.singleWhere((p) => p.position == sample).digit,
          );
        }
      }
      expect(writes, [1, 1, 0, 0, 1]);
      expect(reads, [0, 1, 1, 0, 0]);
      expect(run.ending, MazeEnding.outputFull);
      final late = assembleRoute(sheet, route);
      if (index == 0) {
        expect(late.dropFitting(const Cell(4, 3), null), isTrue);
        expect(late.fit(const Cell(5, 4), BuildTool.read), isTrue);
      } else {
        expect(late.dropFitting(const Cell(7, 0), null), isTrue);
        expect(late.fit(const Cell(5, 2), BuildTool.write), isTrue);
      }
      play(late);
      expect(late.ending, MazeEnding.wrongOutput);
    }
  });

  test('Quiet Reference cancels only the middle receiver', () {
    for (final route in memoryBuilds[9]) {
      final run = assembleRoute(routeMemory.sheets[9], route);
      final collisions = <Cell>[];
      final decoded = <(Cell, int)>{};
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        collisions.addAll(run.radioCollisions);
        for (final hop in run.radioHops) {
          if (!run.radioCollisions.contains(hop.to)) {
            decoded.add((hop.to, hop.digit));
          }
        }
      }
      expect(collisions, [const Cell(10, 5)]);
      final cleared = route.stars & 8 != 0;
      expect(decoded, {
        (const Cell(14, 2), 1),
        (const Cell(14, 8), cleared ? 1 : 0),
      });
      expect(run.registerBit, cleared ? 0 : 1);
      expect(run.dockReceipt, isNotNull);
      expect(run.ending, MazeEnding.lit);
    }
  });

  test(
    'all gate input pairs and arrival orders occur in playable circuits',
    () {
      final timing = <int>{};
      for (final slot in [11, 13, 6]) {
        final sheet = routeMemory.sheets[slot - 1];
        for (final route in memoryBuilds[slot - 1]) {
          final run = assembleRoute(sheet, route);
          final rear = <Cell, (int, int)>{}, side = <Cell, (int, int)>{};
          final samples = <FiberPart, List<(int, int, int)>>{};
          while (run.ending == null && run.beat <= route.beats) {
            for (final p in run.pulses) {
              final at = p.position + headings[p.heading];
              final gate = run.readerAt(at);
              if (gate?.part.clipTool?.gate != true) continue;
              final inlet = p.heading == gate!.heading ? rear : side;
              expect(inlet.containsKey(at), isFalse);
              inlet[at] = (p.digit, run.beat + 1);
            }
            run.step();
            for (final p in run.pulses) {
              final at = p.position;
              if (!rear.containsKey(at) || !side.containsKey(at)) continue;
              final (a, rearBeat) = rear.remove(at)!;
              final (b, sideBeat) = side.remove(at)!;
              timing.add(rearBeat.compareTo(sideBeat));
              (samples[run.readerAt(at)!.part] ??= []).add((a, b, p.digit));
            }
          }
          if (slot == 6) {
            expect(run.ending, MazeEnding.lit);
            expect(samples[FiberPart.xor], hasLength(1));
            continue;
          }
          expect(run.ending, MazeEnding.outputFull);
          expect(
            samples.keys.toSet(),
            slot == 11 ? {FiberPart.or} : {FiberPart.xor, FiberPart.and},
          );
          for (final entry in samples.entries) {
            // The next lap can already be in flight when OUT accepts the last carry.
            expect(entry.value.take(4).toSet(), {
              for (final a in [0, 1])
                for (final b in [0, 1])
                  (
                    a,
                    b,
                    switch (entry.key) {
                      FiberPart.or => a | b,
                      FiberPart.and => a & b,
                      FiberPart.xor => a ^ b,
                      _ => throw StateError('Unexpected gate'),
                    },
                  ),
            });
          }
        }
        if (slot == 6) continue;
        final direct = fitPieces(sheet, memoryBuilds[slot - 1].first.fits);
        play(direct);
        expect(direct.ending, MazeEnding.gateBusy);
      }
      expect(timing, {-1, 0, 1});
    },
  );
}
