import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'sheet_style.dart';

/// Puts the survey ink and artwork under the entire interactive work area.
class SurveyPlayfield extends StatelessWidget {
  const SurveyPlayfield({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final map = context.sheet.playfield;
    if (map == null) return child;
    return SheetLook(
      choice: SheetLook.of(context),
      onChanged: SheetLook.changerOf(context),
      surface: map,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: DraftingPaper(
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: ValueKey('night-survey-map'),
                      painter: SurveyContours(),
                    ),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Decorative survey lines in normalized coordinates, independent of tiles.
class SurveyContours extends CustomPainter {
  const SurveyContours();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = Matrix4.diagonal3Values(size.width, size.height, 1).storage;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final ridge = Paint()
      ..color = const Color(0xff223a4f)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .75;
    for (var line = 0; line < 6; line++) {
      final offset = line * .033;
      final contour = Path()
        ..moveTo(-.04, .17 + offset)
        ..cubicTo(.12, .05 + offset, .15, -.12 + offset, .27, -.02 + offset)
        ..cubicTo(.42, .15 + offset, .53, -.13 + offset, .66, -.05 + offset)
        ..cubicTo(.81, .04 + offset, .87, -.12 + offset, 1.04, -.01 + offset);
      canvas.drawPath(contour.transform(scale), ridge);
    }
    for (var line = 0; line < 5; line++) {
      final offset = line * .042;
      final contour = Path()
        ..moveTo(1.04, .61 + offset)
        ..cubicTo(.91, .67 + offset, .94, .80 + offset, .79, .84 + offset)
        ..cubicTo(.70, .87 + offset, .67, .93 + offset, .62, 1.06 + offset);
      canvas.drawPath(contour.transform(scale), ridge);
    }

    final river = Path()
      ..moveTo(.24, -.06)
      ..cubicTo(.27, .07, .17, .13, .13, .22)
      ..cubicTo(.06, .35, .17, .41, .12, .53)
      ..cubicTo(.08, .65, .01, .70, .05, .83)
      ..cubicTo(.07, .92, .11, .95, .10, 1.06)
      ..lineTo(.061, 1.06)
      ..cubicTo(.08, .95, .02, .91, .015, .83)
      ..cubicTo(-.028, .70, .04, .62, .089, .52)
      ..cubicTo(.135, .42, .026, .35, .098, .21)
      ..cubicTo(.139, .12, .235, .062, .202, -.06)
      ..close();
    final bank = river.transform(scale);
    canvas.drawPath(bank, Paint()..color = const Color(0xff1c354a));
    canvas.drawPath(
      bank,
      ridge
        ..color = const Color(0xff2c475d)
        ..strokeWidth = .9,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SurveyContours oldDelegate) => false;
}
