import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);

  testWidgets('Watercolour carries its ink mark through a plate quarter-turn', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(2);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: SheetLook(
          choice: const SheetLookChoice(style: SheetStyle.paperSheet),
          child: JunctionMazeRoom(sheet: sheet),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('tool-clock')));
    await t.pump();
    final mount = find.byKey(const ValueKey('fit-6-2'));
    for (var i = 0; i < 2; i++) {
      await t.tap(mount);
      await t.pump();
    }

    final board = find.byKey(const ValueKey('maze-fibers'));
    final size = t.getSize(board);
    final layout = MazeBoardLayout(sheet);
    final pitch = math.min(
      size.width / layout.field.width,
      size.height / layout.field.height,
    );
    final center = layout.plateOrigin + layout.rim.center;
    final corner =
        layout.rim.outerRect.topLeft +
        const Offset(.14, .14) -
        layout.rim.center;

    Future<Color> sample(Offset direction) async {
      final point =
          size.center(Offset.zero) +
          (center + direction - layout.field.center) * pitch;
      final painter = t.widget<CustomPaint>(board).painter!;
      return (await t.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..translate(-point.dx, -point.dy);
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

    final turned = Offset(-corner.dy, corner.dx);
    expect(await sample(corner), SheetStyle.mazeInk);
    // Leave the space between the bearing and the first fiber clear.
    expect(
      await sample(corner + const Offset(.03, .22)),
      isNot(SheetStyle.mazeInk),
    );
    expect(await sample(turned), isNot(SheetStyle.mazeInk));
    await t.tap(find.byTooltip('Play'));
    await t.pump();
    final clockRead = find.textContaining('W · CLK read 1');
    for (var beat = 0; beat < 40 && clockRead.evaluate().isEmpty; beat++) {
      await t.pump(const Duration(milliseconds: 115));
    }
    expect(clockRead, findsOneWidget);
    expect(await sample(turned), SheetStyle.mazeInk);
    expect(await sample(corner), isNot(SheetStyle.mazeInk));
    await t.tap(find.byTooltip('Rewind'));
    await t.pump();
  });
}
