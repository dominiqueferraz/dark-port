import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'sheet_style.dart';

/// A tabbed ivory leaf on a stack of pages, bound to the map at the left.
class SurveyNotebook extends StatelessWidget {
  const SurveyNotebook({super.key, required this.tabs, required this.child});

  final Widget tabs;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.none,
    children: [
      const CustomPaint(painter: _NotebookPageEdges()),
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 9, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tabs,
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [context.sheet.paper, const Color(0xffffebcf)],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                  border: const Border(
                    left: BorderSide(color: surveyNotebookRule),
                    right: BorderSide(color: surveyNotebookRule),
                    bottom: BorderSide(color: surveyNotebookRule),
                  ),
                ),
                child: Padding(padding: const EdgeInsets.all(8), child: child),
              ),
            ),
          ],
        ),
      ),
      const Positioned(
        top: 25,
        left: -23,
        width: 36,
        height: 14,
        child: IgnorePointer(child: CustomPaint(painter: _NotebookBinding())),
      ),
    ],
  );
}

const surveyNotebookRule = Color(0xffb89571);

class _NotebookPageEdges extends CustomPainter {
  const _NotebookPageEdges();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final bounds = (Offset.zero & size).deflate(.6);
    const layers = [Color(0xffa57a55), Color(0xffe3bf95), Color(0xfff4d8b3)];
    for (var i = 0; i < layers.length; i++) {
      final page = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          bounds.left,
          bounds.top,
          bounds.right - 2 * i,
          bounds.bottom - 3 * i,
        ),
        const Radius.circular(13),
      );
      canvas.drawRRect(page, fill..color = layers[i]);
      canvas.drawRRect(page, edge..color = surveyNotebookRule);
    }
  }

  @override
  bool shouldRepaint(_NotebookPageEdges oldDelegate) => false;
}

class _NotebookBinding extends CustomPainter {
  const _NotebookBinding();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final y = size.height / 2;
    final left = Offset(y, y);
    final right = Offset(size.width - y, y);
    for (final hole in [left, right]) {
      canvas.drawCircle(hole, 5, paint..color = const Color(0xff64422d));
      canvas.drawCircle(hole, 3.6, paint..color = const Color(0xffbc8653));
      canvas.drawCircle(hole, 2.5, paint..color = const Color(0xff57351c));
    }
    final clasp = RRect.fromRectAndRadius(
      Rect.fromLTRB(left.dx, y - 2.6, right.dx, y + 2.6),
      const Radius.circular(2.6),
    );
    canvas.drawRRect(
      clasp,
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffffd790), Color(0xffb77840), Color(0xff754623)],
        ).createShader(clasp.outerRect),
    );
  }

  @override
  bool shouldRepaint(_NotebookBinding oldDelegate) => false;
}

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
