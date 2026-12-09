import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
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
    final ink = style.usesWatercolourPaper
        ? SheetStyle.mazeInk
        : SheetStyle.fittingRed;

    testWidgets('${style.name} turns the compact plate mark with the plate', (
      t,
    ) async {
      final sheet = MazeSheet.atSlot(6);
      await openSheet(t, sheet, style);
      await t.tap(find.byKey(const ValueKey('tool-clock')));
      await t.pump();
      final mount = find.byKey(const ValueKey('fit-6-2'));
      await t.tap(mount);
      await t.pump();
      await t.tap(mount);
      await t.pump();
      const plateCell = Cell(2, 3);
      final carriedClock = find.byKey(const ValueKey('fit-2-3'));
      await t.tap(carriedClock);
      await t.pump();
      await t.tap(carriedClock);
      await t.pump();
      await t.tap(carriedClock);
      await t.pump();

      final layout = MazeBoardLayout(sheet);
      final center = layout.plateOrigin + layout.rim.center;
      final clockOffset = layout.point(plateCell) - center;
      final turnedClockOffset = Offset(-clockOffset.dy, clockOffset.dx);
      const letterOffset = Offset(.18 * .90, 0);
      final clockInk = style.usesWatercolourPaper ? style.ink : Colors.white;
      final corner =
          layout.rim.outerRect.topLeft +
          const Offset(.17, .17) -
          layout.rim.center;
      final turned = Offset(-corner.dy, corner.dx);
      Future<Color> sample(Offset offset) =>
          sampleBoard(t, layout, center + offset);
      Future<bool> hasInk(Offset offset, Color color) async {
        final actual = await sample(offset);
        const tolerance = .02;
        return (actual.r - color.r).abs() < tolerance &&
            (actual.g - color.g).abs() < tolerance &&
            (actual.b - color.b).abs() < tolerance;
      }

      expect(await hasInk(corner, ink), isTrue);
      // Both legs of the triangle end before the first row or column of fibers.
      for (final clearance in [
        const Offset(.02, .22),
        const Offset(.22, .02),
      ]) {
        expect(await hasInk(corner + clearance, ink), isFalse);
      }
      expect(await hasInk(turned, ink), isFalse);
      expect(await hasInk(clockOffset + letterOffset, clockInk), isTrue);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final clockRead = find.textContaining('W · CLK read 1');
      for (var beat = 0; beat < 40 && clockRead.evaluate().isEmpty; beat++) {
        await t.pump(JunctionMazeRoom.beatDurationFor(sheet));
      }
      expect(clockRead, findsOneWidget);
      expect(await hasInk(turned, ink), isTrue);
      expect(await hasInk(corner, ink), isFalse);
      expect(await hasInk(turnedClockOffset + letterOffset, clockInk), isTrue);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
    });

    testWidgets('${style.name} keeps the disc mark between its fibers', (
      t,
    ) async {
      final sheet = MazeSheet.atSlot(25);
      await openSheet(t, sheet, style);
      final layout = MazeBoardLayout(sheet);
      final rotor = sheet.rotors.single;
      final axle = layout.plateOrigin + layout.localPoint(rotor.center);
      final print = axle + const Offset(-.58, -1.28);

      expect(await sampleBoard(t, layout, print + const Offset(.07, .07)), ink);
      expect(await sampleBoard(t, layout, print + const Offset(.15, .02)), ink);
      expect(await sampleBoard(t, layout, print + const Offset(.02, .15)), ink);
      expect(
        await sampleBoard(t, layout, print + const Offset(.24, .04)),
        isNot(ink),
      );
      expect(
        await sampleBoard(t, layout, print + const Offset(.04, .24)),
        isNot(ink),
      );
    });
  }
}
