import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> openSheet(
  WidgetTester t,
  MazeSheet sheet,
  SheetStyle style, {
  bool reduceMotion = true,
}) => t.pumpWidget(
  MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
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
