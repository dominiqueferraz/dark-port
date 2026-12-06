import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

const _terminalSlot = Size(.91, .70);

WatercolourArt _terminalArt(FiberPart? part) => switch (part) {
  null => WatercolourArt.source,
  FiberPart.token => WatercolourArt.token,
  FiberPart.output ||
  FiberPart.dock ||
  FiberPart.archive ||
  FiberPart.receiver ||
  FiberPart.zeroReceiver => WatercolourArt.sink,
  FiberPart.toggle ||
  FiberPart.turn ||
  FiberPart.sorter ||
  FiberPart.copy ||
  FiberPart.clock ||
  FiberPart.invert => throw ArgumentError.value(part),
};

/// Draw the terminal at the origin. A single source is marked with its bit.
Rect paintTerminalBadge(
  Canvas canvas,
  FiberPart? part,
  SheetStyle sheet,
  double pitch, {
  required Color fill,
  required Color ink,
}) {
  final label = part?.label ?? '1';
  final slot = Rect.fromCenter(
    center: Offset.zero,
    width: pitch * _terminalSlot.width,
    height: pitch * _terminalSlot.height,
  );
  final face = _terminalArt(part).paintSymbolFace(
    canvas,
    slot,
    painted: sheet.usesWatercolourPaper,
    fill: fill,
    outline: ink,
    strokeWidth: pitch * .035,
  );
  final size = math.min(
    pitch * .46,
    math.min(face.height * .90, face.width / (label.length * .62)),
  );
  paintLettering(canvas, label, Offset.zero, size: size, color: ink);
  return face;
}

class TerminalBadge extends StatelessWidget {
  const TerminalBadge(this.part, {super.key});
  const TerminalBadge.source({super.key}) : part = null;
  final FiberPart? part;

  @override
  Widget build(BuildContext context) {
    final pitch = MediaQuery.textScalerOf(context).scale(34);
    final face = _terminalArt(part).faceIn(Offset.zero & _terminalSlot);
    final height = pitch * (face.height + .06);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(pitch, height),
        painter: _TerminalDrawing(part, context.sheet, pitch),
      ),
    );
  }
}

class _TerminalDrawing extends CustomPainter {
  const _TerminalDrawing(this.part, this.sheet, this.pitch);
  final double pitch;
  final FiberPart? part;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    paintTerminalBadge(
      canvas,
      part,
      sheet,
      math.min(size.width, pitch),
      fill: SheetStyle.mazeIvory,
      ink: sheet.usesWatercolourPaper ? SheetStyle.mazeInk : Colors.black,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TerminalDrawing old) =>
      part != old.part || sheet != old.sheet || pitch != old.pitch;
}
