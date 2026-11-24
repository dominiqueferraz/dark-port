import 'package:dark_port/drafting_grid.dart';
import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/puzzle_result.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bits_fixtures.dart';
import 'support/light_fixtures.dart';
import 'support/memory_store.dart';
import 'support/puzzle_panel.dart';
import 'support/radio_fixtures.dart';
import 'support/wire_fixtures.dart';

void main() {
  testWidgets('approval centers on the goal and failure wraps by the stamp', (
    tester,
  ) async {
    const goalText = 'Light both latches and keep the alarm lit.';
    const explanation =
        'The alarm line was interrupted. Undo the last move or reset the room to try again.';
    Future<void> show(PuzzleResult? result) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 230,
            child: PuzzleTitleBlock(
              brief: const PuzzleBrief(
                title: 'Interlock',
                sheet: '03',
                goal: goalText,
              ),
              result: result,
              failureMessage: result == PuzzleResult.failed
                  ? explanation
                  : null,
            ),
          ),
        ),
      ),
    );

    final goal = find.byKey(const ValueKey('puzzle-objective'));
    await show(null);
    final goalBefore = tester.getRect(goal);
    final textBefore = tester.getRect(find.text(goalText));

    await show(PuzzleResult.passed);
    expect(tester.getRect(goal), goalBefore);
    expect(tester.getRect(find.text(goalText)), textBefore);
    final approval = find.byType(PuzzleResultStamp);
    final goalField = find.descendant(
      of: goal,
      matching: find.byType(DraftingStampOverlay),
    );
    expect(
      tester.getCenter(approval),
      within(distance: .01, from: tester.getCenter(goalField)),
    );
    expect(tester.widget<Text>(find.text('APPROVED')).style!.fontSize, 18);
    final backing = tester.widget<DecoratedBox>(
      find.descendant(of: approval, matching: find.byType(DecoratedBox)),
    );
    expect((backing.decoration as BoxDecoration).color!.a, 1);
    expect(
      find.descendant(
        of: goal,
        matching: find.ancestor(of: approval, matching: find.byType(Opacity)),
      ),
      findsNothing,
    );

    await show(PuzzleResult.failed);
    final row = find.byType(PuzzleFailureRow);
    final stamp = find.descendant(
      of: row,
      matching: find.byType(PuzzleResultStamp),
    );
    final reason = find.descendant(
      of: row,
      matching: find.byWidgetPredicate(
        (widget) => widget is Text && widget.data != 'FAILED',
      ),
    );
    expect(reason, findsNWidgets(2));
    final nextToStamp = tester.getRect(reason.first);
    final belowStamp = tester.getRect(reason.last);
    final stampBounds = tester.getRect(stamp);
    expect(nextToStamp.right, lessThan(stampBounds.left));
    expect(nextToStamp.top, stampBounds.top);
    expect(belowStamp.top, greaterThanOrEqualTo(stampBounds.bottom));
    expect(belowStamp.right, stampBounds.right);
  });

  for (final (windowDescription, size, textSize) in [
    ('a small landscape phone', const Size(568, 320), GameTextSize.standard),
    ('a landscape phone', const Size(874, 402), GameTextSize.standard),
    ('a landscape tablet', const Size(1194, 834), GameTextSize.standard),
    ('a small landscape phone', const Size(568, 320), GameTextSize.large),
    ('a small landscape phone', const Size(568, 320), GameTextSize.extraLarge),
  ]) {
    testWidgets(
      'every playable puzzle uses the shared layout on $windowDescription at ${textSize.label}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.runAsync(() async {
          final font = FontLoader('DINish Condensed')
            ..addFont(
              rootBundle.load('assets/drafting/DINishCondensed-Regular.ttf'),
            );
          await font.load();
        });

        final store = MemoryStore();
        await store.write(
          [...lightGroup, ...bitsGroup, ...wireGroup, ...radioGroup].fold(
            TutorialProgress.empty,
            (progress, level) {
              final win = switch (level.group) {
                EndlessGroup.light => lightWinningSave(level),
                EndlessGroup.bits => bitsWinningSave(level),
                EndlessGroup.wire => wireWinningSave(level),
                EndlessGroup.radio => radioWinningSave(level),
              };
              return progress.recordEndless(win);
            },
          ),
        );

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        final enlarged = textSize != GameTextSize.standard;

        void expectPartsLayout() {
          final readings = find.byKey(
            const ValueKey('landscape-lesson-readings'),
          );
          expect(readings.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(puzzlePanelTabs).bottom,
            lessThan(tester.getRect(readings).top),
          );
          final toolbar = find.byKey(const ValueKey('lesson-toolbar'));
          expect(toolbar.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(toolbar).bottom,
            lessThan(tester.getRect(puzzlePanelTabs).top),
          );
          if (enlarged) {
            final rows = find.descendant(
              of: readings,
              matching: find.byType(DraftingPartRow),
            );
            for (var index = 0; index < rows.evaluate().length; index++) {
              final partRow = rows.at(index);
              final bounds = tester.getRect(partRow);
              final labels = find.descendant(
                of: partRow,
                matching: find.byType(Text),
              );
              for (var item = 0; item < labels.evaluate().length; item++) {
                final text = tester.getRect(labels.at(item));
                expect(text.top - bounds.top, greaterThanOrEqualTo(2.99));
                expect(bounds.bottom - text.bottom, greaterThanOrEqualTo(2.99));
              }
            }
          }
        }

        Future<void> expectGoalRow(TutorialLesson lesson) async {
          expect(find.byType(PuzzleResultStamp), findsNothing);
          final details = find.byKey(
            const ValueKey('landscape-lesson-details'),
          );
          final readings = find.byKey(
            const ValueKey('landscape-lesson-readings'),
          );
          final deck = find.byType(OpticalDeck);
          final wired = find.byType(SignalPlayfield);
          final tray = find.byKey(const ValueKey('parts-tray'));
          final viewportFinder = find.byKey(
            const ValueKey('landscape-viewport'),
          );
          expect(details, findsOneWidget);
          expect(viewportFinder, findsOneWidget);
          expect(
            find.descendant(of: puzzlePanelTabs, matching: find.text('State')),
            findsOneWidget,
          );

          final trayIds = switch (lesson) {
            OpticalLesson(:final board) when deck.evaluate().isNotEmpty =>
              board.initial.where(board.canStow).map((optic) => optic.id),
            OpticalLesson(wiredBoard: final board?) ||
            WiredLesson(
              :final board,
            ) => board.devices.where(board.canStow).map((device) => device.id),
            _ => const <String>[],
          };
          final hasTray = trayIds.isNotEmpty;
          final trayMatcher = hasTray ? findsOneWidget : findsNothing;
          expect(tray, trayMatcher, reason: lesson.title);
          final viewport = tester.getRect(viewportFinder);
          final grid = deck.evaluate().isNotEmpty ? deck : wired;
          final gridBounds = tester.getRect(grid);
          expect(gridBounds, viewport, reason: lesson.title);
          final drawingArea = draftingGridMargins.deflateRect(viewport);
          Rect playingArea;
          if (wired.evaluate().isNotEmpty) {
            final frame = find.byKey(const ValueKey('signal-grid'));
            final playfield = tester.widget<SignalPlayfield>(wired);
            final board = playfield.state.board;
            final size = tester.getSize(frame);
            final surface = find.byKey(const ValueKey('signal-playfield'));
            final geometry = SignalBoardGeometry(
              board,
              tester.getSize(surface),
            );
            playingArea = geometry.bounds.shift(tester.getTopLeft(surface));
            expect(tester.getRect(frame), viewport, reason: lesson.title);
            if (board.devices.any((device) => device.radioRange > 0)) {
              expect(
                geometry.tile.width,
                closeTo(geometry.tile.height, .001),
                reason: lesson.title,
              );
              final painter = tester.widget<CustomPaint>(frame).painter!;
              final border = draftingGridMargins.deflateRect(
                Offset.zero & size,
              );
              expect(
                (Canvas canvas) => painter.paint(canvas, size),
                paints..rect(rect: border, style: PaintingStyle.stroke),
                reason: lesson.title,
              );
            }
          } else {
            playingArea = tester
                .widget<OpticalDeck>(deck)
                .geometry
                .floorRect
                .shift(tester.getTopLeft(deck));
          }
          expect(
            playingArea.center,
            within<Offset>(distance: .01, from: drawingArea.center),
            reason: lesson.title,
          );
          expect(
            playingArea.width >= drawingArea.width - .01 ||
                playingArea.height >= drawingArea.height - .01,
            isTrue,
            reason: lesson.title,
          );
          final openTray = hasTray ? tester.getRect(tray) : null;
          if (openTray != null) {
            for (final id in trayIds) {
              final part = find.byKey(ValueKey('tray-part-$id'));
              expect(part.hitTestable(), findsOneWidget, reason: lesson.title);
            }
            expect(openTray.left, greaterThan(viewport.right));
            expect(
              openTray.top,
              greaterThanOrEqualTo(tester.getRect(details).bottom),
            );
            expect(
              find.byTooltip('Collapse tray').hitTestable(),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: tray,
                matching: find.byIcon(Icons.keyboard_arrow_down),
              ),
              findsOneWidget,
            );
          }

          await showPuzzleParts(tester);
          expectPartsLayout();
          expect(tray, trayMatcher, reason: lesson.title);
          if (openTray != null) {
            expect(tester.getRect(tray), openTray);
            expect(
              openTray.top,
              greaterThanOrEqualTo(tester.getRect(readings).bottom),
            );
            final openHeader = tester.getRect(find.byTooltip('Collapse tray'));
            await tester.tapAt(openHeader.centerRight - const Offset(5, 0));
            await tester.pumpAndSettle();

            expect(tester.getSize(tray).height, lessThan(openTray.height));
            expect(tester.getRect(viewportFinder), viewport);
            expect(tester.getRect(grid), gridBounds);
            expect(
              find.descendant(
                of: tray,
                matching: find.byIcon(Icons.chevron_right),
              ),
              findsOneWidget,
            );
            final foldedHeader = tester.getRect(find.byTooltip('Expand tray'));
            await tester.tapAt(foldedHeader.centerRight - const Offset(5, 0));
            await tester.pumpAndSettle();
            expect(tester.getRect(tray), openTray);
          }
          await showPuzzleInfo(tester);
          if (lesson is OpticalLesson && lesson.wiredBoard != null) {
            await tester.tap(find.text('Wired'));
            await tester.pumpAndSettle();
            expect(wired, findsOneWidget);
            expect(tester.getRect(wired), viewport, reason: lesson.title);
            await showPuzzleParts(tester);
            expectPartsLayout();
            await showPuzzleInfo(tester);
            await tester.tap(find.text('Optical'));
            await tester.pumpAndSettle();
            expect(deck, findsOneWidget);
            expect(tester.getRect(deck), viewport, reason: lesson.title);
            await showPuzzleInfo(tester);
          }
          final toolbar = find.byKey(const ValueKey('lesson-toolbar'));
          final next = find.byKey(const ValueKey('lesson-advance'));
          if (next.evaluate().isNotEmpty) {
            expect(next.hitTestable(), findsOneWidget);
            expect(
              find.descendant(of: toolbar, matching: next),
              findsOneWidget,
            );
            expect(
              tester.getRect(next).right,
              closeTo(tester.getRect(toolbar).right, .01),
            );
          }
          final title = find.byType(DraftingTitleBlock);
          final row = find.byKey(const ValueKey('puzzle-objective'));
          final hint = find.byTooltip('Hint');
          final label = find.descendant(of: row, matching: find.text('GOAL'));
          final goal = find.descendant(
            of: row,
            matching: find.text(lesson.goal),
          );
          expect(find.ancestor(of: row, matching: title), findsOneWidget);
          expect(
            find.descendant(of: row, matching: find.byType(Text)),
            findsNWidgets(2),
            reason: lesson.title,
          );
          expect(goal, findsOneWidget);
          expect(hint, findsOneWidget);
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          Finder metadataLabel(String text) =>
              find.descendant(of: title, matching: find.text(text));
          expect(
            tester.getTopLeft(metadataLabel('SHEET')).dy,
            closeTo(tester.getTopLeft(metadataLabel('TITLE')).dy, .01),
          );
          expect(
            tester.getTopLeft(label).dx,
            tester.getTopLeft(metadataLabel('TITLE')).dx,
          );
          expect(metadataLabel('REV'), findsNothing);
          expect(metadataLabel('IN PROGRESS'), findsNothing);
          expect(metadataLabel('APPROVED'), findsNothing);
          expect(metadataLabel('FAILED'), findsNothing);
          final rowBounds = tester.getRect(row);
          final goalBounds = tester.getRect(goal);
          expect(
            tester.getTopLeft(label).dy - rowBounds.top,
            greaterThanOrEqualTo(5.99),
          );
          expect(
            rowBounds.bottom - goalBounds.bottom,
            greaterThanOrEqualTo(5.99),
          );
          expect(
            tester.getTopLeft(label).dx - rowBounds.left,
            greaterThanOrEqualTo(enlarged ? 7.99 : 4.99),
          );
          expect(
            tester.getTopLeft(goal).dy,
            greaterThan(tester.getRect(label).bottom),
          );
          expect(tester.getTopLeft(goal).dx, tester.getTopLeft(label).dx);
          expect(hint.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(row).bottom,
            closeTo(tester.getRect(title).bottom, .01),
          );
          final info = find.byKey(const ValueKey('landscape-lesson-details'));
          expect(find.descendant(of: info, matching: title), findsOneWidget);
          expect(toolbar.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(toolbar).bottom,
            lessThan(tester.getRect(info).top),
          );
          final awards = find.byKey(const ValueKey('blueprint-awards'));
          final zoom = find.byTooltip('Zoom in');
          final zoomBounds = tester.getRect(zoom);
          expect(
            viewport.contains(zoomBounds.topLeft),
            isTrue,
            reason: lesson.title,
          );
          expect(
            viewport.contains(zoomBounds.bottomRight),
            isTrue,
            reason: lesson.title,
          );
          if (awards.evaluate().isNotEmpty) {
            final markBounds = tester.getRect(awards);
            expect(
              playingArea.contains(markBounds.topLeft),
              isTrue,
              reason: lesson.title,
            );
            expect(
              playingArea.contains(markBounds.bottomRight),
              isTrue,
              reason: lesson.title,
            );
            expect(
              markBounds.overlaps(zoomBounds),
              isFalse,
              reason: lesson.title,
            );
          }
          expect(tester.takeException(), isNull, reason: lesson.title);
        }

        await tester.pumpWidget(DarkPort(store: store));
        await tester.pumpAndSettle();
        if (enlarged) {
          await tap(find.text('Settings'));
          final sizes = find.byType(SegmentedButton<GameTextSize>);
          await tap(
            find.descendant(of: sizes, matching: find.text(textSize.label)),
          );
          await tap(find.byTooltip('Back'));
          expect(
            MediaQuery.textScalerOf(tester.element(find.text('How to play')))
                .scale(16),
            16 * textSize.factor,
          );
        }
        await tap(find.text('Play'));

        void expectEndlessBoardWithoutPrompts(String sheet) {
          expect(
            find.byKey(const ValueKey('lesson-guide')),
            findsNothing,
            reason: sheet,
          );
          final grid = find.byKey(const ValueKey('signal-grid'));
          if (grid.evaluate().isNotEmpty) {
            final painter = tester.widget<CustomPaint>(grid).painter!;
            final size = tester.getSize(grid);
            expect(
              (Canvas canvas) => painter.paint(canvas, size),
              paintsExactlyCountTimes(#drawCircle, 0),
              reason: sheet,
            );
          }
        }

        for (final group in EndlessGroup.values) {
          await tap(find.byKey(ValueKey('endless-group-${group.name}')));
          for (final level in group.levels) {
            final lesson = level.lesson;
            final sheet = group.sheetNumber(level);
            await tap(find.byKey(ValueKey('endless-$sheet')));
            expectEndlessBoardWithoutPrompts(sheet);
            await expectGoalRow(lesson);
            final optical = find.widgetWithText(
              SegmentedButton<bool>,
              'Optical',
            );
            if (optical.evaluate().isNotEmpty) {
              await tap(
                find.descendant(of: optical, matching: find.text('Optical')),
              );
              expectEndlessBoardWithoutPrompts(sheet);
              await expectGoalRow(lesson);
            }
            await tap(find.byTooltip('Back to puzzles'));
          }
          await tap(find.byTooltip('Back to Endless groups'));
        }
      },
    );
  }
}
