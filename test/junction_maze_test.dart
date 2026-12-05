import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/machine.dart' show headings;
import 'package:dark_port/title_cover.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  test('every rail is joined at both ends', () {
    for (final entry in JunctionMaze.rails.entries) {
      for (final exit in entry.value) {
        final next = entry.key + headings[exit];
        expect(JunctionMaze.rails[next], contains((exit + 2) % 4));
      }
    }
  });

  test('all 64 setups terminate, and both wins require a junction revisit', () {
    final counts = <MazeEnding, int>{};
    for (var top = 0; top < 4; top++) {
      for (var middle = 0; middle < 4; middle++) {
        for (var bottom = 0; bottom < 4; bottom++) {
          final run = JunctionMaze([top, middle, bottom]);
          while (run.ending == null && run.beat < 100) {
            final next = run.position + headings[run.direction];
            final before = run.arrows[next];
            run.step();
            if (before != null) {
              expect(run.direction, before);
              expect(run.arrows[next], (before + 1) % 4);
            }
          }
          final ending = run.ending;
          expect(ending, isNotNull, reason: '$top $middle $bottom');
          counts.update(ending!, (n) => n + 1, ifAbsent: () => 1);
          if (ending.won) {
            final visits = run.trail.where(run.arrows.containsKey).toList();
            expect(visits.length, greaterThan(visits.toSet().length));
          }
        }
      }
    }
    expect(counts[MazeEnding.archived], 2);
    expect(counts[MazeEnding.docked], 4);
    expect(counts[MazeEnding.backfeed], 9);
    expect(counts[MazeEnding.drain], 19);
    expect(counts[MazeEnding.wrongDock], 15);
    expect(counts[MazeEnding.wrongArchive], 6);
    expect(counts[MazeEnding.missingToken], 9);
  });

  test('the shorter and longer approaches deliver the correct cargo', () {
    for (final (setup, ending, beats) in [
      ([3, 0, 3], MazeEnding.docked, 38),
      ([3, 3, 2], MazeEnding.docked, 88),
      ([1, 1, 0], MazeEnding.archived, 75),
      ([0, 3, 0], MazeEnding.archived, 89),
    ]) {
      final machine = JunctionMaze(setup);
      for (var i = 0; i < beats; i++) {
        machine.step();
      }
      expect(machine.ending, ending);
      expect(machine.digit, ending == MazeEnding.docked ? 0 : 1);
      if (ending == MazeEnding.archived) expect(machine.hasToken, isTrue);
      machine.step();
      expect(machine.beat, beats);
    }
  });

  testWidgets('separate title entry, controls, both wins and retry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var campaignOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TitleCover(
          onPlay: () {
            campaignOpened = true;
          },
          onHelp: () {},
          onSettings: () {},
        ),
      ),
    );
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> finish() async {
      await tap(find.byTooltip('Play'));
      await tester.pump(const Duration(seconds: 20));
      await tester.pump();
    }

    final prototype = find.text('Maze prototype');
    await tap(prototype);
    await tap(find.byTooltip('Parts guide'));
    expect(find.text('Rotating junction'), findsOneWidget);
    await tap(find.byTooltip('Close'));
    await tap(find.byTooltip('Step'));
    expect(find.text('Beat 1'), findsOneWidget);
    await tap(find.byTooltip('Rewind'));
    await finish();
    expect(find.text(MazeEnding.wrongDock.message), findsOneWidget);
    await tap(find.byKey(const ValueKey('aim-I4')));
    await finish();
    expect(find.text(MazeEnding.docked.message), findsOneWidget);
    expect(find.text('Beat 38'), findsOneWidget);
    // Take the outer return for the token, then double back to A.
    for (var i = 0; i < 2; i++) {
      await tap(find.byKey(const ValueKey('aim-I4')));
    }
    await tap(find.byKey(const ValueKey('aim-I6')));
    await tap(find.byKey(const ValueKey('aim-I8')));
    await finish();
    expect(find.text(MazeEnding.archived.message), findsOneWidget);
    expect(find.text('Beat 75'), findsOneWidget);
    expect(find.textContaining('✓ '), findsNWidgets(2));
    await tap(find.byTooltip('Back'));
    expect(prototype, findsOneWidget);
    expect(campaignOpened, isFalse);
    await tap(find.text('Play'));
    expect(campaignOpened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
