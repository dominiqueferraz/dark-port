import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';

void main() {
  for (final row in [.78, 1.83]) {
    for (final (alarmSplitter, latchSplitter) in [('S1', 'S2'), ('S2', 'S1')]) {
      testWidgets(
        'Interlock accepts row $row with $alarmSplitter on the alarm',
        (tester) async {
          final store = await _openInterlock(tester);
          final deck = find.byType(OpticalDeck);
          OpticalDeck board() => tester.widget<OpticalDeck>(deck);
          Optic part(String id) =>
              board().layout.singleWhere((o) => o.id == id);

          for (final id in [alarmSplitter, latchSplitter, 'M2']) {
            if (!part(id).turned) continue;
            await tester.tapAt(_onDeck(tester, part(id).position));
            await tester.pump();
            expect(board().trace.lit, contains(0));
          }

          await _move(tester, latchSplitter, FloorPoint(-1.05, row));
          expect(board().trace.lit, {0});
          await _move(tester, 'M2', FloorPoint(3.15, row));
          expect(board().trace.lit, {0});
          await _move(tester, alarmSplitter, FloorPoint(-3.15, row));

          expect(board().trace.lit, {0, 1, 2});
          expect(board().opened, isTrue);
          await tester.pumpAndSettle();
          expect(
            find.descendant(
              of: puzzleAnnouncement,
              matching: find.text('Next'),
            ),
            findsOneWidget,
          );
          await dismissPuzzleAnnouncement(tester);
          expect(
            find.descendant(
              of: puzzleAnnouncement,
              matching: find.text('Next'),
            ),
            findsNothing,
          );
          final restored = (await store.load())!;
          expect(restored.boards[opticalInterlock.id]!.solved, isTrue);
          expect(restored.isComplete(opticalInterlock), isTrue);
          expect(restored.isUnlocked(patchLead), isTrue);
        },
      );
    }
  }

  testWidgets(
    'Interlock stays failed when both latches are lit without the alarm',
    (tester) async {
      final store = await _openInterlock(tester);
      final deck = find.byType(OpticalDeck);
      OpticalDeck board() => tester.widget<OpticalDeck>(deck);
      for (final id in ['S2', 'M2']) {
        final part = board().layout.singleWhere((optic) => optic.id == id);
        await tester.tapAt(_onDeck(tester, part.position));
        await tester.pump();
      }
      await _move(tester, 'S1', const FloorPoint(-1.05, 1.83));
      await _move(tester, 'S2', const FloorPoint(3.15, 1.83));
      await _move(tester, 'M2', const FloorPoint(-3.15, 1.83));
      await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');

      expect(board().trace.lit, {1, 2});
      expect(board().opened, isFalse);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('puzzle-failure-notice')),
          matching: find.textContaining('Alarm line interrupted.'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: puzzleAnnouncement, matching: find.text('Next')),
        findsNothing,
      );
      final restored = (await store.load())!;
      expect(restored.boards[opticalInterlock.id]!.solved, isFalse);
      expect(restored.isUnlocked(patchLead), isFalse);
    },
  );
}

Future<MemoryStore> _openInterlock(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(667, 375);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final store = MemoryStore();
  await store.write(
    TutorialProgress(
      completed: {firstReflection.id, dividedBeam.id},
      opened: {opticalInterlock.id},
    ),
  );
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tutorial'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('lesson-${opticalInterlock.id}')));
  await tester.pumpAndSettle();
  return store;
}

Offset _onDeck(WidgetTester tester, FloorPoint position) =>
    tester.getTopLeft(find.byKey(const ValueKey('optical-deck'))) +
    tester
        .widget<OpticalDeck>(find.byType(OpticalDeck))
        .geometry
        .project(position);

Future<void> _move(WidgetTester tester, String id, FloorPoint position) async {
  final board = tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  final optic = board.layout.singleWhere((part) => part.id == id);
  final from = _onDeck(tester, optic.position);
  await tester.dragFrom(from, _onDeck(tester, position) - from);
  await tester.pumpAndSettle();
}
