import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_builds.dart';
import 'support/maze_replay.dart';

void main() {
  test('the 32 memory sheets retain the Full Coverage trio', () {
    expect(routeMemory.sheets.map((s) => s.slot), [
      for (var i = 1; i <= 32; i++) i,
    ]);
    expect(
      routeMemory.sheets.where((s) => s.coverageStar).map((s) => s.progressId),
      ['memory-held-comparison', 'memory-two-reports', 'memory-final-dispatch'],
    );
  });
  final gateAt = const Cell(6, 2);
  JunctionMaze comparison(BuildTool gate) {
    final run = JunctionMaze(sheet: routeMemory.sheets[2]);
    // Exercise the same three-lead seat with each gate's truth table.
    run.build.readers[gateAt] = FiberReceiver(gateAt, 0, gate.part!);
    return run;
  }

  test('all three gates pair either arrival order and retain both tokens', () {
    const tables = {
      BuildTool.xor: [0, 1, 1, 0],
      BuildTool.and: [0, 0, 0, 1],
      BuildTool.or: [0, 1, 1, 1],
    };
    for (final entry in tables.entries) {
      for (var bits = 0; bits < 4; bits++) {
        for (final sideFirst in [true, false]) {
          final run = comparison(entry.key);
          final rear = MazePulse(gateAt - headings[0], 0, bits >> 1)
            ..tokens = 1;
          final side = MazePulse(gateAt - headings[1], 1, bits & 1)..tokens = 2;
          run.pulses = sideFirst ? [side, rear] : [rear, side];
          run.step();
          final result = run.pulses.single;
          expect(
            (result.position, result.heading, result.digit, result.tokens),
            (gateAt, 0, entry.value[bits], 3),
          );
          expect(run.gateReading(gateAt), '· ·');
        }
      }
    }
  });

  test(
    'a gate holds zero across beats, rejects a busy inlet and rewinds empty',
    () {
      final run = comparison(BuildTool.xor);
      run.pulses = [
        MazePulse(gateAt - headings[0], 0, 0),
        MazePulse(const Cell(6, 0), 1, 1),
      ];
      run.step();
      expect(run.gateReading(gateAt), '0 ·');
      expect(run.pulses.single.position, const Cell(6, 1));
      final rewind = JunctionMaze.fromBuild(run.build);
      expect(rewind.gateReading(gateAt), '· ·');
      run.step();
      expect(run.pulses.single.digit, 1);
      expect(run.gateReading(gateAt), '· ·');
      final busy = comparison(BuildTool.xor);
      busy.pulses = [
        for (final bit in [0, 1]) MazePulse(gateAt - headings[0], 0, bit),
      ];
      busy.step();
      expect(busy.ending, MazeEnding.gateBusy);
      final waiting = comparison(BuildTool.xor);
      waiting.pulses = [MazePulse(gateAt - headings[0], 0, 0)];
      waiting.step();
      expect(waiting.ending, MazeEnding.gateWaiting);
    },
  );

  test(
    'reads use the opening value of the beat, including a simultaneous write',
    () {
      for (final writeFirst in [true, false]) {
        final run = assembleRoute(routeMemory.sheets[1], memoryBuilds[1].first);
        final writer = MazePulse(const Cell(0, 2), 0, 1);
        final reader = MazePulse(const Cell(4, 4), 2, 1);
        run.pulses = writeFirst ? [writer, reader] : [reader, writer];
        run.step();
        expect(reader.digit, 0);
        expect(writer.digit, 1);
        expect(run.registerBit, 1);
        run.pulses = [MazePulse(const Cell(4, 4), 2, 0)];
        run.step();
        expect(run.pulses.single.digit, 1);
        expect(run.registerBit, 1);
        expect(JunctionMaze.fromBuild(run.build).registerBit, 0);
      }
    },
  );

  test('the comparisons depend on which fiber supplies the second operand', () {
    for (final (slot, junction, turns) in [
      (3, const Cell(3, 1), 2),
      (4, const Cell(5, 0), 2),
    ]) {
      final run = assembleRoute(
        routeMemory.sheets[slot - 1],
        memoryBuilds[slot - 1].first,
      );
      for (var i = 0; i < turns; i++) {
        expect(run.turnJunction(junction), isTrue);
      }
      play(run);
      expect(run.ending, MazeEnding.openEnd);
      expect(run.litSinks, isEmpty);
    }
    // Swapping the gates in Two Reports makes the stored 0 veto the final 1.
    final run = assembleRoute(routeMemory.sheets[23], memoryBuilds[23].first);
    for (final cell in [const Cell(3, 1), const Cell(6, 1)]) {
      expect(run.dropFitting(cell, null), isTrue);
    }
    for (var i = 0; i < 3; i++) {
      expect(run.fit(const Cell(3, 1), BuildTool.and), isTrue);
      expect(run.fit(const Cell(6, 1), BuildTool.or), isTrue);
    }
    play(run);
    expect(run.ending, MazeEnding.wrongReceiver);
  });

  for (final (index, sheet) in routeMemory.sheets.indexed) {
    test('${sheet.number} ${sheet.title} earns all its stars', () {
      var stars = 0;
      for (final route in memoryBuilds[index]) {
        final run = assembleRoute(sheet, route);
        play(run);
        expect(
          (run.ending?.won, run.beat, run.solutionStars),
          (true, route.beats, route.stars),
          reason: '${run.ending} at ${run.position}',
        );
        stars |= run.solutionStars;
        for (final (tool, cell, _) in route.fits) {
          if (sheet.slot <= hexReadout.slot && !tool.gate && !tool.memoryClip) {
            continue;
          }
          final miss = JunctionMaze.fromBuild(run.build);
          expect(miss.dropFitting(cell, null), isTrue);
          play(miss);
          expect(
            miss.ending!.won,
            isFalse,
            reason: 'Removed ${tool.label} at $cell',
          );
        }
      }
      expect(stars & 7, 7);
    });
  }
}
