import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'machine.dart';
import 'sheet_style.dart';

class MachineGrid {
  MachineGrid(Size size, MachineLevel level)
    : unit = math.min(
        (size.width - 26) / level.width,
        (size.height - 64) / level.height,
      ),
      center = size.center(const Offset(0, 16)),
      width = level.width,
      height = level.height;
  final double unit;
  final int width, height;
  final Offset center;
  Offset get origin => center - Offset(width * unit, height * unit) / 2;
  Cell cell(Offset p) => math.Point(
    ((p.dx - origin.dx) / unit).floor(),
    ((p.dy - origin.dy) / unit).floor(),
  );
  Offset at(Cell c) => origin + Offset(c.x + .5, c.y + .5) * unit;
  Rect rect(Cell c) =>
      Rect.fromCenter(center: at(c), width: unit, height: unit);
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
    final stroke = Paint()
      ..color = sheet.grid
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85;
    final fill = Paint()..style = PaintingStyle.fill;
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        final cell = math.Point(x, y),
            rect = grid.rect(cell),
            center = rect.center;
        canvas.drawRect(rect, stroke);
        if (y == level.height - 1) {
          paintLettering(
            canvas,
            '${x + 1}',
            Offset(center.dx, rect.bottom + 8),
            size: 10,
            color: sheet.faint,
          );
        }
        if (x == 0) {
          paintLettering(
            canvas,
            String.fromCharCode(65 + y),
            Offset(rect.left - 8, center.dy),
            size: 10,
            color: sheet.faint,
          );
        }
        if (route.containsKey(cell)) {
          canvas.drawCircle(center, u * .044, fill..color = sheet.faint);
        }
        if (level.rows[y][x] == '#') {
          final face = rect.deflate(u * .05);
          canvas.drawRect(face, fill..color = sheet.ink);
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
      }
    }
    final occupiedStar = parts.containsKey(level.star);
    final star =
        grid.at(level.star) +
        (occupiedStar ? Offset(u * .36, -u * .36) : Offset.zero);
    final shape = Path();
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 - math.pi / 2,
          r = u * (occupiedStar ? .46 : 1) * (i.isEven ? .30 : .135);
      final p = star + Offset(math.cos(a), math.sin(a)) * r;
      if (i == 0) {
        shape.moveTo(p.dx, p.dy);
      } else {
        shape.lineTo(p.dx, p.dy);
      }
    }
    shape.close();
    canvas.drawPath(shape, fill..color = beat.star ? sheet.stamp : sheet.paper);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = sheet.stamp,
    );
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
      canvas.drawCircle(
        grid.at(ranged),
        level.range * u,
        Paint()
          ..color = sheet.stamp.withValues(alpha: .38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.restore();
    }
    for (final s in level.sources) {
      final c = grid.at(s.at);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          grid.rect(s.at).deflate(u * .055),
          Radius.circular(u * .10),
        ),
        fill..color = sheet.ink,
      );
      final dir = headings[s.direction];
      final d = Offset(dir.x.toDouble(), dir.y.toDouble()),
          cross = Offset(-d.dy, d.dx);
      canvas.drawPath(
        Path()..addPolygon([
          c + d * u * .43,
          c + d * u * .25 + cross * u * .12,
          c + d * u * .25 - cross * u * .12,
        ], true),
        fill..color = sheet.paper,
      );
      paintLettering(
        canvas,
        '${s.value}',
        c,
        size: u * .44,
        color: sheet.paper,
      );
    }
    for (final (i, s) in level.sinks.indexed) {
      final c = grid.at(s.at), face = grid.rect(s.at).deflate(u * .055);
      canvas.drawRect(face, fill..color = sheet.ink);
      final refused = beat.refused.contains(s.at);
      paintLettering(
        canvas,
        refused ? '×' : s.label,
        c - Offset(0, u * .13),
        size: u * .36,
        color: sheet.paper,
      );
      final w = math.min(u * .28, u * .76 / s.wants.length);
      for (var j = 0; j < s.wants.length; j++) {
        final p = c + Offset((j - (s.wants.length - 1) / 2) * w, u * .19);
        final slot = Rect.fromCenter(
              center: p,
              width: w * .90,
              height: u * .26,
            ),
            done = j < beat.fills[i];
        if (done) canvas.drawRect(slot, fill..color = sheet.paper);
        canvas.drawRect(
          slot,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = sheet.paper
            ..strokeWidth = 1,
        );
        paintLettering(
          canvas,
          '${s.wants[j]}',
          p,
          size: u * .225,
          color: done ? sheet.ink : sheet.paper,
        );
      }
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
    for (final bit in beat.bits) {
      final h = headings[bit.direction],
          p =
              grid.at(bit.at) +
              Offset(h.x.toDouble(), h.y.toDouble()) *
                  u *
                  (reduced ? 0 : fraction.value);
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
