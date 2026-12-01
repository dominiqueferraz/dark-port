
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'machine.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

class MachineGrid {
  MachineGrid(Size size, MachineLevel level)
    : tile = Size((size.width - 36) / level.width, size.height / level.height);
  final Size tile;
  // Keep open paper between adjacent symbols as the board grows.
  double get unit => math.min(tile.shortestSide * .80, 56.0);
  // The right margin leaves the last column label clear of the zoom control.
  static const origin = Offset(5, 0);
  Cell cell(Offset p) => math.Point(
    ((p.dx - origin.dx) / tile.width).floor(),
    ((p.dy - origin.dy) / tile.height).floor(),
  );
  Offset at(Cell c) =>
      origin + Offset((c.x + .5) * tile.width, (c.y + .5) * tile.height);
  Rect rect(Cell c) =>
      Rect.fromCenter(center: at(c), width: tile.width, height: tile.height);
}

class PieceDrawing extends CustomPainter {
  const PieceDrawing(this.piece, this.sheet);
  final Piece piece;
  final SheetStyle sheet;
  @override
  void paint(Canvas canvas, Size size) => drawPiece(
    canvas,
    size.center(Offset.zero),
    size.shortestSide,
    piece,
    sheet,
  );
  @override
  bool shouldRepaint(PieceDrawing old) =>
      piece != old.piece || sheet != old.sheet;
}

// Hardware faces occupy the same square. Lugs, shadows and labels extend
// outside it without shifting the instrument away from its cell centre.
const _housingFraction = .69;
const _sourceArrowTip = .51;
const _tokenFraction = .50;

void drawPiece(
  Canvas canvas,
  Offset at,
  double unit,
  Piece piece,
  SheetStyle sheet,
) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(unit / 40);
  final line = Paint()
    ..color = sheet.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  void stroke(List<Offset> points) =>
      canvas.drawPath(Path()..addPolygon(points, false), line);
  // Keep the painted light and cast shadow fixed while the working face turns.
  if (piece.part == Part.mirror) {
    const diameter = 40 * _housingFraction;
    final rim = Rect.fromCircle(center: Offset.zero, radius: diameter / 2);
    canvas.clipPath(Path()..addOval(rim));
    WatercolourArt.mirror.paint(canvas, Offset.zero, diameter);
    if (piece.direction.isOdd) {
      // Turn the painted glass and diagonal inside the fixed brass bezel.
      canvas.clipPath(Path()..addOval(rim.deflate(3.6)));
      canvas.rotate(math.pi / 2);
      WatercolourArt.mirror.paint(canvas, Offset.zero, diameter);
    }
    canvas.restore();
    return;
  }
  // Bounds of each front plate in the 512-unit artwork coordinate space.
  final face = switch (piece.part) {
    Part.turn => const Rect.fromLTRB(101, 94, 452, 432),
    Part.copy => const Rect.fromLTRB(98, 112, 401, 409),
    Part.invert => const Rect.fromLTRB(110, 77, 435, 397),
    Part.repeater => const Rect.fromLTRB(73, 71, 385, 367),
    Part.antenna => const Rect.fromLTRB(49, 81, 395, 405),
    Part.mirror => throw StateError('Mirror has a round bezel'),
  };
  WatercolourArt.housing(piece.part)
      .paintPlate(canvas, Offset.zero, 40 * _housingFraction, face);
  canvas.scale(.72);
  if (piece.part == Part.invert) {
    // Centre the visible capitals within the opening between the brass clips.
    paintLettering(
      canvas,
      'NOT',
      const Offset(0, -.9),
      size: 14.5,
      color: sheet.ink,
    );
  } else if (piece.part == Part.repeater) {
    const root = Offset(-7, 0), upper = Offset(6, -6), lower = Offset(6, 6);
    stroke([upper, const Offset(-1, 0), root]);
    stroke([const Offset(-1, 0), lower]);
    final dots = Paint()..color = sheet.ink;
    canvas.drawCircle(root, 2, dots);
    canvas.drawCircle(upper, 3, dots);
    canvas.drawCircle(lower, 3, dots);
  } else {
    canvas.rotate(piece.direction * math.pi / 2);
    // The end stop extends beyond the arrowhead on Turn and Copy.
    if (piece.part != Part.antenna) canvas.translate(-2, 0);
    stroke([
      Offset(piece.part == Part.antenna ? -1 : -8, 0),
      const Offset(8, 0),
    ]);
    stroke([const Offset(4, -4), const Offset(8, 0), const Offset(4, 4)]);
    if (piece.part == Part.copy) {
      // The incoming bit continues straight across this axis from either side.
      stroke([const Offset(-4, -10), const Offset(-4, 10)]);
      canvas.drawCircle(const Offset(-4, 0), 2.4, Paint()..color = sheet.ink);
    }
    if (piece.part == Part.antenna) {
      for (final radius in [5.0, 9.0]) {
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(-11, 0), radius: radius),
          -.91,
          1.82,
          false,
          line,
        );
      }
    } else {
      stroke([const Offset(12, -5), const Offset(12, 5)]);
    }
  }
  canvas.restore();
}

void drawSource(Canvas canvas, Offset c, double u, Source s, SheetStyle sheet) {
  final line = Paint()
    ..color = sheet.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  final heading = headings[s.direction];
  final d = Offset(heading.x.toDouble(), heading.y.toDouble()),
      normal = Offset(-d.dy, d.dx);
  final tip = c + d * u * _sourceArrowTip;
  WatercolourArt.source.paint(canvas, c, u * _housingFraction);
  canvas.drawLine(c + d * u * (_housingFraction / 2), tip, line);
  canvas.drawPath(
    Path()..addPolygon([
      tip - d * u * .105 + normal * u * .09,
      tip,
      tip - d * u * .105 - normal * u * .09,
    ], false),
    line,
  );
  // Keep the indicator lens clear and the digit away from the output arrow.
  final label =
      c + (heading.x == 0 ? const Offset(1, 0) : const Offset(0, 1)) * u * .47;
  paintLettering(canvas, '${s.value}', label, size: u * .28, color: sheet.ink);
}

void drawSink(
  Canvas canvas,
  Offset c,
  double u,
  Sink s,
  SheetStyle sheet, {
  int filled = 0,
  bool refused = false,
}) {
  final amber = sheet.alarmBeam;
  WatercolourArt.sink.paintPlate(
    canvas,
    c,
    u * _housingFraction,
    const Rect.fromLTRB(21, 119, 434, 406),
  );
  final fill = Paint();
  final pitch = math.min(.245, .54 / s.wants.length) * u;
  for (var i = 0; i < s.wants.length; i++) {
    final p = c + Offset((i - (s.wants.length - 1) / 2) * pitch, 0);
    final socket = Rect.fromCenter(
      center: p,
      width: pitch * .82,
      height: u * .205,
    );
    final done = i < filled;
    if (done) canvas.drawOval(socket, fill..color = amber);
    canvas.drawOval(
      socket,
      Paint()
        ..color = amber
        ..strokeWidth = u * .014
        ..style = PaintingStyle.stroke,
    );
    paintLettering(
      canvas,
      '${s.wants[i]}',
      p,
      size: u * .175,
      color: done ? sheet.paper : sheet.ink,
    );
  }
  paintLettering(
    canvas,
    refused ? '×' : s.label,
    c - Offset(0, u * .47),
    size: u * .245,
    color: refused ? sheet.stamp : amber,
  );
}

class SinkDrawing extends CustomPainter {
  const SinkDrawing(this.sink, this.sheet, {this.filled = 0});
  final Sink sink;
  final SheetStyle sheet;
  final int filled;
  @override
  void paint(Canvas canvas, Size size) => drawSink(
    canvas,
    size.center(Offset.zero),
    size.shortestSide,
    sink,
    sheet,
    filled: filled,
  );
  @override
  bool shouldRepaint(SinkDrawing old) =>
      old.sink != sink || old.sheet != sheet || old.filled != filled;
}

void drawWall(Canvas canvas, Offset c, double u, SheetStyle sheet) {
  WatercolourArt.wall.paintPlate(
    canvas,
    c,
    u * _housingFraction,
    const Rect.fromLTRB(13, 15, 495, 490),
  );
}

void drawDataToken(
  Canvas canvas,
  Offset center,
  double side,
  SheetStyle sheet,
) {
  final square = Rect.fromCenter(center: center, width: side, height: side);
  final green = sheet.approval;
  canvas.drawRect(
    square.inflate(side * .09),
    Paint()
      ..color = green.withValues(alpha: .38)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * .18),
  );
  WatercolourArt.token.paint(canvas, center, side * 1.25);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      square.deflate(side * .045),
      Radius.circular(side * .10),
    ),
    Paint()
      ..color = green
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * .065,
  );
}

class EquipmentDrawing extends CustomPainter {
  const EquipmentDrawing(this.name, this.level, this.sheet);
  final String name;
  final MachineLevel level;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), u = size.shortestSide;
    switch (name) {
      case 'Source':
        drawSource(canvas, c, u, level.sources.first, sheet);
      case 'Sink':
        drawSink(canvas, c, u, level.sinks.first, sheet);
      case 'Data token':
        drawDataToken(canvas, c, u * _tokenFraction, sheet);
      case 'Wall':
        drawWall(canvas, c, u, sheet);
      default:
        final part = Part.values.firstWhere((part) => part.label == name);
        drawPiece(canvas, c, u, (part: part, direction: 0), sheet);
    }
  }

  @override
  bool shouldRepaint(EquipmentDrawing old) =>
      old.name != name || old.level != level || old.sheet != sheet;
}

/// A radio wave travels one full range in two seconds, independently of bit speed.
class AntennaRanges extends StatefulWidget {
  const AntennaRanges({
    super.key,
    required this.level,
    required this.cells,
    required this.selected,
    required this.sheet,
    required this.reduced,
  });
  final MachineLevel level;
  final List<Cell> cells;
  final Cell? selected;
  final SheetStyle sheet;
  final bool reduced;
  @override
  State<AntennaRanges> createState() => _AntennaRangesState();
}

class _AntennaRangesState extends State<AntennaRanges>
    with SingleTickerProviderStateMixin {
  late final phase = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  @override
  void initState() {
    super.initState();
    if (!widget.reduced) phase.repeat();
  }

  @override
  void didUpdateWidget(AntennaRanges old) {
    super.didUpdateWidget(old);
    if (old.reduced == widget.reduced) return;
    if (widget.reduced) {
      phase.stop();
    } else {
      phase.repeat();
    }
  }

  @override
  void dispose() {
    phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RadioWaves(widget, phase));
}

class _RadioWaves extends CustomPainter {
  _RadioWaves(this.ranges, this.phase)
    : super(repaint: ranges.reduced ? null : phase);
  final AntennaRanges ranges;
  final Animation<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, ranges.level);
    final radius = ranges.level.range;
    final color = ranges.sheet.stamp;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.save();
    canvas.clipRect(
      grid
          .rect(const math.Point(0, 0))
          .expandToInclude(
            grid.rect(
              math.Point(ranges.level.width - 1, ranges.level.height - 1),
            ),
          ),
    );
    for (final (i, cell) in ranges.cells.indexed) {
      final center = grid.at(cell);
      for (final other in ranges.cells.skip(i + 1)) {
        if (cell.distanceTo(other) <= radius) {
          canvas.drawLine(
            center,
            grid.at(other),
            line..color = color.withValues(alpha: .55),
          );
        }
      }
      final boundary = Rect.fromCenter(
        center: center,
        width: 2 * radius * grid.tile.width,
        height: 2 * radius * grid.tile.height,
      );
      if (ranges.reduced ||
          ranges.selected == cell ||
          ranges.cells.length == 1) {
        canvas.drawOval(boundary, line..color = color.withValues(alpha: .32));
      }
      if (!ranges.reduced) {
        final t = phase.value;
        final wave = Rect.lerp(
          Rect.fromCenter(center: center, width: 0, height: 0),
          boundary,
          t,
        )!;
        canvas.drawOval(
          wave,
          line..color = color.withValues(alpha: .46 * math.sin(math.pi * t)),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RadioWaves old) =>
      ranges.level != old.ranges.level ||
      ranges.selected != old.ranges.selected ||
      ranges.sheet != old.ranges.sheet ||
      ranges.reduced != old.ranges.reduced ||
      !listEquals(ranges.cells, old.ranges.cells);
}

class MachineDrawing extends CustomPainter {
  MachineDrawing({
    required this.level,
    required this.parts,
    required this.beat,
    required this.sheet,
    required this.preview,
    required this.hidden,
  });
  final MachineLevel level;
  final Layout parts;
  final MachineBeat beat;
  final SheetStyle sheet;
  final (Cell, Piece)? preview;
  final Cell? hidden;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, level), u = grid.unit;
    if (u <= 0) return;
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        if (level.rows[y][x] == '#') {
          drawWall(canvas, grid.at(math.Point(x, y)), u, sheet);
        }
      }
    }
    for (final s in level.sources) {
      drawSource(canvas, grid.at(s.at), u, s, sheet);
    }
    for (final (i, s) in level.sinks.indexed) {
      drawSink(
        canvas,
        grid.at(s.at),
        u,
        s,
        sheet,
        filled: beat.fills[i],
        refused: beat.refused.contains(s.at),
      );
    }
    for (final e in parts.entries) {
      if (e.key != hidden) drawPiece(canvas, grid.at(e.key), u, e.value, sheet);
    }
    if (preview case (final cell, final piece)) {
      canvas.drawRect(
        grid.rect(cell).deflate(1),
        Paint()..color = sheet.approval.withValues(alpha: .18),
      );
      drawPiece(canvas, grid.at(cell), u, piece, sheet);
    }
    if (!beat.hasDataToken) {
      drawDataToken(
        canvas,
        grid.at(level.tokenCell),
        u * _tokenFraction,
        sheet,
      );
    } else {
      final socket = Rect.fromCenter(
        center: grid.at(level.tokenCell),
        width: u * _tokenFraction,
        height: u * _tokenFraction,
      );
      canvas.drawRect(
        socket,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = sheet.approval.withValues(alpha: .35),
      );
    }
  }

  @override
  bool shouldRepaint(MachineDrawing old) =>
      level != old.level ||
      parts != old.parts ||
      beat != old.beat ||
      preview != old.preview ||
      hidden != old.hidden ||
      sheet != old.sheet;
}

// A rounded leading edge and a narrow tail give the wet ink a direction.
final _inkDrop = Path()
  ..moveTo(-1.38, -.10)
  ..cubicTo(-.93, -.31, -.75, -.95, -.13, -.97)
  ..cubicTo(.53, -1.05, 1.06, -.69, 1.02, -.05)
  ..cubicTo(1.08, .55, .61, .94, .08, .89)
  ..cubicTo(-.58, .96, -.70, .48, -1.04, .23)
  ..quadraticBezierTo(-1.30, .11, -1.38, -.10)
  ..close();

void drawInkBit(
  Canvas canvas,
  Offset center,
  double radius,
  SheetStyle sheet, {
  required int value,
  int direction = 0,
  double progress = 0,
}) {
  final pigment = value == 1 ? sheet.beam : sheet.ink;
  final stretch = math.sin(math.pi * progress);
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(direction * math.pi / 2);
  canvas.scale(radius * (1 + .24 * stretch), radius * (1 - .12 * stretch));
  final paint = Paint()..color = Color.lerp(sheet.paper, pigment, .36)!;
  canvas.drawPath(_inkDrop, paint);
  canvas.scale(.87);
  canvas.drawPath(_inkDrop, paint..color = pigment);
  canvas.drawOval(
    const Rect.fromLTWH(.13, -.47, .63, .76),
    paint..color = Color.lerp(pigment, sheet.ink, .22)!,
  );
  if (value == 0) {
    canvas.drawOval(
      const Rect.fromLTWH(-.42, -.48, .91, .90),
      paint..color = sheet.paper,
    );
  }
  canvas.restore();
}

/// Keep the lettering and equipment off the per-frame painting path.
class MovingBits extends CustomPainter {
  MovingBits(this.level, this.beat, this.sheet, this.fraction, this.reduced)
    : super(repaint: reduced ? null : fraction);
  final MachineLevel level;
  final MachineBeat beat;
  final SheetStyle sheet;
  final ValueNotifier<double> fraction;
  final bool reduced;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, level), u = grid.unit;
    if (!reduced && beat.pickedUpToken) {
      final t = fraction.value, center = grid.at(level.tokenCell);
      final ink = Paint()
        ..color = sheet.approval.withValues(alpha: 1 - t)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final d in const [
        Offset(-.71, -.71),
        Offset(.71, -.71),
        Offset(-.71, .71),
        Offset(.71, .71),
      ]) {
        canvas.drawLine(
          center + d * u * (.33 + .16 * t),
          center + d * u * (.42 + .16 * t),
          ink,
        );
      }
    }
    for (final bit in beat.bits) {
      final h = headings[bit.direction];
      final fromSource = '>v<^'.contains(level.rows[bit.at.y][bit.at.x]);
      final t = reduced ? 0.0 : fraction.value;
      // The source lens represents a waiting bit. Its first moving frame
      // leaves a paper gap beyond the arrowhead, including the drop's tail.
      if (fromSource && t == 0) continue;
      final start =
          grid.at(bit.at) +
          Offset(h.x.toDouble(), h.y.toDouble()) *
              u *
              (fromSource ? _sourceArrowTip + .28 : 0.0);
      final p = Offset.lerp(start, grid.at(bit.at + h), t)!;
      final fade = level.reach > 0
          ? (bit.life / level.reach).clamp(.4, 1)
          : 1.0;
      drawInkBit(
        canvas,
        p,
        u * .14 * fade,
        sheet,
        value: bit.value,
        direction: bit.direction,
        progress: t,
      );
    }
  }

  @override
  bool shouldRepaint(MovingBits old) =>
      beat != old.beat ||
      level != old.level ||
      sheet != old.sheet ||
      reduced != old.reduced;
}
