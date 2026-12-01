import 'dart:math' as math;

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
    const diameter = 33.0;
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
  WatercolourArt.housing(piece.part).paint(canvas, Offset.zero, 40);
  // Keep the live schematic inside the glass and clear of the brass fittings.
  canvas.scale(.82);
  if (piece.part == Part.invert) {
    paintLettering(canvas, 'NOT', Offset.zero, size: 16, color: sheet.ink);
  } else if (piece.part == Part.repeater) {
    // Leave the foreground square clear where it overlaps the rear one.
    stroke([
      const Offset(-4, 3),
      const Offset(-9, 3),
      const Offset(-9, -9),
      const Offset(3, -9),
      const Offset(3, -4),
    ]);
    canvas.drawRect(const Rect.fromLTWH(-4, -4, 13, 13), line);
  } else {
    canvas.rotate(piece.direction * math.pi / 2);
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
  final tip = c + d * u * .48;
  final plate = Rect.fromCenter(center: c, width: u * .56, height: u * .60);
  canvas.save();
  canvas.clipRRect(RRect.fromRectAndRadius(plate, Radius.circular(u * .035)));
  WatercolourArt.source.paint(canvas, c, u * .60);
  canvas.restore();
  canvas.drawLine(c + d * u * .29, tip, line);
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
      c + (heading.x == 0 ? const Offset(1, 0) : const Offset(0, 1)) * u * .435;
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
  // An amber collecting ring surrounds the bit sockets, as in the prototype.
  final amber = sheet.alarmBeam;
  final face = c + Offset(0, u * .055);
  WatercolourArt.sink.paint(canvas, face, u * .94);
  final fill = Paint();
  final many = s.wants.length > 2;
  for (var i = 0; i < s.wants.length; i++) {
    final row = many ? i ~/ 2 : 0;
    final count = many ? math.min(2, s.wants.length - row * 2) : s.wants.length;
    final dx = ((many ? i % 2 : i) - (count - 1) / 2) * .265;
    final p = face + Offset(dx, many ? (row - .5) * .27 : .025) * u;
    final socket = s.wants.length == 1 ? .185 : .12;
    final done = i < filled;
    if (done) canvas.drawCircle(p, u * socket, fill..color = amber);
    canvas.drawCircle(
      p,
      u * socket,
      Paint()
        ..color = amber
        ..strokeWidth = .9
        ..style = PaintingStyle.stroke,
    );
    paintLettering(
      canvas,
      '${s.wants[i]}',
      p,
      size: u * (socket * 1.65),
      color: done ? sheet.paper : sheet.ink,
    );
  }
  final label = c - Offset(0, u * .32);
  canvas.drawRect(
    Rect.fromCenter(center: label, width: u * .25, height: u * .24),
    fill..color = sheet.paper,
  );
  paintLettering(
    canvas,
    refused ? '×' : s.label,
    label,
    size: u * .30,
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
  WatercolourArt.wall.paint(canvas, c, u);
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
        drawDataToken(canvas, c, u * .72, sheet);
      case 'Wall':
        drawWall(canvas, c, u * .75, sheet);
      default:
        final part = Part.values.firstWhere((part) => part.label == name);
        drawPiece(canvas, c, u, (part: part, direction: 0), sheet);
    }
  }

  @override
  bool shouldRepaint(EquipmentDrawing old) =>
      old.name != name || old.level != level || old.sheet != sheet;
}

class MachineDrawing extends CustomPainter {
  MachineDrawing({
    required this.level,
    required this.parts,
    required this.beat,
    required this.route,
    required this.sheet,
    required this.preview,
    required this.hidden,
    required this.antenna,
  });
  final MachineLevel level;
  final Layout parts;
  final MachineBeat beat;
  final Map<Cell, int> route;
  final SheetStyle sheet;
  final (Cell, Piece)? preview;
  final Cell? hidden, antenna;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = MachineGrid(size, level), u = grid.unit;
    if (u <= 0) return;
    final fill = Paint();
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        final cell = math.Point(x, y),
            rect = grid.rect(cell),
            center = rect.center;
        if (route.containsKey(cell)) {
          canvas.drawCircle(center, u * .044, fill..color = sheet.faint);
        }
        if (level.rows[y][x] == '#') {
          drawWall(canvas, center, u, sheet);
        }
      }
    }
    final aerials = parts.entries
        .where((e) => e.value.part == Part.antenna)
        .map((e) => e.key)
        .toList();
    final linkInk = Paint()
      ..color = sheet.stamp.withValues(alpha: .55)
      ..strokeWidth = 1.4;
    for (final (i, a) in aerials.indexed) {
      for (final b in aerials.skip(i + 1)) {
        if (a.distanceTo(b) <= level.range) {
          canvas.drawLine(grid.at(a), grid.at(b), linkInk);
        }
      }
    }
    final ranged = parts[antenna]?.part == Part.antenna
        ? antenna
        : aerials.singleOrNull;
    if (ranged != null) {
      canvas.save();
      canvas.clipRect(
        grid
            .rect(const math.Point(0, 0))
            .expandToInclude(
              grid.rect(math.Point(level.width - 1, level.height - 1)),
            ),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: grid.at(ranged),
          width: 2 * level.range * grid.tile.width,
          height: 2 * level.range * grid.tile.height,
        ),
        Paint()
          ..color = sheet.stamp.withValues(alpha: .38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.restore();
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
      drawDataToken(canvas, grid.at(level.tokenCell), u * .40, sheet);
    } else {
      final socket = Rect.fromCenter(
        center: grid.at(level.tokenCell),
        width: u * .40,
        height: u * .40,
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
      antenna != old.antenna ||
      sheet != old.sheet;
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
    final fill = Paint();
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
      // Emit from the output terminal so the source value stays legible.
      final offset = '>v<^'.contains(level.rows[bit.at.y][bit.at.x])
          ? .61
          : 0.0;
      final start =
          grid.at(bit.at) + Offset(h.x.toDouble(), h.y.toDouble()) * u * offset;
      final p = Offset.lerp(
        start,
        grid.at(bit.at + h),
        reduced ? 0 : fraction.value,
      )!;
      final fade = level.reach > 0
          ? (bit.life / level.reach).clamp(.4, 1)
          : 1.0;
      final radius = u * .12 * fade;
      canvas.drawCircle(p, radius + 1.5, fill..color = sheet.paper);
      canvas.drawCircle(
        p,
        radius,
        fill..color = bit.value == 1 ? sheet.beam : sheet.ink,
      );
      if (bit.value == 0) {
        canvas.drawCircle(p, radius * .55, fill..color = sheet.paper);
      }
    }
  }

  @override
  bool shouldRepaint(MovingBits old) =>
      beat != old.beat ||
      level != old.level ||
      sheet != old.sheet ||
      reduced != old.reduced;
}
