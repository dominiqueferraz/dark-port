import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/rail_builds.dart';

void main() {
  for (final (index, sheet) in slidingPlates.sheets.indexed) {
    test(
      '${sheet.number} replays both stops and keeps the build on Rewind',
      () {
        for (final route in railBuilds[index]) {
          final run = assembleRoute(sheet, route);
          play(run);
          expect(run.ending?.won, isTrue);
          expect((run.beat, run.solutionStars), (route.beats, route.stars));
          final stopped = Set.of(run.shiftedPlates);
          for (final (tool, position, _) in route.fits) {
            if (tool != BuildTool.tripSwitch) continue;
            final missing = JunctionMaze.fromBuild(run.build);
            expect(missing.dropFitting(position, null), isTrue);
            play(missing);
            expect(
              missing.ending?.won,
              isFalse,
              reason: 'Missing switch at $position',
            );
          }

          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.shiftedPlates, isEmpty);
          for (final (tool, position, _) in route.fits) {
            expect(rewind.fittedToolAt(position), tool);
          }
          play(rewind);
          expect(rewind.shiftedPlates, stopped);
          expect(
            (rewind.beat, rewind.solutionStars),
            (route.beats, route.stars),
          );
        }
      },
    );
  }

  test('Middle Landing needs exactly one East switch before the transfer', () {
    final sheet = slidingPlates.sheets[4];
    final token = assembleRoute(sheet, railBuilds[4].last);
    expect(token.switchTargetAt(const Cell(5, 3)), 1);
    expect(token.fit(const Cell(5, 1), BuildTool.tripSwitch), isTrue);
    play(token);
    expect(token.shiftedPlates, {0});
    expect((token.ending, token.openJoint), (MazeEnding.openEnd, const Cell(8, 4)));
  });

  test('Stop Check sends both bits across both plates in either trip order', () {
    const display = Cell(20, 5);
    for (final (index, route) in railBuilds[stopCheck.slot - 1].indexed) {
      final run = assembleRoute(stopCheck, route);
      final shifts = <int>[];
      final crossings = <(int, int)>[];
      while (run.ending == null && run.beat <= route.beats) {
        for (final pulse in run.pulses) {
          final plate = run.plateAt(pulse.position);
          if (pulse.heading == 0 &&
              (pulse.position.x == 8 || pulse.position.x == 11) &&
              plate >= 0) {
            crossings.add((plate, pulse.digit));
          }
        }
        run.step();
        shifts.addAll(run.trippedPlates);
      }
      expect(shifts, index == 0 ? [0, 1] : [1, 0]);
      expect(crossings, [(0, 1), (0, 0), (1, 1), (1, 0)]);
      expect(run.ending, MazeEnding.hexMatched);
      expect(run.hexValue(display), 9);
      expect(run.shiftedPlates, {0, 1});
      expect(run.collectedTokens, index == 0 ? isEmpty : {const Cell(2, 2)});
    }
  });

  test('Stop Check reads 6 with both plates at the upper stop', () {
    final run = JunctionMaze(sheet: stopCheck);
    expect(run.fit(const Cell(3, 5), BuildTool.straight), isTrue);
    for (var turn = 0; turn < 2; turn++) {
      expect(run.fit(const Cell(6, 3), BuildTool.copy), isTrue);
    }
    play(run);
    expect(run.shiftedPlates, isEmpty);
    expect(run.hexValue(const Cell(20, 5)), 6);
    expect(run.ending, MazeEnding.wrongHex);
  });

  test('Stop Check breaks at the seam if only the first plate slides', () {
    final run = assembleRoute(stopCheck, railBuilds[stopCheck.slot - 1].first);
    expect(run.dropFitting(const Cell(4, 6), null), isTrue);
    play(run);
    expect(run.shiftedPlates, {0});
    expect((run.ending, run.openJoint), (MazeEnding.openEnd, const Cell(10, 7)));
    expect(run.hexValue(const Cell(20, 5)), isNull);
  });

  test('the token approaches change when the pilot may trip its switch', () {
    for (final (slot, which, oldMount, newMount, failure, gap) in [
      (
        7,
        0,
        const Cell(7, 0),
        const Cell(11, 1),
        MazeEnding.openEnd,
        const Cell(9, 6),
      ),
      (
        7,
        1,
        const Cell(11, 1),
        const Cell(7, 0),
        MazeEnding.occupiedPlate,
        null,
      ),
      (
        9,
        0,
        const Cell(9, 0),
        const Cell(7, 0),
        MazeEnding.occupiedPlate,
        null,
      ),
      (
        9,
        0,
        const Cell(9, 0),
        const Cell(8, 1),
        MazeEnding.openEnd,
        const Cell(7, 6),
      ),
      (
        14,
        1,
        const Cell(4, 5),
        const Cell(8, 0),
        MazeEnding.openEnd,
        const Cell(4, 4),
      ),
    ]) {
      final run = assembleRoute(
        slidingPlates.sheets[slot - 1],
        railBuilds[slot - 1][which],
      );
      expect(run.dropFitting(oldMount, newMount), isTrue);
      play(run);
      expect(
        (run.ending, run.openJoint),
        (failure, gap),
        reason: '5.$slot at $newMount',
      );
    }
  });

  test('Closing Time uses the return to move West only on the shortcut', () {
    final sheet = slidingPlates.sheets[14];
    for (final (index, route) in railBuilds[14].indexed) {
      final run = assembleRoute(sheet, route);
      final shifts = <(int, int)>[];
      while (run.ending == null && run.beat < route.beats) {
        run.step();
        for (final plate in run.trippedPlates) {
          shifts.add((run.beat, plate));
        }
      }
      expect(shifts, [(7, 1), (index == 0 ? 9 : 13, 0)]);
      expect(run.registerBit, 1);
      expect(run.ending?.won, isTrue);

      final unsaved = assembleRoute(sheet, route);
      expect(unsaved.dropFitting(const Cell(6, 0), null), isTrue);
      play(unsaved);
      expect(unsaved.ending, MazeEnding.wrongReceiver);
    }
  });

  test('Switch Timing needs memory for delivery and a separate 1 for T1', () {
    JunctionMaze omit(Cell cell) {
      final run = assembleRoute(slidingPlates.sheets[6], railBuilds[6].last);
      expect(run.dropFitting(cell, null), isTrue);
      play(run);
      return run;
    }

    expect(omit(const Cell(0, 2)).ending, MazeEnding.wrongReceiver);
    expect(omit(const Cell(6, 3)).solutionStars, 1);
  });

  test(
    'the stored return needs the saved digit after the receipt',
    () {
      final sheet = slidingPlates.sheets[7];
      final shortcut = assembleRoute(sheet, railBuilds[7].last);
      for (var i = 0; i < 3; i++) {
        expect(shortcut.fit(const Cell(11, 1), BuildTool.junction), isTrue);
      }
      expect(shortcut.fit(const Cell(11, 3), BuildTool.invert), isTrue);
      play(shortcut);
      expect(shortcut.ending, MazeEnding.wrongReceiver);
      expect(shortcut.registerBit, 0);

      // Double Transfer leaves the same return reader available for construction.
      final doubleTransfer = slidingPlates.sheets.singleWhere(
        (s) => s.progressId == 'rail-double-transfer',
      );
      final earlyRead = assembleRoute(doubleTransfer, railBuilds[doubleTransfer.slot - 1].first);
      expect(earlyRead.dropFitting(const Cell(1, 4), const Cell(11, 3)), isTrue);
      expect(earlyRead.fit(const Cell(11, 3), BuildTool.read), isTrue);
      play(earlyRead);
      expect(
        (earlyRead.ending, earlyRead.openJoint),
        (MazeEnding.wrongReceiver, null),
      );
    },
  );

  test('the token loop changes which operand waits in the dock XOR', () {
    const gate = Cell(8, 4);
    for (final (index, route) in railBuilds[11].indexed) {
      final run = assembleRoute(slidingPlates.sheets[11], route);
      final waiting = <String>{};
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        final display = run.gateReading(gate);
        if (display != '· ·') waiting.add(display);
      }
      expect(waiting, {index == 0 ? '1 ·' : '· 1'});
      expect(run.ending, MazeEnding.lit);
    }
  });

  test('an occupied plate stops the run in either pulse order', () {
    for (final reverse in [false, true]) {
      final run = assembleRoute(
        slidingPlates.sheets.first,
        railBuilds.first.first,
      );
      final signal = MazePulse(const Cell(6, 3), 0, 0);
      final original = MazePulse(const Cell(3, 3), 0, 1)..tokens = 1;
      run.pulses = reverse ? [signal, original] : [original, signal];
      run.step();
      expect(run.ending, MazeEnding.occupiedPlate);
      expect(run.shiftedPlates, isEmpty);
      expect(
        (original.position, original.digit, original.tokens),
        (const Cell(4, 3), 1, 1),
      );
    }
  });

  test('two simultaneous requests move an empty plate once', () {
    final run = assembleRoute(
      slidingPlates.sheets.first,
      railBuilds.first.first,
    );
    run.pulses = [
      MazePulse(const Cell(6, 3), 0, 1),
      MazePulse(const Cell(8, 3), 2, 0),
    ];
    run.step();
    expect(run.ending, isNull);
    expect(run.shiftedPlates, {0});
    expect(run.pulses.map((p) => p.position), everyElement(const Cell(7, 3)));
  });

  test('a pulse can clear the rim on the switching beat', () {
    final run = assembleRoute(
      slidingPlates.sheets.first,
      railBuilds.first.first,
    );
    final original = MazePulse(const Cell(5, 3), 0, 1);
    run.pulses = [original, MazePulse(const Cell(8, 3), 2, 0)];
    run.step();
    expect(run.ending, isNull);
    expect(run.shiftedPlates, {0});
    expect(original.position, const Cell(6, 3));
  });

  test(
    'Call Ahead needs both the empty slide and the independent insert turn',
    () {
      final sheet = slidingPlates.sheets[3];
      final route = railBuilds[3].first;
      final run = assembleRoute(sheet, route);
      final axle = sheet.rotors.single;
      final bearing = sheet.plates.length;
      final start = run.worldCell(axle.center, axle.plate);
      while (run.shiftedPlates.isEmpty && run.ending == null) {
        run.step();
      }
      expect(
        run.worldCell(axle.center, axle.plate),
        start + sheet.plates.single.railOffset!,
      );
      expect(run.rotations[bearing], axle.openingTurns);
      play(run);
      expect(run.rotations[bearing], axle.openingTurns + 1);
      expect(run.ending, MazeEnding.lit);
      for (final (tool, at, _) in route.fits.where(
        (f) => f.$1 != BuildTool.junction,
      )) {
        final missing = JunctionMaze.fromBuild(run.build);
        expect(missing.dropFitting(at, null), isTrue);
        play(missing);
        expect(missing.ending?.won, isFalse, reason: tool.name);
      }
    },
  );
}
