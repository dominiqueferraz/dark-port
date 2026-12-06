import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/branch_builds.dart';
import 'support/maze_replay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  const times = [
    (25, 31),
    (25, 31),
    (9, 15),
    (21, 27),
    (35, 41),
    (21, 23),
    (30, 32),
    (32, 34),
    (18, 32),
    (44, 48),
  ];
  for (final (i, sheet) in branchingPassages.sheets.indexed) {
    test(
      '${sheet.number} ${sheet.title} wins by both routes and rejects a wrong fitting',
      () {
        final itineraries = <String>{};
        for (final (j, fits) in branchBuilds[i].indexed) {
          final run = fitPieces(sheet, fits);
          final trail = <String>[];
          while (run.ending == null && run.beat <= times[i].$2) {
            run.step();
            trail.add(run.pulses.map((p) => p.position).join(','));
          }
          expect(run.ending?.won, isTrue);
          expect(run.beat, j == 0 ? times[i].$1 : times[i].$2);
          expect(run.solutionStars, j == 0 ? (i == 9 ? 7 : 3) : 5);
          itineraries.add(trail.join('/'));
          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.turnedToggles, isEmpty);
          expect(rewind.rotations.every((turns) => turns == 0), isTrue);
          play(rewind);
          expect(rewind.solutionStars, run.solutionStars);
          final miss = JunctionMaze.fromBuild(run.build);
          final (tool, cell, _) = fits.firstWhere((f) => f.$1.routing);
          expect(miss.fit(cell, tool), isTrue);
          play(miss);
          expect(miss.ending?.won, isFalse);
          expect(miss.solutionStars, 0);
        }
        expect(itineraries, hasLength(2));
      },
    );
  }
  test(
    'Group 2 has ten stable identities and three attainable stars per sheet',
    () {
      expect(branchingPassages.sheets.map((s) => s.number), [
        for (var i = 1; i <= 10; i++) '2.$i',
      ]);
      expect(allMazeSheets.map((s) => s.progressId).toSet(), hasLength(25));
    },
  );
  test('the plate cannot send the returning bit home without its clock', () {
    for (final i in [7, 9]) {
      final run = fitPieces(branchingPassages.sheets[i], branchBuilds[i].first);
      final clock = run.build.readers.values.singleWhere(
        (clip) => clip.part == FiberPart.clock,
      );
      expect(run.fit(clock.at, BuildTool.clock), isTrue);
      play(run);
      expect(run.ending?.won, isFalse);
      expect(run.rotations, [0]);
    }
  });
  test('the short dispatch needs the crossing to exchange its two strands', () {
    final run = fitPieces(branchingPassages.sheets[8], branchBuilds[8].first);
    expect(run.fit(const Cell(5, 4), BuildTool.junction), isTrue);
    play(run);
    expect(run.ending, MazeEnding.wrongOutput);
    expect(run.outputFilled, 0);
  });
  test('a reversed switch blocks the bit at its inlet', () {
    final run = fitPieces(
      branchingPassages.sheets.first,
      branchBuilds.first.first,
    );
    expect(run.fit(const Cell(5, 3), BuildTool.toggle), isTrue);
    play(run);
    expect(run.ending, MazeEnding.blockedPort);
    expect(run.position, const Cell(5, 3));
  });
  testWidgets(
    'Return Passage unlocks Group 2 and stars stay with their group',
    (t) async {
      int? selected;
      Future<void> picker(Map<String, int> stars, {bool inside = false}) async {
        await t.pumpWidget(
          MaterialApp(
            home: SheetPicker(
              groupNumber: 2,
              inGroup: inside,
              stars: stars,
              onBack: () {},
              onOpen: (_) {},
              onGroup: (g) => selected = g,
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      final card = find.byKey(const ValueKey('group-2'));
      await picker({});
      expect(t.widget<InkWell>(card).onTap, isNull);
      await picker({'return-passage': 1});
      await t.tap(card);
      expect(selected, 2);
      await picker({'return-passage': 1}, inside: true);
      expect(
        t
            .widget<InkWell>(
              find.byKey(const ValueKey('open-branch-second-exit')),
            )
            .onTap,
        isNotNull,
      );
      expect(
        t
            .widget<InkWell>(
              find.byKey(const ValueKey('open-branch-shift-change')),
            )
            .onTap,
        isNull,
      );
    },
  );
}
