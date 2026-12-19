import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart' show settleArtworkFit;

void main() {
  testWidgets('part settings show every Toggle state and both clock turns', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                LessonEntry(PuzzleLesson.toggle),
                LessonEntry(PuzzleLesson.clock),
              ],
            ),
          ),
        ),
      ),
    );
    Iterable<MazeToolIcon> symbols(BuildTool tool) =>
        tester.widgetList<MazeToolIcon>(find.byType(MazeToolIcon))
            .where((icon) => icon.tool == tool);
    expect(
      symbols(BuildTool.toggle).map((icon) => (icon.heading, icon.nextRight)),
      [
        for (var heading = 0; heading < 4; heading++) ...[
          (heading, false),
          (heading, true),
        ],
      ],
    );
    expect(
      symbols(BuildTool.clock).map((icon) => icon.counterclockwise),
      [false, true],
    );
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets(
    'taps on the board advance tips without installing the selected part',
    (tester) async {
      final sheet = MazeSheet.atSlot(5);
      final seen = <PuzzleLesson>[];
      await tester.pumpWidget(
        MaterialApp(
          home: JunctionMazeRoom(
            sheet: sheet,
            introductions: const [PuzzleLesson.straight, PuzzleLesson.elbow],
            onAcknowledge: seen.addAll,
          ),
        ),
      );
      await settleArtworkFit(tester);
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
        (elbow, PuzzleLesson.straight),
        (position, PuzzleLesson.elbow),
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

  for (final style in SheetStyle.playerPalettes) {
    testWidgets('campaign tips stay short and reachable in ${style.id}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(667, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final discovered = <PuzzleLesson>{};
      final seen = <PuzzleLesson>{};
      var pageCount = 0;
      for (final sheet in allMazeSheets) {
        final lessons = PuzzleLesson.forSheet(sheet).difference(discovered);
        if (lessons.isEmpty) continue;
        discovered.addAll(lessons);
        final pages = PuzzleLesson.introPages(lessons.toList());
        pageCount += pages.length;
        if (sheet.progressId == 'first-fiber') {
          expect(pages, [
            [
              PuzzleLesson.introduction,
              PuzzleLesson.straight,
              PuzzleLesson.fixedJunction,
            ],
          ]);
        }
        if (sheet.progressId == 'quarter-turn') {
          expect(pages, [
            [PuzzleLesson.rotating, PuzzleLesson.clock],
          ]);
        }
        final expectedPartLesson = switch (sheet.title) {
          'First Write' => PuzzleLesson.printedInvert,
          'Change Bit' => PuzzleLesson.invert,
          'First Light' => PuzzleLesson.fixedDetector,
          'Catch Point' => PuzzleLesson.detector,
          _ => null,
        };
        if (expectedPartLesson != null) {
          expect(pages.expand((page) => page), contains(expectedPartLesson));
        }
        if (sheet.progressId == 'rail-first-ferry') {
          expect(pages, [
            [PuzzleLesson.sliding, PuzzleLesson.tripSwitch],
          ]);
        }
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => SheetLook(
              choice: SheetLookChoice(style: style),
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
            ),
            home: JunctionMazeRoom(
              key: ValueKey(sheet.progressId),
              sheet: sheet,
              introductions: lessons.toList(),
              onAcknowledge: seen.addAll,
            ),
          ),
        );
        await settleArtworkFit(tester);
        await tester.pumpAndSettle();
        final bubble = find.byKey(const ValueKey('puzzle-lesson'));
        for (final page in pages) {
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
          if (page.contains(PuzzleLesson.sliding)) {
            expect(
              find.descendant(
                of: bubble,
                matching: find.text('The dashed outline marks the empty rail stop.'),
              ),
              style.isDark ? findsOneWidget : findsNothing,
            );
          }
          expect(
            find.descendant(of: bubble, matching: find.byType(IconButton)),
            findsNothing,
          );
          if (lesson == PuzzleLesson.printedInvert) {
            expect(find.descendant(
              of: bubble,
              matching: find.textContaining('Its arrow stays fixed'),
            ), findsOneWidget);
            final symbol = find.descendant(
              of: bubble,
              matching: find.byType(MazeToolIcon),
            );
            final fixture = sheet.fixtures.firstWhere(
              (fixture) => fixture.part == FiberPart.invert,
            );
            expect(tester.widget<MazeToolIcon>(symbol).heading, fixture.heading);
            expect(find.byKey(const ValueKey('tool-invert')), findsNothing);
          }
          if (lesson == PuzzleLesson.fixedDetector) {
            expect(find.descendant(
              of: bubble,
              matching: find.textContaining('The round lens catches the beam'),
            ), findsOneWidget);
            expect(find.byKey(const ValueKey('tool-detector')), findsNothing);
          }
          if (lesson == PuzzleLesson.toggle) {
            final icons = tester.widgetList<MazeToolIcon>(
              find.descendant(of: bubble, matching: find.byType(MazeToolIcon)),
            );
            expect(icons.map((icon) => icon.nextRight), [false, true]);
          }
          if (lesson == PuzzleLesson.crossing) {
            final icons = tester.widgetList<MazeToolIcon>(
              find.descendant(of: bubble, matching: find.byType(MazeToolIcon)),
            );
            expect(icons.map((icon) => icon.junctionSetting), [0, 1, 2]);
          }
          await tester.tap(bubble);
          await tester.pumpAndSettle();
          expect(seen, containsAll(page));
        }
        expect(bubble, findsNothing);
        expect(tester.takeException(), isNull);
      }

      expect(pageCount, 36);
      expect(discovered, containsAll(PuzzleLesson.values));
      expect(
        seen.intersection({
          PuzzleLesson.source,
          PuzzleLesson.receiver,
          PuzzleLesson.zeroReceiver,
          PuzzleLesson.token,
          PuzzleLesson.sockets,
          PuzzleLesson.routingSeat,
          PuzzleLesson.fixedCrossing,
          PuzzleLesson.mount,
          PuzzleLesson.radioChannels,
        }),
        isEmpty,
      );
      for (final tool in BuildTool.values) {
        expect(seen, contains(PuzzleLesson.forTool(tool)));
      }
    });
  }
}
