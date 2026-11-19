import 'dart:math' as math;
import 'dart:ui' as ui show Image;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';
import 'signal_board.dart';

class SignalComponent extends StatelessWidget {
  const SignalComponent({
    super.key,
    required this.device,
    this.highlighted = false,
    this.flipped = false,
    this.poweredPorts = const {},
    this.lightPowered = false,
    this.power = 0,
  });

  final SignalDevice device;
  final bool highlighted;
  final bool flipped;
  final bool lightPowered;
  final double power;
  final Map<({bool output, int index}), Color> poweredPorts;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final symbols = context.symbols;
    Widget draw(double power, [ui.Image? artwork]) => CustomPaint(
      painter: _ComponentDrawing(
        device: device,
        highlighted: highlighted,
        flipped: flipped,
        poweredPorts: poweredPorts,
        lightPowered: lightPowered,
        power: power,
        sheet: sheet,
        symbols: symbols,
        artwork: artwork,
      ),
    );
    if (symbols == PartSymbols.brass) {
      return BrassArtwork(
        atlas: BrassSymbols.atlasFor(device),
        builder: (image) => draw(power, image),
      );
    }
    return GlassSymbols.animatePower(context, power, draw);
  }
}

class _ComponentDrawing extends CustomPainter {
  const _ComponentDrawing({
    required this.device,
    required this.highlighted,
    required this.flipped,
    required this.poweredPorts,
    required this.lightPowered,
    required this.power,
    required this.sheet,
    required this.symbols,
    this.artwork,
  });

  final SignalDevice device;
  final bool highlighted;
  final bool flipped;
  final bool lightPowered;
  final double power;
  final Map<({bool output, int index}), Color> poweredPorts;
  final SheetStyle sheet;
  final PartSymbols symbols;
  final ui.Image? artwork;

  @override
  void paint(Canvas canvas, Size size) {
    if (device.opticKind case final kind?) {
      symbols.paintOptic(
        canvas,
        OpticGlyph(
          center: size.center(Offset.zero),
          radius: size.shortestSide * .28,
          kind: kind,
          turned: flipped,
          fixed: device.fixed,
          power: power,
          artwork: artwork,
        ),
        sheet,
      );
      return;
    }
    const unit = .012;
    final scale = size.shortestSide / SignalBoard.partSize * unit;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(flipped ? -scale : scale, scale);

    final plate = Rect.fromCenter(
      center: Offset.zero,
      width: device.kind == SignalDeviceKind.transmitter ? 34 : 45,
      height: 28,
    );
    final ports = [
      for (final socket in device.sockets)
        (
          point: SignalBoard.socketOffset(socket, flipped: false),
          vertical:
              socket.output && SignalBoard.outputDirection(socket.index).y != 0,
          id: (output: socket.output, index: socket.index),
        ),
    ];
    final brass = symbols == PartSymbols.brass;
    final rim = highlighted
        ? sheet.beam
        : brass
        ? BrassSymbols.rimFor(sheet)
        : sheet.ink;
    final lead = Paint()
      ..color = rim
      ..isAntiAlias = true
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;

    Offset jack(SignalPoint point) => Offset(
      point.x * size.width / (SignalBoard.partSize * scale),
      point.y * size.height / (SignalBoard.partSize * scale),
    );

    final stemShadow = Paint()
      ..color = const Color(0x8c160e08)
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke;
    for (final port in ports) {
      final end = jack(port.point);
      final base = brass && device.kind == SignalDeviceKind.broadcaster
          ? const Offset(-5, 11)
          : Offset(end.dx.sign * 10, end.dy * .48);
      final stalk = Path()
        ..addPolygon(
          port.vertical
              ? [
                  Offset(10, end.dy.sign * 8),
                  Offset(end.dx, end.dy.sign * 19),
                  end,
                ]
              : [base, Offset(end.dx.sign * 23, end.dy), end],
          false,
        );
      if (brass) canvas.drawPath(stalk.shift(const Offset(0, .7)), stemShadow);
      canvas.drawPath(stalk, lead);
      if (brass && device.splitter != null && port.id.output) {
        _paintSplitterCollar(canvas, stalk, rim);
      }
    }

    final opticalAim = switch (device.kind) {
      SignalDeviceKind.lightEmitter ||
      SignalDeviceKind.lightPickup => device.lightApertureOffset,
      _ => null,
    };
    final aperture = opticalAim == null
        ? null
        : jack(flipped ? SignalPoint(-opticalAim.x, opticalAim.y) : opticalAim);
    final drawn = switch (symbols) {
      BrassSymbols brass => brass.paintInstrument(
        canvas,
        artwork,
        device,
        power,
        rim,
        flipped: flipped,
        aperture: aperture,
        lightPowered: lightPowered,
      ),
      _ => false,
    };
    if (!drawn) _paintBody(canvas, plate, rim, jack);

    final jackRadius = brass ? 2.65 : 2.0;
    final jackRim = Paint()
      ..color = rim
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final port in ports) {
      final center = jack(port.point);
      canvas.drawCircle(
        center,
        jackRadius,
        Paint()..color = poweredPorts[port.id] ?? sheet.paper,
      );
      canvas.drawCircle(center, jackRadius, jackRim);
    }
  }

  void _paintSplitterCollar(Canvas canvas, Path stalk, Color rim) {
    final metric = stalk.computeMetrics().first;
    final tangent = metric.getTangentForOffset(metric.length * .74)!;
    canvas.save();
    canvas.translate(tangent.position.dx, tangent.position.dy);
    canvas.rotate(tangent.vector.direction);
    final sleeve = RRect.fromLTRBR(-3.5, -3, 3.5, 3, const Radius.circular(1));
    canvas.drawRRect(
      sleeve,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffe5b975), Color(0xff93613a), Color(0xff33241c)],
        ).createShader(sleeve.outerRect),
    );
    canvas.drawLine(
      const Offset(1.65, -2.2),
      const Offset(1.65, 2.2),
      Paint()
        ..color = rim
        ..strokeWidth = .8,
    );
    canvas.restore();
  }

  void _paintBody(
    Canvas canvas,
    Rect plate,
    Color rim,
    Offset Function(SignalPoint) jack,
  ) {
    final glyph = switch (symbols) {
      SurveySymbols survey => survey.paintDevicePlate(
        canvas,
        plate,
        sheet,
        device,
        rim,
      ),
      HarborWorkshopSymbols workshop => workshop.paintSignalHousing(
        canvas,
        plate,
        sheet,
        device,
        rim: rim,
        flipped: flipped,
      ),
      _ => symbols.paintWiredPlate(
        canvas,
        plate,
        sheet,
        fixed: device.fixed,
        rim: rim,
      ),
    };
    if (symbols == PartSymbols.glass) {
      GlassSymbols.paintPower(canvas, plate, power);
    }
    final marking = Paint()
      ..color = glyph
      ..isAntiAlias = true
      ..strokeWidth = 2.1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (device.kind) {
      case SignalDeviceKind.transmitter:
        canvas.drawCircle(Offset.zero, 8, marking);
        canvas.drawCircle(Offset.zero, 2.6, Paint()..color = glyph);
      case SignalDeviceKind.splitter:
        if (symbols == PartSymbols.survey) {
          canvas.save();
          if (flipped) canvas.scale(-1, 1);
          paintLettering(
            canvas,
            device.splitter!.fraction,
            Offset.zero,
            size: 18,
            color: glyph,
          );
          canvas.restore();
          break;
        }
        final rows = switch (device.outputs) {
          2 => const [-4.0, 4.0],
          3 => const [-7.0, 0.0, 7.0],
          _ => const [-8.0, -3.0, 3.0, 8.0],
        };
        final branches = Path()
          ..moveTo(-12, 0)
          ..lineTo(-5, 0);
        for (final y in rows) {
          branches
            ..moveTo(-5, 0)
            ..lineTo(5, y)
            ..lineTo(13, y);
        }
        canvas.drawPath(branches, marking);
      case SignalDeviceKind.receiver:
        if (device.dualInput) {
          canvas.drawPath(
            Path()..addPolygon(const [
              Offset(0, -9),
              Offset(11, 8),
              Offset(-11, 8),
            ], true),
            marking,
          );
          canvas.drawLine(const Offset(0, -3), const Offset(0, .5), marking);
          canvas.drawCircle(const Offset(0, 4), 1.1, Paint()..color = glyph);
        } else {
          for (final x in [-7.0, 0.0, 7.0]) {
            canvas.drawLine(Offset(x, -5), Offset(x, 5), marking);
          }
        }
      case SignalDeviceKind.relay:
        final chevron = Path()
          ..addPolygon(const [
            Offset(-6, -6),
            Offset(2, 0),
            Offset(-6, 6),
          ], false);
        canvas.drawPath(chevron, marking);
        canvas.drawPath(chevron.shift(const Offset(7, 0)), marking);
      case SignalDeviceKind.broadcaster:
        // A mast with waves radiating away from its tip.
        const tip = Offset(0, -3);
        canvas.drawLine(tip, const Offset(0, 8), marking);
        canvas.drawLine(const Offset(-4, 8), const Offset(4, 8), marking);
        canvas.drawCircle(tip, 2.1, Paint()..color = glyph);
        for (final side in [0.0, math.pi]) {
          for (final radius in [6.0, 11.0]) {
            canvas.drawArc(
              Rect.fromCircle(center: tip, radius: radius),
              side - .55,
              1.1,
              false,
              marking,
            );
          }
        }
      case SignalDeviceKind.antenna:
        // The dish catches the signal and reflects it to the feed.
        const feed = Offset(-4, -4);
        const mount = Offset(6, 3.5);
        canvas.drawPath(
          Path()
            ..moveTo(6, -8)
            ..quadraticBezierTo(13, 9, -8, 4),
          marking,
        );
        canvas.drawLine(feed, mount, marking);
        canvas.drawLine(mount, const Offset(6, 9), marking);
        canvas.drawLine(const Offset(2, 9), const Offset(10, 9), marking);
        canvas.drawCircle(feed, 2.1, Paint()..color = glyph);
      case SignalDeviceKind.lightEmitter:
      case SignalDeviceKind.lightPickup:
        // Mirroring the cable sockets leaves the optical aperture aimed
        // along its authored light path.
        final aim = device.lightApertureOffset;
        final aperture = jack(flipped ? SignalPoint(-aim.x, aim.y) : aim);
        final emitting = device.kind == SignalDeviceKind.lightEmitter;
        final forward = aperture / aperture.distance * (emitting ? 1 : -1);
        final side = Offset(-forward.dy, forward.dx);
        final tip = emitting ? aperture - forward * 3 : Offset.zero;
        canvas.drawLine(emitting ? Offset.zero : aperture, tip, marking);
        canvas.drawLine(tip, tip - forward * 6 + side * 4, marking);
        canvas.drawLine(tip, tip - forward * 6 - side * 4, marking);
        canvas.drawCircle(
          aperture,
          2.6,
          Paint()..color = lightPowered ? sheet.beam : sheet.paper,
        );
        canvas.drawCircle(aperture, 2.6, marking);
      case SignalDeviceKind.mirror:
      case SignalDeviceKind.opticalSplitter:
        break;
      case SignalDeviceKind.assemblyCase:
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(-10, 0),
            Offset(0, -8),
            Offset(10, 0),
            Offset(0, 8),
          ], true),
          marking,
        );
      case SignalDeviceKind.attenuator:
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(-12, -4),
            Offset(-5, -4),
            Offset(5, 3),
            Offset(12, 3),
          ], false),
          marking,
        );
    }
  }

  @override
  bool shouldRepaint(_ComponentDrawing oldDelegate) =>
      device != oldDelegate.device ||
      highlighted != oldDelegate.highlighted ||
      lightPowered != oldDelegate.lightPowered ||
      power != oldDelegate.power ||
      flipped != oldDelegate.flipped ||
      !mapEquals(poweredPorts, oldDelegate.poweredPorts) ||
      sheet != oldDelegate.sheet ||
      symbols != oldDelegate.symbols ||
      artwork != oldDelegate.artwork;
}
