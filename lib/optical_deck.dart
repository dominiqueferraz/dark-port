import 'dart:math' as math;
import 'dart:ui' as ui show Image;

import 'package:flutter/material.dart';

import 'board_marks.dart';
import 'board_viewport.dart';
import 'drafting_annotations.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_bit_travel.dart';
import 'optical_data.dart';
import 'part_symbols.dart';
import 'placement_marks.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'signal_component.dart';

typedef _OpticalDataCallout = ({
  String text,
  Offset anchor,
  double reach,
  Offset preferred,
});

typedef _ReceiverInlet = ({Offset center, Offset axis, Offset halfBar});

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

Rect _projectBounds(
  OpticalDeckGeometry geometry,
  math.Rectangle<double> block,
) => Rect.fromPoints(
  geometry.project(FloorPoint(block.left, block.bottom)),
  geometry.project(FloorPoint(block.right, block.top)),
);

class OpticalDeckGeometry {
  const OpticalDeckGeometry(this.level, this.size, {this.fill = false});

  final OpticalLevel level;
  final Size size;

  /// Whether the puzzle grid should fill the drawing area in both axes.
  final bool fill;

  Rect get _area => draftingGridMargins.deflateRect(Offset.zero & size);

  Size get _scale {
    final area = _area;
    if (area.isEmpty) return Size.zero;
    final scale = Size(
      area.width / level.floor.width,
      area.height / level.floor.height,
    );
    return fill ? scale : Size.square(scale.shortestSide);
  }

  Size get tile => _scale * level.tileSize;
  double get glyphSize => (_scale.shortestSide * .34).clamp(7, 16);
  double get endpointSize => glyphSize * 2.8;

  Offset project(FloorPoint p) {
    final scale = _scale;
    return _area.center +
        Offset(
          (p.x - level.floor.left - level.floor.width / 2) * scale.width,
          (level.floor.top + level.floor.height / 2 - p.y) * scale.height,
        );
  }

  FloorPoint? unproject(Offset p) {
    final scale = _scale;
    if (scale.isEmpty) return null;
    final offset = p - _area.center;
    return FloorPoint(
      level.floor.left + level.floor.width / 2 + offset.dx / scale.width,
      level.floor.top + level.floor.height / 2 - offset.dy / scale.height,
    );
  }

  /// Clear paper kept between the bay wall and anything drawn inside it.
  static const _wallGap = 9.0;

  Offset source(OpticalSource source) => _insetEndpoint(
    project(source.foot),
    heading(source.direction),
    PartSymbols.sourceInk,
    alongBeam: true,
  );

  Offset receiver(int index) {
    final sensor = level.receivers[index];
    return _insetEndpoint(
      project(sensor.position),
      heading(sensor.incoming),
      PartSymbols.receiverInk,
      alongBeam: false,
    );
  }

  Offset _insetEndpoint(
    Offset center,
    Offset beam,
    Rect ink, {
    required bool alongBeam,
  }) {
    final paintBounds = MatrixUtils.transformRect(
      Matrix4.rotationZ(beam.direction),
      Rect.fromPoints(
        ink.topLeft * endpointSize,
        ink.bottomRight * endpointSize,
      ),
    ).inflate(1);
    final paper = floorRect.deflate(_wallGap);
    final safe = Rect.fromLTRB(
      paper.left - paintBounds.left,
      paper.top - paintBounds.top,
      paper.right - paintBounds.right,
      paper.bottom - paintBounds.bottom,
    );
    if (safe.isEmpty) return floorRect.center;

    // Slide along the beam so its drawn path stays aligned with the glyph.
    double entry(double value, double step, double low, double high) {
      if (step == 0) return 0;
      return ((step > 0 ? low : high) - value) / step;
    }

    final inward = alongBeam ? beam : -beam;
    final distance = math.max(
      0.0,
      math.max(
        entry(center.dx, inward.dx, safe.left, safe.right),
        entry(center.dy, inward.dy, safe.top, safe.bottom),
      ),
    );
    final moved = center + inward * distance;
    return Offset(
      moved.dx.clamp(safe.left, safe.right),
      moved.dy.clamp(safe.top, safe.bottom),
    );
  }

  Rect registerBounds(OpticalRegister register) => Rect.fromCenter(
    center: project(register.output.foot),
    width: (endpointSize * .8).clamp(24, 34),
    height: (endpointSize * .63).clamp(20, 28),
  );

  Rect wordMatcherBounds(OpticalWordMatcher matcher) {
    final center = project(
      FloorPoint(
        matcher.body.left + matcher.body.width / 2,
        matcher.body.top + matcher.body.height / 2,
      ),
    );
    final top = project(level.receivers[matcher.inputs.first].position).dy;
    final bottom = project(level.receivers[matcher.inputs.last].position).dy;
    final halfWidth = (endpointSize * .50).clamp(17, 22);
    return Rect.fromLTRB(
      center.dx - halfWidth,
      top - 9,
      center.dx + halfWidth,
      bottom + 9,
    );
  }

  Offset receiverPort(int index) {
    if (level.selector?.input == index ||
        level.unpacker?.input == index ||
        level.gates.any((gate) => gate.owns(index))) {
      return project(level.receivers[index].position);
    }
    if (level.wordMatcher case final matcher? when matcher.owns(index)) {
      return Offset(
        wordMatcherBounds(matcher).left,
        project(level.receivers[index].position).dy,
      );
    }
    final register = level.registerFor(index);
    if (register == null) return receiver(index);
    final body = registerBounds(register);
    final aperture = project(level.receivers[index].position);
    return index == register.input
        ? Offset(body.left, aperture.dy)
        : Offset(aperture.dx, body.top);
  }

  Offset registerOutput(OpticalRegister register) => Offset(
    registerBounds(register).right,
    project(register.output.position).dy,
  );

  Offset heading(BeamDirection direction) {
    final scale = _scale;
    final projected = Offset(
      direction.x * scale.width,
      -direction.y * scale.height,
    );
    return projected.distance == 0
        ? _direction(direction)
        : projected / projected.distance;
  }

  Rect get floorRect => Rect.fromPoints(
    project(FloorPoint(level.floor.left, level.floor.bottom)),
    project(FloorPoint(level.floor.right, level.floor.top)),
  );
}

Offset _direction(BeamDirection direction) => Offset(direction.x, -direction.y);

/// Drawing zones: lettered columns and numbered rows of whole tiles.
int _zoneColumns(OpticalLevel level) =>
    (level.floor.width / level.tileSize).round();
int _zoneRows(OpticalLevel level) =>
    (level.floor.height / level.tileSize + 1e-6).floor();

String opticalZone(OpticalLevel level, FloorPoint p) {
  final columns = _zoneColumns(level);
  final rows = _zoneRows(level);
  final column = ((p.x - level.floor.left) / level.tileSize + 1e-6)
      .floor()
      .clamp(0, columns - 1);
  final fromBottom = ((p.y - level.floor.top) / level.tileSize + 1e-6)
      .floor()
      .clamp(0, rows - 1);
  return '${String.fromCharCode(65 + column)}${rows - fromBottom}';
}

class OpticalAntennaSymbol extends StatelessWidget {
  const OpticalAntennaSymbol({super.key, this.lit = false, this.power = 0});

  final bool lit;
  final double power;

  @override
  Widget build(BuildContext context) => SignalComponent(
    device: const SignalDevice(
      '',
      '',
      SignalDeviceKind.antenna,
      SignalPoint(0, 0),
      fixed: true,
    ),
    highlighted: lit,
    power: power,
  );
}

class OpticalDeck extends StatelessWidget {
  const OpticalDeck({
    super.key,
    required this.geometry,
    required this.layout,
    required this.trace,
    required this.held,
    required this.dropSpot,
    required this.validDrop,
    required this.opened,
    this.data = emptyOpticalData,
    this.travel,
    this.travelProgress = 1,
    this.onToggleBit,
    this.onSend,
    this.onSwitchSelector,
  });

  final OpticalDeckGeometry geometry;
  final List<Optic> layout;
  final OpticalTrace trace;
  final Optic? held;
  final GridSpot? dropSpot;
  final bool validDrop;
  final bool opened;
  final OpticalData data;
  final OpticalBitTravel? travel;
  final double travelProgress;
  final VoidCallback? onToggleBit;
  final VoidCallback? onSend;
  final VoidCallback? onSwitchSelector;

  double get _travelPosition => travel?.position(travelProgress) ?? 0;

  OpticalTrace _readingTrace(int index) =>
      travel?.approaching(index, _travelPosition) == true
      ? travel!.before
      : trace;

  @override
  Widget build(BuildContext context) {
    final level = geometry.level;
    final style = context.sheet;
    final symbols = context.symbols;
    final marks = BoardMarks.maybeOf(context);
    final awardBounds = marks?.locate(
      geometry.floorRect,
      obstacles: [
        BoardViewport.zoomBounds(geometry.size),
        for (final optic in layout)
          if (!optic.inTray && optic.id != held?.id)
            Rect.fromCircle(
              center: geometry.project(optic.position),
              radius: geometry.glyphSize,
            ),
        if (held case final optic? when !optic.inTray)
          Rect.fromCircle(
            center: geometry.project(optic.position),
            radius: geometry.glyphSize,
          ),
        for (final source in level.sources)
          Rect.fromCircle(
            center: geometry.source(source),
            radius: geometry.endpointSize * .28,
          ),
        for (final (index, _) in level.receivers.indexed)
          if (!level.internalInput(index))
            Rect.fromCircle(
              center: geometry.receiver(index),
              radius: geometry.endpointSize * .26,
            ),
        for (final register in level.registers)
          geometry.registerBounds(register),
        if (level.wordMatcher case final matcher?)
          geometry.wordMatcherBounds(matcher),
        for (final rectangle in level.lightObstacles)
          Rect.fromPoints(
            geometry.project(FloorPoint(rectangle.left, rectangle.top)),
            geometry.project(FloorPoint(rectangle.right, rectangle.bottom)),
          ),
      ],
      traces: [
        for (final beam in trace.segments)
          (geometry.project(beam.from), geometry.project(beam.to)),
      ],
    );
    Widget draw(ui.Image? artwork) => CustomPaint(
      painter: _OpticalDrawing(
        style: style,
        symbols: symbols,
        geometry: geometry,
        layout: layout,
        trace: trace,
        held: held,
        dropSpot: dropSpot,
        validDrop: validDrop,
        dataCallouts: _dataCallouts(context),
        awardBounds: awardBounds,
        travel: travel,
        travelPosition: _travelPosition,
        artwork: artwork,
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (symbols == PartSymbols.brass)
          BrassArtwork(atlas: BrassAtlas.fittings, builder: draw)
        else
          draw(null),
        for (final (index, source) in level.sources.indexed)
          _source(context, source, index),
        for (var i = 0; i < level.receivers.length; i++)
          if (!level.internalInput(i))
            _endpoint(
              geometry.receiver(i),
              level.receivers[i].incoming,
              Semantics(
                label: context.t(level.receivers[i].label),
                value: [
                  powerReading(_readingTrace(i).receivedPower(i) * 100),
                  if (level.receivers[i].requiredPayload != null)
                    _inputLabel(context, i),
                ].join(' · '),
                child: OpticalPartSymbol.receiver(
                  lit: _readingTrace(i).lit.contains(i),
                  matcher: level.receivers[i].requiredPayload == null
                      ? null
                      : _readingTrace(i).matcherState(level, i),
                  alarm: level.alarms.contains(i),
                  power: _readingTrace(i).receivedPower(i) * 100,
                  rotation: geometry
                      .heading(level.receivers[i].incoming)
                      .direction,
                ),
              ),
            ),
        for (final register in level.registers) _register(context, register),
        if (level.selector case final selector?) _selector(context, selector),
        if (level.wordMatcher case final matcher?)
          _wordMatcher(context, matcher),
        if (level.unpacker case final unpacker?) _unpacker(context, unpacker),
        for (final gate in level.gates) _gate(context, gate),
        for (final original in layout)
          if ((original.id == held?.id ? held! : original) case final optic
              when !optic.inTray && optic.converter != null)
            _converter(optic, optic.converter!),
        for (final (index, antenna) in level.antennas.indexed)
          _endpoint(
            geometry.project(antenna.position),
            BeamDirection.east,
            Semantics(
              label: context.t('{label}, channel {channel}', {
                'label': context.t(antenna.label),
                'channel': antenna.channel,
              }),
              value: powerReading(trace.radioReadings[index].power),
              child: OpticalAntennaSymbol(
                power: trace.radioReadings[index].power,
                lit:
                    !antenna.mustBeQuiet &&
                    trace.radioReadings[index].status ==
                        RadioReception.accepted,
              ),
            ),
          ),
        if (awardBounds != null) marks!.at(awardBounds),
      ],
    );
  }

  Widget _source(BuildContext context, OpticalSource source, int index) {
    final level = geometry.level;
    final editable =
        index == 0 && (level.editableBit || level.alternateWord != null);
    final value = powerReading(source.power);
    final bit = level.hasData ? trace.sourcePayloads[index] : null;
    final symbol = OpticalPartSymbol.source(
      power: source.power,
      rotation: geometry.heading(source.direction).direction,
    );
    return _endpoint(
      geometry.source(source),
      source.direction,
      Semantics(
        label: source.payload is OpticalWord
            ? context.t('Word source')
            : level.additionalSources.isEmpty
            ? context.t('Laser')
            : context.t('Laser {label}', {'label': source.label}),
        value: bit == null ? value : '$value · ${bit.label}',
        button: editable,
        child: editable
            ? GestureDetector(
                key: source.payload is OpticalWord
                    ? const ValueKey('optical-source-word')
                    : const ValueKey('optical-source-bit'),
                behavior: HitTestBehavior.opaque,
                onTap: onToggleBit,
                child: symbol,
              )
            : symbol,
      ),
    );
  }

  String _inputLabel(BuildContext context, int index) {
    final reading = _readingTrace(index);
    return context.t(
      !reading.lit.contains(index)
          ? 'Quiet'
          : reading.receivedPayload(index)?.label ?? 'No data',
    );
  }

  OpticalPayload? _storedPayload(OpticalRegister register) =>
      (travel?.approaching(register.input, _travelPosition) == true
      ? travel!.previousMemory
      : data.memory)[register.input];

  List<_OpticalDataCallout> _dataCallouts(BuildContext context) {
    final level = geometry.level;
    if (!level.hasData) return const [];
    final dataOptics = {
      for (final optic in layout)
        if (optic.kind == OpticKind.splitter ||
            optic.kind == OpticKind.repeater ||
            optic.kind == OpticKind.inverter)
          optic.id,
    };
    final annotations = <_OpticalDataCallout>[
      for (final (index, source) in level.sources.indexed)
        (
          text: context.t(
            trace.sourcePayloads[index]?.label ??
                (level.registers.isEmpty ? 'No data' : 'Power'),
          ),
          anchor: geometry.source(source),
          reach: geometry.endpointSize * .28,
          preferred: const Offset(0, 1),
        ),
      for (final (index, receiver) in level.receivers.indexed)
        if (receiver.requiredPayload != null)
          (
            text: _inputLabel(context, index),
            anchor: geometry.receiver(index),
            reach: geometry.endpointSize * .25,
            preferred: const Offset(0, -1),
          ),
      if (level.unpacker case final unpacker?)
        if (_readingTrace(unpacker.input).receivedPayload(unpacker.input)
            case final OpticalWord word)
          (
            text: word.label,
            anchor: geometry.receiverPort(unpacker.input),
            reach: 6,
            preferred: -geometry.heading(
              level.receivers[unpacker.input].incoming,
            ),
          ),
      for (final (index, beam) in trace.segments.indexed)
        if (beam.payload case final bit?
            when (travel?.legs[index]?.end ?? 0) <= _travelPosition &&
                dataOptics.contains(beam.fromOptic) &&
                (geometry.project(beam.from) - geometry.project(beam.to))
                        .distance >
                    38)
          (
            text: bit.label,
            anchor: geometry.project((beam.from + beam.to) * .5),
            reach: 0,
            preferred:
                (beam.from.x - beam.to.x).abs() >
                    (beam.from.y - beam.to.y).abs()
                ? const Offset(0, -1)
                : const Offset(1, 0),
          ),
    ];
    for (final slot in level.registers) {
      final body = geometry.registerBounds(slot);
      annotations.addAll([
        if (_readingTrace(slot.input).receivedPayload(slot.input)
            case final bit?)
          (
            text: context.t(bit.label),
            anchor: geometry.receiverPort(slot.input),
            reach: 0,
            preferred: const Offset(0, 1),
          ),
        (
          text: context.t('Stored {bit}', {
            'bit': context.t(_storedPayload(slot)?.label ?? 'Empty'),
          }),
          anchor: body.center,
          reach: body.height / 2,
          preferred: const Offset(0, 1),
        ),
        (
          text: context.t(slot.isPowered(trace) ? 'Powered' : 'Unpowered'),
          anchor: body.center,
          reach: body.height / 2,
          preferred: const Offset(0, -1),
        ),
      ]);
    }
    return annotations;
  }

  List<OpticalPayload?> _wordInputs(OpticalWordMatcher matcher) => [
    for (final input in matcher.inputs)
      _readingTrace(input).receivedPayload(input),
  ];

  Widget _wordMatcher(BuildContext context, OpticalWordMatcher matcher) {
    final body = geometry.wordMatcherBounds(matcher);
    final inputs = _wordInputs(matcher);
    return Positioned.fromRect(
      rect: body,
      child: Semantics(
        label: context.t('Word matcher'),
        value: context.t('{status} · Needs {bit}', {
          'status': OpticalWord.reading(inputs),
          'bit': matcher.target.label,
        }),
        child: OpticalWordMatcherSymbol(
          inputs: inputs,
          target: matcher.target,
          laneOffsets: [
            for (final input in matcher.inputs)
              geometry.receiverPort(input).dy - body.top,
          ],
        ),
      ),
    );
  }

  Widget _unpacker(BuildContext context, OpticalUnpacker unpacker) {
    final bounds = _projectBounds(geometry, unpacker.body);
    final reading = _readingTrace(unpacker.input);
    final outputs = reading.unpackedLanes(geometry.level);
    return Positioned.fromRect(
      rect: bounds,
      child: Semantics(
        label: context.t('Four-bit unpacker'),
        value: [
          context.t('Input {value}', {
            'value': _inputLabel(context, unpacker.input),
          }),
          context.t('Outputs {value}', {'value': OpticalWord.reading(outputs)}),
          if (reading.unpackerLoop) context.t('Optical loop'),
        ].join(' · '),
        child: OpticalUnpackerSymbol(
          outputs: outputs,
          inlet: geometry.receiverPort(unpacker.input) - bounds.topLeft,
          outlets: [
            for (final output in unpacker.outputs)
              (
                port: geometry.project(output.position) - bounds.topLeft,
                outward: geometry.heading(output.direction),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gate(BuildContext context, OpticalGate gate) {
    final bounds = _projectBounds(geometry, gate.body);
    final a = _readingTrace(gate.a);
    final b = _readingTrace(gate.b);
    final result = (identical(a, b) ? a : travel!.before).gateOutputs[gate.a];
    String digit(OpticalPayload? bit) => switch (bit) {
      OpticalBit.one => '1',
      OpticalBit.zero => '0',
      OpticalBit.conflict => '×',
      _ => '–',
    };
    return Positioned.fromRect(
      rect: bounds,
      child: Semantics(
        label: context.t(gate.label),
        value:
            'A ${_inputLabel(context, gate.a)} · B ${_inputLabel(context, gate.b)} → ${result?.label ?? context.t('Quiet')}',
        child: OpticalGateSymbol(
          gate.logic,
          readings:
              '${digit(a.receivedBit(gate.a))}${digit(b.receivedBit(gate.b))} → ${digit(result)}',
          ports: [
            geometry.receiverPort(gate.a) - bounds.topLeft,
            geometry.receiverPort(gate.b) - bounds.topLeft,
            geometry.project(gate.output.position) - bounds.topLeft,
          ],
        ),
      ),
    );
  }

  Widget _selector(BuildContext context, OpticalSelector selector) {
    final bounds = _projectBounds(geometry, selector.body);
    return Positioned.fromRect(
      rect: bounds,
      child: Semantics(
        button: true,
        label: context.t('Switch selector'),
        value: context.t(data.selectorB ? 'Route B' : 'Route A'),
        child: GestureDetector(
          key: const ValueKey('optical-selector'),
          onTap: onSwitchSelector,
          behavior: HitTestBehavior.opaque,
          child: OpticalSelectorSymbol(
            routeB: data.selectorB,
            input: geometry.receiverPort(selector.input) - bounds.topLeft,
            a: geometry.project(selector.a.position) - bounds.topLeft,
            b: geometry.project(selector.b.position) - bounds.topLeft,
          ),
        ),
      ),
    );
  }

  Widget _register(BuildContext context, OpticalRegister register) {
    final body = geometry.registerBounds(register);
    // Give the compact symbol a larger target without enlarging the housing.
    final hit = Rect.fromCenter(center: body.center, width: 44, height: 44);
    final powered = register.isPowered(trace);
    final captured = _storedPayload(register);
    final stored = context.t(captured?.label ?? 'Empty');
    return Positioned.fromRect(
      rect: hit,
      child: Semantics(
        label: context.t('Send from register'),
        enabled: onSend != null,
        value: [
          context.t(powered ? 'Powered' : 'Unpowered'),
          context.t('Input {bit}', {
            'bit': _inputLabel(context, register.input),
          }),
          context.t('Stored {bit}', {'bit': stored}),
        ].join(' · '),
        button: true,
        child: GestureDetector(
          key: register.input == 0
              ? const ValueKey('optical-send')
              : ValueKey('optical-send-${register.input}'),
          onTap: onSend,
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: SizedBox.fromSize(
              size: body.size,
              child: OpticalRegisterSymbol(
                powered: powered,
                ready: captured != null,
                inputBit: register.indicator(_readingTrace(register.input)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _converter(Optic optic, OpticalConverter converter) {
    final lane = converter.laneAt(optic.position);
    return _endpoint(
      geometry.project(optic.position),
      BeamDirection.east,
      Opacity(
        opacity: optic.id == held?.id && !validDrop ? .5 : 1,
        child: ConverterSymbol(
          input: geometry.heading(lane.incoming),
          output: geometry.heading(lane.outgoing),
          fixed: optic.fixed,
          showTravelRing: true,
          power: trace.converterInputs[optic.id]?.power ?? 0,
          transmitting:
              trace.converterInputs[optic.id]?.status ==
              ConverterReception.accepted,
        ),
      ),
    );
  }

  Widget _endpoint(Offset point, BeamDirection direction, Widget child) {
    final size = geometry.endpointSize;
    return Positioned(
      left: point.dx - size / 2,
      top: point.dy - size / 2,
      width: size,
      height: size,
      child: Transform.rotate(
        angle: geometry.heading(direction).direction,
        child: child,
      ),
    );
  }
}

class _OpticalDrawing extends CustomPainter {
  const _OpticalDrawing({
    required this.style,
    required this.symbols,
    required this.geometry,
    required this.layout,
    required this.trace,
    required this.held,
    required this.dropSpot,
    required this.validDrop,
    required this.dataCallouts,
    required this.awardBounds,
    required this.travel,
    required this.travelPosition,
    required this.artwork,
  });

  final SheetStyle style;
  final PartSymbols symbols;
  final OpticalDeckGeometry geometry;
  final List<Optic> layout;
  final OpticalTrace trace;
  final Optic? held;
  final GridSpot? dropSpot;
  final bool validDrop;
  final List<_OpticalDataCallout> dataCallouts;
  final Rect? awardBounds;
  final OpticalBitTravel? travel;
  final double travelPosition;
  final ui.Image? artwork;

  OpticalLevel get level => geometry.level;

  Paint _ink(double width, {Color? color}) => Paint()
    ..color = color ?? style.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  /// The optics as they stand on the drawing, with a part being dragged
  /// shown where it would land.
  List<Optic> get _placed => [
    for (final optic in layout)
      if (optic.id != held?.id) ...[
        if (!optic.inTray) optic,
      ] else if (validDrop && !held!.inTray)
        held!,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    _paintZones(canvas);
    _paintPlacement(canvas);
    _paintBlocks(canvas);
    for (final register in level.registers) {
      _paintInputPorts(canvas, [register.input, register.powerInput]);
      final output = geometry.registerOutput(register);
      final outgoing = geometry.heading(register.output.direction);
      canvas.drawLine(
        output - outgoing,
        output + outgoing * 4,
        _ink(1.2, color: style.faint),
      );
    }
    if (level.wordMatcher case final matcher?) {
      _paintInputPorts(canvas, matcher.inputs);
    }
    for (final gate in level.gates) {
      _paintInputPorts(canvas, [gate.a, gate.b]);
    }
    if (level.unpacker case final unpacker?) {
      _paintInputPorts(canvas, [unpacker.input]);
      for (final output in unpacker.outputs) {
        final port = geometry.project(output.position);
        final outgoing = geometry.heading(output.direction);
        canvas.drawLine(
          port,
          port + outgoing * 4,
          _ink(1.2, color: style.faint),
        );
      }
    }
    if (level.selector case final selector?) {
      _paintInputPorts(canvas, [selector.input]);
      for (final outlet in [selector.a, selector.b]) {
        final port = geometry.project(outlet.position);
        canvas.drawLine(
          port,
          port + geometry.heading(outlet.direction) * 4,
          _ink(1.2, color: style.faint),
        );
      }
    }
    final sources = level.traceSources.toList(growable: false);
    final inlets = _receiverInlets(sources);
    final beams = [
      for (final beam in trace.segments) _beamSpan(beam, sources, inlets),
    ];
    _paintBeams(canvas, beams, sources);
    for (final MapEntry(key: index, value: inlet) in inlets.entries) {
      canvas.drawLine(
        inlet.center,
        geometry.receiverPort(index),
        _ink(
          1.5,
          color: level.alarms.contains(index) ? style.alarmBeam : style.beam,
        ),
      );
      canvas.drawLine(
        inlet.center - inlet.halfBar,
        inlet.center + inlet.halfBar,
        _ink(1.5),
      );
    }
    final radio = _paintRadio(canvas);
    for (final optic in layout) {
      if (!optic.inTray && optic.id != held?.id && optic.converter == null) {
        _paintOptic(canvas, optic);
      }
    }
    if (held case final optic? when !optic.inTray && optic.converter == null) {
      _paintOptic(canvas, optic, opacity: validDrop ? 1 : .5);
    }
    final radius = (geometry.glyphSize * .72).clamp(7.0, 10.0);
    final parts = _partCallouts(level.sources.toList(growable: false));
    final annotations = DraftingAnnotations(
      bounds: geometry.floorRect,
      obstacles: [
        for (final part in parts)
          Rect.fromCircle(center: part.anchor, radius: part.reach),
        ...level.lightObstacles.map(_blockBounds),
        ?awardBounds,
        for (final register in level.registers)
          geometry.registerBounds(register),
        if (level.wordMatcher case final matcher?)
          geometry.wordMatcherBounds(matcher),
      ],
      traces: [
        ...beams,
        for (final MapEntry(key: index, value: inlet) in inlets.entries) ...[
          (inlet.center - inlet.halfBar, inlet.center + inlet.halfBar),
          (inlet.center, geometry.receiverPort(index)),
        ],
        ...radio,
      ],
    );
    _paintTravelingBits(canvas, beams, inlets, annotations);
    _paintDataCallouts(canvas, annotations);
    final mirrorLeaders = style.showsDraftingNotes
        ? _paintAngleNotes(canvas, annotations)
        : const <String, double>{};
    annotations.paintPartCallouts(
      canvas,
      parts.map((part) {
        final heading = part.mirrorId == null
            ? part.preferredHeading
            : mirrorLeaders[part.mirrorId];
        return (
          label: part.label,
          anchor: part.anchor,
          reach: part.reach + 1,
          preferredOffset: heading == null
              ? null
              : Offset.fromDirection(
                  heading,
                  part.reach + radius * (part.source ? 2.4 : 4.4),
                ),
          reachAt: part.reachAt,
        );
      }),
      radius: radius,
      gaps: [
        if (!style.showsDraftingNotes) radius * .25,
        radius * 1.4,
        radius * 2.2,
        radius * 3.2,
        radius * 4.3,
      ],
      sheet: style,
    );
  }

  void _paintTravelingBits(
    Canvas canvas,
    List<(Offset, Offset)> beams,
    Map<int, _ReceiverInlet> inlets,
    DraftingAnnotations annotations,
  ) {
    final motion = travel;
    if (motion == null) return;
    for (final MapEntry(:key, :value) in motion.legs.entries) {
      final (:payload, :start, :end) = value;
      if (travelPosition < start || travelPosition >= end) continue;
      final (from, to) = beams[key];
      final fraction = (travelPosition - start) / (end - start);
      var point = Offset.lerp(from, to, fraction)!;
      final receiver = trace.segments[key].receiver;
      if (inlets[receiver] case final inlet? when receiver != null) {
        final port = geometry.receiverPort(receiver);
        final route = Path()
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy)
          ..lineTo(inlet.center.dx, inlet.center.dy)
          ..lineTo(port.dx, port.dy);
        final metric = route.computeMetrics().single;
        point = metric.getTangentForOffset(fraction * metric.length)!.position;
      }
      final text = layoutDraftingLettering(
        payload.label,
        size: 11,
        color: style.paper,
      );
      final badge = Rect.fromCenter(
        center: point,
        width: text.width + 8,
        height: text.height + 4,
      );
      annotations.reserve(badge.inflate(2));
      final shape = RRect.fromRectAndRadius(badge, const Radius.circular(3));
      canvas.drawRRect(shape, Paint()..color = style.ink);
      canvas.drawRRect(shape, _ink(1, color: style.paper));
      text.paint(canvas, point - Offset(text.width / 2, text.height / 2));
    }
  }

  void _paintDataCallouts(Canvas canvas, DraftingAnnotations annotations) {
    for (final mark in dataCallouts) {
      final text = layoutDraftingLettering(
        mark.text,
        size: (geometry.glyphSize * .75).clamp(8, 11),
        color: style.ink,
      );
      final placement = annotations.placeConnectedLabel(
        Size(text.width + 7, text.height + 3),
        anchor: mark.anchor,
        reach: mark.reach,
        preferred: mark.preferred,
      );
      if (placement == null) continue;
      final (:label, :start, :end) = placement;
      final badge = RRect.fromRectAndRadius(label, const Radius.circular(2));
      canvas.drawLine(start, end, _ink(.85));
      canvas.drawRRect(badge, Paint()..color = style.paper);
      canvas.drawRRect(badge, _ink(.9, color: style.fineRule));
      text.paint(
        canvas,
        label.center - Offset(text.width / 2, text.height / 2),
      );
    }
  }

  void _paintInputPorts(Canvas canvas, List<int> inputs) {
    final ink = _ink(1.2, color: style.faint);
    for (final index in inputs) {
      final port = geometry.receiverPort(index);
      final incoming = geometry.heading(level.receivers[index].incoming);
      canvas.drawLine(port - incoming * 4, port + incoming, ink);
    }
  }

  void _paintZones(Canvas canvas) => paintDraftingGrid(
    canvas,
    grid: geometry.floorRect,
    tile: geometry.tile,
    columns: _zoneColumns(level),
    rows: _zoneRows(level),
    sheet: style,
    size: (geometry.glyphSize * .8).clamp(8.0, 11.0),
  );

  void _paintPlacement(Canvas canvas) {
    if (dropSpot case final target?) {
      paintPlacementRing(
        canvas,
        geometry.project(target.position),
        radius: geometry.glyphSize + 4,
        valid: validDrop,
        sheet: style,
      );
    }
  }

  void _paintBlocks(Canvas canvas) {
    for (final block in level.blocks) {
      paintHatchedBarrier(canvas, _blockBounds(block), style);
    }
    for (final barrier in level.barriers) {
      final bounds = _blockBounds(barrier.bounds);
      switch (barrier.material) {
        case BarrierMaterial.concrete:
          paintConcreteBarrier(canvas, bounds, style);
        case BarrierMaterial.mesh:
          paintMeshBarrier(canvas, bounds, style);
      }
    }
  }

  Rect _blockBounds(math.Rectangle<double> block) =>
      _projectBounds(geometry, block);

  Offset _beamStart(BeamSegment beam, List<OpticalSource> sources) {
    if (beam.fromOptic != null) return geometry.project(beam.from);
    if (beam.source >= level.registerSourceStart &&
        beam.source < level.unpackerSourceStart) {
      return geometry.registerOutput(
        level.registers[beam.source - level.registerSourceStart],
      );
    }
    if (beam.source >= level.unpackerSourceStart) {
      return geometry.project(beam.from);
    }
    return geometry.source(sources[beam.source]);
  }

  Map<int, _ReceiverInlet> _receiverInlets(List<OpticalSource> sources) {
    final arrivals = <int, List<BeamSegment>>{};
    for (final beam in trace.segments) {
      if (beam.receiver case final index?) {
        (arrivals[index] ??= []).add(beam);
      }
    }
    final inlets = <int, _ReceiverInlet>{};
    for (final MapEntry(key: index, value: beams) in arrivals.entries) {
      final receiver = level.receivers[index];
      final axis = geometry.heading(receiver.incoming);
      final cross = Offset(-axis.dy, axis.dx);
      final port = geometry.receiverPort(index);
      final starts = [
        for (final beam in beams) _beamStart(beam, sources) - port,
      ];
      // A single offset beam also needs the collector. The rail spans the
      // accepted lanes, and its center feeds the socket on the housing.
      final lateral = starts.map((start) => _dot(start, cross).abs());
      final reach = lateral.reduce(math.max);
      if (reach < 1) continue;
      final clearance = starts
          .map((start) => -_dot(start, axis))
          .reduce(math.min);
      final depth = math.min(geometry.endpointSize * .34, clearance * .7);
      if (depth <= 0) continue;
      inlets[index] = (
        center: port - axis * depth,
        axis: axis,
        halfBar: cross * (reach + 2.5),
      );
    }
    return inlets;
  }

  (Offset, Offset) _beamSpan(
    BeamSegment beam,
    List<OpticalSource> sources,
    Map<int, _ReceiverInlet> inlets,
  ) {
    final from = _beamStart(beam, sources);
    final index = beam.receiver;
    if (index == null) return (from, _beamEnd(beam));
    final inlet = inlets[index];
    final axis =
        inlet?.axis ?? geometry.heading(level.receivers[index].incoming);
    final port = inlet?.center ?? geometry.receiverPort(index);
    return (from, from + axis * _dot(port - from, axis));
  }

  void _paintBeams(
    Canvas canvas,
    List<(Offset, Offset)> spans,
    List<OpticalSource> sources,
  ) {
    final workshop = style == SheetStyle.harborWorkshop;
    final scale = workshop
        ? sources.fold(
            1.0,
            (peak, source) => math.max(peak, source.power / 100),
          )
        : 1.0;
    if (spans.isEmpty) return;
    final transparentCrossings = style.transparentOpticalCrossings;
    // Erase only earlier beam strokes. The surface and its markings are
    // already painted and must stay visible beneath the clear gap.
    if (transparentCrossings) {
      canvas.saveLayer(geometry.floorRect.inflate(5), Paint());
    }
    const weakBeamWidth = .95;
    const standardWidth = SheetStyle.defaultOpticalFullPowerWidth;
    final peakReduction = standardWidth - style.opticalFullPowerWidth;
    for (final (index, beam) in trace.segments.indexed) {
      final (from, to) = spans[index];
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
      final color = _beamColor(beam);
      final strength = (beam.strength / scale).clamp(0.0, 1.0);
      // Line weight carries power: full beams are heavy, branches finer.
      final emphasis = strength * strength;
      final thickness = workshop
          ? workshopBeamWidth(strength)
          : weakBeamWidth +
                (standardWidth - weakBeamWidth) * emphasis -
                peakReduction * emphasis * emphasis;
      canvas.drawPath(
        path,
        Paint()
          ..color = style.paper
          ..blendMode = transparentCrossings
              ? BlendMode.clear
              : BlendMode.srcOver
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 4,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(
            alpha: workshop ? .68 + .32 * emphasis : .4 + .6 * emphasis,
          )
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
    if (transparentCrossings) canvas.restore();
    for (final (index, beam) in trace.segments.indexed) {
      final (from, to) = spans[index];
      final length = (to - from).distance;
      if (length == 0) continue;
      final heading = (to - from) / length;
      final strength = beam.strength / scale;
      final arrowScale = workshop
          ? (workshopBeamWidth(strength) / workshopBeamWidth(1)).clamp(.5, 1.0)
          : 1.0;
      if (_exitsBay(beam)) {
        // A beam leaving the bay stops short of the wall with an arrow.
        _arrowhead(canvas, to, heading, _beamColor(beam), arrowScale);
      } else if (strength >= .99 && length >= geometry.glyphSize * 4) {
        _arrowhead(
          canvas,
          from + (to - from) * .5,
          heading,
          _beamColor(beam),
          arrowScale,
        );
      }
    }
  }

  List<(Offset, Offset)> _paintRadio(Canvas canvas) => [
    for (final hop in trace.radioHops) _paintRadioPath(canvas, hop),
  ];

  (Offset, Offset) _paintRadioPath(Canvas canvas, OpticalRadioHop hop) {
    final start = geometry.project(hop.from);
    final end = geometry.project(hop.to);
    final length = (end - start).distance;
    if (length <= 1) return (start, end);
    final direction = (end - start) / length;
    final ink = _ink(1.3, color: style.beam);
    for (var step = geometry.glyphSize * 1.3; step < length; step += 9) {
      canvas.drawLine(
        start + direction * step,
        start + direction * math.min(step + 5, length),
        ink,
      );
    }
    if ((hop.blockedDistance ?? double.infinity) <= hop.reach) {
      final across = Offset(-direction.dy, direction.dx);
      canvas.drawLine(
        end - across * 4,
        end + across * 4,
        _ink(1.6, color: style.stamp),
      );
    }
    return (start, end);
  }

  bool _exitsBay(BeamSegment beam) {
    if (beam.blocked || beam.receiver != null || beam.toOptic != null) {
      return false;
    }
    final end = beam.to;
    final floor = level.floor;
    return (end.x - floor.left).abs() < 1e-6 ||
        (end.x - floor.right).abs() < 1e-6 ||
        (end.y - floor.top).abs() < 1e-6 ||
        (end.y - floor.bottom).abs() < 1e-6;
  }

  Color _beamColor(BeamSegment beam) =>
      level.alarms.contains(beam.receiver) ? style.alarmBeam : style.beam;

  Offset _beamEnd(BeamSegment beam) {
    final to = geometry.project(beam.to);
    if (!_exitsBay(beam)) return to;
    final from = geometry.project(beam.from);
    final length = (to - from).distance;
    if (length <= OpticalDeckGeometry._wallGap * 2) return to;
    return to - (to - from) / length * OpticalDeckGeometry._wallGap;
  }

  void _arrowhead(
    Canvas canvas,
    Offset tip,
    Offset direction,
    Color color,
    double scale,
  ) {
    final s = geometry.glyphSize * .55 * scale;
    final side = Offset(-direction.dy, direction.dx);
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(
          tip.dx - direction.dx * s * 1.6 + side.dx * s * .7,
          tip.dy - direction.dy * s * 1.6 + side.dy * s * .7,
        )
        ..lineTo(
          tip.dx - direction.dx * s * 1.6 - side.dx * s * .7,
          tip.dy - direction.dy * s * 1.6 - side.dy * s * .7,
        )
        ..close(),
      Paint()..color = color,
    );
  }

  Offset? _faceDirection(Optic optic) {
    final face =
        geometry.project(optic.position + optic.face) -
        geometry.project(optic.position);
    return face.distanceSquared == 0 ? null : face / face.distance;
  }

  Iterable<BeamSegment> _arrivalsAt(Optic optic) =>
      trace.segments.where((beam) => beam.toOptic == optic.id && !beam.blocked);

  Offset? _projectedFace(Optic optic) {
    final direction = _faceDirection(optic);
    if (direction == null) return null;
    final radius = geometry.glyphSize;
    var halfLength = radius * (optic.axialMirror ? .87 : .62 * math.sqrt2);
    if (optic.kind == OpticKind.mirror) {
      final arrivals = _arrivalsAt(optic).toList();
      if (arrivals.length > 1) {
        // On a stretched grid a valid second hit can extend past the symbol.
        final center = geometry.project(optic.position);
        for (final beam in arrivals) {
          halfLength = math.max(
            halfLength,
            (geometry.project(beam.to) - center).distance,
          );
        }
      }
    }
    return direction * halfLength;
  }

  void _paintOptic(Canvas canvas, Optic optic, {double opacity = 1}) =>
      symbols.paintOptic(
        canvas,
        OpticGlyph(
          center: geometry.project(optic.position),
          radius: geometry.glyphSize,
          kind: optic.kind,
          turned: optic.turned,
          axialMirror: optic.axialMirror,
          projectedFace: _projectedFace(optic),
          fixed: optic.fixed,
          opacity: opacity,
          fitted: optic.blueprint != null,
          mark: optic.blueprint?.mark.icon,
          artwork: artwork,
          power: symbols == PartSymbols.glass
              ? trace.segments
                    .where((beam) => beam.toOptic == optic.id)
                    .fold(0.0, (total, beam) => total + beam.strength * 100)
              : 0,
        ),
        style,
      );

  /// Gives each optic a single angle note at a live reflection.
  /// The end of the arc at the mirror face also gives its leader a direction.
  Map<String, double> _paintAngleNotes(
    Canvas canvas,
    DraftingAnnotations annotations,
  ) {
    final leaders = <String, double>{};
    final radius = geometry.glyphSize * 1.75;
    final text = layoutDraftingLettering(
      '45°',
      size: (geometry.glyphSize * .75).clamp(8.0, 11.0),
      color: style.faint,
    );
    optics:
    for (final optic in _placed) {
      if (optic.kind == OpticKind.workbenchSplitter ||
          optic.kind == OpticKind.inverter ||
          optic.kind == OpticKind.repeater ||
          optic.converter != null) {
        continue;
      }
      final opticCenter = geometry.project(optic.position);
      final mirror = _faceDirection(optic)?.direction;
      if (mirror == null) continue;
      final arrivals = _arrivalsAt(optic).toList();
      for (final incoming in arrivals) {
        final center = geometry.project(incoming.to);
        final inHeading = _heading(incoming);
        for (final out in trace.segments) {
          if (out.fromOptic != optic.id ||
              out.source != incoming.source ||
              out.from != incoming.to) {
            continue;
          }
          final turn = _wrap(_heading(out) - inHeading).abs();
          if ((turn - math.pi / 2).abs() > .1) continue;
          ({double start, double sweep, Rect label})? choice;
          for (final start in [_heading(out), inHeading + math.pi]) {
            var sweep = _wrap(mirror - start);
            if (sweep.abs() > math.pi / 2) sweep = _wrap(sweep + math.pi);
            final arcMiddle =
                center + Offset.fromDirection(start + sweep / 2, radius);
            if ((arcMiddle - opticCenter).distance < geometry.glyphSize + 4) {
              continue;
            }
            // Far enough out along the bisector that the lettering clears
            // both rays forming the angle.
            final label =
                center +
                Offset.fromDirection(
                  start + sweep / 2,
                  math.max(
                    radius + geometry.glyphSize,
                    14 / math.sin(math.pi / 8),
                  ),
                );
            if (annotations.placeLabel(text.size, [label]) case final area?) {
              choice = (start: start, sweep: sweep, label: area);
              break;
            }
          }
          if (choice == null) continue;
          final (:start, :sweep, :label) = choice;
          if (optic.kind == OpticKind.mirror) {
            leaders[optic.id] = start + sweep;
            if (arrivals.length == 1 &&
                (center - opticCenter).distanceSquared < .25) {
              _paintMirrorDatum(canvas, center, start + math.pi);
            }
          }
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: radius),
            start,
            sweep,
            false,
            _ink(.7, color: style.faint),
          );
          annotations.reserve(
            Rect.fromCircle(
              center: center + Offset.fromDirection(start + sweep / 2, radius),
              radius: geometry.glyphSize * .65,
            ),
          );
          text.paint(canvas, label.topLeft);
          continue optics;
        }
      }
    }
    text.dispose();
    return leaders;
  }

  /// A short witness mark on the free end of the ray's axis.
  void _paintMirrorDatum(Canvas canvas, Offset center, double heading) {
    final direction = Offset.fromDirection(heading);
    final radius = geometry.glyphSize;
    final start = center + direction * (radius + 1);
    final end = start + direction * (radius * .36).clamp(3.0, 6.0);
    if (!geometry.floorRect.deflate(3).contains(end)) return;
    final middle = (start + end) / 2;
    if (trace.segments.any(
      (beam) =>
          distanceToDraftingSegment(
            middle,
            geometry.project(beam.from),
            geometry.project(beam.to),
          ) <
          4,
    )) {
      return;
    }
    canvas.drawLine(start, end, _ink(.75, color: style.faint));
  }

  double _heading(BeamSegment beam) =>
      (geometry.project(beam.to) - geometry.project(beam.from)).direction;

  double _wrap(double angle) => math.atan2(math.sin(angle), math.cos(angle));

  List<_OpticalPartCallout> _partCallouts(List<OpticalSource> sources) => [
    for (final (index, source) in sources.indexed)
      _sourceCallout(index, source),
    for (final optic in _placed)
      _OpticalPartCallout(
        label: level.opticPartLabel(optic.id),
        anchor: geometry.project(optic.position),
        reach:
            geometry.glyphSize +
            (!optic.fixed && symbols == PartSymbols.drafting ? 3 : 0),
        mirrorId: optic.kind == OpticKind.mirror ? optic.id : null,
      ),
    for (var index = 0; index < level.receivers.length; index++)
      if (!level.internalInput(index))
        _OpticalPartCallout(
          label: level.receiverPartLabel(index),
          anchor: geometry.receiver(index),
          reach: geometry.endpointSize * .26,
        ),
    for (final register in level.registers)
      _OpticalPartCallout(
        label: level.receiverPartLabel(register.input),
        anchor: geometry.registerBounds(register).center,
        reach: geometry.registerBounds(register).width / 2,
      ),
    if (level.wordMatcher case final matcher?)
      _OpticalPartCallout(
        label: level.receiverPartLabel(matcher.inputs.first),
        anchor: geometry.wordMatcherBounds(matcher).bottomCenter,
        reach: 0,
        preferredHeading: math.pi / 2,
      ),
    if (level.unpacker case final unpacker?)
      _OpticalPartCallout(
        label: level.receiverPartLabel(unpacker.input),
        anchor: _blockBounds(unpacker.body).topCenter,
        reach: 0,
        preferredHeading: -math.pi / 2,
      ),
    for (final gate in level.gates)
      _OpticalPartCallout(
        label: level.receiverPartLabel(gate.a),
        anchor: _blockBounds(gate.body).topCenter,
        reach: 0,
        preferredHeading: -math.pi / 2,
      ),
    for (final (index, antenna) in level.antennas.indexed)
      _OpticalPartCallout(
        label: level.antennaPartLabel(index),
        anchor: geometry.project(antenna.position),
        reach: geometry.endpointSize * .36,
      ),
  ];

  _OpticalPartCallout _sourceCallout(int index, OpticalSource source) {
    final forward = geometry.heading(source.direction);
    return _OpticalPartCallout(
      label: level.sourcePartLabel(index),
      anchor: geometry.source(source),
      reach: geometry.endpointSize * .3,
      source: true,
      preferredHeading:
          (Offset(-forward.dy, forward.dx) - forward * .45).direction,
      reachAt: symbols == PartSymbols.drafting
          ? (direction) => _sourceCasingRadius(direction, forward)
          : null,
    );
  }

  double _sourceCasingRadius(Offset direction, Offset forward) {
    final along = direction.dx * forward.dx + direction.dy * forward.dy;
    final across = direction.dy * forward.dx - direction.dx * forward.dy;
    const casing = DraftingSymbols.sourceCasing;
    return geometry.endpointSize *
        math.min(
          along < 0 ? casing.left / along : casing.right / along,
          across < 0 ? casing.top / across : casing.bottom / across,
        );
  }

  @override
  bool shouldRepaint(_OpticalDrawing oldDelegate) =>
      style != oldDelegate.style ||
      symbols != oldDelegate.symbols ||
      artwork != oldDelegate.artwork ||
      geometry.size != oldDelegate.geometry.size ||
      geometry.level != oldDelegate.geometry.level ||
      geometry.fill != oldDelegate.geometry.fill ||
      layout != oldDelegate.layout ||
      trace != oldDelegate.trace ||
      dataCallouts != oldDelegate.dataCallouts ||
      awardBounds != oldDelegate.awardBounds ||
      travel != oldDelegate.travel ||
      travelPosition != oldDelegate.travelPosition ||
      held != oldDelegate.held ||
      dropSpot != oldDelegate.dropSpot ||
      validDrop != oldDelegate.validDrop;
}

class _OpticalPartCallout {
  const _OpticalPartCallout({
    required this.label,
    required this.anchor,
    required this.reach,
    this.source = false,
    this.preferredHeading,
    this.mirrorId,
    this.reachAt,
  });

  final String label;
  final Offset anchor;
  final double reach;
  final bool source;
  final double? preferredHeading;
  final String? mirrorId;
  final double Function(Offset)? reachAt;
}
