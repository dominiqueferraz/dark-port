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

Iterable<MazeBuild> _launches(MazeSheet sheet) {
  final empty = JunctionMaze(sheet: sheet);
  final sites = <(Cell, List<BuildTool>)>[];
  for (var y = 0; y < sheet.height; y++) {
    for (var x = 0; x < sheet.width; x++) {
      final cell = Cell(x, y);
      final tools = sheet.stock.keys
          .where((t) => empty.canFit(cell, t))
          .toList();
      if (tools.isNotEmpty || sheet.junctions.containsKey(cell)) {
        sites.add((cell, tools));
      }
    }
  }

  Iterable<MazeBuild> visit(int index, MazeBuild build) sync* {
    if (index == sites.length) {
      yield build;
      return;
    }
    final (cell, tools) = sites[index];
    final pairing = JunctionMaze.fromBuild(build);
    final pairings = sheet.junctions.containsKey(cell) ? 3 : 1;
    for (var j = 0; j < pairings; j++) {
      if (j > 0) pairing.turnJunction(cell);
      yield* visit(index + 1, pairing.build);
      for (final tool in tools) {
        final fitted = JunctionMaze.fromBuild(pairing.build);
        for (var k = 0; k < _settings(tool, sheet); k++) {
          if (!fitted.fit(cell, tool)) break;
          yield* visit(index + 1, fitted.build);
        }
      }
    }
  }

  return visit(0, empty.build);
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
