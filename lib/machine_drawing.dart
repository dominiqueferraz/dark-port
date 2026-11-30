import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'machine.dart';
import 'sheet_style.dart';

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
  final paper = Paint()..color = sheet.paper;
  void stroke(List<Offset> points) =>
      canvas.drawPath(Path()..addPolygon(points, false), line);
  final face = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-13, -13, 26, 26),
    const Radius.circular(3),
  );
  canvas.drawRRect(face, paper);
  canvas.drawRRect(face, line);
  if (piece.part == Part.mirror) {
    canvas.rotate(piece.direction * math.pi / 2);
    stroke([const Offset(-10, 10), const Offset(10, -10)]);
    stroke([const Offset(-8, 11), const Offset(11, -8)]);
  } else if (piece.part == Part.repeater || piece.part == Part.invert) {
    paintLettering(
      canvas,
      piece.part == Part.invert ? '¬' : 'R',
      Offset.zero,
      size: 22,
      color: sheet.ink,
    );
  } else {
    canvas.rotate(piece.direction * math.pi / 2);
    stroke([const Offset(-8, 0), const Offset(8, 0)]);
    stroke([const Offset(4, -4), const Offset(8, 0), const Offset(4, 4)]);
    if (piece.part == Part.copy) {
      // The incoming bit continues straight across this axis from either side.
      stroke([const Offset(-4, -10), const Offset(-4, 10)]);
      canvas.drawCircle(const Offset(-4, 0), 2.4, Paint()..color = sheet.ink);
    }
    if (piece.part == Part.antenna) {
      for (final radius in [6.0, 10.0]) {
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(-5, 0), radius: radius),
          2.45,
          1.38,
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
  final fill = Paint();
  final heading = headings[s.direction];
  final d = Offset(heading.x.toDouble(), heading.y.toDouble()),
      normal = Offset(-d.dy, d.dx);
  final tip = c + d * u * .47;
  canvas.drawCircle(c, u * .25, fill..color = sheet.paper);
  canvas.drawCircle(c, u * .25, line);
  canvas.drawLine(c + d * u * .25, tip, line);
  canvas.drawPath(
    Path()..addPolygon([
      tip - d * u * .105 + normal * u * .09,
      tip,
      tip - d * u * .105 - normal * u * .09,
    ], false),
    line,
  );
  paintLettering(canvas, '${s.value}', c, size: u * .35, color: sheet.ink);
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
  final radius = u * .36;
  final edge = Paint()
    ..color = amber
    ..style = PaintingStyle.stroke
    ..strokeWidth = (u * .035).clamp(1.2, 2.1);
  final fill = Paint()
    ..color = Color.alphaBlend(amber.withValues(alpha: .12), sheet.paper);
  canvas.drawCircle(face, radius, fill);
  canvas.drawCircle(face, radius, edge);
  canvas.drawCircle(
    face,
    radius * .87,
    Paint()
      ..color = amber.withValues(alpha: .4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7,
  );
  final many = s.wants.length > 2;
  for (var i = 0; i < s.wants.length; i++) {
    final row = many ? i ~/ 2 : 0;
    final count = many ? math.min(2, s.wants.length - row * 2) : s.wants.length;
    final dx = ((many ? i % 2 : i) - (count - 1) / 2) * .265;
    final p = face + Offset(dx, many ? (row - .5) * .27 : .025) * u;
    final socket = s.wants.length == 1 ? .185 : .12;
    final done = i < filled;
    canvas.drawCircle(p, u * socket, fill..color = done ? amber : sheet.paper);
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
  final face = Rect.fromCenter(center: c, width: u * .9, height: u * .9);
  canvas.drawRect(face, Paint()..color = sheet.ink);
  canvas.save();
  canvas.clipRect(face);
  for (double i = -u; i < u; i += u * .21) {
    canvas.drawLine(
      face.bottomLeft + Offset(i, 0),
      face.topLeft + Offset(i + u, 0),
      Paint()..color = sheet.paper,
    );
  }
  canvas.restore();
}

// A clipped corner and punched bit pattern identify a pocket-sized data card.
void drawDataToken(
  Canvas canvas,
  Offset center,
  double width,
  SheetStyle sheet,
) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(-.14);
  canvas.scale(width / 30);
  final card = Path()
    ..addPolygon(const [
      Offset(-15, -10),
      Offset(9, -10),
      Offset(15, -4),
      Offset(15, 10),
      Offset(-15, 10),
    ], true);
  canvas.drawPath(card, Paint()..color = sheet.approval);
  final punch = Paint()..color = sheet.paper;
  // The feed stripe and staggered rectangular punches remain legible
  // on the miniature card shown beside a placed part.
  canvas.drawRect(const Rect.fromLTWH(-11, -6, 1.2, 12), punch);
  for (final slot in const [
    Rect.fromLTWH(-6, -5, 3.5, 6),
    Rect.fromLTWH(0, 0, 3.5, 6),
    Rect.fromLTWH(6, -5, 3.5, 6),
  ]) {
    canvas.drawRect(slot, punch);
  }
  canvas.restore();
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
        final part = level.stock.keys.firstWhere((part) => part.label == name);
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
      final cell = level.tokenCell;
      final occupied =
          preview?.$1 == cell || (parts.containsKey(cell) && hidden != cell);
      final center =
          grid.at(cell) + (occupied ? Offset(u * .34, -u * .34) : Offset.zero);
      drawDataToken(canvas, center, u * (occupied ? .37 : .62), sheet);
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
