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
    final ink = sheet.fiberAccent;
    final outline = Path()
      ..moveTo(rect.left + cornerCut, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - cornerCut)
      ..lineTo(rect.right - cornerCut, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + cornerCut)
      ..close();
    final paint = Paint();
    if (!sheet.usesFiberConsole) {
      canvas.drawPath(outline, paint..color = ink.withValues(alpha: .035));
    }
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
  const EnamelSignRim(this.sheet);

  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final face = Offset.zero & size;
    if (face.shortestSide < 24) return;
    final rim = RRect.fromRectAndRadius(face.deflate(2), const Radius.circular(12));
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = sheet.isDark ? const Color(0xff7e9db9) : sheet.ink;
    canvas.drawRRect(rim, pen);
    canvas.drawRRect(rim.deflate(.8), pen
      ..strokeWidth = .8
      ..color = sheet.isDark ? const Color(0xffb4cfdf) : const Color(0xff90abc1));
    final bevel = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: sheet.isDark
          ? const [Color(0xff3b566e), Color(0xff23364b), Color(0xff203044)]
          : const [Color(0xfffffbec), Color(0xfff4eddb), Color(0xffdaceb4)],
    );
    canvas.drawRRect(rim.deflate(3.5), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = bevel.createShader(face));
    const boltInset = 12.0;
    const boltRadius = 3.0;
    if (face.shortestSide <= 2 * (boltInset + boltRadius)) return;
    final bolt = Paint()..color = sheet.isDark ? const Color(0xff617e97) : const Color(0xff847862);
    const slot = Offset(1.5, -1);
    pen
      ..color = sheet.paper
      ..strokeWidth = 1;
    for (final x in [face.left + boltInset, face.right - boltInset]) {
      for (final y in [face.top + boltInset, face.bottom - boltInset]) {
        final center = Offset(x, y);
        canvas.drawCircle(center, boltRadius, bolt);
        canvas.drawLine(center - slot, center + slot, pen);
      }
    }
  }

  @override
  bool shouldRepaint(EnamelSignRim old) => sheet != old.sheet;
}
