import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final style in SheetStyle.playerThemes) {
    final ink = style.rimInk;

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
      final clockInk = Colors.white;
      final corner =
          layout.bearingCorner + const Offset(.06, .06) - layout.rim.center;
      final turned = Offset(-corner.dy, corner.dx);
      (double, double) tabAngles() {
        final board = find.byKey(const ValueKey('maze-fibers'));
        final canvas = TestRecordingCanvas();
        t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
        final calls = canvas.invocations.map((entry) => entry.invocation).toList();
        final tab = calls.indexWhere(
          (call) => call.memberName == #drawRRect &&
              (call.positionalArguments.first as RRect).outerRect == layout.clockMark,
        );
        expect(tab, greaterThan(0));
        final carrier = calls.take(tab).lastWhere((call) => call.memberName == #rotate);
        final lettering = calls.skip(tab + 1).firstWhere((call) => call.memberName == #rotate);
        return (
          carrier.positionalArguments.first as double,
          lettering.positionalArguments.first as double,
        );
      }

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
      // Leave visible face between the rounded rim and the inset corner.
      expect(await hasInk(corner - const Offset(.11, .11), ink), isFalse);
      expect(await hasInk(turned, ink), isFalse);
      expect(tabAngles(), (0.0, 0.0));
      expect(await hasInk(clockOffset + letterOffset, clockInk), isTrue);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      for (var beat = 0; beat < 40 && !await hasInk(turned, ink); beat++) {
        await t.pump(JunctionMazeRoom.beatDurationFor(sheet));
      }
      expect(await hasInk(turned, ink), isTrue);
      expect(await hasInk(corner, ink), isFalse);
      expect(tabAngles(), (math.pi / 2, -math.pi / 2));
      expect(await hasInk(turnedClockOffset + letterOffset, clockInk), isTrue);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
    });

    testWidgets('${style.name} sets the triangle beside a crowded corner', (
      t,
    ) async {
      final sheet = MazeSheet.atSlot(12);
      await openSheet(t, sheet, style);
      final layout = MazeBoardLayout(sheet);
      final corner = layout.plateOrigin + layout.rim.outerRect.topLeft;
      final triangle = layout.plateOrigin + layout.bearingCorner;
      expect(triangle.dx - corner.dx, greaterThan(.55));
      expect(await sampleBoard(t, layout, triangle + const Offset(.06, .06)), ink);
    });

    testWidgets('${style.name} backs the one-cell plate letters at the rim', (
      t,
    ) async {
      final sheet = slidingPlates.sheets[14];
      await openSheet(t, sheet, style);
      await t.tap(find.byKey(const ValueKey('tool-read')));
      await t.pump();
      final layout = MazeBoardLayout(sheet);
      final plaque = style.usesEnamel ? style.ink : SheetStyle.fittingInk;
      final board = find.byKey(const ValueKey('maze-fibers'));
      final canvas = TestRecordingCanvas();
      t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
      final plaques = [
        for (final entry in canvas.invocations)
          if (entry.invocation.memberName == #drawRRect &&
              (entry.invocation.positionalArguments[1] as Paint)
                      .color
                      .toARGB32() ==
                  plaque.toARGB32())
            (entry.invocation.positionalArguments[0] as RRect).outerRect,
      ];
      for (final plate in sheet.plates) {
        final drawing = layout.forPlate(plate);
        final mark = drawing.railMark!;
        expect(mark.center.dy, closeTo(drawing.rim.bottom, .001));
        expect(mark.top, lessThan(drawing.rim.bottom));
        expect(mark.bottom, greaterThan(drawing.rim.bottom));
        expect(plaques, contains(mark));
        final besideFiber = await sampleBoard(
          t,
          layout,
          drawing.plateOrigin + const Offset(.17, .15),
        );
        final face = style.usesEnamel
            ? SheetStyle.enamelCompactPlateFace
            : SheetStyle.fiberPlate;
        expect(besideFiber.toARGB32(), face.toARGB32());
      }
    });

    testWidgets('${style.name} keeps the disc mark between its fibers', (
      t,
    ) async {
      final sheet = MazeSheet.atSlot(25);
      await openSheet(t, sheet, style);
      final layout = MazeBoardLayout(sheet);
      final rotor = sheet.rotors.single;
      final axle = layout.plateOrigin + layout.localPoint(rotor.center);
      final print = axle + const Offset(-.62, -1.20);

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
