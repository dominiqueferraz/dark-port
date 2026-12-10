import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/branch_builds.dart';
import 'support/maze_replay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Each entry records (beats, star mask) in reference-build order.
  const results = [
    [(8, 5), (6, 3)],
    [(17, 3), (21, 5)],
    [(14, 3), (18, 5)],
    [(22, 3), (26, 5)],
    [(47, 3), (49, 5)],
    [(29, 3), (41, 5)],
    [(26, 3), (34, 5)],
    [(56, 3), (58, 5)],
    [(22, 3), (24, 5)],
    [(46, 3), (52, 5)],
    [(27, 5), (23, 3)],
    [(34, 5), (30, 1), (20, 3), (32, 5)],
    [(44, 3), (48, 5), (70, 9), (78, 13)],
    [(36, 3), (50, 5)],
    [(58, 3), (62, 5)],
    [(78, 3), (82, 5)],
    [(70, 5), (52, 3), (58, 1)],
    [(22, 3), (30, 5)],
    [(46, 3), (56, 5)],
    [(44, 3), (48, 5)],
    [(63, 5), (57, 3), (63, 5)],
  ];
  for (final (i, sheet) in branchingPassages.sheets.indexed) {
    test(
      '${sheet.number} ${sheet.title} wins its reference builds and rejects a wrong fitting',
      () {
        final itineraries = <String>{};
        for (final (j, fits) in branchBuilds[i].indexed) {
          final run = fitPieces(sheet, fits);
          final trail = <String>[];
          while (run.ending == null && run.beat < 2500) {
            run.step();
            trail.add(run.pulses.map((p) => p.position).join(','));
          }
          expect(run.ending?.won, isTrue);
          expect((run.beat, run.solutionStars), results[i][j]);
          itineraries.add(trail.join('/'));
          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.turnedToggles, isEmpty);
          expect(rewind.rotations, JunctionMaze(sheet: sheet).rotations);
          play(rewind);
          expect(rewind.solutionStars, run.solutionStars);
          final miss = JunctionMaze.fromBuild(run.build);
          final (tool, cell, _) = fits.firstWhere((f) => f.$1.routing);
          expect(miss.fit(cell, tool), isTrue);
          play(miss);
          expect(miss.ending?.won, isFalse);
          expect(miss.solutionStars, 0);
        }
        expect(itineraries, hasLength(results[i].length));
      },
    );
  }
  test('Group 2 has twenty-one stable identities', () {
    expect(branchingPassages.sheets.map((s) => s.number), [
      for (var i = 1; i <= 21; i++) '2.$i',
    ]);
    expect([...puzzleSet.sheets, ...branchingPassages.sheets].map((s) => s.progressId).toSet(), hasLength(50));
  });
  test('Quarter Shift holds the shared clock on the first visit', () {
    final short = fitPieces(
      branchingPassages.sheets[12],
      branchBuilds[12].first,
    );
    expect(play(short), [(0, 0), (0, 1)]);
    final long = fitPieces(branchingPassages.sheets[12], branchBuilds[12][1]);
    expect(play(long), [(0, 1)]);
    expect(short.ending, MazeEnding.lit);
    expect(long.ending, MazeEnding.lit);
  });

  test('Return Drill chooses the East clock that opens its route home', () {
    final sheet = branchingPassages.sheets.singleWhere(
      (sheet) => sheet.progressId == 'branch-return-drill',
    );
    final references = branchBuilds[sheet.slot - 1];
    for (final (index, fits) in references.indexed) {
      final eastMount = index == 0 ? const Cell(17, 3) : const Cell(19, 3);
      final unusedMount = index == 0 ? const Cell(19, 3) : const Cell(17, 3);
      final run = fitPieces(sheet, fits);
      final clocks = <(int, Cell, int, int)>[];
      while (run.ending == null && run.beat < 100) {
        run.step();
        clocks.addAll(
          run.clockReads.map(
            (read) => (run.beat, read.at, read.target, read.input),
          ),
        );
      }
      expect(clocks, [
        (9, const Cell(9, 4), 0, 1),
        (18 + 2 * index, eastMount, 1, 1),
      ]);
      expect(
        (run.ending, run.digit, run.beat),
        (MazeEnding.lit, 1, 58 + 4 * index),
      );
      expect(run.collectedTokens, index == 0 ? isEmpty : {const Cell(18, 1)});
      expect(run.dockReceipt, (beat: 35 + 4 * index, token: index == 1));

      final missed = fitPieces(sheet, fits);
      expect(missed.dropFitting(eastMount, unusedMount), isTrue);
      play(missed);
      expect(
        (missed.ending, missed.position, missed.digit, missed.rotations[1]),
        (MazeEnding.openEnd, const Cell(13, 3), 1, 0),
      );
    }
  });

  test('Home Signal needs both independently clocked plates', () {
    final sheet = branchingPassages.sheets.singleWhere(
      (sheet) => sheet.progressId == 'branch-home-signal',
    );
    for (final (route, fits) in branchBuilds[sheet.slot - 1].indexed) {
      final win = fitPieces(sheet, fits);
      expect(play(win), [(0, 1), (1, 1)]);
      expect(win.ending, MazeEnding.escorted);
      final clockSites = [
        const Cell(5, 1),
        route == 0 ? const Cell(10, 5) : const Cell(11, 4),
      ];
      for (final (target, at) in clockSites.indexed) {
        final miss = fitPieces(sheet, fits);
        final fitted = miss.build.readers.containsKey(at);
        if (fitted) {
          expect(miss.fit(at, BuildTool.clock), isTrue);
        } else {
          // This longer route passes a fixed clock. Hold it still by
          // flipping the bit on the lead before it reaches the clock.
          expect(miss.fit(const Cell(11, 3), BuildTool.invert), isTrue);
        }
        play(miss);
        expect(miss.ending?.won, isFalse);
        expect(miss.rotations[target], fitted ? -1 : 0);
      }
    }
  });

  test(
    'moving one fitting between winning builds spoils a connected route',
    () {
      for (final (slot, tool, at, taps, ending, writes) in [
        (2, BuildTool.junction, const Cell(6, 5), 1, MazeEnding.wrongSink, 0),
        (3, BuildTool.junction, const Cell(10, 3), 2, MazeEnding.blockedPort, 0),
        (6, BuildTool.copy, const Cell(4, 4), 2, MazeEnding.outputBusy, 1),
        (6, BuildTool.copy, const Cell(2, 4), 2, MazeEnding.wrongOutput, 2),
      ]) {
        final run = fitPieces(
          branchingPassages.sheets[slot + 2],
          branchBuilds[slot + 2].first,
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
    final sheet = branchingPassages.sheets[9];
    final dockFirst = fitPieces(sheet, branchBuilds[9].first);
    final tokenFirst = fitPieces(sheet, branchBuilds[9].last);
    play(dockFirst);
    play(tokenFirst);
    expect(dockFirst.ending, MazeEnding.recovered);
    expect(tokenFirst.ending, MazeEnding.escorted);
    final miss = fitPieces(sheet, branchBuilds[9].first);
    for (var i = 0; i < 4; i++) {
      expect(miss.fit(const Cell(11, 6), BuildTool.elbow), isTrue);
    }
    play(miss);
    expect(miss.ending, MazeEnding.wrongArchive);
  });

  test('the short dispatch needs the crossing to exchange its two strands', () {
    final run = fitPieces(branchingPassages.sheets[13], branchBuilds[13].first);
    expect(run.fit(const Cell(5, 4), BuildTool.junction), isTrue);
    play(run);
    expect(run.ending, MazeEnding.wrongOutput);
    expect(run.outputFilled, 0);
  });
  test('a reversed switch blocks the bit at its inlet', () {
    final run = fitPieces(branchingPassages.sheets[3], branchBuilds[3].first);
    expect(run.fit(const Cell(5, 3), BuildTool.toggle), isTrue);
    play(run);
    expect(run.ending, MazeEnding.blockedPort);
    expect(run.position, const Cell(5, 3));
  });
  testWidgets(
    'Last Collection unlocks Group 2 and stars stay with their group',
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
      await picker({'last-collection': 1});
      await t.tap(card);
      expect(selected, 2);
      await picker({'last-collection': 1}, inside: true);
      expect(
        t.widget<InkWell>(find.byKey(const ValueKey('open-one-arrow'))).onTap,
        isNotNull,
      );
      expect(
        t.widget<InkWell>(find.byKey(const ValueKey('open-next-exit'))).onTap,
        isNull,
      );
    },
  );
}
