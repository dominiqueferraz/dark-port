import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'sheet_style.dart';
import 'watercolour_rules.dart';

enum _Step {
  read(
    'Read the sheet',
    'Next closes each tutorial tip. Place or edit a part to start. Beat 1 marks the first move. The gear opens Settings. The picker shows In progress or Done.',
  ),
  place(
    'Place a part',
    'Tap an empty cell or drag from the tray. Parts start as shown. Edits restart the run. Below the tray, use the chevrons for speed and the magnifier for zoom.',
  ),
  aim(
    'Aim the arrow',
    'Tap a part to rotate it. Drag it to another cell to move it, or back to the tray to remove it. Drag an empty cell to aim a part or pan when zoomed in.',
  ),
  collect(
    'Follow the bit',
    'The bit picks up the token. Its cell stays reserved. Erase returns all parts to the tray. Undo brings them back. Reset also clears the edit history. You keep your stars.',
  ),
  finish(
    'Fill the sink',
    'Fill each sink in the order shown. Tap the stars beside the readings for the token and challenge conditions. Earn all stars to fill the group star. Play reruns your saved layout.',
  );

  const _Step(this.title, this.body);
  final String title, body;
}

Future<void> showMachineControls(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _Walkthrough());

class _Walkthrough extends StatefulWidget {
  const _Walkthrough();
  @override
  State<_Walkthrough> createState() => _WalkthroughState();
}

class _WalkthroughState extends State<_Walkthrough> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final step = _Step.values[index];
    return DraftingAlertDialog(
      fixedFrame: true,
      scrollKey: ValueKey(step),
      title: context.t('How to play'),
      caption: context.t('Step {n} of {total}', {
        'n': index + 1,
        'total': _Step.values.length,
      }),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 320 / 100,
            child: CustomPaint(painter: _HelpFigure(step, context.sheet)),
          ),
          const SizedBox(height: 8),
          Text(
            context.t(step.title),
            style: draftingLettering(19, weight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(context.t(step.body), style: const TextStyle(fontSize: 16)),
        ],
      ),
      actions: [
        DraftingDialogButton(
          context.t('Back'),
          Icons.arrow_back,
          index > 0 ? () => setState(() => index--) : null,
        ),
        DraftingDialogButton(
          context.t('Next'),
          Icons.arrow_forward,
          index < _Step.values.length - 1
              ? () => setState(() => index++)
              : null,
          primary: true,
        ),
      ],
    );
  }
}

// Five views of the same route keep the symbols and their positions consistent.
class _HelpFigure extends CustomPainter {
  const _HelpFigure(this.step, this.sheet);
  final _Step step;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    const source = (at: Cell(0, 0), direction: 0, value: 1);
    const sink = (at: Cell(5, 3), label: 'A', wants: [1]);
    const start = Offset(35, 21), turn = Offset(222, 21);
    const token = Offset(222, 44), end = Offset(222, 69);
    const piece = (part: Part.turn, direction: 1);
    canvas.save();
    canvas.scale(size.width / 320);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = sheet.grid;
    final frame = WatercolourRule(sheet.ink);
    frame.paint(canvas, const Size(320, 100));
    canvas.save();
    canvas.translate(4, 4);
    frame.paint(canvas, const Size(312, 92));
    canvas.restore();
    canvas.translate(0, 7);
    drawFadedGrid(
      canvas,
      const Rect.fromLTWH(4, 9, 312, 72),
      const Size(62.4, 24),
      sheet.ink,
    );
    final aimed = step.index >= _Step.aim.index;
    if (aimed) {
      canvas.drawLine(turn, end, border..color = sheet.stamp);
    }
    drawSource(canvas, start, sheet.outlinedParts ? 32 : 38, source, sheet);
    drawSink(
      canvas,
      end,
      sheet.outlinedParts ? 32 : 33,
      sink,
      sheet,
      filled: step == _Step.finish ? 1 : 0,
    );
    if (step.index < _Step.collect.index) {
      drawDataToken(canvas, token, sheet.outlinedParts ? 32 : 20, sheet);
    }
    if (step == _Step.place) {
      const tray = Offset(118, 64);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: tray, width: 43, height: 36),
          const Radius.circular(3),
        ),
        border,
      );
      drawPiece(
        canvas,
        tray,
        sheet.outlinedParts ? 32 : 28,
        Part.turn.initialPiece,
        sheet,
      );
      final target = Rect.fromCenter(center: turn, width: 26, height: 26);
      canvas.drawRect(target, border..color = sheet.approval);
      final guide = Path()
        ..moveTo(143, 62)
        ..quadraticBezierTo(175, 60, 204, 30);
      canvas.drawPath(guide, border);
      canvas.drawPath(
        Path()..addPolygon(const [
          Offset(197, 32),
          Offset(204, 30),
          Offset(202, 37),
        ], false),
        border,
      );
    }
    if (aimed) {
      drawPiece(canvas, turn, sheet.outlinedParts ? 32 : 34, piece, sheet);
    }
    final bit = switch (step) {
      _Step.read || _Step.place => const Offset(86, 21),
      _Step.aim => const Offset(194, 21),
      _Step.collect => token,
      _Step.finish => null,
    };
    if (bit != null) {
      drawInkBit(
        canvas,
        bit,
        4.5,
        sheet,
        value: 1,
        direction: step == _Step.collect ? 1 : 0,
      );
    }
    if (step == _Step.collect) {
      canvas.drawRect(
        Rect.fromCenter(center: token, width: 12, height: 12),
        border..color = sheet.approval,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HelpFigure old) => old.step != step || old.sheet != sheet;
}
