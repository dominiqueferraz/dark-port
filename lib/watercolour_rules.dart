import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';
import 'watercolour_art.dart';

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

/// The first contact and its angled track are taken from the board's fiber geometry.
class SheetPanelFrame extends CustomPainter {
  const SheetPanelFrame(this.sheet);
  static const cornerCut = 8.0;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.6);
    if (rect.shortestSide < 20) return;
    if (sheet.usesWatercolourPaper) {
      final band = Rect.fromLTWH(
        rect.left,
        rect.top,
        rect.width,
        math.min(32, rect.height),
      );
      WatercolourArt.paintTabWash(canvas, band);
      // Pale, broken pigment anchors the foot of the section to the paper.
      final foot = Path()
        ..moveTo(rect.left + 3, rect.bottom - 1)
        ..quadraticBezierTo(
          rect.center.dx,
          rect.bottom + .1,
          rect.right - 4,
          rect.bottom - 1.4,
        );
      final wash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .8)
        ..shader = LinearGradient(
          colors: [
            sheet.alarmBeam.withValues(alpha: .04),
            sheet.alarmBeam.withValues(alpha: .30),
            sheet.alarmBeam.withValues(alpha: .10),
            sheet.alarmBeam.withValues(alpha: 0),
          ],
        ).createShader(rect);
      canvas.drawPath(foot, wash);
      return;
    }
    const ink = SheetStyle.fittingInk;
    final outline = Path()
      ..moveTo(rect.left + cornerCut, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - cornerCut)
      ..lineTo(rect.right - cornerCut, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + cornerCut)
      ..close();
    final paint = Paint()..color = ink.withValues(alpha: .035);
    canvas.drawPath(outline, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = ink.withValues(alpha: .35);
    canvas.drawPath(outline, paint);
    final lead = Path()
      ..moveTo(rect.left, rect.top + 17)
      ..lineTo(rect.left, rect.top + cornerCut)
      ..lineTo(rect.left + cornerCut, rect.top)
      ..lineTo(rect.left + 32, rect.top);
    paint
      ..color = ink
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(lead, paint);
    canvas.drawCircle(
      Offset(rect.left + 32, rect.top),
      2,
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(SheetPanelFrame old) => sheet != old.sheet;
}

/// A separator with the same edge treatment as the navigation bar.
class SheetDivider extends StatelessWidget {
  const SheetDivider({super.key, this.height = 1});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: SizedBox(
        height: 2,
        width: double.infinity,
        child: CustomPaint(painter: SheetRule(context.sheet, bottomOnly: true)),
      ),
    ),
  );
}
