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
    (22, 26),
    (47, 49),
    (31, 43),
    (33, 41),
    (81, 83),
    (22, 24),
    (46, 52),
    (44, 48),
    (36, 50),
    (90, 94),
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
          expect(
            run.solutionStars,
            j == 0 ? (sheet.has(FiberPart.archive) ? 7 : 3) : 5,
          );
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
  test('Quarter Shift holds the shared clock on the first visit', () {
    final short = fitPieces(branchingPassages.sheets[7], branchBuilds[7].first);
    expect(play(short), [(0, 0), (0, 1)]);
    final long = fitPieces(branchingPassages.sheets[7], branchBuilds[7].last);
    expect(play(long), [(0, 1)]);
    expect(short.ending, MazeEnding.lit);
    expect(long.ending, MazeEnding.lit);
  });

  test('Home Signal needs both independently clocked plates', () {
    for (final (route, fits) in branchBuilds.last.indexed) {
      final sheet = branchingPassages.sheets.last;
      final win = fitPieces(sheet, fits);
      expect(play(win), [(0, 1), (1, 1)]);
      expect(win.ending, MazeEnding.escorted);
      final clockSites = [
        const Cell(5, 1),
        route == 0 ? const Cell(12, 6) : const Cell(13, 5),
      ];
      for (final (target, at) in clockSites.indexed) {
        final miss = fitPieces(sheet, fits);
        if (miss.build.readers.containsKey(at)) {
          expect(miss.fit(at, BuildTool.clock), isTrue);
        } else {
          // This longer route passes a fixed clock. Hold it still by
          // flipping the bit on the lead before it reaches the clock.
          expect(miss.fit(const Cell(11, 4), BuildTool.invert), isTrue);
        }
        play(miss);
        expect(miss.ending?.won, isFalse);
        expect(miss.rotations[target], 0);
      }
    }
  });

  test(
    'moving one fitting between winning builds spoils a connected route',
    () {
      for (final (slot, tool, at, taps, ending, writes) in [
        (2, BuildTool.junction, const Cell(6, 5), 1, MazeEnding.wrongSink, 0),
        (3, BuildTool.junction, const Cell(10, 3), 2, MazeEnding.wrongSink, 0),
        (6, BuildTool.copy, const Cell(4, 4), 2, MazeEnding.outputBusy, 1),
        (6, BuildTool.copy, const Cell(2, 4), 2, MazeEnding.wrongOutput, 2),
      ]) {
        final run = fitPieces(
          branchingPassages.sheets[slot - 1],
          branchBuilds[slot - 1].first,
        );
        for (var i = 0; i < taps; i++) {
          expect(run.fit(at, tool), isTrue);
        }
        play(run);
        expect(run.ending, ending, reason: run.sheet.title);
        expect(run.outputFilled, writes);
      }
    },
  );

  test('Signed Return accepts both station orders and needs the matching exit polarity', () {
    final sheet = branchingPassages.sheets[6];
    final dockFirst = fitPieces(sheet, branchBuilds[6].first);
    final tokenFirst = fitPieces(sheet, branchBuilds[6].last);
    play(dockFirst);
    play(tokenFirst);
    expect(dockFirst.ending, MazeEnding.recovered);
    expect(tokenFirst.ending, MazeEnding.escorted);
    final miss = fitPieces(sheet, branchBuilds[6].first);
    for (var i = 0; i < 4; i++) {
      expect(miss.fit(const Cell(11, 6), BuildTool.elbow), isTrue);
    }
    play(miss);
    expect(miss.ending, MazeEnding.wrongArchive);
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
