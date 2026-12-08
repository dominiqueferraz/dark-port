import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(WatercolourArt.load);

  testWidgets(
    'every new board mechanic has a reachable introduction on short screens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(667, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final seen = <PuzzleLesson>{};
      for (final sheet in allMazeSheets) {
        final lessons = PuzzleLesson.forSheet(sheet).difference(seen).toList();
        if (lessons.isEmpty) continue;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: JunctionMazeRoom(
              key: ValueKey(sheet.progressId),
              sheet: sheet,
              introductions: lessons,
              onAcknowledge: seen.addAll,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final bubble = find.byKey(const ValueKey('puzzle-lesson'));
        for (final lesson in lessons) {
          expect(
            find.descendant(of: bubble, matching: find.text(lesson.title)),
            findsOneWidget,
            reason: sheet.number,
          );
          if (lesson == PuzzleLesson.toggle) {
            final button = find.text('Pass a bit · next exit straight');
            await tester.ensureVisible(button);
            await tester.tap(button);
            await tester.pump();
            final symbol = tester.widget<MazeToolIcon>(
              find.descendant(of: bubble, matching: find.byType(MazeToolIcon)),
            );
            expect(symbol.nextRight, isTrue);
          }
          final next = find.byKey(const ValueKey('next-tip')).hitTestable();
          expect(
            next,
            findsOneWidget,
            reason: '${sheet.number} ${lesson.title}',
          );
          await tester.tap(next);
          await tester.pumpAndSettle();
          expect(seen, contains(lesson));
        }
        expect(bubble, findsNothing);
        expect(tester.takeException(), isNull);
      }
      for (final sheet in allMazeSheets) {
        for (final fixture in sheet.fixtures) {
          expect(
            seen.any(
              (lesson) =>
                  lesson.terminal == fixture.part ||
                  lesson.tool != null && lesson.tool == fixture.part.clipTool,
            ),
            isTrue,
          );
        }
        for (final tool in sheet.stock.keys) {
          expect(seen, contains(PuzzleLesson.forTool(tool)));
        }
      }
    },
  );
}
