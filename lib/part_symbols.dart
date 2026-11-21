import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'assembly.dart';
import 'drafting_theme.dart' show draftingLettering, paintLettering;
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_data.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'workbench_part_mark.dart';

part 'brass_symbols.dart';
part 'harbor_workshop_symbols.dart';

extension WorkbenchIconSymbol on WorkbenchIcon {
  IconData get symbol => switch (this) {
    WorkbenchIcon.bolt => Icons.bolt,
    WorkbenchIcon.prism => Icons.change_history,
    WorkbenchIcon.compass => Icons.explore_outlined,
    WorkbenchIcon.spark => Icons.auto_awesome,
    WorkbenchIcon.shield => Icons.shield_outlined,
    WorkbenchIcon.gear => Icons.settings_outlined,
  };
}

/// One optic as the drawing needs to show it.
class OpticGlyph {
  const OpticGlyph({
    required this.center,
    required this.radius,
    required this.kind,
    required this.turned,
    required this.fixed,
    this.opacity = 1,
    this.fitted = false,
    this.mark,
    this.axialMirror = false,
    this.projectedFace,
    this.power = 0,
    this.artwork,
  });

  final Offset center;
  final double radius;
  final OpticKind kind;
  final bool turned;
  final bool fixed;
  final double opacity;
  final bool fitted;
  final WorkbenchIcon? mark;
  final bool axialMirror;

  /// Half the reflecting face as projected on the board.
  final Offset? projectedFace;
  final double power;
  final ui.Image? artwork;

  /// Half the reflecting face, from the centre toward one end.
  Offset get face =>
      projectedFace ??
      (axialMirror
          ? (turned ? Offset(0, radius * .87) : Offset(radius * .87, 0))
          : Offset(radius * .62, radius * (turned ? .62 : -.62)));

  Offset get acrossFace => Offset(-face.dy, face.dx) / face.distance;
}

/// A set of signs for the parts on a drawing. Every set draws the same
/// parts from the same information, so sets can be swapped freely.
///
/// Endpoint symbols are drawn in a square box with the beam travelling
/// along +x: a source sends it out of the +x side, and a receiver takes it
/// in from the -x side with its back wall at +0.22 of the box and its
/// target at +0.07.
abstract class PartSymbols {
  const PartSymbols();

  /// Ink extents, in symbol-size units from the centre, before rotation.
  /// Encloses the endpoint housings in every symbol set.
  static const sourceInk = Rect.fromLTRB(-.32, -.20, .20, .20);
  static const receiverInk = Rect.fromLTRB(-.24, -.28, .22, .28);

  String get id;
  String get name;

  /// One line on what sets these signs apart.
  String get description;

  void paintOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    if (optic.kind == OpticKind.inverter) {
      _paintInverter(canvas, optic, style, this);
      return;
    }
    if (optic.kind == OpticKind.repeater) {
      final center = optic.center;
      final radius = optic.radius;
      final (rounding, face, rim) = _dataHousing(style, this);
      final casing = RRect.fromRectAndRadius(
        Rect.fromCircle(center: center, radius: radius),
        Radius.circular(radius * rounding),
      );
      final ink = _faded(
        this == PartSymbols.pictogram ? style.paper : rim,
        optic.opacity,
      );
      canvas.drawRRect(casing, _fill(_faded(face, optic.opacity)));
      canvas.drawRRect(casing, _stroke(_faded(rim, optic.opacity), 1.2));
      final input = optic.turned ? const Offset(0, 1) : const Offset(-1, 0);
      final branch = optic.turned ? const Offset(-1, 0) : const Offset(0, -1);
      for (final heading in [input, -input, branch]) {
        canvas.drawLine(
          center + heading * radius * .72,
          center + heading * radius * 1.25,
          _stroke(ink, 1.15),
        );
      }
      paintLettering(canvas, 'R', center, color: ink, size: radius * 1.1);
      return;
    }
    if (optic.kind != OpticKind.workbenchSplitter) {
      _paintStockOptic(canvas, optic, style);
      return;
    }
    final c = optic.center;
    final r = optic.radius;
    final ink = _faded(style.ink, optic.opacity);
    final housing = Path()
      ..addPolygon([
        c + Offset(0, -r),
        c + Offset(r, 0),
        c + Offset(0, r),
        c + Offset(-r, 0),
      ], true);
    final illustrated = switch (this) {
      HarborWorkshopSymbols workshop => workshop._paintSprite(
        canvas,
        _WorkshopSprite.opticalCase,
        c,
        r * 2.45,
        opacity: optic.opacity,
      ),
      _ => false,
    };
    if (!illustrated) {
      _fillHousing(canvas, housing, style);
      if (this == glass) {
        GlassSymbols.paintPower(
          canvas,
          housing.getBounds(),
          optic.power,
          opacity: optic.opacity,
        );
      }
      canvas.drawPath(housing, _stroke(ink, 1.3));
    }
    _paintCaseMark(canvas, optic, ink);
    if (optic.fixed) {
      _paintBoltPair(canvas, c, Offset(0, r * .73), r * .11, ink, style.paper);
    }
  }

  void _paintCaseMark(Canvas canvas, OpticGlyph optic, Color ink) {
    final c = optic.center;
    final r = optic.radius;
    if (optic.mark case final mark?) {
      final symbol = mark.symbol;
      final glyph = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(symbol.codePoint),
          style: TextStyle(
            color: ink,
            fontSize: r * 1.25,
            fontFamily: symbol.fontFamily,
            package: symbol.fontPackage,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      glyph.paint(canvas, c - Offset(glyph.width / 2, glyph.height / 2));
      glyph.dispose();
    } else if (optic.fitted) {
      canvas.drawCircle(c, r * .36, _fill(ink));
    } else {
      canvas.drawCircle(c, r * .36, _stroke(ink, .9));
    }
  }

  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style);
  void paintSource(Canvas canvas, Size size, SheetStyle style);
  void paintReceiver(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
    required bool alarm,
  }) {
    if (!alarm) {
      _paintLatch(canvas, size, style, lit: lit);
      return;
    }
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    // The triangle points toward the incoming beam. Its back and target
    // align with the other wall receivers.
    final housing = Path()
      ..addPolygon([
        c + Offset(-s * .24, 0),
        c + Offset(s * .22, -s * .28),
        c + Offset(s * .22, s * .28),
      ], true);
    final filled = this == pictogram;
    if (filled) {
      canvas.drawPath(housing, _fill(style.ink));
    } else {
      _fillHousing(canvas, housing, style);
    }
    canvas.drawPath(housing, _stroke(style.ink, 1.3));
    final target = c + Offset(s * .07, 0);
    if (filled) {
      canvas.drawCircle(target, s * .12, _fill(style.paper));
    }
    _target(canvas, target, s * .08, style, lit, style.alarmBeam);
  }

  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  });

  /// Draws the mounting plate for a wired part and returns its marking color.
  /// The caller draws jacks in board coordinates so they stay aligned with
  /// the cables and touch targets across all symbol sets.
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  });

  void _fillHousing(
    Canvas canvas,
    Path housing,
    SheetStyle style, {
    double opacity = 1,
  }) => canvas.drawPath(housing, _fill(_faded(style.paper, opacity)));

  static const drafting = DraftingSymbols();
  static const schematic = SchematicSymbols();
  static const pictogram = PictogramSymbols();
  static const glass = GlassSymbols();
  static const survey = SurveySymbols();
  static const harborWorkshop = HarborWorkshopSymbols();
  static const brass = BrassSymbols();
  static const standard = [drafting, schematic, pictogram];
  static const all = [...standard, glass, survey, harborWorkshop, brass];
  static const fallback = drafting;

  static PartSymbols standardById(String? id) => standard.firstWhere(
    (symbols) => symbols.id == id,
    orElse: () => fallback,
  );
}

/// An optical symbol drawn with the current sheet and symbol choices.
class ConverterSymbol extends StatelessWidget {
  const ConverterSymbol({
    super.key,
    this.input = const Offset(1, 0),
    this.output = const Offset(1, 0),
    this.transmitting = false,
    this.fixed = false,
    this.showTravelRing = false,
    this.power = 0,
  });

  final Offset input;
  final Offset output;
  final bool transmitting;
  final bool fixed;
  final bool showTravelRing;
  final double power;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final symbols = context.symbols;
    Widget draw(double power, [ui.Image? artwork]) => CustomPaint(
      painter: _ConverterDrawing(this, sheet, symbols, power, artwork),
    );
    return symbols == PartSymbols.brass
        ? BrassArtwork(
            atlas: BrassAtlas.fittings,
            builder: (image) => draw(power, image),
          )
        : GlassSymbols.animatePower(context, power, draw);
  }
}

class _ConverterDrawing extends CustomPainter {
  const _ConverterDrawing(
    this.part,
    this.sheet,
    this.symbols,
    this.power,
    this.artwork,
  );

  final ConverterSymbol part;
  final SheetStyle sheet;
  final PartSymbols symbols;
  final double power;
  final ui.Image? artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .23;
    final ink = Paint()
      ..color = part.transmitting ? sheet.beam : sheet.ink
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final input = part.input;
    final output = part.output;
    final cross = Offset(-input.dy, input.dx);
    final body = Rect.fromCircle(center: center, radius: radius);
    final illustrated = switch (symbols) {
      HarborWorkshopSymbols workshop => workshop._paintSprite(
        canvas,
        _WorkshopSprite.converter,
        center,
        radius * 2.5,
      ),
      _ => false,
    };
    if (artwork case final image?) {
      BrassSymbols.paintConverter(canvas, image, body, live: part.transmitting);
    } else if (!illustrated) {
      symbols._fillHousing(canvas, Path()..addOval(body), sheet);
      if (symbols == PartSymbols.glass) {
        GlassSymbols.paintPower(canvas, body, power);
      }
      canvas.drawCircle(center, radius, ink);
    }
    final aperture = center - input * radius;
    canvas.drawLine(
      aperture - cross * radius * .65,
      aperture + cross * radius * .65,
      ink,
    );
    canvas.drawLine(aperture - input * radius * .6, aperture, ink);
    canvas.drawCircle(center, radius * .16, Paint()..color = ink.color);
    for (final scale in [.9, 1.36]) {
      canvas.drawArc(
        Rect.fromCircle(
          center: center + output * radius * .4,
          radius: radius * scale,
        ),
        output.direction - .60,
        1.2,
        false,
        ink,
      );
    }
    if (part.fixed) {
      _paintBoltPair(
        canvas,
        center,
        cross * (radius * .6),
        radius * .16,
        ink.color,
        sheet.paper,
      );
    } else if (part.showTravelRing && sheet.showsDraftingNotes) {
      ink.color = sheet.faint;
      for (var i = 0; i < 12; i++) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius * 1.95),
          i * math.pi / 6,
          .21,
          false,
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ConverterDrawing oldDelegate) =>
      part.input != oldDelegate.part.input ||
      part.output != oldDelegate.part.output ||
      part.transmitting != oldDelegate.part.transmitting ||
      part.fixed != oldDelegate.part.fixed ||
      part.showTravelRing != oldDelegate.part.showTravelRing ||
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols ||
      artwork != oldDelegate.artwork ||
      power != oldDelegate.power;
}

class OpticalRegisterSymbol extends StatelessWidget {
  const OpticalRegisterSymbol({
    super.key,
    this.powered = false,
    this.ready = false,
    this.inputBit,
  });

  final bool powered;
  final bool ready;
  final OpticalBit? inputBit;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RegisterHousing(
      context.sheet,
      context.symbols,
      powered,
      ready,
      inputBit,
    ),
  );
}

class _RegisterHousing extends CustomPainter {
  const _RegisterHousing(
    this.sheet,
    this.symbols,
    this.powered,
    this.ready,
    this.inputBit,
  );

  final SheetStyle sheet;
  final PartSymbols symbols;
  final bool powered;
  final bool ready;
  final OpticalBit? inputBit;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = (Offset.zero & size).deflate(.8);
    final edge = shell.shortestSide;
    final center = shell.center;
    final (rounding, face, rim) = _dataHousing(sheet, symbols);
    final casing = RRect.fromRectAndRadius(
      shell,
      Radius.circular(rounding * edge),
    );
    canvas.drawRRect(casing, Paint()..color = face);
    if (symbols == PartSymbols.glass && powered) {
      canvas.save();
      canvas.clipRRect(casing);
      GlassSymbols.paintPower(canvas, shell, 70);
      canvas.restore();
    }
    canvas.drawRRect(casing, _stroke(rim, 1.25));

    final mark = symbols == PartSymbols.pictogram ? sheet.paper : rim;
    final send = Path()
      ..addPolygon([
        center + Offset(-edge * .13, -edge * .19),
        center + Offset(edge * .2, 0),
        center + Offset(-edge * .13, edge * .19),
      ], true);
    canvas.drawPath(send, ready ? (Paint()..color = mark) : _stroke(mark, 1));

    final lamp = Offset(center.dx, shell.top + edge * .17);
    final lampColor = symbols == PartSymbols.pictogram
        ? sheet.paper
        : sheet.beam;
    canvas.drawCircle(
      lamp,
      edge * .075,
      powered ? (Paint()..color = lampColor) : _stroke(mark, 1),
    );

    _paintDataIndicator(
      canvas,
      Offset(shell.left + edge * .19, center.dy),
      edge * .09,
      switch (inputBit) {
        null => MatcherState.waiting,
        OpticalBit.conflict => MatcherState.conflict,
        _ => MatcherState.accepted,
      },
      face: face,
      rim: mark,
      accepted: mark,
      rejected: mark,
    );

    final inset = edge * .16;
    if (symbols == PartSymbols.brass || symbols is HarborWorkshopSymbols) {
      _paintBoltPair(
        canvas,
        center + Offset(0, edge * .30),
        Offset(shell.width / 2 - inset, 0),
        edge * .068,
        rim,
        face,
      );
      canvas.drawLine(
        shell.bottomLeft + Offset(inset, -inset),
        shell.bottomRight - Offset(inset, inset),
        _stroke(rim.withValues(alpha: .5), 1),
      );
    } else if (symbols == PartSymbols.schematic ||
        symbols == PartSymbols.drafting) {
      for (final y in [center.dy - inset, center.dy + inset]) {
        canvas.drawLine(
          Offset(shell.left, y),
          Offset(shell.left + inset, y),
          _stroke(rim, 1),
        );
        canvas.drawLine(
          Offset(shell.right - inset, y),
          Offset(shell.right, y),
          _stroke(rim, 1),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RegisterHousing oldDelegate) =>
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols ||
      powered != oldDelegate.powered ||
      ready != oldDelegate.ready ||
      inputBit != oldDelegate.inputBit;
}

(double, Color, Color) _dataHousing(SheetStyle sheet, PartSymbols symbols) =>
    switch (symbols) {
      SchematicSymbols() => (0.0, sheet.paper, sheet.ink),
      PictogramSymbols() => (.25, sheet.ink, sheet.ink),
      GlassSymbols() => (.2, const Color(0xff152b37), const Color(0xff92bdcc)),
      SurveySymbols() => (.08, const Color(0xff162e46), sheet.ink),
      HarborWorkshopSymbols() => (
        .14,
        const Color(0xff3e535a),
        const Color(0xffbdd1ca),
      ),
      BrassSymbols() => (.32, const Color(0xff3a2a1e), const Color(0xffd1a16b)),
      _ => (.08, sheet.paper, sheet.ink),
    };

void _paintInverter(
  Canvas canvas,
  OpticGlyph optic,
  SheetStyle sheet,
  PartSymbols symbols,
) {
  final r = optic.radius;
  final c = optic.center;
  final (rounding, face, rim) = _dataHousing(sheet, symbols);
  final ink = _faded(
    symbols == PartSymbols.pictogram ? sheet.paper : rim,
    optic.opacity,
  );
  final box = Rect.fromCenter(
    center: c,
    width: r * (optic.turned ? 1.30 : 1.53),
    height: r * (optic.turned ? 1.53 : 1.30),
  );
  final housing = RRect.fromRectAndRadius(box, Radius.circular(r * rounding));
  canvas.drawRRect(housing, _fill(_faded(face, optic.opacity)));
  if (symbols == PartSymbols.glass) {
    GlassSymbols.paintPower(canvas, box, optic.power, opacity: optic.opacity);
  }
  canvas.drawRRect(housing, _stroke(_faded(rim, optic.opacity), 1.2));
  final axis = optic.turned ? const Offset(0, 1) : const Offset(1, 0);
  for (final side in [-1, 1]) {
    final port = axis * (side * r);
    canvas.drawLine(c + port * .65, c + port, _stroke(ink, 1.6));
  }
  paintLettering(canvas, 'NOT', c, size: (r * .85).clamp(6, 11), color: ink);
  if (optic.fixed) {
    final offAxis = Offset(-axis.dy, axis.dx) * r * .51;
    _paintBoltPair(canvas, c, offAxis, r * .09, ink, face);
  }
}

class OpticalWordMatcherSymbol extends StatelessWidget {
  const OpticalWordMatcherSymbol({
    super.key,
    this.inputs = const [null, null, null, null],
    this.target = const OpticalWord(5),
    this.laneOffsets,
  });

  final List<OpticalPayload?> inputs;
  final OpticalWord target;
  final List<double>? laneOffsets;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WordMatcherHousing(this, context.sheet, context.symbols),
  );
}

class _WordMatcherHousing extends CustomPainter {
  const _WordMatcherHousing(this.part, this.sheet, this.symbols);

  final OpticalWordMatcherSymbol part;
  final SheetStyle sheet;
  final PartSymbols symbols;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = (Offset.zero & size).deflate(.8);
    final (rounding, face, rim) = _dataHousing(sheet, symbols);
    final caseMark = symbols == PartSymbols.pictogram ? sheet.paper : rim;
    final housing = RRect.fromRectAndRadius(
      shell,
      Radius.circular(shell.shortestSide * rounding * .6),
    );
    canvas.drawRRect(housing, _fill(face));
    canvas.drawRRect(housing, _stroke(rim, 1.25));
    final detailed = part.laneOffsets != null;
    final radius = detailed ? 3.4 : 1.2;
    final laneX = shell.left + (detailed ? 6.5 : shell.width * .25);
    for (final (index, input) in part.inputs.indexed) {
      final y = part.laneOffsets?[index] ?? size.height * (.2 + .2 * index);
      final expected = part.target.bitAt(index);
      _paintDataIndicator(
        canvas,
        Offset(laneX, y),
        radius,
        MatcherState.forValue(input, expected),
        face: face,
        rim: caseMark,
        accepted: sheet.approval,
        rejected: sheet.beam,
      );
      final digit = expected == OpticalBit.one ? '1' : '0';
      paintLettering(
        canvas,
        detailed ? 'b${3 - index}  $digit' : digit,
        Offset(shell.left + shell.width * .62, y),
        color: caseMark,
        size: detailed ? 9 : 4,
      );
    }
    if (part.laneOffsets case final lanes?) {
      final display = Rect.fromCenter(
        center: Offset(shell.center.dx, (lanes[2] + lanes[3]) / 2),
        width: shell.width - 5,
        height: 15,
      );
      final inset = RRect.fromRectAndRadius(display, const Radius.circular(2));
      canvas.drawRRect(inset, _stroke(caseMark.withValues(alpha: .6), .8));
      paintLettering(
        canvas,
        OpticalWord.reading(part.inputs),
        display.center,
        color: caseMark,
        size: ((display.width - 3) * .30).clamp(7, 11),
      );
    }
  }

  @override
  bool shouldRepaint(_WordMatcherHousing oldDelegate) =>
      part != oldDelegate.part ||
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols;
}

class OpticalUnpackerSymbol extends StatelessWidget {
  const OpticalUnpackerSymbol({
    super.key,
    this.outputs = const [null, null, null, null],
    this.inlet,
    this.outlets = const [],
  });

  final List<OpticalPayload?> outputs;
  final Offset? inlet;
  final List<({Offset port, Offset outward})> outlets;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _UnpackerHousing(context.sheet, context.symbols, this),
  );
}

class OpticalGateSymbol extends StatelessWidget {
  const OpticalGateSymbol(
    this.logic, {
    super.key,
    this.readings,
    this.ports = const [],
  });

  final OpticalLogic logic;
  final String? readings;
  final List<Offset> ports;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _OpticalGateHousing(context.sheet, context.symbols, this),
  );
}

class OpticalSelectorSymbol extends StatelessWidget {
  const OpticalSelectorSymbol({
    super.key,
    required this.routeB,
    this.input,
    this.a,
    this.b,
  });

  final bool routeB;
  final Offset? input;
  final Offset? a;
  final Offset? b;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _OpticalSelectorHousing(context.sheet, context.symbols, this),
  );
}

class _OpticalSelectorHousing extends CustomPainter {
  const _OpticalSelectorHousing(this.sheet, this.symbols, this.part);

  final SheetStyle sheet;
  final PartSymbols symbols;
  final OpticalSelectorSymbol part;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = (Offset.zero & size).deflate(.8);
    final (rounding, face, rim) = _dataHousing(sheet, symbols);
    final ink = symbols == PartSymbols.pictogram ? sheet.paper : rim;
    final housing = RRect.fromRectAndRadius(
      shell,
      Radius.circular(rounding * shell.shortestSide),
    );
    canvas.drawRRect(housing, _fill(face));
    canvas.drawRRect(housing, _stroke(rim, 1.25));
    final input = part.input ?? shell.centerLeft;
    final a = part.a ?? Offset(shell.right, shell.top + shell.height * .25);
    final b = part.b ?? Offset(shell.right, shell.bottom - shell.height * .25);
    final pivot = Offset(shell.center.dx, input.dy);
    canvas.drawLine(input, pivot, _stroke(ink, 1.4));
    for (final (port, label, selected) in [
      (a, 'A', !part.routeB),
      (b, 'B', part.routeB),
    ]) {
      canvas.drawCircle(port, 2, _stroke(ink, 1));
      if (selected) canvas.drawLine(pivot, port, _stroke(ink, 1.6));
      if (part.input != null) {
        paintLettering(
          canvas,
          label,
          port - const Offset(8, 6),
          size: 9,
          color: ink,
        );
      }
    }
    canvas.drawCircle(pivot, 2, _fill(ink));
  }

  @override
  bool shouldRepaint(_OpticalSelectorHousing oldDelegate) =>
      part != oldDelegate.part ||
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols;
}

class _OpticalGateHousing extends CustomPainter {
  const _OpticalGateHousing(this.sheet, this.symbols, this.part);

  final SheetStyle sheet;
  final PartSymbols symbols;
  final OpticalGateSymbol part;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = (Offset.zero & size).deflate(.8);
    final (rounding, face, rim) = _dataHousing(sheet, symbols);
    final ink = symbols == PartSymbols.pictogram ? sheet.paper : rim;
    final housing = RRect.fromRectAndRadius(
      shell,
      Radius.circular(rounding * shell.shortestSide),
    );
    canvas.drawRRect(housing, _fill(face));
    canvas.drawRRect(housing, _stroke(rim, 1.25));
    final detail = part.readings;
    paintLettering(
      canvas,
      part.logic.label,
      shell.center + Offset(0, detail == null ? 0 : -5),
      color: ink,
      size: (shell.shortestSide * .34).clamp(5, 12),
    );
    if (detail != null) {
      paintLettering(
        canvas,
        detail,
        shell.center + const Offset(0, 6),
        color: ink,
        size: (shell.width * .19).clamp(6, 10),
      );
    }
    for (final (index, port) in part.ports.indexed) {
      canvas.drawCircle(port, 2.5, _fill(face));
      canvas.drawCircle(port, 2.5, _stroke(rim, 1));
      if (index < 2) {
        final inward = (shell.center - port) / (shell.center - port).distance;
        paintLettering(
          canvas,
          index == 0 ? 'A' : 'B',
          port + inward * 9,
          color: ink,
          size: 7,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_OpticalGateHousing oldDelegate) =>
      part != oldDelegate.part ||
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols;
}

class _UnpackerHousing extends CustomPainter {
  const _UnpackerHousing(this.sheet, this.symbols, this.part);

  final SheetStyle sheet;
  final PartSymbols symbols;
  final OpticalUnpackerSymbol part;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = (Offset.zero & size).deflate(.8);
    final (rounding, face, rim) = _dataHousing(sheet, symbols);
    final ink = symbols == PartSymbols.pictogram ? sheet.paper : rim;
    final casing = RRect.fromRectAndRadius(
      shell,
      Radius.circular(shell.shortestSide * rounding * .6),
    );
    canvas.drawRRect(casing, _fill(face));
    canvas.drawRRect(casing, _stroke(rim, 1.25));
    if (part.inlet case final inlet?) {
      canvas.drawCircle(inlet, 2.6, _fill(face));
      canvas.drawCircle(inlet, 2.6, _stroke(rim, 1));
      for (final (lane, outlet) in part.outlets.indexed) {
        final mark = switch (part.outputs[lane]) {
          OpticalBit.one => '1',
          OpticalBit.zero => '0',
          _ => '–',
        };
        final inward = outlet.port - outlet.outward * 10;
        final offset = outlet.outward.dx == 0
            ? const Offset(0, -1)
            : Offset(-outlet.outward.dx * 2, 0);
        canvas.drawCircle(outlet.port, 2, _fill(face));
        canvas.drawCircle(outlet.port, 2, _stroke(rim, 1));
        paintLettering(
          canvas,
          '${OpticalUnpacker.laneLabel(lane)} $mark',
          inward + offset,
          color: ink,
          size: 8.5,
        );
      }
    } else {
      final inlet = Offset(shell.left, shell.center.dy);
      final junction = Offset(shell.center.dx, shell.center.dy);
      canvas.drawLine(inlet, junction, _stroke(ink, 1));
      for (var lane = 0; lane < 4; lane++) {
        final y = shell.top + shell.height * (.2 + .2 * lane);
        canvas.drawLine(junction, Offset(shell.right, y), _stroke(ink, 1));
      }
    }
  }

  @override
  bool shouldRepaint(_UnpackerHousing oldDelegate) =>
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols ||
      part != oldDelegate.part;
}

void _paintDataIndicator(
  Canvas canvas,
  Offset center,
  double radius,
  MatcherState state, {
  required Color face,
  required Color rim,
  required Color accepted,
  required Color rejected,
}) {
  final color = switch (state) {
    MatcherState.accepted => accepted,
    MatcherState.rejected => rejected,
    _ => face,
  };
  canvas.drawCircle(center, radius, _fill(color));
  canvas.drawCircle(center, radius, _stroke(rim, 1));
  if (state == MatcherState.rejected || state == MatcherState.conflict) {
    final cut = Offset(radius * .56, radius * .56);
    final paint = _stroke(state == MatcherState.rejected ? face : rim, 1.2);
    canvas.drawLine(center - cut, center + cut, paint);
    if (state == MatcherState.conflict) {
      final other = Offset(cut.dx, -cut.dy);
      canvas.drawLine(center - other, center + other, paint);
    }
  }
}

class OpticalPartSymbol extends StatelessWidget {
  const OpticalPartSymbol.source({super.key, this.power = 0, this.rotation = 0})
    : kind = null,
      receiver = false,
      matcher = null,
      turned = false,
      fixed = false,
      lit = false,
      alarm = false,
      mark = null,
      fitted = false;

  const OpticalPartSymbol.receiver({
    super.key,
    this.lit = false,
    this.alarm = false,
    this.matcher,
    this.power = 0,
    this.rotation = 0,
  }) : kind = null,
       receiver = true,
       turned = false,
       fixed = false,
       mark = null,
       fitted = false;

  const OpticalPartSymbol.optic(
    OpticKind this.kind, {
    super.key,
    this.turned = false,
    this.fixed = false,
    this.fitted = false,
    this.mark,
    this.power = 0,
  }) : receiver = false,
       matcher = null,
       lit = false,
       alarm = false,
       rotation = 0;

  final OpticKind? kind;
  final bool receiver;
  final MatcherState? matcher;
  final bool turned;
  final bool fixed;
  final bool lit;
  final bool alarm;
  final bool fitted;
  final double power;
  final double rotation;
  final WorkbenchIcon? mark;

  @override
  Widget build(BuildContext context) {
    final style = context.sheet;
    final symbols = context.symbols;
    Widget draw(double power, [ui.Image? artwork]) => CustomPaint(
      painter: _OpticalPartPainter(this, style, symbols, power, artwork),
    );
    return symbols == PartSymbols.brass
        ? BrassArtwork(
            atlas: BrassAtlas.fittings,
            builder: (image) => draw(power, image),
          )
        : GlassSymbols.animatePower(context, power, draw);
  }
}

class _OpticalPartPainter extends CustomPainter {
  const _OpticalPartPainter(
    this.part,
    this.style,
    this.symbols,
    this.power,
    this.artwork,
  );

  final OpticalPartSymbol part;
  final SheetStyle style;
  final PartSymbols symbols;
  final double power;
  final ui.Image? artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final lit = part.matcher == null && part.lit;
    if (part.kind case final kind?) {
      symbols.paintOptic(
        canvas,
        OpticGlyph(
          center: size.center(Offset.zero),
          radius: (size.shortestSide * .32).clamp(0.0, 12.0),
          kind: kind,
          turned: part.turned,
          fixed: part.fixed,
          fitted: part.fitted,
          mark: part.mark,
          power: power,
          artwork: artwork,
        ),
        style,
      );
    } else if (symbols case final HarborWorkshopSymbols workshop) {
      // Endpoint widgets rotate with their ports. Keep the light direction
      // fixed to the board so neighboring parts cast shadows together.
      if (part.receiver) {
        workshop.paintReceiver(
          canvas,
          size,
          style,
          lit: lit,
          alarm: part.alarm,
          lightingAngle: part.rotation,
        );
      } else {
        workshop.paintSource(canvas, size, style, lightingAngle: part.rotation);
      }
    } else if (artwork case final image?) {
      BrassSymbols.paintEndpoint(
        canvas,
        size,
        image,
        receiver: part.receiver,
        alarm: part.alarm,
        lit: lit,
      );
    } else if (part.receiver) {
      symbols.paintReceiver(canvas, size, style, lit: lit, alarm: part.alarm);
    } else {
      symbols.paintSource(canvas, size, style);
    }
    if (symbols == PartSymbols.glass && part.kind == null) {
      final s = size.shortestSide;
      GlassSymbols.paintPower(
        canvas,
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: s * .48,
          height: s * .43,
        ),
        power,
      );
    }
    if (part.matcher case final state?) {
      final s = size.shortestSide;
      final x = switch (symbols) {
        HarborWorkshopSymbols() => 0.0,
        BrassSymbols() => .04,
        PictogramSymbols() => .05,
        _ => .07,
      };
      _paintDataIndicator(
        canvas,
        size.center(Offset(s * x, 0)),
        s * .115,
        state,
        face: style.paper,
        rim: style.ink,
        accepted: style.approval,
        rejected: style.beam,
      );
    }
  }

  @override
  bool shouldRepaint(_OpticalPartPainter oldDelegate) =>
      part != oldDelegate.part ||
      style != oldDelegate.style ||
      symbols != oldDelegate.symbols ||
      artwork != oldDelegate.artwork ||
      power != oldDelegate.power;
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..isAntiAlias = true
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

Paint _fill(Color color) => Paint()
  ..color = color
  ..isAntiAlias = true;

void _paintBoltPair(
  Canvas canvas,
  Offset center,
  Offset offset,
  double radius,
  Color ink,
  Color surface,
) {
  final rim = _stroke(ink, radius * .5);
  final slot = Offset(radius * .4, -radius * .4);
  for (final bolt in [center - offset, center + offset]) {
    canvas.drawCircle(bolt, radius, _fill(surface));
    canvas.drawCircle(bolt, radius, rim);
    canvas.drawLine(bolt - slot, bolt + slot, rim);
  }
}

// Keep the bolt heads inside the curved shoulders and clear of the part mark.
Offset _ovalBoltOffset(Rect bounds) =>
    Offset(bounds.width * .37, bounds.height * .25);

Color _faded(Color color, double opacity) =>
    color.withValues(alpha: color.a * opacity);

/// Round mirrors and travel rings for loose optics.
class DraftingSymbols extends PartSymbols {
  const DraftingSymbols();

  /// Laser casing in units of its symbol size, with the beam leaving to +x.
  static const sourceCasing = Rect.fromLTRB(-.3, -.2, .18, .2);

  @override
  String get id => 'drafting';
  @override
  String get name => 'Drafting';
  @override
  String get description => 'Round mirrors and dashed travel rings';

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) {
    canvas.drawOval(bounds, _fill(style.paper));
    canvas.drawOval(bounds, _stroke(rim, 1.5));
    if (fixed) {
      _paintBoltPair(
        canvas,
        bounds.center,
        _ovalBoltOffset(bounds),
        1.65,
        rim,
        style.paper,
      );
    }
    return style.ink;
  }

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final center = optic.center;
    final radius = optic.radius;
    final ink = _faded(style.ink, optic.opacity);
    final splitter = optic.kind == OpticKind.splitter;
    if (splitter) {
      final base = Rect.fromCircle(center: center, radius: radius * .73);
      canvas.drawRect(base, _fill(style.paper));
      canvas.drawRect(base, _stroke(ink, 1.2));
      if (!optic.fixed && style.showsDraftingNotes) {
        final travel = Path()..addRect(base.inflate(2.6));
        final perimeter = travel.computeMetrics().single;
        final dash = _stroke(ink, .9);
        for (var i = 0; i < 16; i++) {
          canvas.drawPath(
            perimeter.extractPath(
              perimeter.length * i / 16,
              perimeter.length * (i + .5) / 16,
            ),
            dash,
          );
        }
      }
    } else {
      canvas.drawCircle(center, radius, _fill(style.paper));
      canvas.drawCircle(center, radius, _stroke(ink, .9));
      if (!optic.fixed && style.showsDraftingNotes) {
        final ring = Rect.fromCircle(center: center, radius: radius + 3.5);
        const dashes = 16;
        for (var i = 0; i < dashes; i++) {
          canvas.drawArc(
            ring,
            i * 2 * math.pi / dashes,
            math.pi / dashes,
            false,
            _stroke(ink, .9),
          );
        }
      }
    }
    final face = optic.kind == OpticKind.mirror ? optic.face * 1.1 : optic.face;
    canvas.drawLine(center - face, center + face, _stroke(ink, 2.2));
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        optic.acrossFace * (radius * .65),
        radius * .13,
        ink,
        style.paper,
      );
    }
  }

  @override
  void paintSource(Canvas canvas, Size size, SheetStyle style) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final body = Rect.fromLTRB(
      c.dx + s * sourceCasing.left,
      c.dy + s * sourceCasing.top,
      c.dx + s * sourceCasing.right,
      c.dy + s * sourceCasing.bottom,
    );
    canvas.drawRect(body, _fill(style.paper));
    canvas.drawRect(body, _stroke(style.ink, 1.3));
    canvas.drawLine(
      Offset(body.right - s * .1, body.top),
      Offset(body.right - s * .1, body.bottom),
      _stroke(style.ink, .7),
    );
    canvas.drawCircle(
      Offset(c.dx - s * .08, c.dy),
      s * .06,
      _stroke(style.ink, .7),
    );
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final box = Rect.fromLTRB(
      c.dx - s * .1,
      c.dy - s * .24,
      c.dx + s * .22,
      c.dy + s * .24,
    );
    canvas.drawRect(box, _fill(style.paper));
    canvas.drawPath(
      Path()
        ..moveTo(box.left, box.top)
        ..lineTo(box.right, box.top)
        ..lineTo(box.right, box.bottom)
        ..lineTo(box.left, box.bottom),
      _stroke(style.ink, 1.3),
    );
    _target(
      canvas,
      Offset(c.dx + s * .07, c.dy),
      s * .08,
      style,
      lit,
      style.beam,
    );
  }
}

void _target(
  Canvas canvas,
  Offset center,
  double radius,
  SheetStyle style,
  bool lit,
  Color color,
) {
  canvas.drawCircle(center, radius, _fill(lit ? color : style.paper));
  canvas.drawCircle(center, radius, _stroke(lit ? color : style.ink, 1));
}

/// Flat diagrams with a distinct outline for each main wired part family.
class SurveySymbols extends DraftingSymbols {
  const SurveySymbols();

  @override
  String get id => 'survey-parts';
  @override
  String get name => 'Survey parts';
  @override
  String get description => 'Distinct outlines for wired components';

  Color paintDevicePlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style,
    SignalDevice device,
    Color rim,
  ) {
    final plate = bounds.deflate(2);
    final Path outline = switch (device.kind) {
      SignalDeviceKind.transmitter =>
        Path()..addOval(
          Rect.fromCircle(center: plate.center, radius: plate.width / 2),
        ),
      SignalDeviceKind.splitter =>
        Path()..addPolygon([
          plate.centerLeft.translate(0, -6.5),
          plate.topRight.translate(0, -2),
          plate.bottomRight.translate(0, 2),
          plate.centerLeft.translate(0, 6.5),
        ], true),
      SignalDeviceKind.receiver when device.dualInput =>
        Path()..addPolygon([
          plate.topLeft.translate(7, 0),
          plate.topRight.translate(-7, 0),
          plate.topRight.translate(0, 7),
          plate.bottomRight.translate(0, -7),
          plate.bottomRight.translate(-7, 0),
          plate.bottomLeft.translate(7, 0),
          plate.bottomLeft.translate(0, -7),
          plate.topLeft.translate(0, 7),
        ], true),
      SignalDeviceKind.receiver => Path()..addRect(plate),
      SignalDeviceKind.attenuator =>
        Path()..addRRect(
          RRect.fromRectAndRadius(plate.deflate(2), const Radius.circular(10)),
        ),
      _ =>
        Path()
          ..addRRect(RRect.fromRectAndRadius(plate, const Radius.circular(3))),
    };
    _fillHousing(canvas, outline, style);
    canvas.drawPath(outline, _stroke(rim, 2));
    if (device.fixed) {
      _paintBoltPair(
        canvas,
        plate.center,
        const Offset(10, -9),
        1.65,
        rim,
        style.paper,
      );
    }
    return style.ink;
  }
}

/// Optics-diagram signs: mirrors as hatched slabs and splitters as cubes.
class SchematicSymbols extends PartSymbols {
  const SchematicSymbols();

  @override
  String get id => 'schematic';
  @override
  String get name => 'Schematic';
  @override
  String get description => 'Hatched mirror slabs and splitter cubes';

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) {
    final plate = bounds.deflate(2);
    canvas.drawRect(plate, _fill(style.paper));
    canvas.drawRect(plate, _stroke(rim, 1.5));
    if (fixed) {
      final bolts = plate.deflate(3.5);
      _paintBoltPair(
        canvas,
        plate.center,
        bolts.bottomRight - plate.center,
        1.65,
        rim,
        style.paper,
      );
    } else {
      final pivot = plate.topCenter + const Offset(0, -2);
      canvas.drawCircle(pivot, 2.4, _fill(style.paper));
      canvas.drawCircle(pivot, 2.4, _stroke(rim, 1.2));
    }
    return style.ink;
  }

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final center = optic.center;
    final r = optic.radius;
    final ink = _faded(style.ink, optic.opacity);
    final face = optic.face / .62 * .68;
    final splitter = optic.kind == OpticKind.splitter;
    if (splitter) {
      final cube = Rect.fromCircle(center: center, radius: r * .72);
      canvas.drawRect(cube, _fill(style.paper));
      canvas.drawRect(cube, _stroke(ink, 1.1));
      final inner = optic.face / .62 * .72;
      canvas.drawLine(center - inner, center + inner, _stroke(ink, 1.6));
    } else {
      // A slab along the face, hatched to read as glass on a backing.
      final along = face / face.distance;
      final across = Offset(-along.dy, along.dx) * (r * .14);
      final corners = [
        center - face - across,
        center + face - across,
        center + face + across,
        center - face + across,
      ];
      final slab = Path()..addPolygon(corners, true);
      canvas.drawPath(slab, _fill(style.paper));
      canvas.save();
      canvas.clipPath(slab);
      for (var t = -1.0; t <= 1.0; t += .25) {
        final p = center + face * t;
        canvas.drawLine(
          p - across * 1.2 - along * (r * .12),
          p + across * 1.2 + along * (r * .12),
          _stroke(ink, .75),
        );
      }
      canvas.restore();
      canvas.drawPath(slab, _stroke(ink, 1.25));
    }
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        splitter ? optic.acrossFace * (r * .65) : face * .76,
        r * (splitter ? .13 : .10),
        ink,
        style.paper,
      );
    } else {
      // A pivot: loose parts turn about their centre.
      canvas.drawCircle(center, r * .17, _fill(style.paper));
      canvas.drawCircle(center, r * .17, _stroke(ink, 1));
      final reach = r * 1.12;
      for (final start in [-math.pi * .9, math.pi * .1]) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: reach),
          start,
          math.pi * .45,
          false,
          _stroke(ink, .7),
        );
      }
    }
  }

  @override
  void paintSource(Canvas canvas, Size size, SheetStyle style) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final body = Rect.fromLTRB(
      c.dx - s * .32,
      c.dy - s * .16,
      c.dx + s * .1,
      c.dy + s * .16,
    );
    canvas.drawRect(body, _fill(style.paper));
    canvas.drawRect(body, _stroke(style.ink, 1.2));
    // A zig-zag for the lasing medium and an aperture on the beam side.
    final zig = Path()..moveTo(body.left + s * .05, c.dy);
    for (var i = 1; i <= 4; i++) {
      zig.lineTo(
        body.left + s * .05 + i * s * .07,
        c.dy + (i.isOdd ? -1 : 1) * s * .08,
      );
    }
    canvas.drawPath(zig, _stroke(style.ink, .8));
    canvas.drawPath(
      Path()
        ..moveTo(body.right, c.dy - s * .09)
        ..lineTo(body.right + s * .1, c.dy)
        ..lineTo(body.right, c.dy + s * .09)
        ..close(),
      _fill(style.ink),
    );
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final back = c.dx + s * .22;
    final radius = s * .24;
    // A detector: a flat back with a dome facing the beam.
    final dome = Path()
      ..moveTo(back, c.dy - radius)
      ..arcTo(
        Rect.fromCircle(center: Offset(back, c.dy), radius: radius),
        -math.pi / 2,
        -math.pi,
        false,
      )
      ..close();
    canvas.drawPath(dome, _fill(style.paper));
    canvas.drawPath(dome, _stroke(style.ink, 1.2));
    _target(
      canvas,
      Offset(c.dx + s * .07, c.dy),
      s * .07,
      style,
      lit,
      style.beam,
    );
  }
}

/// Bold filled icons with round mirrors and square splitters.
class PictogramSymbols extends PartSymbols {
  const PictogramSymbols();

  @override
  String get id => 'pictogram';
  @override
  String get name => 'Pictogram';
  @override
  String get description => 'Solid shapes with contrasting bolts';

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) {
    canvas.drawOval(bounds, _fill(style.ink));
    if (rim != style.ink) {
      canvas.drawOval(bounds, _stroke(rim, 2.7));
    }
    if (fixed) {
      _paintBoltPair(
        canvas,
        bounds.center,
        _ovalBoltOffset(bounds),
        1.65,
        style.paper,
        style.ink,
      );
    }
    return style.paper;
  }

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final center = optic.center;
    final r = optic.radius;
    final ink = _faded(style.ink, optic.opacity);
    final paper = _faded(style.paper, optic.opacity);
    if (optic.kind == OpticKind.splitter) {
      final cube = Rect.fromCircle(center: center, radius: r * .84);
      canvas.drawRect(cube, _fill(ink));
    } else {
      canvas.drawCircle(center, r, _fill(ink));
    }
    final face = optic.face;
    canvas.drawLine(center - face, center + face, _stroke(paper, 2.6));
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        optic.acrossFace * (r * .65),
        r * .13,
        paper,
        ink,
      );
    }
  }

  @override
  void paintSource(Canvas canvas, Size size, SheetStyle style) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          c.dx - s * .3,
          c.dy - s * .18,
          c.dx + s * .16,
          c.dy + s * .18,
        ),
        Radius.circular(s * .05),
      ),
      _fill(style.ink),
    );
    canvas.drawCircle(Offset(c.dx + s * .06, c.dy), s * .06, _fill(style.beam));
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final outer = Rect.fromLTRB(
      c.dx - s * .1,
      c.dy - s * .25,
      c.dx + s * .22,
      c.dy + s * .25,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, Radius.circular(s * .05)),
      _fill(style.ink),
    );
    // The cup is open toward the beam.
    canvas.drawRect(
      Rect.fromLTRB(outer.left, c.dy - s * .15, c.dx + s * .14, c.dy + s * .15),
      _fill(style.paper),
    );
    _target(
      canvas,
      Offset(c.dx + s * .05, c.dy),
      s * .07,
      style,
      lit,
      style.beam,
    );
  }
}

/// Smoked glass housings with polished faces and beveled frames.
class GlassSymbols extends PartSymbols {
  const GlassSymbols();

  @override
  String get id => 'glass';
  @override
  String get name => 'Glass parts';
  @override
  String get description => 'Polished lenses and beveled housings';

  /// Eases changes in the displayed energy, including when a part cools.
  static Widget animatePower(
    BuildContext context,
    double power,
    Widget Function(double power) build,
  ) {
    if (SheetLook.of(context).symbols != PartSymbols.glass ||
        MediaQuery.disableAnimationsOf(context)) {
      return build(power);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: power),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => build(value),
    );
  }

  /// Adds a cool glow at low power and a brighter, warmer glow at high power.
  static void paintPower(
    Canvas canvas,
    Rect body,
    double power, {
    double opacity = 1,
  }) {
    if (power <= 0 || body.isEmpty) return;
    final charge = (power / 140).clamp(0.0, 1.0);
    final glow = math.sqrt(charge) * opacity;
    final color = Color.lerp(
      const Color(0xff8bd7ff),
      const Color(0xffffa558),
      ((charge - .16) * 1.5).clamp(0.0, 1.0),
    )!;
    final halo = RadialGradient(
      colors: [
        color.withValues(alpha: .54 * glow),
        color.withValues(alpha: .38 * glow),
        color.withValues(alpha: .20 * glow),
        color.withValues(alpha: 0),
      ],
      stops: const [0, .44, .64, 1],
      radius: .5,
    ).createShader(const Rect.fromLTRB(-1, -1, 1, 1));
    canvas.save();
    canvas.translate(body.center.dx, body.center.dy);
    canvas.scale(body.width * .96, body.height * 1.13);
    canvas.drawCircle(Offset.zero, 1, Paint()..shader = halo);
    canvas.restore();
  }

  static LinearGradient sheen(SheetStyle style, {double opacity = 1}) {
    Color tint(double amount) =>
        _faded(Color.lerp(style.paper, style.ink, amount)!, opacity);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [tint(.42), tint(.24), tint(.10), tint(.25)],
      stops: const [0, .34, .53, 1],
    );
  }

  @override
  void _fillHousing(
    Canvas canvas,
    Path housing,
    SheetStyle style, {
    double opacity = 1,
  }) => canvas.drawPath(
    housing,
    Paint()
      ..shader = sheen(
        style,
        opacity: opacity,
      ).createShader(housing.getBounds()),
  );

  Path _bevel(Rect box, double corner) => Path()
    ..addPolygon([
      box.topLeft + Offset(corner, 0),
      box.topRight - Offset(corner, 0),
      box.topRight + Offset(0, corner),
      box.bottomRight - Offset(0, corner),
      box.bottomRight - Offset(corner, 0),
      box.bottomLeft + Offset(corner, 0),
      box.bottomLeft - Offset(0, corner),
      box.topLeft + Offset(0, corner),
    ], true);

  @override
  Color paintWiredPlate(
    Canvas canvas,
    Rect bounds,
    SheetStyle style, {
    required bool fixed,
    required Color rim,
  }) {
    final housing = _bevel(bounds, 5);
    _fillHousing(canvas, housing, style);
    canvas.drawPath(housing, _stroke(rim, 1.5));
    canvas.drawPath(_bevel(bounds.deflate(2.5), 3.5), _stroke(style.faint, .7));
    if (fixed) {
      _paintBoltPair(
        canvas,
        bounds.center,
        Offset(bounds.width * .36, bounds.height * .26),
        1.65,
        rim,
        style.paper,
      );
    }
    return style.ink;
  }

  @override
  void _paintStockOptic(Canvas canvas, OpticGlyph optic, SheetStyle style) {
    final center = optic.center;
    final r = optic.radius;
    final ink = _faded(style.ink, optic.opacity);
    final edge = _faded(style.faint, optic.opacity);
    final splitter = optic.kind == OpticKind.splitter;
    final housing = splitter
        ? _bevel(Rect.fromCircle(center: center, radius: r * .79), r * .19)
        : (Path()..addOval(Rect.fromCircle(center: center, radius: r)));
    _fillHousing(canvas, housing, style, opacity: optic.opacity);
    paintPower(
      canvas,
      housing.getBounds(),
      optic.power,
      opacity: optic.opacity,
    );
    canvas.drawPath(housing, _stroke(ink, 1.2));
    if (splitter) {
      final inset = Rect.fromCircle(center: center, radius: r * .66);
      canvas.drawPath(_bevel(inset, r * .14), _stroke(edge, .7));
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r * .79),
        -math.pi * .94,
        math.pi * .62,
        false,
        _stroke(edge, 1),
      );
    }
    final face = optic.face;
    canvas.drawLine(
      center - face,
      center + face,
      _stroke(ink, splitter ? 1.4 : 2.4),
    );
    if (optic.fixed) {
      _paintBoltPair(
        canvas,
        center,
        optic.acrossFace * (r * .64),
        r * .13,
        ink,
        _faded(style.paper, optic.opacity),
      );
    }
  }

  @override
  void paintSource(Canvas canvas, Size size, SheetStyle style) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final housing = _bevel(
      Rect.fromLTRB(
        c.dx - s * .30,
        c.dy - s * .18,
        c.dx + s * .20,
        c.dy + s * .18,
      ),
      s * .06,
    );
    _fillHousing(canvas, housing, style);
    canvas.drawPath(housing, _stroke(style.ink, 1.3));
    final lens = c + Offset(s * .1, 0);
    canvas.drawLine(c - Offset(s * .19, 0), lens, _stroke(style.faint, 1.2));
    _target(canvas, lens, s * .065, style, true, style.beam);
  }

  @override
  void _paintLatch(
    Canvas canvas,
    Size size,
    SheetStyle style, {
    required bool lit,
  }) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final housing = Path()
      ..addPolygon([
        c + Offset(-s * .18, -s * .13),
        c + Offset(-s * .06, -s * .24),
        c + Offset(s * .22, -s * .24),
        c + Offset(s * .22, s * .24),
        c + Offset(-s * .06, s * .24),
        c + Offset(-s * .18, s * .13),
      ], true);
    _fillHousing(canvas, housing, style);
    canvas.drawPath(housing, _stroke(style.ink, 1.3));
    _target(canvas, c + Offset(s * .07, 0), s * .08, style, lit, style.beam);
  }
}
