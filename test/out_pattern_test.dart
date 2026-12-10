import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/output_readout.dart';
import 'package:dark_port/puzzle_objective.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('DINish Condensed');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      font.addFont(
        rootBundle.load('assets/drafting/DINishCondensed-$weight.ttf'),
      );
    }
    await font.load();
  });

  final sheets = {...allMazeSheets, doubleSpiral};
  test('each physical OUT station has an ordered delivery pattern', () {
    for (final sheet in sheets) {
      expect(
        sheet.outputTarget.isNotEmpty,
        sheet.has(FiberPart.output),
        reason: sheet.title,
      );
    }
  });

  for (final style in SheetStyle.playerThemes) {
    testWidgets('enlarged bits wrap in the target column in ${style.name}', (
      t,
    ) async {
      final sheet = allMazeSheets.singleWhere((s) => s.number == '4.11');
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: SheetLook(
              choice: SheetLookChoice(style: style),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 220,
                  child: PuzzleObjective(JunctionMaze(sheet: sheet)),
                ),
              ),
            ),
          ),
        ),
      );
      final sockets = find.descendant(
        of: find.byType(OutputReadout),
        matching: find.byType(PuzzleDigitSocket),
      );
      final rects = [
        for (var i = 0; i < sheet.outputTarget.length; i++)
          t.getRect(sockets.at(i)),
      ];
      expect(rects.last.top, greaterThan(rects.first.top));
      for (final (i, rect) in rects.indexed) {
        expect(rect.size, const Size.square(24));
        expect(rect.right, lessThanOrEqualTo(220));
        if (i == 0) continue;
        final prev = rects[i - 1];
        if (rect.top == prev.top) {
          expect(rect.left - prev.right, 4);
        } else {
          expect(rect.left, rects.first.left);
          expect(rect.top - prev.bottom, 4);
        }
      }
    });

    testWidgets('all OUT patterns visible on opening in ${style.name}', (
      t,
    ) async {
      addTearDown(() => t.binding.setSurfaceSize(null));
      final clipped = <String>[];
      for (final locale in GameLanguage.supportedLocales) {
        await t.runAsync(() => GameStrings.delegate.load(locale));
        for (final size in [const Size(568, 320), const Size(874, 402)]) {
          await t.binding.setSurfaceSize(size);
          final insets = size.width == 874
              ? const EdgeInsets.fromLTRB(62, 0, 62, 21)
              : EdgeInsets.zero;
          for (final sheet in sheets.where((s) => s.has(FiberPart.output))) {
            await t.pumpWidget(
              MaterialApp(
                key: ValueKey((sheet, locale, size)),
                locale: locale,
                supportedLocales: GameLanguage.supportedLocales,
                localizationsDelegates: const [
                  GameStrings.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(size: size, padding: insets),
                  child: SheetLook(
                    choice: SheetLookChoice(style: style),
                    child: child!,
                  ),
                ),
                home: JunctionMazeRoom(sheet: sheet),
              ),
            );
            await t.pumpAndSettle();
            final reason = '${sheet.number} ${sheet.title}, $locale, $size';
            void checkDigits(Finder parent, Rect visible, String surface) {
              final sockets = find.descendant(
                of: parent,
                matching: find.byType(PuzzleDigitSocket),
              );
              expect(
                t.widgetList<PuzzleDigitSocket>(sockets).map((s) => s.digit),
                sheet.outputTarget,
                reason: '$reason $surface',
              );
              for (var i = 0; i < sheet.outputTarget.length; i++) {
                final rect = t.getRect(sockets.at(i));
                if (visible.intersect(rect) != rect) {
                  clipped.add(
                    '$reason $surface digit ${i + 1}: $rect outside $visible',
                  );
                  break;
                }
              }
            }

            final row = find.byType(OutputReadout);
            final viewport = find.byKey(
              const ValueKey('puzzle-objective-scroll'),
            );
            checkDigits(row, t.getRect(viewport), 'panel');
            if (sheet.tokenStations > 0) {
              Finder badge(FiberPart part) => find.descendant(
                of: viewport,
                matching: find.byWidgetPredicate(
                  (w) => w is TerminalBadge && w.part == part,
                ),
              );
              final token = t.getCenter(badge(FiberPart.token));
              expect(
                t.getCenter(badge(FiberPart.output)).dx,
                closeTo(token.dx, .01),
                reason: reason,
              );
              final tokenSockets = find
                  .descendant(
                    of: viewport,
                    matching: find.byType(PuzzleDigitSocket),
                  )
                  .evaluate()
                  .map((e) => t.getRect(find.byWidget(e.widget)))
                  .where((rect) => (rect.center.dy - token.dy).abs() < 1);
              final firstBit = find
                  .descendant(of: row, matching: find.byType(PuzzleDigitSocket))
                  .first;
              expect(
                tokenSockets.first.left,
                closeTo(t.getRect(firstBit).left, .01),
                reason: reason,
              );
            }
            await t.tap(find.byKey(const ValueKey('solution-stars')));
            await t.pumpAndSettle();
            final dialog = find.byType(DraftingAlertDialog);
            final delivery = find
                .descendant(of: dialog, matching: find.byType(StarObjective))
                .first;
            final scroll = find.descendant(
              of: dialog,
              matching: find.byType(SingleChildScrollView),
            );
            checkDigits(delivery, t.getRect(scroll), 'star');
          }
        }
      }
      expect(clipped, isEmpty);
    });
  }
}
