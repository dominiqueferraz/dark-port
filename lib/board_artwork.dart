import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';

/// Measure the board's visible components without the surrounding paper or UI.
Future<Rect?> measureBoardArtwork(CustomPainter painter, Size size) async {
  if (size.isEmpty) return null;
  const background = SheetStyle.mazeIvory;
  final rgb = background.toARGB32();
  final red = (rgb >> 16) & 255;
  final green = (rgb >> 8) & 255;
  final blue = rgb & 255;
  final width = size.width.ceil();
  final height = size.height.ceil();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(background, BlendMode.src);
  painter.paint(canvas, size);
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      var left = width, top = height, right = -1, bottom = -1;
      // The faint fringe of antialiasing and soft shadows doesn't set the edge.
      const contrast = 32;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final index = (y * width + x) * 4;
          if ((pixels.getUint8(index) - red).abs() < contrast &&
              (pixels.getUint8(index + 1) - green).abs() < contrast &&
              (pixels.getUint8(index + 2) - blue).abs() < contrast) {
            continue;
          }
          left = math.min(left, x);
          right = math.max(right, x);
          top = math.min(top, y);
          bottom = math.max(bottom, y);
        }
      }
      if (right < left) return null;
      return Rect.fromLTRB(
        left.toDouble(),
        top.toDouble(),
        right + 1.0,
        bottom + 1.0,
      );
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}
