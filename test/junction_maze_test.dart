import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/machine.dart' show Cell, headings;
import 'package:dark_port/title_cover.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void finishLeg(JunctionMaze run) {
  while (!run.inDock && run.ending == null && run.beat < 500) {
    final next = run.position + headings[run.direction],
        before = run.arrows[next];
    run.step();
    if (before != null) {
      expect(run.direction, before);
      expect(run.arrows[next], (before + 1) % 4);
    }
  }
  expect(run.ending != null || run.inDock, isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  test('every rail joins at both ends and every socket has four exits', () {
    for (final entry in JunctionMaze.rails.entries) {
      for (final exit in entry.value) {
        expect(
          JunctionMaze.rails[entry.key + headings[exit]],
          contains((exit + 2) % 4),
        );
      }
    }
    for (final c in [...JunctionMaze.controls, ...JunctionMaze.mounts]) {
      expect(JunctionMaze.rails[c], hasLength(4));
    }
  });

  test('replay every setup, every transfer and releasing without a move', () {
    final first = <MazeEnding?, int>{}, second = <MazeEnding, int>{};
    for (var i = 0; i < 64; i++) {
      final run = JunctionMaze([i ~/ 16, (i ~/ 4) % 4, i % 4]);
      finishLeg(run);
      first.update(run.ending, (n) => n + 1, ifAbsent: () => 1);
      if (!run.inDock) continue;
      final saved = run.checkpoint!;
      final choices = <({Cell from, Cell to})?>[
        null,
        for (final from in JunctionMaze.controls)
          for (final to in JunctionMaze.mounts) (from: from, to: to),
      ];
      for (final choice in choices) {
        run.retryTransfer();
        expect(run.beat, saved.beat);
        expect(run.arrows, saved.arrows);
        expect(run.position, JunctionMaze.dock);
        expect(run.hasToken, saved.token);
        if (choice != null) run.moveJunction(choice.from, choice.to);
        run.release();
        finishLeg(run);
        expect(run.inDock, isFalse);
        final end = run.ending!;
        second.update(end, (n) => n + 1, ifAbsent: () => 1);
        if (end.won) {
          expect(choice, isNotNull);
          expect(run.trail.skip(saved.beat), contains(choice!.to));
          expect(run.digit, 1);
          expect(run.hasToken, isTrue);
        }
      }
    }
    expect(first, {null: 21, MazeEnding.locked: 24, MazeEnding.drain: 19});
    expect(second, {
      MazeEnding.escorted: 1,
      MazeEnding.recovered: 2,
      MazeEnding.drain: 102,
      MazeEnding.wrongArchive: 36,
      MazeEnding.missingToken: 3,
      MazeEnding.backfeed: 3,
    });
  });

  test('one live junction moves at the dock and stays put after release', () {
    final run = JunctionMaze([2, 0, 2]);
    final from = JunctionMaze.controls.first, to = JunctionMaze.mounts.last;
    run.moveJunction(from, to);
    expect(run.transfer, isNull);
    finishLeg(run);
    expect(run.beat, 66);
    expect(run.hasToken, isFalse);
    expect(run.arrows[from], 3);
    run.step();
    expect(run.beat, 66);
    run.moveJunction(JunctionMaze.controls.last, JunctionMaze.mounts.first);
    run.moveJunction(from, to);
    expect(run.arrows.containsKey(JunctionMaze.mounts.first), isFalse);
    expect(run.arrows.containsKey(JunctionMaze.controls.last), isTrue);
    expect(run.arrows[to], 3);
    expect(run.arrows.containsKey(from), isFalse);
    run.release();
    run.moveJunction(from, JunctionMaze.mounts.first);
    expect(run.transfer, (from: from, to: to));
    finishLeg(run);
    expect(run.ending, MazeEnding.recovered);
    expect(run.beat, 123);

    // A move carrying the launch orientation instead takes a different route.
    run.retryTransfer();
    run.moveJunction(from, to);
    run.arrows[to] = 2;
    run.release();
    finishLeg(run);
    expect(run.ending, MazeEnding.recovered);
    expect(run.beat, 135);
  });

  test('two distinct ways to return with the token', () {
    for (final (setup, part, socket, checkpoint, ending, beats) in [
      ([1, 3, 2], 0, 1, 70, MazeEnding.recovered, 127),
      ([0, 3, 1], 2, 0, 84, MazeEnding.escorted, 199),
    ]) {
      final run = JunctionMaze(setup);
      finishLeg(run);
      expect(run.beat, checkpoint);
      expect(run.checkpoint!.token, ending == MazeEnding.escorted);
      run.moveJunction(
        JunctionMaze.controls[part],
        JunctionMaze.mounts[socket],
      );
      run.release();
      finishLeg(run);
      expect(run.ending, ending);
      expect(run.beat, beats);
    }
  });

  testWidgets(
    'locked archive, dock, retry, transfer and archive through the console',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(667, 375));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var campaign = false;
      await tester.pumpWidget(
        MaterialApp(
          home: TitleCover(
            onPlay: () {
              campaign = true;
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

      Future<void> play(String label) async {
        await tap(find.byTooltip(label));
        await tester.pump(const Duration(seconds: 60));
        await tester.pump();
      }

      await tap(find.text('Maze prototype'));
      await tap(find.byTooltip('Parts guide'));
      expect(find.text('Rotating junction'), findsOneWidget);
      await tap(find.byTooltip('Close'));
      await play('Play');
      expect(find.text(MazeEnding.locked.message), findsOneWidget);
      await tap(find.byTooltip('Rewind'));
      await tap(find.byKey(const ValueKey('aim-I8')));
      await play('Play');
      expect(find.text('Beat 66'), findsOneWidget);
      await play('Release');
      expect(find.text(MazeEnding.wrongArchive.message), findsOneWidget);
      await tap(find.byTooltip('Retry transfer'));
      expect(find.text('Beat 66'), findsOneWidget);
      await tap(find.byKey(const ValueKey('aim-I4')));
      await tap(find.byKey(const ValueKey('mount-D9')));
      expect(find.text('I4 moved to D9. Release the bit.'), findsOneWidget);
      await tap(find.byTooltip('Step'));
      expect(find.text('Beat 67'), findsOneWidget);
      await play('Play');
      expect(find.text(MazeEnding.recovered.message), findsOneWidget);
      expect(find.text('Beat 123'), findsOneWidget);
      await tap(find.byTooltip('Retry transfer'));
      await tester.dragFrom(
        tester.getCenter(find.byKey(const ValueKey('aim-I4'))),
        tester.getCenter(find.bySemanticsLabel('Socket D9')) -
            tester.getCenter(find.byKey(const ValueKey('aim-I4'))),
      );
      await tester.pumpAndSettle();
      expect(find.text('I4 moved to D9. Release the bit.'), findsOneWidget);
      await tap(find.byTooltip('Rewind'));
      expect(find.text('Beat 0'), findsOneWidget);
      await tap(find.byTooltip('Back'));
      await tap(find.text('Play'));
      expect(campaign, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
