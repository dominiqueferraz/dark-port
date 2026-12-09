import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(WatercolourArt.load);

  testWidgets(
    'taps on the board advance tips without installing the selected part',
    (tester) async {
      final sheet = MazeSheet.atSlot(5);
      final seen = <PuzzleLesson>[];
      await tester.pumpWidget(
        MaterialApp(
          home: JunctionMazeRoom(
            sheet: sheet,
            introductions: const [
              PuzzleLesson.introduction,
              PuzzleLesson.source,
            ],
            onAcknowledge: seen.addAll,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cell = sheet.outsideSockets.first;
      final socket = find.byKey(ValueKey('fit-${cell.x}-${cell.y}'));
      final position = tester.getCenter(socket);
      final tile = find.descendant(
        of: find.byKey(const ValueKey('tool-straight')),
        matching: find.byType(TrayPartFace),
      );
      final initialCount = tester.widget<TrayPartFace>(tile).count;
      final elbow = tester.getCenter(find.byKey(const ValueKey('tool-elbow')));
      for (final (location, lesson) in [
        (elbow, PuzzleLesson.introduction),
        (position, PuzzleLesson.source),
      ]) {
        await tester.tapAt(location);
        await tester.pumpAndSettle();
        expect(seen.last, lesson);
        expect(tester.widget<TrayPartFace>(tile).count, initialCount);
      }
      expect(find.byKey(const ValueKey('puzzle-lesson')), findsNothing);
      await tester.tapAt(position);
      await tester.pumpAndSettle();
      expect(tile, findsNothing);
    },
  );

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
        for (final page in PuzzleLesson.introPages(lessons)) {
          final lesson = page.first;
          expect(
            find.descendant(of: bubble, matching: find.text(lesson.title)),
            findsOneWidget,
            reason: sheet.number,
          );
          expect(
            find.descendant(of: bubble, matching: find.byType(TextButton)),
            findsNothing,
          );
          expect(
            find.descendant(of: bubble, matching: find.byType(IconButton)),
            findsNothing,
          );
          if (lesson == PuzzleLesson.toggle) {
            final icons = tester.widgetList<MazeToolIcon>(
              find.descendant(of: bubble, matching: find.byType(MazeToolIcon)),
            );
            expect(icons.map((icon) => icon.nextRight), [false, true]);
          }
          if (lesson == PuzzleLesson.clock) {
            final icons = tester.widgetList<MazeToolIcon>(
              find.descendant(of: bubble, matching: find.byType(MazeToolIcon)),
            );
            expect(icons.map((icon) => icon.clockMark), [null, 'W']);
            expect(
              find.descendant(
                of: bubble,
                matching: find.textContaining(
                  'The curved arrow marks a clockwise quarter-turn',
                ),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: bubble,
                matching: find.textContaining('tap to cycle the target letter'),
              ),
              findsOneWidget,
            );
          }
          await tester.tap(bubble);
          await tester.pumpAndSettle();
          expect(seen, containsAll(page));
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
