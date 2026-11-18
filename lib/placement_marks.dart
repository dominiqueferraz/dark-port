import 'package:flutter/material.dart';

import 'sheet_style.dart';

void paintPlacementRing(
  Canvas canvas,
  Offset center, {
  required bool valid,
  required double radius,
  required SheetStyle sheet,
}) {
  final ring = Paint()..style = PaintingStyle.stroke;
  canvas.drawCircle(
    center,
    radius,
    ring
      ..color = sheet.paper
      ..strokeWidth = 3.5,
  );
  canvas.drawCircle(
    center,
    radius,
    ring
      ..color = valid ? sheet.ink : sheet.stamp
      ..strokeWidth = 1.5,
  );
}
