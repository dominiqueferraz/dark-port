import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import 'drafting_theme.dart';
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

void paintHatchedBarrier(Canvas canvas, Rect rect, SheetStyle sheet) {
  canvas.drawRect(rect, Paint()..color = sheet.paper);
  canvas.save();
  canvas.clipRect(rect);
  final line = Paint()
    ..color = sheet.fineRule
    ..strokeWidth = .6;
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
      ..color = sheet.ink
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke,
  );
}

void paintMeshBarrier(Canvas canvas, Rect rect, SheetStyle sheet) {
  canvas.drawRect(rect, Paint()..color = sheet.paper);
  final ink = Paint()
    ..color = sheet.ink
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
  canvas.drawRect(rect, ink);
}

void paintDraftingGrid(
  Canvas canvas, {
  required Rect grid,
  required Size tile,
  required int columns,
  required int rows,
  required SheetStyle sheet,
  required double size,
}) {
  final dots = <Offset>[];
  final survey = sheet == SheetStyle.nightSurvey.playfield;
  if (survey) {
    for (var column = 0; column <= columns; column++) {
      for (var row = 0; row <= rows; row++) {
        dots.add(grid.topLeft + Offset(column * tile.width, row * tile.height));
      }
    }
  } else {
    for (var column = 1; column < columns; column++) {
      final x = grid.left + column * tile.width;
      for (var y = grid.top + 2; y < grid.bottom; y += 4) {
        dots.add(Offset(x, y));
      }
    }
    for (var row = 1; row <= rows; row++) {
      final y = grid.bottom - row * tile.height;
      if (y <= grid.top + 1) continue;
      for (var x = grid.left + 2; x < grid.right; x += 4) {
        dots.add(Offset(x, y));
      }
    }
    canvas.drawRect(
      grid,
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
