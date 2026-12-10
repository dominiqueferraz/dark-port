import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'output_readout.dart';
import 'sheet_icons.dart';
import 'sheet_style.dart';
import 'fitting_face.dart';

const _terminalSlot = Size(.91, .70);
const _tokenSlot = Size.square(.78);
const _hexSlot = Size.square(1.12);

Size terminalBadgeSize(FiberPart? part) => switch (part) {
  FiberPart.token => _tokenSlot,
  FiberPart.hexDisplay => _hexSlot,
  _ => _terminalSlot,
};

FittingFace _terminalArt(FiberPart? part) => switch (part) {
  null => FittingFace.source,
  FiberPart.output ||
  FiberPart.dock ||
  FiberPart.archive ||
  FiberPart.receiver ||
  FiberPart.zeroReceiver => FittingFace.receiver,
  FiberPart.hexDisplay ||
  FiberPart.token ||
  FiberPart.toggle ||
  FiberPart.turn ||
  FiberPart.sorter ||
  FiberPart.shutter ||
  FiberPart.delayCoil ||
  FiberPart.tripSwitch ||
  FiberPart.copy ||
  FiberPart.clock ||
  FiberPart.write ||
  FiberPart.read ||
  FiberPart.coincidence ||
  FiberPart.xor ||
  FiberPart.and ||
  FiberPart.or ||
  FiberPart.invert => throw ArgumentError.value(part),
};

void paintTokenFace(
  Canvas canvas,
  Rect bounds, {
  required Color fill,
  required Color outline,
  required double strokeWidth,
}) {
  final face = RRect.fromRectAndRadius(
    bounds,
    Radius.circular(bounds.width * .12),
  );
  canvas.drawRRect(face, Paint()..color = fill);
  canvas.drawRRect(
    face,
    Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth,
  );
}

const numberedTerminalSize = Size(1.48, 1.02);

void paintNumberedTerminalBadge(
  Canvas canvas,
  String label, {
  required bool receiver,
  required Color fill,
  required Color ink,
  required double pitch,
}) {
  final face = numberedTerminalSize * pitch;
  final body = RRect.fromRectAndRadius(
    Alignment.center.inscribe(face, Rect.zero),
    Radius.circular(pitch * (receiver ? .15 : .52)),
  );
  canvas.drawRRect(body, Paint()..color = fill);
  canvas.drawRRect(
    body,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = pitch * .075,
  );
  paintLettering(
    canvas,
    label,
    Offset.zero,
    size: pitch * .78,
    color: ink,
    maxWidth: face.width - pitch * .18,
  );
}

/// Draw the terminal at the origin. A single source is marked with its bit.
Rect paintTerminalBadge(
  Canvas canvas,
  FiberPart? part,
  SheetStyle sheet,
  double pitch, {
  required Color fill,
  required Color ink,
  int? hexValue,
}) {
  final label = part?.label ?? '1';
  final outline = sheet.usesEnamel && fill == sheet.paper
      ? switch (part) {
          FiberPart.token => sheet.approval,
          FiberPart.receiver || FiberPart.zeroReceiver => sheet.signalInk,
          _ => ink,
        }
      : ink;
  final dimensions = terminalBadgeSize(part) * pitch;
  final slot = Rect.fromCenter(
    center: Offset.zero,
    width: dimensions.width,
    height: dimensions.height,
  );
  if (part == FiberPart.hexDisplay) {
    final frame = RRect.fromRectAndRadius(slot, Radius.circular(pitch * .17));
    canvas.drawRRect(frame, Paint()..color = fill);
    canvas.drawRRect(
      frame,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = pitch * .045,
    );
    final window = Rect.fromCenter(
      center: Offset.zero,
      width: pitch * .76,
      height: pitch * .78,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, Radius.circular(pitch * .08)),
      Paint()..color = ink,
    );
    _paintSevenSegmentDigit(canvas, window.center, pitch * 1.5, fill, hexValue);
    return slot;
  }
  if (part == FiberPart.token) {
    paintTokenFace(
      canvas,
      slot,
      fill: fill,
      outline: outline,
      strokeWidth: pitch * .045,
    );
    paintLettering(
      canvas,
      label,
      Offset.zero,
      size: pitch * .49,
      color: ink,
      maxWidth: slot.width * .73,
    );
    return slot;
  }
  final face = _terminalArt(part).paint(
    canvas,
    slot,
    fill: fill,
    outline: outline,
    strokeWidth: pitch * .035,
  );
  final size = math.min(
    pitch * .46,
    math.min(face.height * .90, face.width / (label.length * .62)),
  );
  paintLettering(canvas, label, Offset.zero, size: size, color: ink);
  return face;
}

// Segment bits run from the top clockwise around the outside, then the middle.
const _sevenSegmentMasks = [
  0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, // 0–7
  0x7f, 0x6f, 0x77, 0x7c, 0x39, 0x5e, 0x79, 0x71, // 8, 9, A, b, C, d, E, F
];
const _sevenSegments = [
  (Offset(-.111, -.190), Offset(.111, -.190)),
  (Offset(.133, -.173), Offset(.133, -.017)),
  (Offset(.133, .017), Offset(.133, .173)),
  (Offset(-.111, .190), Offset(.111, .190)),
  (Offset(-.133, .017), Offset(-.133, .173)),
  (Offset(-.133, -.173), Offset(-.133, -.017)),
  (Offset(-.111, 0), Offset(.111, 0)),
];

void _paintSevenSegmentDigit(
  Canvas canvas,
  Offset center,
  double pitch,
  Color color,
  int? value, {
  bool showUnlit = true,
}) {
  // An empty display lights only the middle segment.
  final mask = value == null ? 0x40 : _sevenSegmentMasks[value];
  final lit = Paint()..color = color;
  final unlit = Paint()..color = color.withValues(alpha: .14);
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(pitch);
  for (final (index, (start, end)) in _sevenSegments.indexed) {
    final isLit = mask & (1 << index) != 0;
    if (!isLit && !showUnlit) continue;
    final axis = end - start;
    final bevel = axis / axis.distance * .026;
    final edge = Offset(-bevel.dy, bevel.dx);
    final near = start + bevel, far = end - bevel;
    final segment = Path()..moveTo(start.dx, start.dy);
    for (final point in [near + edge, far + edge, end, far - edge, near - edge]) {
      segment.lineTo(point.dx, point.dy);
    }
    segment.close();
    canvas.drawPath(segment, isLit ? lit : unlit);
  }
  canvas.restore();
}

class DisplayGoalDigit extends StatelessWidget {
  const DisplayGoalDigit(this.digit, {super.key, required this.matched});
  final bool matched;
  final int digit;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: MediaQuery.textScalerOf(context)
        .scale(PuzzleDigitSocket.diameter),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: matched ? context.sheet.signalInk : Colors.black,
        border: Border.all(
          color: matched ? context.sheet.signalInk : context.sheet.ink,
        ),
        borderRadius: BorderRadius.circular(3),
      ),
      child: CustomPaint(painter: _DisplayGoalDrawing(digit)),
    ),
  );
}

class _DisplayGoalDrawing extends CustomPainter {
  const _DisplayGoalDrawing(this.digit);
  final int digit;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSevenSegmentDigit(
      canvas,
      size.center(Offset.zero),
      size.shortestSide * 1.65,
      SheetStyle.mazeIvory,
      digit,
      showUnlit: false,
    );
  }

  @override
  bool shouldRepaint(_DisplayGoalDrawing old) => digit != old.digit;
}

class TerminalBadge extends StatelessWidget {
  const TerminalBadge(this.part, {super.key, this.mark});
  const TerminalBadge.source({super.key, this.mark}) : part = null;
  final String? mark;
  final FiberPart? part;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    if (mark != null) {
      final pitch =
          scaler.scale(PuzzleDigitSocket.diameter) /
          numberedTerminalSize.height;
      return ExcludeSemantics(
        child: CustomPaint(
          size: numberedTerminalSize * pitch,
          painter: _TerminalDrawing(part, context.sheet, pitch, mark),
        ),
      );
    }
    if (part == FiberPart.hexDisplay) {
      return ExcludeSemantics(
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: IconTheme.merge(
            data: IconThemeData(color: context.sheet.ink),
            child: SheetIcon(
              SheetGlyph.display,
              size: scaler.scale(PuzzleDigitSocket.diameter),
            ),
          ),
        ),
      );
    }
    final pitch = scaler.scale(34);
    final art = part == FiberPart.token
        ? FittingFace.receiver
        : _terminalArt(part);
    final faceHeight = art.faceIn(Offset.zero & _terminalSlot).height;
    // The square token shares the capsule height in readings and lesson icons.
    final drawingPitch = part == FiberPart.token
        ? pitch * faceHeight / _tokenSlot.height
        : pitch;
    final height = pitch * (faceHeight + .06);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(pitch, height),
        painter: _TerminalDrawing(part, context.sheet, drawingPitch, mark),
      ),
    );
  }
}

class _TerminalDrawing extends CustomPainter {
  const _TerminalDrawing(this.part, this.sheet, this.pitch, this.mark);
  final String? mark;
  final double pitch;
  final FiberPart? part;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final enamelSource = sheet.usesEnamel && part == null;
    final fill = enamelSource ? sheet.signalInk : SheetStyle.mazeIvory;
    final ink = enamelSource
        ? sheet.paper
        : sheet.usesEnamel
        ? sheet.ink
        : Colors.black;
    if (mark case final label?) {
      paintNumberedTerminalBadge(
        canvas,
        label,
        receiver: part != null,
        fill: fill,
        ink: ink,
        pitch: pitch,
      );
    } else {
      paintTerminalBadge(
        canvas,
        part,
        sheet,
        math.min(size.width, pitch),
        fill: fill,
        ink: ink,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TerminalDrawing old) =>
      part != old.part ||
      sheet != old.sheet ||
      pitch != old.pitch ||
      mark != old.mark;
}
