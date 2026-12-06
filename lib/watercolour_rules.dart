import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';

/// Translucent pigment with narrow dry patches where the paper shows through.
class SheetRule extends CustomPainter {
  const SheetRule(
    this.sheet, {
    this.tint,
    this.width = .7,
    this.bottomOnly = false,
  });

  final SheetStyle sheet;
  final Color? tint;
  Color get ink => tint ?? sheet.ink;
  final bool bottomOnly;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(width / 2);
    if (bounds.isEmpty) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = sheet.usesFiberConsole ? (tint ?? sheet.fineRule) : ink;
    if (!sheet.usesFiberConsole) {
      pen.shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(62, 33),
        [
          for (final opacity in [.69, .53, .3, .46, .64, .34, .60])
            ink.withValues(alpha: opacity),
        ],
        const [0, .21, .27, .34, .65, .82, 1],
        TileMode.mirror,
      );
    }
    if (bottomOnly) {
      if (sheet.usesWatercolourPaper) {
        pen.maskFilter = const MaskFilter.blur(BlurStyle.normal, .45);
        canvas.drawPath(
          Path()
            ..moveTo(bounds.left + 1, bounds.bottom - .6)
            ..quadraticBezierTo(
              bounds.center.dx,
              bounds.bottom + .1,
              bounds.right - 2,
              bounds.bottom - .8,
            ),
          pen,
        );
      } else {
        canvas.drawLine(bounds.bottomLeft, bounds.bottomRight, pen);
      }
      return;
    }
    canvas.drawRect(bounds, pen);
  }

  @override
  bool shouldRepaint(SheetRule old) =>
      sheet != old.sheet ||
      tint != old.tint ||
      width != old.width ||
      bottomOnly != old.bottomOnly;
}

/// Navigation sits lightly above the level and its live targets.
class WatercolourBar extends StatelessWidget {
  const WatercolourBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: SheetRule(context.sheet, bottomOnly: true),
    child: child,
  );
}
