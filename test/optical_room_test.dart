import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/memory_store.dart';

void main() {
  testWidgets(
    'Workshop beams narrow after a split and keep width at a mirror',
    (tester) async {
      const level = sealedOpticalBay;
      final layout = [
        level.initial[0].rotate().at(const FloorPoint(-3.15, -1.845)),
        level.initial[1],
        level.initial[2],
      ];
      final trace = traceOptics(level, layout);
      expect(trace.segments.map((beam) => beam.strength), [1, .5, .5, .5]);
      expect(trace.segments.last.fromOptic, 'M2');

      const sheet = SheetStyle.harborWorkshop;
      const size = Size(600, 320);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SheetLook(
            choice: SheetLookChoice(
              style: sheet,
              symbols: sheet.preferredSymbols!,
            ),
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: OpticalDeck(
                  geometry: const OpticalDeckGeometry(level, size, fill: true),
                  layout: layout,
                  trace: trace,
                  held: null,
                  dropSpot: null,
                  validDrop: false,
                  opened: false,
                ),
              ),
            ),
          ),
        ),
      );

      final drawing = tester.widget<CustomPaint>(
        find
            .descendant(
              of: find.byType(OpticalDeck),
              matching: find.byType(CustomPaint),
            )
            .first,
      );
      final canvas = TestRecordingCanvas();
      drawing.painter!.paint(canvas, size);
      int rgb(Color color) => color.toARGB32() & 0xffffff;
      final beamColors = {rgb(sheet.beam), rgb(sheet.alarmBeam)};
      final beamWidths = <double>[
        for (final record in canvas.invocations)
          if (record.invocation.memberName == #drawPath)
            if (record.invocation.positionalArguments.last
                case final Paint paint
                when paint.style == PaintingStyle.stroke &&
                    beamColors.contains(rgb(paint.color)))
              paint.strokeWidth,
      ];
      expect(beamWidths, hasLength(4));
      expect(beamWidths.first, greaterThan(beamWidths[1] * 2));
      expect(beamWidths.skip(1), everyElement(beamWidths[1]));
    },
  );

  testWidgets(
    'a failed Tutorial start can retry saving and open the lesson path',
    (tester) async {
      final store = MemoryStore()..failNextWrite = true;
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Tutorial'));
      await tester.tap(find.text('Tutorial'));
      await tester.pumpAndSettle();
      expect(
        find.text('Progress could not be saved on this device.'),
        findsOneWidget,
      );
      expect(store.data, isNull);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('TUTORIAL'), findsOneWidget);
      expect(store.data!['completed'], isEmpty);
    },
  );

  testWidgets(
    'the optics track gates progress, resumes drafts and replays independently',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(667, 375));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<void> tapText(String text) async {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.tap(target);
      }

      final store = MemoryStore();
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();
      await tapText('Tutorial');
      await tester.pumpAndSettle();
      expect(find.text('TUTORIAL'), findsOneWidget);
      Finder row(TutorialLesson lesson) =>
          find.byKey(ValueKey('lesson-${lesson.id}'));
      expect(
        tester.widget<InkWell>(row(firstReflection)).onTap != null,
        isTrue,
      );
      expect(tester.widget<InkWell>(row(dividedBeam)).onTap != null, isFalse);
      await tester.tap(row(dividedBeam));
      await tester.pumpAndSettle();
      expect(find.byType(OpticalDeck), findsNothing);
      await tester.tap(row(firstReflection));
      await tester.pumpAndSettle();
      expect(find.text(firstReflection.goal).hitTestable(), findsOneWidget);
      final guide = find.byKey(const ValueKey('lesson-guide'));
      final frame = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is DraftingSheetFrame,
      );
      expect(tester.getRect(frame).overlaps(tester.getRect(guide)), isTrue);
      expect(
        find.byKey(const ValueKey('landscape-lesson-details')),
        findsOneWidget,
      );
      await tapText('Start lesson');
      await tester.pumpAndSettle();
      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        firstReflection.title,
      );

      final next = find.byKey(const ValueKey('lesson-advance'));
      final deck = find.byKey(const ValueKey('optical-deck'));
      OpticalDeck board() =>
          tester.widget<OpticalDeck>(find.byType(OpticalDeck));
      Offset at(FloorPoint p) =>
          tester.getTopLeft(deck) + board().geometry.project(p);
      Optic optic(String id) => board().layout.singleWhere((o) => o.id == id);
      Future<void> rotate(String id) async {
        await tester.tapAt(at(optic(id).position));
        await tester.pump();
      }

      Future<void> move(String id, FloorPoint to) async {
        final from = at(optic(id).position);
        // Move past touch slop first so short hops register as drags.
        final drag = await tester.startGesture(from);
        await drag.moveTo(from + const Offset(0, 40));
        await drag.moveTo(at(to));
        await drag.up();
        await tester.pump();
      }

      expect(find.text('Rotate'), findsNothing);
      expect(find.text('Test Beam'), findsNothing);
      final anchor = optic('M0').position;
      await rotate('M0');
      expect(optic('M0').turned, isTrue);
      expect(optic('M0').position, anchor);
      expect(
        (await store.load())!.boards[firstReflection.id]!.layout.first.turned,
        isTrue,
      );
      await move('M0', const FloorPoint(-1.05, -.27));
      expect(optic('M0').position, anchor);
      expect(optic('M0').turned, isTrue);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(optic('M0').turned, isFalse);
      await rotate('M1');
      expect(optic('M1').turned, isFalse);
      const target = FloorPoint(1.05, -.27);
      final start = at(optic('M1').position);
      final finish = at(target);
      final drag = await tester.startGesture(start);
      await drag.moveTo(Offset.lerp(start, finish, .5)!);
      await drag.moveTo(finish);
      await tester.pump();
      expect(board().trace.solves(reflectionLesson), isTrue);
      expect(board().opened, isFalse);
      expect(tester.widget<IconButton>(next).onPressed, isNull);
      await drag.cancel();
      await tester.pump();
      expect(board().trace.solves(reflectionLesson), isFalse);

      await move('M1', target);
      expect(optic('M1').turned, isFalse);
      expect(board().opened, isTrue);
      await dismissPuzzleAnnouncement(tester);
      expect(board().opened, isTrue);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(board().opened, isFalse);
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();
      expect(board().opened, isTrue);
      await dismissPuzzleAnnouncement(tester);

      await tester.tap(find.byTooltip('Back to tutorial'));
      await tester.pumpAndSettle();
      expect(find.text('1 OF 9 APPROVED'), findsOneWidget);
      expect(tester.widget<InkWell>(row(dividedBeam)).onTap != null, isTrue);

      await tester.tap(row(firstReflection));
      await tester.pumpAndSettle();
      expect(board().opened, isFalse);
      expect(optic('M1').turned, isTrue);
      await rotate('M1');
      await tester.tap(find.byTooltip('Back to tutorial'));
      await tester.pumpAndSettle();
      expect((await store.load())!.boards[firstReflection.id]!.solved, isTrue);

      await tester.tap(row(dividedBeam));
      await tester.pumpAndSettle();
      await tapText('Start lesson');
      await tester.pumpAndSettle();
      await rotate('S1');
      await tester.tap(find.byTooltip('Back to tutorial'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Return to title'));
      await tester.pumpAndSettle();
      final beforePlayingEndless = store.data;
      await tapText('Play');
      await tester.pumpAndSettle();
      expect(find.text('ENDLESS'), findsOneWidget);
      expect(store.data, same(beforePlayingEndless));

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();
      await tapText('Tutorial');
      await tester.pumpAndSettle();
      await tester.tap(row(dividedBeam));
      await tester.pumpAndSettle();
      expect(optic('S1').turned, isTrue);
      await rotate('S1');

      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        dividedBeam.title,
      );
      await move('S1', const FloorPoint(-3.15, -.27));
      expect(board().trace.solves(splittingLesson), isTrue);
      await tester.pumpAndSettle();
      await dismissPuzzleAnnouncement(tester);
      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        dividedBeam.title,
      );
      await tester.tap(next);
      await tester.pumpAndSettle();
      await tapText('Start lesson');
      await tester.pumpAndSettle();

      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        opticalInterlock.title,
      );
      expect(board().trace.lit, {0});
      expect(tester.widget<IconButton>(next).onPressed, isNull);
      const alarmLine = FloorPoint(-3.15, .78);
      final mirrorStart = at(optic('M2').position);
      final alarmTarget = at(alarmLine);
      final mirrorDrag = await tester.startGesture(mirrorStart);
      await mirrorDrag.moveTo(Offset.lerp(mirrorStart, alarmTarget, .5)!);
      await mirrorDrag.moveTo(alarmTarget);
      await tester.pump();
      expect(
        find.text('This placement would cut power to the alarm.'),
        findsOneWidget,
      );
      await mirrorDrag.cancel();
      await tester.pump();
      expect(board().trace.lit, {0});

      await move('M2', alarmLine);
      expect(board().trace.lit, isEmpty);
      expect(find.text('FAILED'), findsNothing);
      expect(
        find.descendant(
          of: puzzleAnnouncement,
          matching: find.textContaining('Alarm line interrupted.'),
        ),
        findsOneWidget,
      );
      await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
      expect(board().trace.lit, isEmpty);
      expect(find.textContaining('Alarm line interrupted.'), findsOneWidget);
      expect(tester.widget<IconButton>(next).onPressed, isNull);
      await rotate('M2');
      expect(optic('M2').turned, isTrue);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(board().trace.lit, {0});
      expect(find.text('FAILED'), findsNothing);

      await move('S2', alarmLine);
      await rotate('S2');
      await move('S1', const FloorPoint(-1.05, .78));
      await move('M2', const FloorPoint(3.15, .78));
      await rotate('M2');
      expect(board().trace.lit, {0, 1, 2});
      expect(board().opened, isTrue);
      await tester.pumpAndSettle();
      await dismissPuzzleAnnouncement(tester);
      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        opticalInterlock.title,
      );
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(
        tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
        patchLead.title,
      );
      expect((await store.load())!.isComplete(opticalInterlock), isTrue);
      expect((await store.load())!.isUnlocked(splitRatings), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
