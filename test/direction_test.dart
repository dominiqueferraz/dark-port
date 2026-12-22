import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/reference_builds.dart';

void main() {
  test('every printed and reference clip admits exactly the marked ends', () {
    for (final sheet in allMazeSheets) {
      for (final base in referenceBuilds(sheet)) {
        for (final clip in [...sheet.fixtures, ...base.build.readers.values]) {
          final tool = clip.part.clipTool;
          if (tool == null || !(tool.directionalClip || tool.twoWayClip)) {
            continue;
          }
          final at = base.fittingPosition(clip.at);
          final lanes = base.lanesAt(at)!;
          final forward = base.fittingHeading(clip);
          final reason = '${sheet.number} ${tool.label} ${cellLabel(clip.at)}';
          if (tool.twoWayClip) {
            final ends = base.clipPassage(clip);
            final turn = base.fiberTurns(clip.at);
            expect(
              {(ends.a + turn) % 4, (ends.b + turn) % 4},
              {lanes.single.a, lanes.single.b},
              reason: reason,
            );
          } else {
            expect(
              lanes.expand((lane) => [lane.a, lane.b]),
              contains((forward + 2) % 4),
              reason: reason,
            );
          }
          for (final side in lanes.expand((lane) => [lane.a, lane.b])) {
            final travel = (side + 2) % 4;
            final run = JunctionMaze.fromBuild(base.build)
              ..pulses = [MazePulse(at + headings[side], travel, 1)];
            run.step();
            if (tool.directionalClip && travel != forward) {
              expect(run.ending, MazeEnding.blockedPort, reason: reason);
              expect(
                run.activatedFittings,
                isNot(contains(clip.at)),
                reason: reason,
              );
            } else {
              expect(run.activatedFittings, contains(clip.at), reason: reason);
            }
          }
        }
      }
    }
  });

  test('Bit Wheel flips at G3 until a reversed clock feeds its outlet', () {
    final sheet = MazeSheet.atSlot(11);
    const clip = Cell(6, 2);
    for (final base in referenceBuilds(sheet)) {
      final reversed = JunctionMaze.fromBuild(base.build);
      reverseClock(reversed, const Cell(1, 1));
      for (final run in [base, reversed]) {
        final flips = <(int, int)>[];

        while (run.ending == null && run.beat < 80) {
          final before = run.digit;
          run.step();
          if (run.activatedFittings.contains(clip)) {
            flips.add((before, run.digit));
          }
        }
        expect(
          flips,
          base.fittedToolAt(const Cell(4, 2)) == BuildTool.invert
              ? [(0, 1), (1, 0)]
              : [(1, 0), (0, 1)],
        );
      }
      expect(base.ending, MazeEnding.outputFull);
      expect(reversed.ending, MazeEnding.blockedPort);
      expect(reversed.position, reversed.fittingPosition(clip));
      expect(reversed.beat, base.beat == 73 ? 64 : 68);
    }
  });

  test(
    'Alternate Return cannot bypass the outer loop by entering K5 backward',
    () {
      final run = fitPieces(slidingPlates.sheets[9], [
        (BuildTool.tripSwitch, const Cell(3, 2), 1),
        (BuildTool.toggle, const Cell(5, 2), 1),
        (BuildTool.turn, const Cell(1, 2), 1),
        (BuildTool.junction, const Cell(10, 5), 2),
        (BuildTool.invert, const Cell(8, 7), 2),
      ]);
      play(run);
      expect(
        (run.ending, run.beat, run.position),
        (MazeEnding.blockedPort, 14, const Cell(10, 4)),
      );
    },
  );
}
