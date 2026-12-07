import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';

void main() {
  test('Double Spiral has real fiber in every cell at every bearing', () {
    final run = JunctionMaze(sheet: doubleSpiral);
    expect(doubleSpiral.rotors, hasLength(2));
    for (var a = 0; a < 4; a++, run.turnRotor(0)) {
      for (var b = 0; b < 4; b++, run.turnRotor(1)) {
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

  test(
    'live mounts share three crossings and restore straight paths when moved',
    () {
      final run = JunctionMaze(sheet: doubleSpiral);
      final mounts = doubleSpiral.crossingMounts.toList();
      expect(mounts, hasLength(10));
      for (final p in mounts) {
        expect(run.lanesAt(p), junctionPassages.first);
        expect(run.canFit(p, BuildTool.junction), isTrue);
        expect(run.canFit(p, BuildTool.elbow), isFalse);
      }
      for (final p in mounts.take(3)) {
        run.fit(p, BuildTool.junction);
        run.fit(p, BuildTool.junction);
      }
      expect(run.fit(mounts[3], BuildTool.junction), isFalse);
      expect(run.dropFitting(mounts[0], mounts[3]), isTrue);
      expect(run.lanesAt(mounts[0]), junctionPassages.first);
      expect(run.lanesAt(mounts[3]), junctionPassages[1]);
      expect(run.dropFitting(mounts[3], null), isTrue);
      expect(run.lanesAt(mounts[3]), junctionPassages.first);
      expect(run.build.remaining(BuildTool.junction), 1);
    },
  );

  test(
    'six static pairs require three placements, with distinct winning wirings',
    () {
      final sheet = doubleSpiral, mounts = sheet.crossingMounts.toList();
      // A fitted straight crossing has the same two paths as an empty mount.
      Iterable<MazeBuild> layouts(MazeBuild build, int start) sync* {
        yield build;
        if (build.remaining(BuildTool.junction) == 0) return;
        for (var i = start; i < mounts.length; i++) {
          final run = JunctionMaze.fromBuild(build);
          run.fit(mounts[i], BuildTool.junction);
          for (var pairing = 1; pairing <= 2; pairing++) {
            run.fit(mounts[i], BuildTool.junction);
            yield* layouts(run.build.copy(), i + 1);
          }
        }
      }

      var count = 0;
      final results = <(int, int), int>{};
      final winningMounts = <Cell>{};
      final bearings = JunctionMaze(sheet: sheet);
      for (var a = 0; a < 4; a++, bearings.turnRotor(0)) {
        for (var b = 0; b < 4; b++, bearings.turnRotor(1)) {
          for (final build in layouts(bearings.build, 0)) {
            final run = JunctionMaze.fromBuild(build);
            final initial = [...run.rotations];
            count++;
            while (run.ending == null && run.beat <= 400) {
              run.step();
            }
            expect(run.ending, isNotNull);
            expect(run.rotations, initial);
            if (!run.ending!.won) continue;
            expect(run.litSinks, hasLength(6));
            expect(build.remaining(BuildTool.junction), 0);
            winningMounts.addAll(build.tiles.keys.map((p) => p.local));
            results.update(
              (run.beat, run.solutionStars),
              (v) => v + 1,
              ifAbsent: () => 1,
            );
          }
        }
      }
      expect(count, 18576);
      expect(results, {(163, 3): 4, (171, 5): 8});
      expect(winningMounts, hasLength(7));
    },
  );

  test('one misplaced crossing exchanges the last two receivers', () {
    final run = fitPieces(doubleSpiral, const [
      (BuildTool.junction, Cell(2, 9), 2),
      (BuildTool.junction, Cell(6, 6), 3),
      (BuildTool.junction, Cell(10, 3), 2),
    ]);
    for (var i = 0; i < 3; i++) {
      run.turnRotor(0);
      run.turnRotor(1);
    }
    final moved = JunctionMaze.fromBuild(run.build);
    expect(moved.dropFitting(const Cell(2, 9), const Cell(1, 1)), isTrue);
    play(moved);
    expect(
      moved.litSinks,
      doubleSpiral.dispatches.take(4).map((d) => d.sink).toSet(),
    );
    expect(moved.sourceIndex, 4);
    expect(moved.ending, MazeEnding.wrongSink);
    expect(moved.position, doubleSpiral.dispatches[5].sink);
    final users = {for (final p in run.build.tiles.keys) p.local: <int>{}};
    while (run.ending == null && run.beat < 200) {
      run.step();
      users[run.position]?.add(run.sourceIndex);
    }
    // Each of the three pieces must carry two independent deliveries.
    expect(users.values.map((sources) => sources.length), everyElement(2));
    expect(run.ending, MazeEnding.allLit);
    expect(run.solutionStars, 5);
  });
}
