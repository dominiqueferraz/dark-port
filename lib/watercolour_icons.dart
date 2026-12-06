import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';

enum SheetGlyph {
  back,
  home,
  help,
  book,
  settings,
  undo,
  redo,
  erase,
  reset,
  play,
  slow,
  normal,
  fast,
  zoom,
  fit,
}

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
    if (context.sheet.usesFiberConsole) {
      final icon = switch (glyph) {
        SheetGlyph.back => Icons.arrow_back,
        SheetGlyph.home => Icons.home_outlined,
        SheetGlyph.help => Icons.help_outline,
        SheetGlyph.book => Icons.menu_book,
        SheetGlyph.settings => Icons.settings_outlined,
        SheetGlyph.undo => Icons.undo,
        SheetGlyph.redo => Icons.redo,
        SheetGlyph.erase => Icons.clear_all,
        SheetGlyph.reset => Icons.restart_alt,
        SheetGlyph.play => Icons.play_arrow,
        SheetGlyph.slow => Icons.chevron_right,
        SheetGlyph.normal => Icons.keyboard_double_arrow_right,
        SheetGlyph.fast => Icons.fast_forward,
        SheetGlyph.zoom => Icons.zoom_in,
        SheetGlyph.fit => Icons.zoom_out_map,
      };
      return Icon(icon, size: size);
    }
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
      case SheetGlyph.settings:
        const center = Offset(12, 12);
        const toothAngle = math.pi / 4;
        path
          ..addPolygon([
            for (var tooth = 0; tooth < 8; tooth++)
              for (final (angle, radius) in const [
                (-.39, 7.3),
                (-.27, 7.3),
                (-.19, 9.4),
                (.19, 9.4),
                (.27, 7.3),
              ])
                center +
                    Offset.fromDirection(tooth * toothAngle + angle, radius),
          ], true)
          ..addOval(Rect.fromCircle(center: center, radius: 3.2));
      case SheetGlyph.undo || SheetGlyph.redo:
        if (glyph == SheetGlyph.redo) {
          canvas.translate(24, 0);
          canvas.scale(-1, 1);
        }
        path
          ..moveTo(8.6, 4.7)
          ..lineTo(3.7, 9.4)
          ..lineTo(8.6, 14.1)
          ..moveTo(4.4, 9.4)
          ..lineTo(13.8, 9.4)
          ..cubicTo(21.5, 9.4, 21.5, 19.2, 13.8, 19.2)
          ..lineTo(10.5, 19.2);
      case SheetGlyph.erase:
        path
          ..moveTo(3.4, 13)
          ..lineTo(13.8, 2.6)
          ..lineTo(21.2, 10)
          ..lineTo(11.2, 20)
          ..lineTo(9.8, 20)
          ..close()
          ..moveTo(7.8, 8.6)
          ..lineTo(15.2, 16)
          ..moveTo(10, 20)
          ..lineTo(21, 20);
      case SheetGlyph.reset:
        path
          ..moveTo(4, 4)
          ..lineTo(4, 9.6)
          ..lineTo(9.6, 9.6)
          ..moveTo(4.2, 9.3)
          ..cubicTo(6.9, 1.8, 17.7, 2.2, 20, 10)
          ..cubicTo(22.6, 19.6, 9.6, 24, 5.3, 16.5);
      case SheetGlyph.play:
        path
          ..moveTo(7, 4.4)
          ..lineTo(19.7, 12)
          ..lineTo(7, 19.6)
          ..close();
      case SheetGlyph.slow || SheetGlyph.normal || SheetGlyph.fast:
        final count = switch (glyph) {
          SheetGlyph.slow => 1,
          SheetGlyph.normal => 2,
          _ => 3,
        };
        for (var i = 0; i < count; i++) {
          final left = 9.5 + (i - (count - 1) / 2) * 7;
          path
            ..moveTo(left, 6)
            ..lineTo(left + 5, 12)
            ..lineTo(left, 18);
        }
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
    }
    canvas.drawPath(path, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheetIconDrawing old) =>
      glyph != old.glyph || ink != old.ink;
}
