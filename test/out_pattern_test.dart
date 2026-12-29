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

import 'support/board_paint.dart' show settleArtworkFit;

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

  final sheets = allMazeSheets;
  test('OUT arrows point inward exactly where the fiber ends', () {
    for (final sheet in sheets) {
      final out = sheet.outputStation;
      if (out == null) continue;
      final lanes = JunctionMaze(sheet: sheet).lanesAt(out.at)!;
      final ends = lanes.where((lane) => lane.b == -1);
      expect(
        out.inlets,
        unorderedEquals(ends.map((lane) => (lane.a + 2) % 4)),
        reason: sheet.number,
      );
      if (out.inlets.isEmpty) {
        expect([lanes.single.a, lanes.single.b], contains(out.heading),
            reason: sheet.number);
      }
    }
  });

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
    testWidgets('enlarged bit grids wrap below the OUT badge in ${style.name}', (
      t,
    ) async {
      final sheet = routeMemory.sheets.singleWhere((s) => s.progressId == 'memory-sum-carry');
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
      final badge = find.byWidgetPredicate(
        (w) => w is TerminalBadge && w.part == FiberPart.output,
      );
      expect(
        t.getSize(badge).height,
        closeTo(PuzzleDigitSocket.diameter * 1.5, .01),
      );
      final rects = [
        for (var i = 0; i < sheet.outputTarget.length; i++)
          t.getRect(sockets.at(i)),
      ];
      expect(rects.first.top, greaterThan(t.getBottomLeft(badge).dy));
      expect(rects.last.top, greaterThan(rects.first.top));
      for (final (i, rect) in rects.indexed) {
        expect(rect.size, const Size.square(PuzzleDigitSocket.diameter * 1.5));
        expect(rect.right, lessThanOrEqualTo(220));
        if (i == 0) continue;
        final prev = rects[i - 1];
        if (rect.top == prev.top) {
          expect(rect.left, closeTo(prev.right, .01));
        } else {
          expect(rect.left, rects.first.left);
          expect(rect.top, closeTo(prev.bottom, .01));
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
            await settleArtworkFit(t);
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
                final socket = sockets.at(i);
                final rect = t.getRect(socket);
                final border = t.widget<PuzzleDigitSocket>(socket).gridBorder;
                if (sheet.outputTarget.length == 1) {
                  expect(border, isNull, reason: '$reason $surface');
                } else {
                  expect(border, isNotNull, reason: '$reason $surface');
                }
                if (i > 0) {
                  final previous = t.getRect(sockets.at(i - 1));
                  if (rect.top == previous.top) {
                    expect(rect.left, closeTo(previous.right, .01));
                    expect(border!.left, BorderSide.none);
                  } else {
                    expect(rect.top, closeTo(previous.bottom, .01));
                    expect(border!.top, BorderSide.none);
                  }
                }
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
            expect(find.text('Pattern'), findsNothing);
            final outputBadge = find.descendant(
              of: viewport,
              matching: find.byWidgetPredicate(
                (w) => w is TerminalBadge && w.part == FiberPart.output,
              ),
            );
            final firstBit = find
                .descendant(of: row, matching: find.byType(PuzzleDigitSocket))
                .first;
            final lastBit = find
                .descendant(of: row, matching: find.byType(PuzzleDigitSocket))
                .last;
            expect(
              t.getCenter(lastBit).dy,
              closeTo(t.getCenter(firstBit).dy, .01),
              reason: '$reason keeps the full OUT pattern on one line',
            );
            final badgeBounds = t.getRect(outputBadge);
            final firstBitBounds = t.getRect(firstBit);
            if (firstBitBounds.top < badgeBounds.bottom) {
              expect(firstBitBounds.left, greaterThan(badgeBounds.right));
              expect(firstBitBounds.center.dy, closeTo(badgeBounds.center.dy, .01));
            } else {
              expect(firstBitBounds.left, lessThan(badgeBounds.right));
            }
            if (sheet.tokenStations > 0) {
              Finder badge(FiberPart part) => find.descendant(
                of: viewport,
                matching: find.byWidgetPredicate(
                  (w) => w is TerminalBadge && w.part == part,
                ),
              );
              final token = t.getCenter(badge(FiberPart.token));
              if (sheet.number == '4.11' && size.width == 874) {
                final bounds = t.getRect(badge(FiberPart.token));
                expect(
                  t.getRect(viewport).intersect(bounds),
                  bounds,
                  reason: '$reason keeps the token row below the OUT pattern',
                );
              }
              expect(
                t.getCenter(badge(FiberPart.output)).dx,
                closeTo(token.dx, .01),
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
