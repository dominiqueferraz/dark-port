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

  test('every winning build drives both discs and par is attainable', () {
    final sheet = doubleSpiral;
    Iterable<MazeBuild> settings(
      Iterable<MazeBuild> starts,
      int count,
      bool Function(JunctionMaze) adjust,
    ) sync* {
      for (final start in starts) {
        yield start;
        final run = JunctionMaze.fromBuild(start);
        for (var setting = 1; setting < count; setting++) {
          if (!adjust(run)) break;
          yield run.build.copy();
        }
      }
    }

    Iterable<MazeBuild> builds = [MazeBuild(sheet)];
    for (final (disc, _) in sheet.rotors.indexed) {
      builds = settings(builds, 4, (run) => run.turnRotor(disc));
    }
    for (final cell in sheet.junctions.keys) {
      builds = settings(builds, 3, (run) => run.turnJunction(cell));
    }
    for (final cell in sheet.clockSites!.keys) {
      builds = settings(builds, 3, (run) => run.fit(cell, BuildTool.clock));
    }
    for (final cell in sheet.inverterSites!) {
      builds = settings(builds, 3, (run) => run.fit(cell, BuildTool.invert));
    }

    var launches = 0;
    final wins = <int, int>{};
    for (final build in builds) {
      launches++;
      final run = JunctionMaze.fromBuild(build);
      while (run.ending == null && run.beat < 1500) {
        run.step();
      }
      expect(run.ending, isNotNull);
      if (!run.ending!.won) continue;
      for (final (i, initial) in build.rotorTurns.indexed) {
        expect(run.rotations[sheet.plates.length + i], greaterThan(initial));
      }
      wins.update(run.beat, (count) => count + 1, ifAbsent: () => 1);
    }
    expect(launches, 9072);
    expect(wins, {166: 3, 182: 1, 200: 2});
    expect(sheet.parBeats, 166);
  });

  for (final (short, beats, cells) in [(false, 200, 143), (true, 166, 121)]) {
    test('Double Spiral delivers in $beats beats through $cells cells', () {
      final run = fitPieces(doubleSpiral, const [
        (BuildTool.clock, Cell(2, 9), 1),
        (BuildTool.clock, Cell(6, 0), 2),
        (BuildTool.invert, Cell(3, 3), 1),
      ]);
      if (!short) {
        run.turnRotor(0);
        run.turnRotor(0);
        run.turnRotor(1);
      }
      run.turnRotor(1);
      for (final cell in [const Cell(7, 1), const Cell(4, 9)]) {
        run.turnJunction(cell);
        if (short) run.turnJunction(cell);
      }
      final visited = {run.position};
      final ticks = <(int, int)>[];
      int? pickup;
      while (run.ending == null && run.beat <= beats) {
        run.step();
        visited.add(run.position);
        if (run.token) pickup ??= run.beat;
        for (final read in run.clockReads) {
          ticks.add((read.target, read.input));
        }
      }
      expect(run.ending, short ? MazeEnding.escorted : MazeEnding.recovered);
      expect(run.beat, beats);
      expect(visited, hasLength(cells));
      expect(pickup, 44);
      expect(run.dockReceipt, (beat: short ? 122 : 14, token: short));
      expect(ticks, [(2, 1), if (!short) (2, 1), (3, 1)]);
      expect(run.solutionStars, short ? 7 : 5);
      for (final cell in [const Cell(2, 9), const Cell(6, 0)]) {
        final missed = JunctionMaze.fromBuild(run.build);
        expect(missed.fit(cell, BuildTool.clock), isTrue);
        play(missed);
        expect(missed.ending?.won, isFalse);
      }
      if (short) {
        // The upper transfer must reach CLK B. The lower one must approach
        // the one-way Turn from its open side after collecting the token.
        for (final (switchCell, stop) in [
          (const Cell(7, 1), const Cell(11, 5)),
          (const Cell(4, 9), const Cell(3, 9)),
        ]) {
          final missed = JunctionMaze.fromBuild(run.build);
          missed.turnJunction(switchCell);
          play(missed);
          expect(missed.ending, MazeEnding.blockedPort);
          expect(missed.position, stop);
          expect(missed.rotations[3], run.build.rotorTurns[1]);
          expect(missed.dockReceipt, isNull);
        }
      }
    });
  }
}
