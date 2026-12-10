import 'dart:ui' as ui;

import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/output_readout.dart';
import 'package:dark_port/puzzle_objective.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart' show settleArtworkFit;
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader(
      'DINish Condensed',
    )..addFont(rootBundle.load('assets/drafting/DINishCondensed-SemiBold.ttf'));
    await font.load();
  });

  for (final style in SheetStyle.playerThemes) {
    testWidgets('every campaign sheet uses the goal bit grid in ${style.name}', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(568, 320));
      addTearDown(() => t.binding.setSurfaceSize(null));

      for (final sheet in allMazeSheets) {
        final reason = '${sheet.number} ${sheet.title} in ${style.name}';
        Widget page(Widget child) => SheetLook(
          choice: SheetLookChoice(style: style),
          child: MaterialApp(key: ValueKey(child.runtimeType), home: child),
        );

        void checkReadouts(Finder surface, List<(List<int>, int)> expected) {
          expect(surface, findsOneWidget, reason: reason);
          final grids = find.descendant(
            of: surface,
            matching: find.byWidgetPredicate(
              (w) => w is GoalBits && w.digits.length > 1,
            ),
          );
          expect(grids, findsNWidgets(expected.length), reason: reason);
          final gridCells = <PuzzleDigitSocket>{};
          for (final (i, (digits, filled)) in expected.indexed) {
            final cells = find.descendant(
              of: grids.at(i),
              matching: find.byType(PuzzleDigitSocket),
            );
            final sockets = t.widgetList<PuzzleDigitSocket>(cells).toList();
            expect(sockets.map((s) => s.digit), digits, reason: reason);
            expect(
              sockets.map((s) => s.filled),
              [for (var j = 0; j < digits.length; j++) j < filled],
              reason: reason,
            );
            gridCells.addAll(sockets);
            for (var j = 1; j < sockets.length; j++) {
              final before = t.getRect(cells.at(j - 1));
              final current = t.getRect(cells.at(j));
              if (current.top == before.top) {
                expect(current.left, closeTo(before.right, .01), reason: reason);
              } else {
                expect(current.top, closeTo(before.bottom, .01), reason: reason);
                expect(current.left, closeTo(t.getTopLeft(cells.first).dx, .01));
              }
            }
          }
          final cells = find.descendant(
            of: surface,
            matching: find.byType(PuzzleDigitSocket),
          );
          for (var i = 0; i < cells.evaluate().length; i++) {
            final cell = cells.at(i);
            expect(
              t.getSize(cell),
              const Size.square(PuzzleDigitSocket.diameter),
              reason: reason,
            );
            final decoration = t.widget<DecoratedBox>(
              find.descendant(of: cell, matching: find.byType(DecoratedBox)),
            ).decoration as BoxDecoration;
            expect(
              decoration.shape,
              gridCells.contains(t.widget<PuzzleDigitSocket>(cell))
                  ? BoxShape.rectangle
                  : BoxShape.circle,
              reason: reason,
            );
          }
        }

        final target = sheet.outputTarget;
        final tokens = List.filled(sheet.tokenStations, 1);
        List<(List<int>, int)> panelGrids(JunctionMaze run) => [
          if (target.length > 1) (target, run.outputFilled),
          if (tokens.length > 1) (tokens, run.collectedTokens.length),
        ];
        final panel = find.byType(PuzzleObjective);

        await t.pumpWidget(
          page(JunctionMazeRoom(key: ValueKey(sheet), sheet: sheet)),
        );
        await settleArtworkFit(t);
        await t.pumpAndSettle();
        checkReadouts(panel, panelGrids(t.widget<PuzzleObjective>(panel).run));

        await t.tap(find.byKey(const ValueKey('solution-stars')));
        await t.pumpAndSettle();
        final dialog = find.byType(DraftingAlertDialog);
        expect(dialog, findsOneWidget, reason: reason);
        checkReadouts(dialog, [if (target.length > 1) (target, 0)]);

        final run = standardReferenceBuilds(sheet).first;
        Future<void> checkLiveReadout() async {
          await t.pumpWidget(
            page(Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 220, child: PuzzleObjective(run)),
            )),
          );
          checkReadouts(panel, panelGrids(run));
        }

        if (target.length > 1) {
          while (run.outputFilled == 0 && run.ending == null && run.beat < 2500) {
            run.step();
          }
          expect(run.outputFilled, 1, reason: reason);
          await checkLiveReadout();
        }
        play(run);
        expect(run.ending?.won, isTrue, reason: reason);
        await checkLiveReadout();
      }
    });
  }

  testWidgets('the visible bit is centered in empty and filled circles', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      for (final scale in [1.0, 1.8]) {
        final boundary = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            home: Material(
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: SheetLook(
                  choice: SheetLookChoice(style: style),
                  child: Center(
                    child: RepaintBoundary(
                      key: boundary,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final filled in [false, true])
                            for (final digit in [0, 1])
                              PuzzleDigitSocket(
                                digit,
                                filled: filled,
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await t.runAsync(() async {
          const ratio = 4.0;
          final image = await box.toImage(pixelRatio: ratio);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final side = PuzzleDigitSocket.diameter * scale * ratio;
            for (var i = 0; i < 4; i++) {
              final center = Offset((i + .5) * side, side / 2);
              Rect? ink;
              for (var y = 0; y < image.height; y++) {
                for (var x = (i * side).floor(); x < (i + 1) * side; x++) {
                  final point = Offset(x + .5, y + .5);
                  // Sample inside the border to measure just the numeral.
                  if ((point - center).distance > side / 2 - 2 * ratio) {
                    continue;
                  }
                  final p = (y * image.width + x) * 4;
                  final light = bytes.getUint8(p + 1) > 155;
                  if (light != (i >= 2) || bytes.getUint8(p + 3) < 200) {
                    continue;
                  }
                  final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
                  ink = ink?.expandToInclude(pixel) ?? pixel;
                }
              }
              expect(ink, isNotNull);
              final offset = (ink!.center - center) / ratio;
              expect(
                offset.dx.abs(),
                lessThanOrEqualTo(.5),
                reason: '$style $scale bit ${i % 2} at $offset',
              );
              expect(
                offset.dy.abs(),
                lessThanOrEqualTo(.5),
                reason: '$style $scale bit ${i % 2} at $offset',
              );
            }
          } finally {
            image.dispose();
          }
        });
      }
    }
  });
}
