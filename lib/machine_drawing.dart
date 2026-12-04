import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'machine.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

class MachineGrid {
  MachineGrid(Size size, MachineLevel level)
    : tile = Size(size.width / level.width, size.height / level.height);
  final Size tile;
  double get unit => math.min(tile.shortestSide * .80, 56.0);
  Cell cell(Offset p) => Cell(
    (p.dx / tile.width).floor(),
    (p.dy / tile.height).floor() + MachineLevel.firstRow,
  );
  Offset at(Cell c) => Offset(
    (c.x + .5) * tile.width,
    (c.y - MachineLevel.firstRow + .5) * tile.height,
  );
  Rect rect(Cell c) =>
      Rect.fromCenter(center: at(c), width: tile.width, height: tile.height);
}

/// A trace of dotted ruling at the placement boundaries, beneath all live ink.
void drawFadedGrid(Canvas canvas, Rect bounds, Size tile, Color ink) {
  if (tile.isEmpty || bounds.isEmpty) return;
  const spacing = 3.2;
  final dots = <Offset>[];
  for (
    var x = bounds.left + tile.width;
    x < bounds.right - .01;
    x += tile.width
  ) {
    for (var y = bounds.top; y < bounds.bottom; y += spacing) {
      dots.add(Offset(x, y));
    }
  }
  for (
    var y = bounds.top + tile.height;
    y < bounds.bottom - .01;
    y += tile.height
  ) {
    for (var x = bounds.left; x < bounds.right; x += spacing) {
      dots.add(Offset(x, y));
    }
  }
  canvas.drawPoints(
    PointMode.points,
    dots,
    Paint()
      ..color = ink.withValues(alpha: .28)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .9,
  );
}

class MachineGridDrawing extends CustomPainter {
  const MachineGridDrawing(this.level, this.ink);
  final MachineLevel level;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, level);
    drawFadedGrid(canvas, Offset.zero & size, grid.tile, ink);
  }

  @override
  bool shouldRepaint(MachineGridDrawing old) =>
      level != old.level || ink != old.ink;
}

class PieceDrawing extends CustomPainter {
  const PieceDrawing(this.piece, this.sheet, {this.rating});
  final int? rating;
  final Piece piece;
  final SheetStyle sheet;
  @override
  void paint(Canvas canvas, Size size) => drawPiece(
    canvas,
    size.center(Offset.zero),
    size.shortestSide,
    piece,
    sheet,
    rating: rating,
  );
  @override
  bool shouldRepaint(PieceDrawing old) =>
      piece != old.piece || sheet != old.sheet || rating != old.rating;
}

// Hardware faces occupy the same square. Shadows and labels may extend
// outside it without shifting the instrument away from its cell centre.
const _housingFraction = .69;
const _sourceArrowTip = .51;
const _tokenFraction = .50;

void drawPiece(
  Canvas canvas,
  Offset at,
  double unit,
  Piece piece,
  SheetStyle sheet, {
  int? rating,
  int? held,
  int? sideInput,
  String? backDigits,
  String? sideDigits,
}) {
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
  final outlined = sheet.outlinedParts;
  final angle = piece.direction * math.pi / 2;
  // Keep the painted light and cast shadow fixed while the working face turns.
  if (piece.part == Part.mirror && !outlined) {
    const diameter = 40 * _housingFraction;
    final rim = Rect.fromCircle(center: Offset.zero, radius: diameter / 2);
    canvas.clipPath(Path()..addOval(rim));
    WatercolourArt.mirror.paint(canvas, Offset.zero, diameter);
    if (piece.direction.isOdd) {
      // Turn the painted glass and diagonal inside the fixed brass bezel.
      canvas.clipPath(Path()..addOval(rim.deflate(2.4)));
      canvas.rotate(math.pi / 2);
      WatercolourArt.mirror.paint(canvas, Offset.zero, diameter);
    }
    canvas.restore();
    return;
  }
  final art = WatercolourArt.housing(piece.part, outlined: outlined);
  final rotatesOutline =
      outlined && (piece.part == Part.turn || piece.part == Part.antenna);
  if (outlined) {
    if (rotatesOutline) canvas.rotate(angle);
    art.paint(canvas, Offset.zero, 40 * _housingFraction);
  } else {
    // Bounds of each front plate in the 512-unit artwork coordinate space.
    final face = switch (piece.part) {
      Part.turn => const Rect.fromLTRB(93, 97, 417, 426),

      Part.invert => const Rect.fromLTRB(103, 75, 435, 398),
      Part.repeater => const Rect.fromLTWH(0, 0, 512, 512),
      Part.antenna => const Rect.fromLTRB(49, 81, 395, 405),
      Part.mirror => throw StateError('Mirror has a round bezel'),
      _ => const Rect.fromLTRB(106, 115, 405, 408),
    };
    art.paintPlate(canvas, Offset.zero, 40 * _housingFraction, face);
  }
  canvas.scale(.72);
  final portedFace = switch (piece.part) {
    Part.register => 'REG',
    Part.buffer => 'BUF',
    Part.toggle => 'ALT',
    Part.sorter => '0/1',
    Part.relay || Part.edgeDetector => '',
    Part.coincidence => 'SYNC',
    Part.delay => '+1',
    Part.queue => 'FIFO',
    Part.and || Part.or || Part.xor => piece.part.label,
    _ => null,
  };
  if (portedFace != null) {
    canvas.save();
    canvas.rotate(angle);
    if (piece.part != Part.buffer) {
      // Inputs end in open sockets. Arrowheads mark the active output faces.
      if (piece.part == Part.queue && held == null) line.strokeWidth = 3.8;
      canvas.drawCircle(const Offset(-17, 0), 2.2, line);
      line.strokeWidth = 2;
      if (piece.part == Part.toggle && held == null) line.strokeWidth = 3.8;
      stroke([const Offset(14, 0), const Offset(21, 0)]);
      stroke([const Offset(18, -3), const Offset(21, 0), const Offset(18, 3)]);
      line.strokeWidth = 2;
      if (piece.part == Part.register ||
          piece.part == Part.relay ||
          piece.part == Part.coincidence ||
          piece.part == Part.queue ||
          piece.part.gate != null) {
        if (piece.part == Part.queue && held != null) line.strokeWidth = 3.8;
        canvas.drawCircle(const Offset(0, -17), 2.2, line);
      } else if (piece.part == Part.toggle || piece.part == Part.sorter) {
        if (piece.part == Part.toggle && held != null) line.strokeWidth = 3.8;
        stroke([const Offset(0, 14), const Offset(0, 21)]);
        stroke([
          const Offset(-3, 18),
          const Offset(0, 21),
          const Offset(3, 18),
        ]);
      }
    }
    line.strokeWidth = 2;
    if (piece.part == Part.relay) {
      const hinge = Offset(-8, 3), contact = Offset(8, 3);
      canvas.drawCircle(hinge, 2, line);
      canvas.drawCircle(contact, 2, line);
      canvas.drawLine(hinge, held == 1 ? contact : const Offset(6, -5), line);
    }
    canvas.restore();
    if (piece.part == Part.edgeDetector) {
      stroke([
        const Offset(-10, 5),
        const Offset(-2, 5),
        const Offset(-2, -5),
        const Offset(10, -5),
      ]);
    } else if (portedFace.isNotEmpty) {
      paintLettering(
        canvas,
        portedFace,
        Offset.zero,
        size: 12,
        color: sheet.ink,
      );
    }
    final reading = switch (piece.part) {
      _ when piece.part.gate != null && (held != null || sideInput != null) =>
        '${held ?? "·"}|${sideInput ?? "·"}',
      Part.delay => backDigits,
      Part.edgeDetector => '${held ?? 0}',
      Part.queue || Part.toggle || Part.relay => null,
      _ => held?.toString(),
    };
    if (piece.part == Part.queue &&
        (backDigits != null || sideDigits != null)) {
      paintLettering(
        canvas,
        '${backDigits ?? "·"}|${sideDigits ?? "·"}',
        const Offset(0, 24),
        size: 10,
        color: sheet.ink,
      );
    }
    if (reading != null) {
      paintLettering(
        canvas,
        reading,
        piece.part.gate != null ? const Offset(0, 24) : const Offset(19, -21),
        size: 13,
        color: sheet.ink,
      );
    }
  } else if (piece.part == Part.mirror) {
    canvas.rotate(angle);
    canvas.drawLine(const Offset(-11, 11), const Offset(11, -11), line);
  } else if (piece.part == Part.invert) {
    paintLettering(canvas, 'NOT', Offset.zero, size: 14.5, color: sheet.ink);
  } else if (piece.part == Part.repeater) {
    if (outlined) {
      canvas.translate(-2, 0);
      canvas.scale(.8);
    }
    const root = Offset(-7, 0), upper = Offset(6, -6), lower = Offset(6, 6);
    stroke([upper, const Offset(-1, 0), root]);
    stroke([const Offset(-1, 0), lower]);
    final dots = Paint()..color = sheet.ink;
    canvas.drawCircle(root, 2, dots);
    canvas.drawCircle(upper, 3, dots);
    canvas.drawCircle(lower, 3, dots);
  } else {
    if (!rotatesOutline) canvas.rotate(angle);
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
  if (rating != null) _drawCornerNumber(canvas, at, unit, rating, sheet);
}

void _drawCornerNumber(
  Canvas canvas,
  Offset c,
  double u,
  int rating,
  SheetStyle sheet,
) {
  // Keep the number upright just outside the part.
  paintLettering(
    canvas,
    '$rating',
    c + Offset(u * .40, -u * .40),
    size: math.max(9.0, u * .25),
    color: sheet.ink,
  );
}

void drawSource(
  Canvas canvas,
  Offset c,
  double u,
  Source s,
  SheetStyle sheet, {
  int? rating,
}) {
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
  final outlined = sheet.outlinedParts;
  final body = outlined ? WatercolourArt.sourceOutline : WatercolourArt.source;
  const fraction = _housingFraction;
  body.paint(canvas, c, u * fraction);
  canvas.drawLine(c + d * u * (fraction / 2), tip, line);
  canvas.drawPath(
    Path()..addPolygon([
      tip - d * u * .105 + normal * u * .09,
      tip,
      tip - d * u * .105 - normal * u * .09,
    ], false),
    line,
  );
  // Paper puts the digit beside its indicator lens. The outline has room inside.
  final label = outlined
      ? c
      : c +
            (heading.x == 0 ? const Offset(1, 0) : const Offset(0, 1)) *
                u *
                .47;
  paintLettering(canvas, '${s.value}', label, size: u * .28, color: sheet.ink);
  if (rating != null) _drawCornerNumber(canvas, c, u, rating, sheet);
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
  final outlined = sheet.outlinedParts;
  if (outlined) {
    WatercolourArt.sinkOutline.paint(canvas, c, u * _housingFraction);
  } else {
    WatercolourArt.sink.paintPlate(
      canvas,
      c,
      u * _housingFraction,
      const Rect.fromLTRB(21, 119, 434, 406),
    );
  }
  final fill = Paint()..color = amber;
  final rim = Paint()
    ..color = amber
    ..strokeWidth = u * (outlined ? .018 : .014)
    ..style = PaintingStyle.stroke;
  final pitch = math.min(.245, .54 / s.wants.length) * u;
  for (var i = 0; i < s.wants.length; i++) {
    final p = c + Offset((i - (s.wants.length - 1) / 2) * pitch, 0);
    final socket = Rect.fromCenter(
      center: p,
      width: pitch * .82,
      height: u * .205,
    );
    final done = i < filled;
    if (done) canvas.drawOval(socket, fill);
    if (!done || !outlined) canvas.drawOval(socket, rim);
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
  if (sheet.outlinedParts) {
    WatercolourArt.wallOutline.paint(canvas, c, u * _housingFraction);
    return;
  }
  WatercolourArt.wall.paintPlate(
    canvas,
    c,
    u * _housingFraction,
    const Rect.fromLTRB(15, 15, 495, 491),
  );
}

void drawDataToken(
  Canvas canvas,
  Offset center,
  double unit,
  SheetStyle sheet,
) {
  final side = unit * (sheet.outlinedParts ? _housingFraction : _tokenFraction);
  if (sheet.outlinedParts) {
    WatercolourArt.tokenOutline.paint(canvas, center, side);
    return;
  }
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
        drawSource(
          canvas,
          c,
          u,
          level.sources.first,
          sheet,
          rating: level.equipmentRating(name)?.cells,
        );
      case 'Sink':
        drawSink(canvas, c, u, level.sinks.first, sheet);
      case 'Data token':
        drawDataToken(canvas, c, u, sheet);
      case 'Wall':
        drawWall(canvas, c, u, sheet);
      default:
        final part = Part.values.firstWhere((part) => part.label == name);
        drawPiece(
          canvas,
          c,
          u,
          part.initialPiece,
          sheet,
          rating: level.equipmentRating(name)?.cells,
        );
    }
  }

  @override
  bool shouldRepaint(EquipmentDrawing old) =>
      old.name != name || old.level != level || old.sheet != sheet;
}

/// Radio distances are in board cells. Both the pigment and the moving bit use
/// this speed, including diagonal hops on non-square screen cells.
abstract final class RadioTiming {
  static const lifetime = 1.2;
  static const fullRangeTravel = lifetime * .85;
  static const reducedLifetime = .35;

  static double radiusInCells(double age, int range) =>
      range * (age / fullRangeTravel).clamp(0.0, 1.0);

  static double arrival(Cell from, Cell to, int range) =>
      from.distanceTo(to) * fullRangeTravel / range;

  static double beatDuration(
    MachineBeat beat,
    int range,
    int pace,
    bool reduced,
  ) {
    var lastArrival = 0.0;
    if (!reduced) {
      for (final entry in beat.radioOrigins.entries) {
        for (final from in entry.value) {
          lastArrival = math.max(
            lastArrival,
            arrival(from, entry.key.at, range),
          );
        }
      }
    }
    return lastArrival + 1 / pace;
  }
}

class AntennaRangePulse extends StatelessWidget {
  const AntennaRangePulse({
    super.key,
    required this.level,
    required this.hits,
    required this.sheet,
    required this.time,
    required this.started,
    required this.reduced,
  });
  final MachineLevel level;
  final Set<Cell> hits;
  final SheetStyle sheet;
  final ValueNotifier<double> time;
  final double started;
  final bool reduced;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RadioWave(this));
}

class _RadioWave extends CustomPainter {
  _RadioWave(this.pulse) : super(repaint: pulse.time);
  final AntennaRangePulse pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final age = pulse.time.value - pulse.started;
    final t =
        age /
        (pulse.reduced ? RadioTiming.reducedLifetime : RadioTiming.lifetime);
    if (t >= 1) return;
    final grid = MachineGrid(size, pulse.level);
    final range = pulse.level.range;
    final radius =
        grid.tile.width *
        (pulse.reduced ? range : RadioTiming.radiusInCells(age, range));
    if (radius <= 0) return;
    final ink = pulse.sheet.stamp;
    final strength = pulse.reduced ? .6 : 1 - t * t;
    final wash = Paint()
      ..shader = RadialGradient(
        colors: [
          ink.withValues(alpha: .62 * strength),
          ink.withValues(alpha: .32 * strength),
          ink.withValues(alpha: .10 * strength),
          ink.withValues(alpha: 0),
        ],
        stops: const [0, .32, .72, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: .25 * strength);
    canvas.save();
    canvas.clipRect(
      grid
          .rect(const Cell(0, MachineLevel.firstRow))
          .expandToInclude(
            grid.rect(Cell(pulse.level.width - 1, pulse.level.lastRow)),
          ),
    );
    for (final cell in pulse.hits) {
      final center = grid.at(cell);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(1.0, grid.tile.height / grid.tile.width);
      canvas.drawCircle(Offset.zero, radius, wash);
      canvas.drawCircle(Offset.zero, radius, rim);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RadioWave old) =>
      old.pulse.reduced != pulse.reduced ||
      old.pulse.sheet != pulse.sheet ||
      old.pulse.started != pulse.started ||
      old.pulse.time != pulse.time;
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
    for (var y = 0; y <= level.lastRow; y++) {
      for (var x = 0; x < level.width; x++) {
        if (level.rows[y][x] == '#') {
          drawWall(canvas, grid.at(math.Point(x, y)), u, sheet);
        }
      }
    }
    for (final s in level.sources) {
      drawSource(
        canvas,
        grid.at(s.at),
        u,
        s,
        sheet,
        rating: level.equipmentRating('Source')?.cells,
      );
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
      if (e.key != hidden) {
        drawPiece(
          canvas,
          grid.at(e.key),
          u,
          e.value,
          sheet,
          rating: level.equipmentRating(e.value.part.label)?.cells,
          held: beat.memory[e.key],
          sideInput: beat.sideInputs[e.key],
          backDigits: e.value.part == Part.delay
              ? beat.delayedDigits(e.key)
              : beat.queueDigits(e.key, side: false),
          sideDigits: beat.queueDigits(e.key, side: true),
        );
      }
    }
    if (preview case (final cell, final piece)) {
      canvas.drawRect(
        grid.rect(cell).deflate(1),
        Paint()..color = sheet.approval.withValues(alpha: .18),
      );
      drawPiece(
        canvas,
        grid.at(cell),
        u,
        piece,
        sheet,
        rating: level.equipmentRating(piece.part.label)?.cells,
      );
    }
    if (!beat.hasDataToken) {
      drawDataToken(canvas, grid.at(level.tokenCell), u, sheet);
    } else {
      final side =
          u * (sheet.outlinedParts ? _housingFraction : _tokenFraction);
      final socket = Rect.fromCenter(
        center: grid.at(level.tokenCell),
        width: side,
        height: side,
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
  MovingBits(
    this.level,
    this.beat,
    this.sheet,
    this.time,
    this.started,
    this.duration,
    this.reduced,
  ) : super(repaint: reduced ? null : time);
  final MachineLevel level;
  final MachineBeat beat;
  final SheetStyle sheet;
  final ValueNotifier<double> time;
  final double started, duration;
  final bool reduced;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, level), u = grid.unit;
    final age = (time.value - started).clamp(0.0, duration);
    final progress = reduced ? 0.0 : age / duration;
    if (!reduced && beat.pickedUpToken) {
      final t = progress, center = grid.at(level.tokenCell);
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
      final fromSource = '>v<^'.contains(level.markAt(bit.at));
      var t = progress;
      final origins = beat.radioOrigins[bit];
      if (!reduced && origins != null) {
        var firstArrival = double.infinity;
        for (final from in origins) {
          final arrival = RadioTiming.arrival(from, bit.at, level.range);
          firstArrival = math.min(firstArrival, arrival);
          if (age >= arrival) continue;
          final start = grid.at(from), delta = grid.at(bit.at) - start;
          final crossing =
              RadioTiming.radiusInCells(age, level.range) /
              from.distanceTo(bit.at);
          final p = start + delta * crossing;
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(delta.direction);
          drawInkBit(
            canvas,
            Offset.zero,
            u * .14,
            sheet,
            value: bit.value,
            progress: crossing,
          );
          canvas.restore();
        }
        if (age < firstArrival) continue;
        t = (age - firstArrival) / (duration - firstArrival);
      }
      // The source holds a waiting bit. Its first moving frame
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
