import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/endless_progress.dart';
import 'support/memory_store.dart';

void main() {
  for (final (windowDescription, size, textSize) in [
    ('a small landscape phone', const Size(568, 320), GameTextSize.standard),
    ('a landscape phone', const Size(874, 402), GameTextSize.standard),
    ('a landscape tablet', const Size(1194, 834), GameTextSize.standard),
    ('a small landscape phone', const Size(568, 320), GameTextSize.large),
    ('a small landscape phone', const Size(568, 320), GameTextSize.extraLarge),
  ]) {
    testWidgets(
      'every playable puzzle keeps Hint and panel order on $windowDescription at ${textSize.label}',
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

        final tutorial = [...requiredLessons, ...practiceLessons.keys];
        final store = MemoryStore();
        await store.write(
          completeEndless(
            EndlessGroup.signalRouting.levels,
            progress: TutorialProgress(
              completed: requiredLessons.map((lesson) => lesson.id).toSet(),
              opened: tutorial.map((lesson) => lesson.id).toSet(),
            ),
          ),
        );

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        final enlarged = textSize != GameTextSize.standard;

        void expectLandscapeOrder(Finder title) {
          final readings = find.byKey(
            const ValueKey('landscape-lesson-readings'),
          );
          if (readings.evaluate().isEmpty) return;
          final toolbar = find.byKey(const ValueKey('lesson-toolbar'));
          final inventory = find.byKey(const ValueKey('cable-inventory'));
          expect(
            tester.getBottomLeft(readings).dy,
            lessThan(tester.getTopLeft(toolbar).dy),
          );
          expect(
            tester.getBottomLeft(toolbar).dy,
            lessThan(tester.getTopLeft(title).dy),
          );
          if (inventory.evaluate().isNotEmpty) {
            expect(
              tester.getTopLeft(inventory).dy,
              greaterThanOrEqualTo(tester.getBottomLeft(toolbar).dy),
            );
            expect(
              tester.getBottomLeft(inventory).dy,
              lessThan(tester.getTopLeft(title).dy),
            );
          }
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
          final title = find.byType(DraftingTitleBlock);
          final row = find.byKey(const ValueKey('puzzle-objective'));
          final hint = find.byTooltip('Hint');
          final label = find.descendant(of: row, matching: find.text('GOAL'));
          final objective = find.descendant(
            of: row,
            matching: find.text(lesson.objective),
          );
          expect(find.ancestor(of: row, matching: title), findsOneWidget);
          expect(objective, findsOneWidget);
          expect(hint, findsOneWidget);
          expect(find.ancestor(of: hint, matching: row), findsOneWidget);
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
          final objectiveBounds = tester.getRect(objective);
          final hintBounds = tester.getRect(hint);
          expect(
            tester.getTopLeft(label).dy - rowBounds.top,
            greaterThanOrEqualTo(5.99),
          );
          expect(
            rowBounds.bottom - objectiveBounds.bottom,
            greaterThanOrEqualTo(5.99),
          );
          expect(
            tester.getTopLeft(label).dx - rowBounds.left,
            greaterThanOrEqualTo(enlarged ? 7.99 : 4.99),
          );
          expect(
            tester.getTopLeft(objective).dy,
            greaterThan(tester.getRect(label).bottom),
          );
          expect(tester.getTopLeft(objective).dx, tester.getTopLeft(label).dx);
          expect(hint.hitTestable(), findsOneWidget);
          expect(tester.getSize(hint), const Size.square(36));
          expect(
            hintBounds.left - objectiveBounds.right,
            greaterThanOrEqualTo(7.99),
          );
          expect(
            tester.getRect(row).bottom,
            closeTo(tester.getRect(title).bottom, .01),
          );
          expectLandscapeOrder(title);
          final awards = find.byKey(const ValueKey('blueprint-awards'));
          final deck = find.byType(OpticalDeck);
          if (awards.evaluate().isNotEmpty && deck.evaluate().length == 1) {
            final floor = tester.widget<OpticalDeck>(deck).geometry.floorRect;
            final corner = tester.getTopLeft(deck) + floor.topLeft;
            expect(
              tester.getTopLeft(awards),
              within(distance: .01, from: corner + const Offset(5, 5)),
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
            MediaQuery.textScalerOf(tester.element(find.text('Tutorial')))
                .scale(16),
            16 * textSize.factor,
          );
        }
        await tap(find.text('Tutorial'));
        await tap(find.text('View lessons'));
        for (final lesson in tutorial) {
          await tap(find.byKey(ValueKey('lesson-${lesson.id}')));
          await expectGoalRow(lesson);
          await tap(find.byTooltip('Back to tutorial'));
        }
        await tap(find.byTooltip('Return to title'));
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
          await tap(find.byKey(ValueKey('endless-group-${group.number}')));
          for (final level in group.levels) {
            final lesson = level.lesson;
            if (lesson == null) continue;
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
