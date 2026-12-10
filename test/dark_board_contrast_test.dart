import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show LinearGradient;

import 'support/board_paint.dart';

double contrast(Color lighter, Color darker) =>
    (lighter.computeLuminance() + .05) / (darker.computeLuminance() + .05);

void main() {
  for (final style in [
    SheetStyle.fiberConsoleDark,
    SheetStyle.harbourEnamelDark,
  ]) {
    test('${style.name} dark separates routes, hardware, and readings', () {
      final surfaces = [
        style.boardPaper,
        style.platePaper,
        style.insertPaper,
        if (style.usesEnamel) ...(style.plateGradient as LinearGradient).colors,
      ];
      final installedFiber = style.usesEnamel
          ? style.fittingFaceInk
          : style.fittedFiberCore;
      for (final surface in surfaces) {
        expect(contrast(style.contactInk, surface), greaterThan(4));
        expect(contrast(installedFiber, surface), greaterThan(4));
        expect(contrast(style.plateRim, surface), greaterThan(4));
        expect(contrast(style.socketInk, surface), greaterThan(4));
      }
      expect(contrast(style.railInk, style.boardPaper), greaterThan(5));
      expect(contrast(style.signalInk, style.onBadge), greaterThan(7));
      expect(contrast(style.boardInk, style.fittingPaper), greaterThan(10));
    });

    testWidgets(
      '${style.name} dark draws readable empty sockets at compact Fit',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(568, 320));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final sheet = slidingPlates.sheets[17];
        await openSheet(tester, sheet, style);

        final layout = MazeBoardLayout(sheet);
        const cell = Cell(2, 0);
        final center = layout.point(cell);
        final radius =
            MazeBoardLayout.socketWidth * layout.faceScale(cell, .36, 1) / 2;
        final centerColor = await sampleBoard(tester, layout, center);
        final strokeColor = await sampleBoard(
          tester,
          layout,
          center - Offset(radius - .03, 0),
        );
        expect(contrast(strokeColor, centerColor), greaterThan(4));
      },
    );
  }
}
