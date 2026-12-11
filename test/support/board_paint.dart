import 'dart:ui' as ui;

import 'package:dark_port/board_artwork.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart' show Cell;
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> openSheet(
  WidgetTester t,
  MazeSheet sheet,
  SheetStyle style, {
  bool reduceMotion = true,
  bool waitForFit = true,
}) async {
  await t.pumpWidget(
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
  if (waitForFit) await settleArtworkFit(t);
}

Future<Color> sampleBoard(
  WidgetTester t,
  MazeBoardLayout layout,
  Offset position,
) async {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final size = t.getSize(board);
  final point = boardPaintProjection(t)(position);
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

Offset Function(Offset) boardPaintProjection(WidgetTester tester) {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(board)
      .painter!
      .paint(canvas, tester.getSize(board));
  List<Object?> arguments(Symbol method) => canvas.invocations
      .firstWhere((entry) => entry.invocation.memberName == method)
      .invocation
      .positionalArguments;
  final translate = arguments(#translate);
  final origin = Offset(translate[0] as double, translate[1] as double);
  final pitch = arguments(#scale).first as double;
  return (point) => origin + point * pitch;
}

/// Bounds of the visible board art in global logical coordinates at Fit.
Future<Rect> paintedBoardBounds(WidgetTester tester) async {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final box = tester.renderObject<RenderBox>(board);
  final painter = tester.widget<CustomPaint>(board).painter!;
  final background = tester.element(board).sheet.boardPaper;
  final bounds = await tester.runAsync(
    () => measureBoardArtwork(painter, box.size, background),
  );
  expect(bounds, isNotNull, reason: 'No board artwork found');
  return Rect.fromPoints(
    box.localToGlobal(bounds!.topLeft),
    box.localToGlobal(bounds.bottomRight),
  );
}

Future<void> settleArtworkFit(WidgetTester tester) async {
  final finder = find.byKey(const ValueKey('board-artwork-fit'));
  final fit = tester.widget<FutureBuilder<Offset>>(finder).future;
  if (fit != null) {
    await tester.runAsync(() => fit);
    await tester.pump(); // Paint the fitted board.
    await tester.pump(); // Enable controls and present any lesson.
  }
}

Future<void> waitForPuzzleOpening(WidgetTester tester) async {
  await settleArtworkFit(tester);
  await tester.pumpAndSettle();
}

Future<void> pumpToBeat(WidgetTester tester, int beat, {int speed = 1}) async {
  final target = find.text('Beat $beat');
  for (var i = 0; i < 3000 && target.evaluate().isEmpty; i++) {
    await tester.pump(Duration(milliseconds: 4 ~/ speed));
  }
  expect(target, findsOneWidget);
}

Future<void> setPlaybackSpeed(WidgetTester tester, num speed) async {
  final label = switch (speed) {
    0.25 => '¼×',
    0.5 => '½×',
    _ => '$speed×',
  };
  final button = find.byWidgetPredicate(
    (widget) =>
        widget is IconButton &&
        (widget.tooltip?.startsWith('Playback speed ') ?? false),
  );
  await tester.tap(button);
  await tester.pump();
  await tester.tap(find.widgetWithText(MenuItemButton, label));
  await tester.pump(); // MenuAnchor applies the selection after this frame.
  await tester.pump();
}

Iterable<Offset> paintedHalos(WidgetTester tester, SheetStyle style) sync* {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(board)
      .painter!
      .paint(canvas, tester.getSize(board));
  var transform = Matrix4.identity();
  final stack = <Matrix4>[];
  for (final entry in canvas.invocations) {
    final call = entry.invocation;
    final args = call.positionalArguments;
    switch (call.memberName) {
      case #save:
      case #saveLayer:
        stack.add(transform.clone());
      case #restore:
        transform = stack.removeLast();
      case #translate:
        transform.translateByDouble(args[0] as double, args[1] as double, 0, 1);
      case #rotate:
        transform.rotateZ(args[0] as double);
      case #scale:
        final x = args[0] as double, y = args[1] as double? ?? x;
        transform.scaleByDouble(x, y, 1, 1);
      case #drawRRect:
        final paint = args[1] as Paint;
        if (paint.style == PaintingStyle.stroke &&
            (paint.strokeWidth - .075).abs() < .0001 &&
            (paint.color.r - style.signalInk.r).abs() < .001 &&
            (paint.color.g - style.signalInk.g).abs() < .001 &&
            (paint.color.b - style.signalInk.b).abs() < .001) {
          yield MatrixUtils.transformPoint(
            transform,
            (args[0] as RRect).center,
          );
        }
    }
  }
}

bool hasHalo(
  WidgetTester tester,
  SheetStyle style,
  MazeBoardLayout layout,
  Cell cell,
) {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final fit = layout.fittedTo(tester.getSize(board));
  final center = boardPaintProjection(tester)(fit.point(cell));
  return paintedHalos(tester, style).any((p) => (p - center).distance < 1);
}
