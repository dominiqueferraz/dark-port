import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/double_spiral_builds.dart';
import 'support/maze_replay.dart';

const folded = Size(678, 466);
const unfolded = Size(951, 669);
const tablet = Size(1210, 834);

Finder keyed(String name) => find.byKey(ValueKey(name));

void resize(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.padding = size == tablet
      ? const FakeViewPadding(top: 24, bottom: 20)
      : size == folded
      ? const FakeViewPadding(left: 62, right: 62, bottom: 21)
      : const FakeViewPadding(left: 55, right: 55, bottom: 21);
}

Future<void> showSheet(
  WidgetTester t,
  MazeSheet sheet,
  SheetStyle style, {
  double scale = 1,
}) async {
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: SheetLook(
        choice: SheetLookChoice(style: style.playerTheme),
        surface: style,
        child: JunctionMazeRoom(key: ValueKey((sheet, style)), sheet: sheet),
      ),
    ),
  );
  await waitForPuzzleOpening(t);
}

void main() {
  testWidgets(
    'Fit chooses the larger cell pitch on both Duo displays and tablet',
    (t) async {
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final size in [folded, unfolded, tablet]) {
        resize(t, size);
        for (final style in SheetStyle.playerPalettes) {
          for (final sheet in [doubleSpiral, MazeSheet.atSlot(5)]) {
            await showSheet(t, sheet, style);
            final pane = t.getRect(keyed('board-pane'));
            final view = t.getRect(keyed('playing-area'));
            final info = t.getRect(keyed('puzzle-info'));
            final below = info.top >= pane.bottom;
            final tray = t.getRect(keyed('tray-frame'));
            final navigation = t.getRect(find.byType(PuzzleNavigation));
            final controls = t.getRect(keyed('edit-toolbar-frame'));
            expect(controls.left, tray.left);
            expect(controls.right, tray.right);
            expect(
              t.getSize(find.byTooltip('Play')).width,
              greaterThanOrEqualTo(56),
            );
            expect(view.center, pane.center);
            if (sheet == doubleSpiral) {
              expect(below, isTrue);
              expect(navigation.right, lessThan(tray.left));
              final pitch = t.getSize(keyed('rotor-A')).width / 3;
              final field = MazeBoardLayout(sheet).field;
              final sideWidth =
                  info.width - math.max(247.75, info.width / 3) - 8;
              expect(pitch, greaterThan(sideWidth / field.width));
            } else {
              expect(below, isFalse);
              expect(navigation.left, tray.left);
            }
          }
        }
      }
    },
    tags: 'archive',
  );

  testWidgets(
    'long lower trays show the full stock without scrolling at every text size',
    (t) async {
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final sheet in allMazeSheets.where((s) => s.stock.length > 8)) {
        for (final size in [folded, unfolded, tablet]) {
          resize(t, size);
          for (final scale in GameTextSize.values) {
            for (final style in SheetStyle.playerThemes) {
              await showSheet(t, sheet, style, scale: scale.factor);
              final tray = find.byType(PartsTray);
              final lower = t.widget<PartsTray>(tray).belowBoard;
              final reason = '${sheet.number} $size $scale ${style.id}';
              if (sheet.number == '5.20') expect(lower, isTrue, reason: reason);
              if (!lower) continue;
              expect(
                find.descendant(of: tray, matching: find.byType(Scrollable)),
                findsNothing,
              );
              final bounds = t.getRect(tray);
              final controls = t.getRect(keyed('edit-toolbar-frame'));
              final header = t.getRect(find.byType(PuzzleNavigation));
              expect(header.width, greaterThanOrEqualTo(235.75));
              expect(bounds.left, controls.left);
              expect(bounds.right, controls.right);
              expect(bounds.bottom, lessThanOrEqualTo(controls.top));
              final rows = <double>{};
              for (final tool in sheet.stock.keys) {
                final tile = keyed('tool-${tool.name}');
                expect(tile.hitTestable(), findsOneWidget, reason: reason);
                final rect = t.getRect(tile);
                expect(bounds.intersect(rect), rect, reason: reason);
                expect(
                  rect.shortestSide,
                  greaterThanOrEqualTo(44),
                  reason: reason,
                );
                rows.add(rect.top);
              }
              expect(rows.length, lessThanOrEqualTo(3));
              if (sheet.number == '5.20') {
                expect(rows.length, size == tablet ? 2 : 3, reason: reason);
              }
            }
          }
        }
      }
    },
    tags: 'archive',
  );

  for (final style in SheetStyle.playerThemes) {
    for (final (route, expectedBeats) in [
      (doubleSpiralDelivery, 63),
      (doubleSpiralShortcut, 57),
    ]) {
      testWidgets(
        'Double Spiral keeps the $expectedBeats-beat route during resizing in ${style.id}',
        (t) async {
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          resize(t, folded);
          await showSheet(t, doubleSpiral, style);
          final copy = keyed('tool-copy');
          final drag = await t.startGesture(t.getCenter(copy));
          await drag.moveBy(const Offset(0, -30));
          await t.pump();
          final socket = t.getCenter(keyed('fit-4-3'));
          await drag.moveTo(socket + const Offset(0, 36));
          await t.pump();
          expect(
            (t.getCenter(keyed('part-drag-preview')) - socket).distance,
            lessThan(.01),
          );
          await drag.up();
          await t.pumpAndSettle();
          expect(copy, findsNothing);
          await replayFit(t, route.first, alreadyFitted: true);
          Future<void> changeSize(Size size) async {
            resize(t, size);
            await t.pump();
            await settleArtworkFit(t);
          }

          await changeSize(unfolded);
          for (final action in route.skip(1)) {
            await replayFit(t, action);
          }
          final reference = fitPieces(doubleSpiral, route);
          play(reference);
          expect(reference.beat, expectedBeats);
          final beat = JunctionMazeRoom.beatDurationFor(doubleSpiral);
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          await t.pump(beat * 3);
          await changeSize(folded);
          void expectEditingControls() {
            expect(find.byType(Slider), findsNothing);
            for (final label in ['Undo', 'Redo']) {
              final button = find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == label,
              );
              expect(t.widget<IconButton>(button).onPressed, isNull);
            }
          }

          await t.tap(find.byTooltip('Pause'));
          await t.pump();
          expectEditingControls();
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          await t.pump(beat * 3);
          // A short window switches the running board to a side tray.
          await changeSize(const Size(852, 393));
          expect(
            t.widget<PartsTray>(find.byType(PartsTray)).belowBoard,
            isFalse,
          );
          await changeSize(unfolded);
          expect(
            t.widget<PartsTray>(find.byType(PartsTray)).belowBoard,
            isTrue,
          );
          await t.pump(beat * expectedBeats);
          final result = keyed('maze-delivery-result');
          expectEditingControls();
          expect(
            t.widget<Semantics>(result).properties.label,
            MazeEnding.recovered.message,
          );
          await t.tap(find.byTooltip('Rewind'));
          await t.pumpAndSettle();
          await changeSize(tablet);
          expect(find.byTooltip('Play').hitTestable(), findsOneWidget);
          expect(copy, findsNothing);
        },
      );
    }
  }
}
