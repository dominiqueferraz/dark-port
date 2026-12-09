import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);

  for (final style in SheetStyle.playerThemes) {
    testWidgets(
      '${style.name} hides sockets and joins fitted fiber until rewind',
      (t) async {
        final sheet = MazeSheet.atSlot(5);
        final layout = MazeBoardLayout(sheet);
        await openSheet(t, sheet, style);
        final center = layout.point(const Cell(8, 3));
        final empty = layout.point(const Cell(7, 7));
        const edge = Offset(-.17, -MazeBoardLayout.socketWidth / 2);
        Future<Color> sample(Offset point) => sampleBoard(t, layout, point);
        final background = await sample(empty);
        await t.tap(find.byKey(const ValueKey('fit-8-3')));
        await t.pump();
        final editingFiber = await sample(center);
        final emptyOutline = await sample(empty + edge);
        final filledOutline = await sample(center + edge);
        expect(emptyOutline, isNot(background));
        expect(filledOutline, isNot(background));

        await t.tap(find.byTooltip('Play'));
        await t.pump();
        final runningFiber = await sample(center);
        expect(runningFiber, isNot(editingFiber));
        expect(runningFiber, isNot(background));
        if (style.usesWatercolourPaper) {
          expect(runningFiber.g, greaterThan(runningFiber.r));
        } else {
          expect(runningFiber.r, greaterThan(runningFiber.g));
          expect(runningFiber, await sample(layout.point(const Cell(7, 3))));
        }
        expect(await sample(empty), background);
        expect(await sample(empty + edge), background);
        expect(await sample(center + edge), background);

        await t.tap(find.byTooltip('Pause'));
        await t.pump();
        expect(await sample(center), runningFiber);
        expect(await sample(empty + edge), background);
        await t.tap(find.byTooltip('Rewind'));
        await t.pump();
        expect(await sample(center), editingFiber);
        expect(await sample(empty + edge), emptyOutline);
        expect(await sample(center + edge), filledOutline);
      },
    );
    testWidgets('${style.name} shows only equipped radio stations on the run', (
      t,
    ) async {
      final sheet = allMazeSheets.firstWhere((s) => s.number == '3.1');
      final layout = MazeBoardLayout(sheet);
      await openSheet(t, sheet, style);
      Future<Color> border(Cell cell) => sampleBoard(
        t,
        layout,
        layout.point(cell) -
            Offset(0, MazeBoardLayout.radioBadgeSize.height / 2),
      );
      const tx = Cell(4, 2), rx = Cell(8, 2), vacant = Cell(7, 0);
      final socket = await border(vacant);
      await t.tap(find.byKey(const ValueKey('fit-8-2')));
      await t.pump();
      final transmitter = await border(tx);
      final receiver = await border(rx);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final background = await sampleBoard(
        t,
        layout,
        layout.point(const Cell(5, 0)),
      );
      expect(socket, isNot(background));
      expect(await border(tx), transmitter);
      expect(await border(rx), receiver);
      expect(await border(vacant), background);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
      expect(await border(vacant), socket);
    });
  }
}
