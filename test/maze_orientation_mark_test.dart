import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> openSheet(WidgetTester t, MazeSheet sheet, SheetStyle style) =>
    t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: SheetLook(
          choice: SheetLookChoice(style: style),
          child: JunctionMazeRoom(sheet: sheet),
        ),
      ),
    );

Future<Color> sampleBoard(
  WidgetTester t,
  MazeBoardLayout layout,
  Offset position,
) async {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final size = t.getSize(board);
  final pitch = math.min(
    size.width / layout.field.width,
    size.height / layout.field.height,
  );
  final point =
      size.center(Offset.zero) + (position - layout.field.center) * pitch;
  final painter = t.widget<CustomPaint>(board).painter!;
  return (await t.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(.5, .5)
      ..scale(4)
      ..translate(-point.dx, -point.dy);
    painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(1, 1);
    try {
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return Color.fromARGB(
        255,
        data.getUint8(0),
        data.getUint8(1),
        data.getUint8(2),
      );
    } finally {
      image.dispose();
      picture.dispose();
    }
  }))!;
}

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
      for (var i = 0; i < 2; i++) {
        await t.tap(mount);
        await t.pump();
      }

      final layout = MazeBoardLayout(sheet);
      final center = layout.plateOrigin + layout.rim.center;
      final corner =
          layout.rim.outerRect.topLeft +
          const Offset(.17, .17) -
          layout.rim.center;
      final turned = Offset(-corner.dy, corner.dx);
      Future<Color> sample(Offset offset) =>
          sampleBoard(t, layout, center + offset);

      expect(await sample(corner), ink);
      // Both legs of the triangle end before the first row or column of fibers.
      for (final clearance in [
        const Offset(.02, .22),
        const Offset(.22, .02),
      ]) {
        expect(await sample(corner + clearance), isNot(ink));
      }
      expect(await sample(turned), isNot(ink));
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final clockRead = find.textContaining('W · CLK read 1');
      for (var beat = 0; beat < 40 && clockRead.evaluate().isEmpty; beat++) {
        await t.pump(const Duration(milliseconds: 115));
      }
      expect(clockRead, findsOneWidget);
      expect(await sample(turned), ink);
      expect(await sample(corner), isNot(ink));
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
