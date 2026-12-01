import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

class TitleCover extends StatelessWidget {
  const TitleCover({
    super.key,
    required this.bend,
    required this.onPlay,
    required this.onHelp,
    required this.onSettings,
  });

  final MachineLevel bend;
  final VoidCallback onPlay, onHelp, onSettings;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final figure = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 2.05,
          child: WatercolourArt.station.vignette(),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 142,
              height: 76,
              child: CustomPaint(painter: _BendFigure(bend, sheet)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                context.t('FIG. 1  BEND'),
                style: draftingLettering(11, color: sheet.faint, spacing: 1.6),
              ),
            ),
          ],
        ),
      ],
    );
    final menu = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DARK PORT',
          style: draftingLettering(40, spacing: 6, weight: FontWeight.w400),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('PUZZLES IN LIGHT AND SIGNAL'),
          style: draftingLettering(13, color: sheet.faint, spacing: 1.5),
        ),
        const SizedBox(height: 22),
        for (final (label, action) in [
          ('Play', onPlay),
          ('How to play', onHelp),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: action,
                style: OutlinedButton.styleFrom(
                  foregroundColor: sheet.ink,
                  side: BorderSide(color: sheet.ink, width: .9),
                  shape: const RoundedRectangleBorder(),
                  minimumSize: const Size(44, 48),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.t(label),
                        style: draftingLettering(
                          16,
                          spacing: .6,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward, size: 16),
                  ],
                ),
              ),
            ),
          ),
        TextButton(
          onPressed: onSettings,
          child: Text(
            context.t('Settings'),
            style: draftingLettering(14, color: sheet.ink, spacing: .6),
          ),
        ),
      ],
    );
    return DraftingScaffold(
      child: DraftingSheet(
        child: LayoutBuilder(
          builder: (context, box) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: box.maxWidth < 480
                    ? Column(
                        children: [menu, const SizedBox(height: 18), figure],
                      )
                    : Row(
                        children: [
                          Expanded(flex: 6, child: figure),
                          const SizedBox(width: 22),
                          Expanded(flex: 5, child: menu),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// The first sheet drawn as a completed route, like the original title figure.
class _BendFigure extends CustomPainter {
  const _BendFigure(this.level, this.sheet);
  final MachineLevel level;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromLTRB(19, 17, size.width - 2, size.height - 2);
    final dx = frame.width / level.width, dy = frame.height / level.height;
    final unit = math.min(dx, dy);
    Offset at(Cell cell) =>
        Offset(frame.left + (cell.x + .5) * dx, frame.top + (cell.y + .5) * dy);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = sheet.ink;
    canvas.drawRect(frame, line);
    for (var x = 0; x < level.width; x++) {
      paintLettering(
        canvas,
        String.fromCharCode(65 + x),
        Offset(at(Cell(x, 0)).dx, 8),
        color: sheet.faint,
      );
    }
    for (var y = 0; y < level.height; y++) {
      paintLettering(
        canvas,
        '${y + 1}',
        Offset(9, at(Cell(0, y)).dy),
        color: sheet.faint,
      );
    }
    final source = level.sources.single, sink = level.sinks.single;
    final token = level.tokenCell;
    final first = at(Cell(token.x, source.at.y)),
        second = at(Cell(token.x, sink.at.y));
    final path = Path()
      ..addPolygon([at(source.at), first, second, at(sink.at)], false);
    canvas.drawPath(
      path,
      line
        ..color = sheet.stamp
        ..strokeWidth = 1.6,
    );
    drawSource(canvas, at(source.at), unit, source, sheet);
    drawPiece(canvas, first, unit, (part: Part.turn, direction: 1), sheet);
    drawPiece(canvas, second, unit, (part: Part.turn, direction: 0), sheet);
    drawSink(canvas, at(sink.at), unit, sink, sheet, filled: sink.wants.length);
  }

  @override
  bool shouldRepaint(_BendFigure old) =>
      old.level != level || old.sheet != sheet;
}
