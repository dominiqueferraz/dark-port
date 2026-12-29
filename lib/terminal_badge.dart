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
  FiberPart.receiver || FiberPart.zeroReceiver =>
    const Size.square(.78),
  FiberPart.token => _tokenSlot,
  FiberPart.hexDisplay => _hexSlot,
  _ => _terminalSlot,
};

FittingFace _terminalArt(FiberPart? part) => switch (part) {
  null => FittingFace.round,
  FiberPart.output ||
  FiberPart.dock ||
  FiberPart.archive => FittingFace.capsule,
  FiberPart.receiver ||
  FiberPart.zeroReceiver => FittingFace.round,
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

/// Draw the terminal at the origin. A single source is marked with its bit.
Rect paintTerminalBadge(
  Canvas canvas,
  FiberPart? part,
  SheetStyle sheet,
  double pitch, {
  required Color fill,
  required Color ink,
  int? hexValue,
  int? dispatchNumber,
  double tokenLabelAngle = 0,
}) {
  final label = dispatchNumber == null
      ? part?.label ?? '1'
      : '${part == null ? 'S' : 'R'}$dispatchNumber';
  final weight = sheet.isDark ? FontWeight.w700 : FontWeight.w500;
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
        ..strokeWidth = sheet.isDark ? math.max(pitch * .045, 1.05) : pitch * .045,
    );
    final window = Rect.fromCenter(
      center: Offset.zero,
      width: pitch * .76,
      height: pitch * .78,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, Radius.circular(pitch * .08)),
      Paint()..color = sheet.isDark ? sheet.paper : ink,
    );
    _paintSevenSegmentDigit(
      canvas,
      window.center,
      pitch * 1.5,
      sheet.isDark ? sheet.signalInk : fill,
      hexValue,
    );
    return slot;
  }
  if (part == FiberPart.token) {
    paintTokenFace(
      canvas,
      slot,
      fill: fill,
      outline: outline,
      strokeWidth: sheet.isDark ? math.max(pitch * .045, 1.05) : pitch * .045,
    );
    canvas.save();
    canvas.rotate(tokenLabelAngle);
    paintLettering(
      canvas,
      label,
      Offset.zero,
      size: pitch * .49,
      color: ink,
      maxWidth: slot.width * .73,
      weight: weight,
    );
    canvas.restore();
    return slot;
  }
  final face = _terminalArt(part).paint(
    canvas,
    slot,
    fill: fill,
    outline: outline,
    strokeWidth: sheet.isDark ? math.max(pitch * .035, 1.05) : pitch * .035,
  );
  final size = math.min(
    pitch * .46,
    math.min(face.height * .90, face.width / (label.length * .62)),
  );
  paintLettering(
    canvas,
    label,
    Offset.zero,
    size: size,
    color: ink,
    weight: weight,
  );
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
      child: CustomPaint(
        painter: _DisplayGoalDrawing(
          digit,
          matched ? context.sheet.onBadge : SheetStyle.mazeIvory,
        ),
      ),
    ),
  );
}

class _DisplayGoalDrawing extends CustomPainter {
  const _DisplayGoalDrawing(this.digit, this.ink);
  final int digit;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    _paintSevenSegmentDigit(
      canvas,
      size.center(Offset.zero),
      size.shortestSide * 1.65,
      ink,
      digit,
      showUnlit: false,
    );
  }

  @override
  bool shouldRepaint(_DisplayGoalDrawing old) => digit != old.digit || ink != old.ink;
}

class TerminalBadge extends StatelessWidget {
  const TerminalBadge(
    this.part, {
    super.key,
    this.dispatchNumber,
    this.height,
  });
  const TerminalBadge.source({super.key, this.dispatchNumber, this.height})
    : part = null;
  final int? dispatchNumber;
  final FiberPart? part;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    if (part == FiberPart.hexDisplay) {
      return ExcludeSemantics(
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: IconTheme.merge(
            data: IconThemeData(color: context.sheet.ink),
            child: SheetIcon(
              SheetGlyph.display,
              size: scaler.scale(height ?? 16),
            ),
          ),
        ),
      );
    }
    final targetHeight = height;
    if (targetHeight != null) {
      final side = scaler.scale(targetHeight);
      final label = dispatchNumber == null
          ? part?.label ?? '1'
          : "${part == null ? 'S' : 'R'}$dispatchNumber";
      final sheet = context.sheet;
      final source = part == null && (sheet.usesEnamel || sheet.isDark);
      final ink = source ? sheet.paper : sheet.boardInk;
      final token = part == FiberPart.token;
      final ratio = token ? 1.0 : _terminalArt(part).aspectRatio;
      return ExcludeSemantics(
        child: SizedBox(
          width: side * ratio,
          height: side,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: side * ratio,
              height: side,
              // Keep the lettering independent of the border inset.
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(side * (token ? .12 : .5)),
                border: Border.all(color: ink, width: side * .075),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(side * (token ? .12 : .5)),
                color: source ? sheet.signalInk : sheet.fittingPaper,
              ),
              child: GoalLettering(label, color: ink),
            ),
          ),
        ),
      );
    }
    final slot = Offset.zero & terminalBadgeSize(part);
    final face = part == FiberPart.token ? slot : _terminalArt(part).faceIn(slot);
    final pitch = scaler.scale(34);
    final size = Size(pitch, pitch * (face.height + .06));
    return ExcludeSemantics(
      child: CustomPaint(
        size: size,
        painter: _TerminalDrawing(
          part,
          context.sheet,
          pitch,
          size.width,
          dispatchNumber,
        ),
      ),
    );
  }
}

class _TerminalDrawing extends CustomPainter {
  const _TerminalDrawing(
    this.part,
    this.sheet,
    this.pitch,
    this.width,
    this.dispatchNumber,
  );
  final int? dispatchNumber;
  final double pitch;
  final double width;
  final FiberPart? part;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final coloredSource = part == null && (sheet.usesEnamel || sheet.isDark);
    paintTerminalBadge(
      canvas,
      part,
      sheet,
      pitch * math.min(1, size.width / width),
      dispatchNumber: dispatchNumber,
      fill: coloredSource ? sheet.signalInk : sheet.fittingPaper,
      ink: coloredSource ? sheet.paper : sheet.boardInk,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TerminalDrawing old) =>
      part != old.part ||
      sheet != old.sheet ||
      pitch != old.pitch ||
      width != old.width ||
      dispatchNumber != old.dispatchNumber;
}
