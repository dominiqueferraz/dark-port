import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/radio_builds.dart';

// Enumerate distinct launch states. A straight has only two distinct bearings,
// and rotating an omnidirectional antenna never changes its coverage.
int _settings(BuildTool tool, MazeSheet sheet) => switch (tool) {
  BuildTool.tripSwitch || BuildTool.transceiver || BuildTool.omniAntenna => 1,
  BuildTool.straight || BuildTool.invert || BuildTool.read || BuildTool.write => 2,
  BuildTool.junction => 3,
  BuildTool.clock => 2 * sheet.clockTargets.length,
  BuildTool.elbow ||
  BuildTool.and || BuildTool.or || BuildTool.xor ||
  BuildTool.turn ||
  BuildTool.toggle ||
  BuildTool.sorter ||
  BuildTool.copy ||
  BuildTool.directionalAntenna => 4,
};

// Radio receivers can affect a transmission before a pulse visits them.
// Set radio hardware first. Optical parts only affect the run when a pulse
// enters their cell, so branch on their first possible use on this route.
Iterable<MazeBuild> _launches(MazeSheet sheet) {
  final blank = JunctionMaze(sheet: sheet);
  final choices = {
    for (final cell in sheet.cells)
      cell: [
        for (final t in sheet.stock.keys)
          if (blank.canFit(cell, t)) t,
      ],
  };
  final radios = sheet.radioMounts.keys
      .where((p) => choices[p]!.isNotEmpty)
      .toList();

  Iterable<MazeBuild> alternatives(MazeBuild build, Cell at) sync* {
    if (sheet.junctions.containsKey(at)) {
      final run = JunctionMaze.fromBuild(build);
      for (var j = 1; j < 3; j++) {
        run.turnJunction(at);
        yield run.build;
      }
    }
    for (final tool in choices[at]!) {
      final run = JunctionMaze.fromBuild(build);
      for (var k = 0; k < _settings(tool, sheet); k++) {
        if (!run.fit(at, tool)) break;
        yield run.build;
      }
    }
  }

  Iterable<MazeBuild> trace(MazeBuild build, Set<Cell> decided) sync* {
    final run = JunctionMaze.fromBuild(build);
    while (run.ending == null) {
      for (final pulse in run.pulses) {
        final next = pulse.position + headings[pulse.heading];
        final owner = run.plateAt(next);
        final cell = owner < 0 ? next : run.launchCellAt(next, owner);
        if (!decided.add(cell) || sheet.radioMounts.containsKey(cell)) continue;
        if ((choices[cell]?.isEmpty ?? true) &&
            !sheet.junctions.containsKey(cell)) {
          continue;
        }
        for (final edit in alternatives(build, cell)) {
          yield* trace(edit, {...decided});
        }
      }
      run.step();
    }
    yield build;
  }

  Iterable<MazeBuild> tune(MazeBuild build, int i) sync* {
    if (i == radios.length) {
      yield* trace(build, {});
      return;
    }
    yield* tune(build, i + 1);
    for (final edit in alternatives(build, radios[i])) {
      yield* tune(edit, i + 1);
    }
  }

  return tune(blank.build, 0);
}

void main() {
  for (final (i, sheet) in radioLinks.sheets.indexed) {
    // The twelve-tool finale has a separate per-tool and per-target replay.
    if (sheet == radioLinks.sheets.last) continue;
    test('${sheet.number} needs a longer route for its third star', () {
      int? fastestDelivery, fastestBonus;
      for (final build in _launches(sheet)) {
        final run = JunctionMaze.fromBuild(build);
        var received = false;
        var collidedAtSharedRX = false;
        while (run.ending == null) {
          run.step();
          received |= run.radioHops.isNotEmpty;
          if (sheet.progressId == 'radio-quiet-crossing' &&
              run.radioCollisions.contains(const Cell(10, 5))) {
            collidedAtSharedRX = true;
          }
        }
        if (!run.ending!.won) continue;
        expect(received, isTrue);
        if (sheet.progressId == 'radio-quiet-crossing') {
          expect(collidedAtSharedRX, isTrue);
        }
        for (final (plate, frame) in sheet.plates.indexed) {
          if (frame.rotates) expect(run.rotations[plate], greaterThan(0));
        }
        for (final (i, rotor) in sheet.rotors.indexed) {
          expect(
            run.rotations[sheet.plates.length + i],
            greaterThan(rotor.openingTurns),
          );
        }
        for (final target in sheet.clockTargets) {
          final held = JunctionMaze.fromBuild(build);
          final opening = held.rotations[target];
          while (held.ending == null && held.beat < 2500) {
            held.step();
            // Disconnect just this target. Other clock commands still apply.
            held.rotations[target] = opening;
          }
          expect(held.ending, isNotNull);
          expect(held.ending!.won, isFalse, reason: 'held target $target');
        }
        if (fastestDelivery == null || run.beat < fastestDelivery) {
          fastestDelivery = run.beat;
        }
        if (run.solutionStars & 4 != 0 &&
            (fastestBonus == null || run.beat < fastestBonus)) {
          fastestBonus = run.beat;
        }
      }
      expect(fastestDelivery, sheet.parBeats);
      expect(
        fastestBonus,
        radioBuilds[i]
            .where((r) => r.stars & 4 != 0)
            .map((r) => r.beats)
            .reduce((a, b) => a < b ? a : b),
      );
      expect(fastestBonus, greaterThan(sheet.parBeats!));
    });
  }
}
