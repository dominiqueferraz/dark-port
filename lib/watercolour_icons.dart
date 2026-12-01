import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

enum SheetGlyph { back, home, help, book, undo, redo, reset, zoom, fit, play }

/// Fine pen drawings for the puzzle controls. The button supplies the ink,
/// including its disabled colour, and owns the tooltip and tap target.
class SheetIcon extends StatelessWidget {
  const SheetIcon(this.glyph, {super.key, this.size = 20});
  final SheetGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final ink =
        theme.color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SheetIconDrawing(
          glyph,
          ink.withValues(alpha: ink.a * (theme.opacity ?? 1)),
        ),
      ),
    );
  }
}

class _SheetIconDrawing extends CustomPainter {
  const _SheetIconDrawing(this.glyph, this.ink);
  final SheetGlyph glyph;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.55
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = ui.Gradient.linear(
        const Offset(3, 6),
        const Offset(18, 16),
        [
          for (final strength in [.96, .75, .91, .62, .94])
            ink.withValues(alpha: ink.a * strength),
        ],
        const [0, .32, .57, .73, 1],
      );
    final path = Path();
    switch (glyph) {
      case SheetGlyph.back:
        path
          ..moveTo(20, 12)
          ..lineTo(4, 12)
          ..lineTo(11, 5)
          ..moveTo(4, 12)
          ..lineTo(11, 19);
      case SheetGlyph.home:
        path
          ..moveTo(2.5, 11.2)
          ..lineTo(12, 3.6)
          ..lineTo(21.5, 11.2)
          ..moveTo(5.4, 9)
          ..lineTo(5.4, 20)
          ..lineTo(10.2, 20)
          ..lineTo(10.2, 14)
          ..lineTo(14, 14)
          ..lineTo(14, 20)
          ..lineTo(18.6, 20)
          ..lineTo(18.6, 9);
      case SheetGlyph.help:
        path
          ..addOval(const Rect.fromLTWH(2.8, 2.8, 18.4, 18.4))
          ..moveTo(9, 9)
          ..cubicTo(9.4, 5.2, 16, 5.6, 15.4, 9.6)
          ..cubicTo(15.2, 11.6, 11.8, 12, 11.8, 14.2)
          ..moveTo(11.8, 17)
          ..lineTo(11.8, 17.3);
      case SheetGlyph.book:
        path
          ..moveTo(12, 6.5)
          ..quadraticBezierTo(7, 3.8, 2.8, 5.2)
          ..lineTo(2.8, 18.5)
          ..quadraticBezierTo(7.5, 17.1, 12, 20)
          ..quadraticBezierTo(16.5, 17.1, 21.2, 18.5)
          ..lineTo(21.2, 5.2)
          ..quadraticBezierTo(17, 3.8, 12, 6.5)
          ..lineTo(12, 20);
      case SheetGlyph.undo || SheetGlyph.redo:
        if (glyph == SheetGlyph.redo) {
          canvas.translate(24, 0);
          canvas.scale(-1, 1);
        }
        path
          ..moveTo(9.6, 4.9)
          ..lineTo(3.8, 10.4)
          ..lineTo(9.9, 15.4)
          ..moveTo(4.5, 10.4)
          ..cubicTo(14, 8.5, 19.8, 10.8, 20, 18.5);
      case SheetGlyph.reset:
        path
          ..moveTo(7.3, 5.2)
          ..cubicTo(14.5, 0, 23.3, 7.5, 19.9, 15.7)
          ..cubicTo(17, 22.9, 6.4, 22.1, 4.1, 15)
          ..moveTo(7.9, 2)
          ..lineTo(6.6, 5.9)
          ..lineTo(11, 6.6);
      case SheetGlyph.zoom:
        path
          ..addOval(const Rect.fromLTWH(2.5, 2.5, 14, 14))
          ..moveTo(14.7, 14.7)
          ..lineTo(21, 21)
          ..moveTo(6.7, 9.5)
          ..lineTo(12.3, 9.5)
          ..moveTo(9.5, 6.7)
          ..lineTo(9.5, 12.3);
      case SheetGlyph.fit:
        path
          ..moveTo(8, 4)
          ..lineTo(3, 4)
          ..lineTo(3, 9)
          ..moveTo(16, 4)
          ..lineTo(21, 4)
          ..lineTo(21, 9)
          ..moveTo(3, 15)
          ..lineTo(3, 20)
          ..lineTo(8, 20)
          ..moveTo(16, 20)
          ..lineTo(21, 20)
          ..lineTo(21, 15);
      case SheetGlyph.play:
        path
          ..moveTo(7, 4)
          ..lineTo(19, 12)
          ..lineTo(7, 20)
          ..close();
    }
    canvas.drawPath(path, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheetIconDrawing old) =>
      glyph != old.glyph || ink != old.ink;
}
