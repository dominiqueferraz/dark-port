import 'package:material_ui/material_ui.dart';

/// Face proportions used by both the board and its part previews.
enum FittingFace {
  source(1),
  receiver(241 / 102),
  clock(238 / 240),
  inverter(241 / 116);

  const FittingFace(this.aspectRatio);
  final double aspectRatio;

  Rect faceIn(Rect slot) => Alignment.center.inscribe(
    applyBoxFit(BoxFit.contain, Size(aspectRatio, 1), slot.size).destination,
    slot,
  );

  Rect paint(
    Canvas canvas,
    Rect slot, {
    required Color fill,
    Color? outline,
    double strokeWidth = 1,
  }) {
    final face = faceIn(slot);
    final body = RRect.fromRectAndRadius(
      face,
      Radius.circular(face.height / 2),
    );
    canvas.drawRRect(body, Paint()..color = fill);
    if (outline != null) {
      canvas.drawRRect(
        body.deflate(strokeWidth / 2),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
    }
    return face;
  }
}
