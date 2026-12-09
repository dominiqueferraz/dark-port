import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';

/// Fine rules separate controls and sections.
class SheetRule extends CustomPainter {
  const SheetRule(
    this.sheet, {
    this.tint,
    this.width = .7,
    this.bottomOnly = false,
  });

  final SheetStyle sheet;
  final Color? tint;
  final bool bottomOnly;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(width / 2);
    if (bounds.isEmpty) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = tint ?? sheet.fineRule;
    if (bottomOnly) {
      canvas.drawLine(bounds.bottomLeft, bounds.bottomRight, pen);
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
class SheetBar extends StatelessWidget {
  const SheetBar({super.key, required this.child});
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
    if (sheet.usesEnamel) {
      final rim = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rim, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = sheet.ink);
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

/// The rolled navy lip and fine highlight of a vitreous enamel sign.
class EnamelSignRim extends CustomPainter {
  const EnamelSignRim({this.dividerX});
  final double? dividerX;

  @override
  void paint(Canvas canvas, Size size) {
    final face = Offset.zero & size;
    if (dividerX case final divider?) {
      _sign(canvas, Rect.fromLTRB(0, 0, divider, face.bottom));
      _sign(canvas, Rect.fromLTRB(divider, 0, face.right, face.bottom));
    } else {
      _sign(canvas, face);
    }
  }

  void _sign(Canvas canvas, Rect face) {
    if (face.shortestSide < 24) return;
    final rim = RRect.fromRectAndRadius(face.deflate(2), const Radius.circular(12));
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = SheetStyle.harbourEnamel.ink;
    canvas.drawRRect(rim, pen);
    canvas.drawRRect(rim.deflate(.8), pen
      ..strokeWidth = .8
      ..color = const Color(0xff90abc1));
    final bevel = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xfffffbec), Color(0xfff4eddb), Color(0xffdaceb4)],
    );
    canvas.drawRRect(rim.deflate(3.5), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = bevel.createShader(face));
    for (final x in [face.left + 8, face.right - 8]) {
      for (final y in [face.top + 8, face.bottom - 8]) {
        final center = Offset(x, y);
        canvas.drawCircle(center, 2, Paint()..color = const Color(0xff847862));
        canvas.drawLine(center - const Offset(1, -.7), center + const Offset(1, -.7),
            pen..color = SheetStyle.harbourEnamel.paper);
      }
    }
  }

  @override
  bool shouldRepaint(EnamelSignRim old) => dividerX != old.dividerX;
}
