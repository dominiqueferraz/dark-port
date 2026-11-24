import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';

/// Space around a puzzle grid for its row and column labels.
const draftingGridMargins = EdgeInsets.fromLTRB(24, 22, 1, 8);

/// Gives a board the full area reserved for it by the console.
class DraftingPlayfield extends StatelessWidget {
  const DraftingPlayfield({super.key, required this.builder});

  final Widget Function(BuildContext context, Size size) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SizedBox.fromSize(
      size: constraints.biggest,
      child: builder(context, constraints.biggest),
    ),
  );
}

void paintHatchedBarrier(
  Canvas canvas,
  Rect rect,
  SheetStyle sheet, {
  bool interference = false,
}) {
  final brass = sheet == SheetStyle.brass;
  final workshop = sheet == SheetStyle.harborWorkshop;
  if (workshop) {
    canvas.drawRect(
      rect.shift(const Offset(2, 3)),
      Paint()..color = const Color(0xff0b1720),
    );
  }
  final surface = Paint()
    ..color = brass
        ? (interference ? const Color(0xff3c2a1c) : const Color(0xff41403a))
        : sheet.paper;
  if (workshop && !rect.isEmpty) {
    surface.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xff64808a), Color(0xff283e50), Color(0xff112331)],
      stops: [0, .18, 1],
    ).createShader(rect);
  }
  canvas.drawRect(rect, surface);
  canvas.save();
  canvas.clipRect(rect);
  final line = Paint()
    ..color = workshop
        ? const Color(0xff122331)
        : brass && interference
        ? sheet.alarmBeam.withValues(alpha: .52)
        : sheet.fineRule
    ..strokeWidth = workshop ? 1.5 : (brass ? .85 : .6);
  for (var x = rect.left - rect.height; x < rect.right; x += 5) {
    canvas.drawLine(
      Offset(x, rect.bottom),
      Offset(x + rect.height, rect.top),
      line,
    );
  }
  canvas.restore();
  canvas.drawRect(
    rect,
    line
      ..color = workshop
          ? const Color(0xff97a29e)
          : brass
          ? BrassSymbols.rimFor(sheet)
          : sheet.ink
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke,
  );
}

void paintMeshBarrier(Canvas canvas, Rect rect, SheetStyle sheet) {
  final brass = sheet == SheetStyle.brass;
  final workshop = sheet == SheetStyle.harborWorkshop;
  if (workshop) {
    canvas.drawRect(
      rect.shift(const Offset(1.5, 2)),
      Paint()..color = const Color(0xff081923),
    );
  }
  canvas.drawRect(
    rect,
    Paint()..color = brass ? const Color(0xff22201b) : sheet.paper,
  );
  final ink = Paint()
    ..color = workshop
        ? sheet.fineRule
        : (brass ? BrassSymbols.rimFor(sheet) : sheet.ink)
    ..strokeWidth = .75
    ..style = PaintingStyle.stroke;
  canvas.save();
  canvas.clipRect(rect);
  for (var x = rect.left - rect.height; x <= rect.right; x += 4) {
    canvas.drawLine(
      Offset(x, rect.top),
      Offset(x + rect.height, rect.bottom),
      ink,
    );
    canvas.drawLine(
      Offset(x, rect.bottom),
      Offset(x + rect.height, rect.top),
      ink,
    );
  }
  canvas.restore();
  if (workshop) {
    ink
      ..color = const Color(0xff9caaa4)
      ..strokeWidth = 1.3;
  }
  canvas.drawRect(rect, ink);
}

void paintConcreteBarrier(Canvas canvas, Rect rect, SheetStyle sheet) {
  if (sheet != SheetStyle.harborWorkshop) {
    paintHatchedBarrier(canvas, rect, sheet);
    return;
  }
  if (rect.isEmpty) return;
  canvas.drawRect(
    rect.shift(const Offset(1.5, 2)),
    Paint()..color = const Color(0xff091822),
  );
  final block = Paint()
    ..shader = const LinearGradient(
      colors: [Color(0xffa3a69e), Color(0xff737e7e), Color(0xff3d4d58)],
      stops: [0, .48, 1],
    ).createShader(rect);
  canvas.drawRect(rect, block);
  final joints = Paint()
    ..color = const Color(0xff293943)
    ..strokeWidth = 1;
  for (var y = rect.top + 10; y < rect.bottom; y += 12) {
    canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), joints);
  }
  canvas.drawRect(rect, joints..style = PaintingStyle.stroke);
}

void paintInterferenceZone(Canvas canvas, Rect rect, SheetStyle sheet) {
  paintHatchedBarrier(canvas, rect, sheet, interference: true);
  if (sheet == SheetStyle.harborWorkshop) {
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xffb8834f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
  }
}

void paintFeedthrough(
  Canvas canvas,
  Rect rect,
  SheetStyle sheet, {
  bool outline = false,
}) {
  final edge = Paint()
    ..color = sheet.ink
    ..strokeWidth = outline ? 1 : 1.2;
  canvas.drawRect(rect, Paint()..color = sheet.paper);
  if (sheet == SheetStyle.harborWorkshop) {
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(1.4));
    canvas.drawRRect(
      outer.shift(const Offset(1, 1.4)),
      Paint()..color = const Color(0xff081923),
    );
    canvas.drawRRect(outer, Paint()..color = const Color(0xffc6ae88));
    canvas.drawRRect(
      outer.deflate(1.3),
      Paint()..color = const Color(0xff102632),
    );
  } else if (outline) {
    canvas.drawRect(rect, edge..style = PaintingStyle.stroke);
  } else {
    canvas.drawLine(rect.topLeft, rect.topRight, edge);
    canvas.drawLine(rect.bottomLeft, rect.bottomRight, edge);
  }
}

void paintDraftingGrid(
  Canvas canvas, {
  required Rect grid,
  Rect? frame,
  required Size tile,
  required int columns,
  required int rows,
  required SheetStyle sheet,
  required double size,
}) {
  final bounds = frame ?? grid;
  if (sheet == SheetStyle.harborWorkshop) {
    _paintWorkshopGrid(
      canvas,
      bounds,
      _gridRules(grid, bounds, tile, columns, rows),
      sheet,
    );
  } else if (sheet.showsDraftingNotes) {
    _paintDottedGrid(canvas, grid, bounds, tile, columns, rows, sheet);
  } else {
    // Mounting dimples mark legal placements on the panel.
    final dots = [
      for (var column = 0; column < columns; column++)
        for (var row = 0; row < rows; row++)
          Offset(
            grid.left + (column + .5) * tile.width,
            grid.bottom - (row + .5) * tile.height,
          ),
    ];
    canvas.drawPoints(
      PointMode.points,
      dots,
      Paint()
        ..color = sheet.grid
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRect(
      bounds,
      Paint()
        ..color = sheet.fineRule
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9,
    );
  }
  final labelOffset = size * .9;
  for (var i = 0; i < columns; i++) {
    paintLettering(
      canvas,
      String.fromCharCode(65 + i),
      Offset(grid.left + (i + .5) * tile.width, grid.top - labelOffset),
      size: size,
      color: sheet.faint,
    );
  }
  for (var i = 0; i < rows; i++) {
    paintLettering(
      canvas,
      '${i + 1}',
      Offset(
        grid.left - labelOffset,
        grid.bottom - (rows - i - .5) * tile.height,
      ),
      size: size,
      color: sheet.faint,
    );
  }
}

({List<double> vertical, List<double> horizontal}) _gridRules(
  Rect grid,
  Rect frame,
  Size tile,
  int columns,
  int rows,
) {
  final firstColumn = 1 - ((grid.left - frame.left) / tile.width).ceil();
  final endColumn = columns + ((frame.right - grid.right) / tile.width).ceil();
  final firstRow = 1 - ((frame.bottom - grid.bottom) / tile.height).ceil();
  final lastRow = rows + ((grid.top - frame.top) / tile.height).ceil();
  return (
    vertical: [
      for (var column = firstColumn; column < endColumn; column++)
        if (grid.left + column * tile.width case final x
            when x > frame.left + .5 && x < frame.right - .5)
          x,
    ],
    horizontal: [
      for (var row = firstRow; row <= lastRow; row++)
        if (grid.bottom - row * tile.height case final y
            when y > frame.top + 1 && y < frame.bottom - .5)
          y,
    ],
  );
}

void _paintDottedGrid(
  Canvas canvas,
  Rect grid,
  Rect frame,
  Size tile,
  int columns,
  int rows,
  SheetStyle sheet,
) {
  final dots = <Offset>[];
  final survey = sheet == SheetStyle.nightSurvey.playfield;
  if (survey) {
    final firstColumn = -((grid.left - frame.left + .01) / tile.width).floor();
    final lastColumn =
        columns + ((frame.right - grid.right + .01) / tile.width).floor();
    final firstRow = -((grid.top - frame.top + .01) / tile.height).floor();
    final lastRow =
        rows + ((frame.bottom - grid.bottom + .01) / tile.height).floor();
    for (var column = firstColumn; column <= lastColumn; column++) {
      for (var row = firstRow; row <= lastRow; row++) {
        dots.add(grid.topLeft + Offset(column * tile.width, row * tile.height));
      }
    }
  } else {
    final rules = _gridRules(grid, frame, tile, columns, rows);
    for (final x in rules.vertical) {
      for (var y = frame.top + 2; y < frame.bottom; y += 4) {
        dots.add(Offset(x, y));
      }
    }
    for (final y in rules.horizontal) {
      for (var x = frame.left + 2; x < frame.right; x += 4) {
        dots.add(Offset(x, y));
      }
    }
    canvas.drawRect(
      frame,
      Paint()
        ..color = sheet.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }
  canvas.drawPoints(
    PointMode.points,
    dots,
    Paint()
      ..color = sheet.grid
      ..strokeWidth = survey ? 1.7 : 1
      ..strokeCap = StrokeCap.round,
  );
}

void _paintWorkshopGrid(
  Canvas canvas,
  Rect frame,
  ({List<double> vertical, List<double> horizontal}) rules,
  SheetStyle sheet,
) {
  final caseBounds = Rect.fromLTRB(
    frame.left - 21,
    frame.top - 20,
    frame.right + 1,
    frame.bottom + 7,
  );
  final casing = RRect.fromRectAndRadius(caseBounds, const Radius.circular(8));
  canvas.drawShadow(
    Path()..addRRect(casing),
    const Color(0xff030910),
    6,
    false,
  );
  canvas.drawRRect(
    casing.shift(const Offset(1.5, 3.5)),
    Paint()..color = const Color(0xff08141e),
  );
  canvas.drawRRect(
    casing,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff58717a), Color(0xff314f61), Color(0xff152a39)],
        stops: [0, .3, 1],
      ).createShader(caseBounds),
  );
  canvas.drawRRect(
    casing.deflate(1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff98a49b), Color(0xff5a7783), Color(0xff1c3241)],
      ).createShader(caseBounds),
  );
  canvas.drawRect(frame, Paint()..color = sheet.paper);
  final rule = Paint()
    ..color = sheet.grid
    ..strokeWidth = .65;
  final joint = Paint()..color = sheet.fineRule;
  for (final x in rules.vertical) {
    canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), rule);
  }
  for (final y in rules.horizontal) {
    canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), rule);
    for (final x in rules.vertical) {
      canvas.drawCircle(Offset(x, y), 1, joint);
    }
  }
  _paintWorkshopRecess(canvas, frame);

  final boltInk = Paint()..color = const Color(0xff101d28);
  for (final center in [
    caseBounds.topLeft + const Offset(6, 6),
    caseBounds.bottomLeft + const Offset(6, -6),
    caseBounds.topRight + const Offset(-6, 6),
    caseBounds.bottomRight + const Offset(-6, -4),
  ]) {
    final face = Rect.fromCircle(center: center, radius: 3.4);
    canvas.drawCircle(center + const Offset(.6, .8), 4.4, boltInk);
    canvas.drawOval(
      face,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffe2ceaa), Color(0xff9b886d), Color(0xff564e48)],
        ).createShader(face),
    );
    const slot = Offset(1.3, -1.3);
    canvas.drawLine(center - slot, center + slot, boltInk..strokeWidth = 1.3);
  }
}

void _paintWorkshopRecess(Canvas canvas, Rect grid) {
  // The top and left walls shade the floor. The opposite edges catch light.
  final top = Rect.fromLTWH(grid.left, grid.top, grid.width, 13);
  final left = Rect.fromLTWH(grid.left, grid.top, 10, grid.height);
  canvas.drawRect(
    top,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xb0081119), Color(0x00081119)],
      ).createShader(top),
  );
  canvas.drawRect(
    left,
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x8c081119), Color(0x00081119)],
      ).createShader(left),
  );
  final rim = Paint()
    ..color = const Color(0xff08151f)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  canvas.drawRect(grid, rim);
  canvas.drawPath(
    Path()
      ..addPolygon([grid.topRight, grid.bottomRight, grid.bottomLeft], false),
    rim
      ..color = const Color(0xff7b9494)
      ..strokeWidth = .9,
  );
}
