import 'dart:math' as math;
import 'dart:ui' as ui show Image;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'board_marks.dart';
import 'board_viewport.dart';
import 'drafting_annotations.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'optical_bay.dart' show BarrierMaterial;
import 'part_symbols.dart';
import 'placement_marks.dart';
import 'placement_nodes.dart';
import 'radio_propagation.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'signal_board_state.dart';
import 'signal_wiring.dart';

enum SignalSocketMark { selected, confirm }

typedef SignalOutput = ({String id, int port});
typedef SignalPlacement = ({String id, PlacementNode? node, bool valid});

/// Projects board coordinates to the interior of the grid.
class SignalBoardGeometry {
  factory SignalBoardGeometry(SignalBoard board, Size available) {
    if (!board.devices.any((device) => device.radioRange > 0)) {
      return SignalBoardGeometry._forGrid(board, available);
    }
    // Square cells keep the coverage rings circular and to scale.
    final step = math.min(
      available.width / board.size,
      available.height / board.height,
    );
    final size = Size(board.size * step, board.height * step);
    return SignalBoardGeometry._forGrid(
      board,
      size,
      origin: available.center(Offset.zero) - size.center(Offset.zero),
    );
  }

  SignalBoardGeometry._forGrid(
    SignalBoard board,
    this.size, {
    this.origin = Offset.zero,
  }) : tile = Size(size.width / board.size, size.height / board.height);

  final Size size;
  final Size tile;
  final Offset origin;

  Rect get bounds => origin & size;
  Size get partSize => tile * SignalBoard.partSize;

  Offset _scale(SignalPoint point) =>
      Offset(point.x * tile.width, point.y * tile.height);

  Offset project(SignalPoint point) => origin + _scale(point);

  SignalPoint unproject(Offset point) {
    final local = point - origin;
    return SignalPoint(local.dx / tile.width, local.dy / tile.height);
  }

  Rect partBounds(SignalPoint position) => Rect.fromCenter(
    center: project(position),
    width: partSize.width,
    height: partSize.height,
  );

  Offset socketOffset(SignalSocket socket, {required bool flipped}) =>
      _scale(SignalBoard.socketOffset(socket, flipped: flipped));

  Map<SignalSocket, Offset> socketCenters(
    SignalDevice device, {
    required Offset center,
    required bool flipped,
  }) => {
    for (final socket in device.sockets)
      socket: center + socketOffset(socket, flipped: flipped),
  };

  /// The under-part reading sits clear of the bottom jack on wide splitters.
  Rect readoutBounds(SignalDevice device, {required bool flipped}) {
    final size = partSize;
    final reserved = device.outputs > 2 ? size.width * .25 : 0.0;
    return Rect.fromLTWH(
      flipped ? reserved : 0,
      size.height * .72,
      size.width - reserved,
      size.height * .27,
    );
  }

  SignalSocket? socketAt(
    Offset point,
    Map<SignalSocket, Offset> sockets, {
    Offset? partCenter,
  }) {
    const touchRadius = 22.0;
    var nearest = touchRadius;
    SignalSocket? hit;
    for (final MapEntry(key: socket, value: center) in sockets.entries) {
      final distance = (point - center).distance;
      // Reserve the center of the part for body taps, holds and double taps.
      if (partCenter != null &&
          distance > (partCenter - center).distance * .65) {
        continue;
      }
      if (distance < nearest) {
        nearest = distance;
        hit = socket;
      }
    }
    return hit;
  }

  Rect wallBounds(RadioWall wall) {
    final start = project(SignalPoint(wall.x, wall.top));
    final halfWidth = tile.shortestSide * .065;
    return Rect.fromLTRB(
      start.dx - halfWidth,
      start.dy,
      start.dx + halfWidth,
      project(SignalPoint(wall.x, wall.bottom)).dy,
    );
  }

  Rect interferenceBounds(math.Rectangle<double> zone) => Rect.fromPoints(
    project(SignalPoint(zone.left, zone.top)),
    project(SignalPoint(zone.right, zone.bottom)),
  );

  Rect feedthroughBounds(SignalPoint jack) =>
      Rect.fromCenter(center: project(jack), width: 11, height: 11);
}

/// Renders a wired board. The caller supplies the displayed snapshot and
/// builds each part's controls, including any gestures used by the mode.
class SignalPlayfield extends StatelessWidget {
  const SignalPlayfield({
    super.key,
    required this.state,
    required this.positions,
    required this.beyondReach,
    required this.deliveries,
    required this.buildPart,
    this.inspectedPart,
    this.surfaceKey,
    this.onBackgroundTap,
    this.onSocketTap,
    this.socketMarks = const {},
    this.onCableDoubleTap,
    this.placement,
    this.selectedOutput,
    this.preview,
    this.previewType = LeadType.patch,
    this.previewRejected = false,
    this.animatedRevision,
  });

  final SignalBoardState state;
  final Map<String, SignalPoint> positions;
  final Set<SignalLink> beyondReach;
  final Map<SignalLink, SignalDelivery> deliveries;
  final Widget Function(SignalDevice device, SignalBoardGeometry geometry)
  buildPart;
  final String? inspectedPart;
  final Key? surfaceKey;
  final VoidCallback? onBackgroundTap;
  final ValueChanged<SignalSocket>? onSocketTap;
  final Map<SignalSocket, SignalSocketMark> socketMarks;
  final ValueChanged<SignalLink>? onCableDoubleTap;
  final SignalPlacement? placement;
  final SignalOutput? selectedOutput;
  final SignalLink? preview;
  final LeadType previewType;
  final bool previewRejected;
  final int? animatedRevision;

  SignalBoard get _board => state.board;

  @override
  Widget build(BuildContext context) => DraftingPlayfield(
    builder: (context, size) {
      final available = draftingGridMargins.deflateSize(size);
      if (available.isEmpty) return const SizedBox.shrink();
      final geometry = SignalBoardGeometry(_board, available);
      final sheet = context.sheet;
      final drag = placement;
      final socketCenters = _socketCenters(geometry);
      final routes = _routes(geometry);
      final candidate = preview;
      final previewRoute = candidate == null
          ? null
          : _routes(
              geometry,
              included: {...state.links, candidate},
            ).where((route) => route.link == candidate).firstOrNull;
      final lightSpans = _lightSpans(geometry);
      final marks = BoardMarks.maybeOf(context);
      final zoomBounds = BoardViewport.zoomBounds(size)
          .shift(-draftingGridMargins.topLeft);
      final traces = [
        for (final span in lightSpans) (span.from, span.to),
        for (final route in [...routes, ?previewRoute])
          for (var index = 1; index < route.points.length; index++)
            (route.points[index - 1], route.points[index]),
      ];
      final awardBounds = marks?.locate(
        geometry.bounds,
        obstacles: [
          zoomBounds,
          for (final point in positions.values) geometry.partBounds(point),
          for (final wall in _board.radioWalls) geometry.wallBounds(wall),
        ],
        traces: traces,
      );
      final inspected = drag?.id ?? inspectedPart;
      final mast = selectedOutput == null && positions.containsKey(inspected)
          ? _board.device(inspected!)
          : null;

      Widget part(SignalDevice device) => Positioned.fromRect(
        key: ValueKey(device.id),
        rect: geometry.partBounds(
          positions[device.id] ?? state.positions[device.id]!,
        ),
        child: buildPart(device, geometry),
      );

      Widget draw(ui.Image? artwork) => CustomPaint(
        key: const ValueKey('signal-grid'),
        painter: _SignalGrid(geometry, _board, sheet, artwork),
        child: Padding(
          padding: draftingGridMargins,
          child: ClipRect(
            key: const ValueKey('signal-playfield'),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: (details) {
                final socket = geometry.socketAt(
                  details.localPosition,
                  socketCenters,
                );
                if (socket != null && onSocketTap != null) {
                  onSocketTap!(socket);
                  return;
                }
                onBackgroundTap?.call();
              },
              child: Stack(
                key: surfaceKey,
                fit: StackFit.expand,
                children: [
                  if (mast != null && mast.radioRange > 0)
                    IgnorePointer(
                      child: CustomPaint(
                        key: const ValueKey('signal-radio-coverage'),
                        painter: _radioCoverage(
                          mast,
                          geometry,
                          sheet,
                          obstacles: [zoomBounds, ?awardBounds],
                          traces: traces,
                        ),
                      ),
                    ),
                  _wiring(context, geometry, sheet, routes),
                  if (state.light != null)
                    IgnorePointer(
                      child: CustomPaint(
                        key: const ValueKey('signal-light-path'),
                        painter: _SignalLight(sheet, lightSpans),
                      ),
                    ),
                  if (previewRoute != null)
                    IgnorePointer(
                      child: CustomPaint(
                        key: const ValueKey('signal-cable-preview'),
                        painter: _CablePreview(
                          previewRoute.path,
                          sheet,
                          rejected: previewRejected,
                        ),
                      ),
                    ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _SignalAnnotations(
                        strings: GameStrings.of(context),
                        geometry: geometry,
                        sheet: sheet,
                        state: state,
                        positions: positions,
                        routes: routes,
                        preview: previewRoute,
                        jacks: socketCenters.values.toList(),
                        lightSpans: lightSpans,
                        inspectedPart: inspectedPart,
                        awardBounds: awardBounds,
                      ),
                    ),
                  ),
                  if (onCableDoubleTap case final disconnect?)
                    for (final route in routes)
                      GestureDetector(
                        key: ValueKey(route.link),
                        excludeFromSemantics: true,
                        onDoubleTap: () => disconnect(route.link),
                        child: CustomPaint(
                          foregroundPainter: _CableTouchTarget(
                            routes,
                            route.link,
                          ),
                        ),
                      ),
                  for (final device in _board.devices)
                    if (device.id != drag?.id &&
                        positions.containsKey(device.id))
                      part(device),
                  if (drag != null) part(_board.device(drag.id)!),
                  if (socketMarks.isNotEmpty)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _SocketMarks(
                          {
                            for (final MapEntry(key: socket, value: mark)
                                in socketMarks.entries)
                              if (socketCenters[socket] case final center?)
                                center: mark,
                          },
                          geometry.tile.shortestSide,
                          sheet,
                        ),
                      ),
                    ),
                  if (drag?.node case final target?)
                    IgnorePointer(
                      child: CustomPaint(
                        key: const ValueKey('signal-placement-marks'),
                        painter: _SignalPlacementRing(
                          geometry.project(target.position),
                          drag!.valid,
                          geometry.partSize.shortestSide * .57,
                          sheet,
                        ),
                      ),
                    ),
                  if (awardBounds != null) marks!.at(awardBounds),
                ],
              ),
            ),
          ),
        ),
      );
      return sheet == SheetStyle.brass && _board.feedthroughs.isNotEmpty
          ? BrassArtwork(atlas: BrassAtlas.fittings, builder: draw)
          : draw(null);
    },
  );

  _RadioCoverage _radioCoverage(
    SignalDevice mast,
    SignalBoardGeometry geometry,
    SheetStyle sheet, {
    required List<Rect> obstacles,
    required List<(Offset, Offset)> traces,
  }) => _RadioCoverage(
    origin: geometry.project(positions[mast.id]!),
    tile: geometry.tile.shortestSide,
    range: mast.radioRange,
    loss: _board.radioLoss,
    obstacles: [
      for (final point in positions.values) geometry.partBounds(point),
      for (final wall in _board.radioWalls) geometry.wallBounds(wall),
      ...obstacles,
    ],
    traces: traces,
    emitted: deliveries.entries
        .where((entry) => entry.key.to == mast.id)
        .firstOrNull
        ?.value
        .strength,
    sheet: sheet,
  );

  Widget _wiring(
    BuildContext context,
    SignalBoardGeometry geometry,
    SheetStyle sheet,
    List<SignalCablePath> routes,
  ) {
    final opacities = {
      for (final link in state.links)
        link: signalCableOpacity(
          _board.distance(
                link,
                positions,
                flipped: state.flipped,
                type: state.leadType(link),
              ) /
              _board.leadReach(link.from, state.leadType(link)),
        ),
    };
    final sourceStrength = _board.devices
        .where((device) => device.kind == SignalDeviceKind.transmitter)
        .fold(1.0, (maximum, device) => math.max(maximum, device.strength));
    final alternateSources = {
      for (final part in _board.devices)
        if (part.alternateTint) part.id,
    };
    final hops = deliveries.values.fold(
      0,
      (count, delivery) => math.max(count, delivery.hop + 1),
    );
    final animate =
        animatedRevision != null &&
        !MediaQuery.disableAnimationsOf(context) &&
        hops > 0;
    final output = selectedOutput;
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: ValueKey((animatedRevision, animate)),
        tween: Tween(
          begin: animate ? 0 : hops.toDouble(),
          end: hops.toDouble(),
        ),
        duration: animate ? Duration(milliseconds: hops * 320) : Duration.zero,
        builder: (context, time, _) => CustomPaint(
          painter: SignalWiring(
            sheet: sheet,
            routes: routes,
            alternateSources: alternateSources,
            beyondReach: beyondReach,
            opacities: opacities,
            deliveries: deliveries,
            referenceUnits: sourceStrength,
            time: time,
            selectedOutput: output == null
                ? null
                : geometry.project(
                    positions[output.id]! +
                        SignalBoard.outputPort(
                          output.port,
                          flipped: state.flipped.contains(output.id),
                        ),
                  ),
            reach: output == null
                ? null
                : geometry.tile * _board.device(output.id)!.range.toDouble(),
          ),
        ),
      ),
    );
  }

  List<SignalCablePath> _routes(
    SignalBoardGeometry display, {
    Iterable<SignalLink>? included,
  }) {
    final links = included ?? state.links;
    // Route on square cells, then project the result to the displayed grid.
    final step = display.tile.shortestSide;
    final size = Size(step * _board.size, step * _board.height);
    final geometry = SignalBoardGeometry._forGrid(_board, size);
    final ports = {
      for (final link in links)
        link: _board.linkPorts(link, positions, flipped: state.flipped),
    };
    final routes = layoutSignalCables(
      ports.map(
        (link, pair) => MapEntry(link, (
          from: geometry.project(pair.from),
          to: geometry.project(pair.to),
        )),
      ),
      [
        ...links.where(beyondReach.contains),
        ...links.where((link) => !beyondReach.contains(link)),
      ],
      bounds: (Offset.zero & size).deflate(1),
      parts: positions.values.map(geometry.partBounds).toList(),
      lead: SignalBoard.cableLead * step,
      jacks: _socketCenters(geometry).values.toList(),
      directions: {
        for (final link in links)
          link: (
            from: _direction(
              SignalBoard.outputDirection(
                link.output,
                flipped: state.flipped.contains(link.from),
              ),
            ),
            to: Offset(state.flipped.contains(link.to) ? 1 : -1, 0),
          ),
      },
      routesByLink: {
        for (final link in links)
          if (_board.cableRoute(
                link,
                positions,
                flipped: state.flipped,
                type: link == preview ? previewType : state.leadType(link),
              )
              case final route?)
            link: route.points.map(geometry.project).toList(),
      },
    );
    Offset project(Offset point) => display.project(geometry.unproject(point));
    return [
      for (final route in routes)
        SignalCablePath(
          route.link,
          route.points.map(project).toList(),
          route.overpasses.map(project).toList(),
        ),
    ];
  }

  Map<SignalSocket, Offset> _socketCenters(SignalBoardGeometry geometry) => {
    for (final device in _board.devices)
      if (positions.containsKey(device.id))
        ...geometry.socketCenters(
          device,
          center: geometry.project(positions[device.id]!),
          flipped: state.flipped.contains(device.id),
        ),
  };

  List<_SignalLightSpan> _lightSpans(SignalBoardGeometry geometry) {
    final light = state.light;
    if (light == null) return const [];
    final powered = {
      for (final link in deliveries.keys)
        if (link.output >= 0) link.to,
    };
    Offset project(SignalPoint point) =>
        geometry.project(SignalPoint(point.x, -point.y));
    return [
      for (final beam in light.paths.segments)
        if (powered.contains(light.emitters[beam.source].id))
          (
            from: project(beam.from),
            to: project(beam.to),
            strength: beam.strength,
            blocked: beam.blocked,
          ),
    ];
  }

  static Offset _direction(SignalPoint point) => Offset(point.x, point.y);
}

class _SocketMarks extends CustomPainter {
  const _SocketMarks(this.marks, this.step, this.sheet);

  final Map<Offset, SignalSocketMark> marks;
  final double step;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (step * .13).clamp(3.0, 8.0);
    final accent = Paint()..color = sheet.beam;
    final outline = Paint()
      ..color = sheet.beam
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final paper = Paint()
      ..color = sheet.paper
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    for (final mark in SignalSocketMark.values) {
      for (final entry in marks.entries.where((entry) => entry.value == mark)) {
        final center = entry.key;
        if (mark == SignalSocketMark.confirm) {
          final target = RRect.fromRectAndRadius(
            Rect.fromCircle(center: center, radius: radius),
            const Radius.circular(1.5),
          );
          canvas.drawRRect(target, paper);
          canvas.drawRRect(target, outline);
        } else {
          canvas.drawCircle(center, radius, paper);
          canvas.drawCircle(center, radius, outline);
        }
        canvas.drawCircle(center, radius * .55, accent);
      }
    }
  }

  @override
  bool shouldRepaint(_SocketMarks oldDelegate) =>
      !mapEquals(marks, oldDelegate.marks) ||
      step != oldDelegate.step ||
      sheet != oldDelegate.sheet;
}

typedef _SignalLightSpan = ({
  Offset from,
  Offset to,
  double strength,
  bool blocked,
});

class _SignalLight extends CustomPainter {
  const _SignalLight(this.sheet, this.spans);

  final SheetStyle sheet;
  final List<_SignalLightSpan> spans;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = sheet.beam
      ..strokeCap = StrokeCap.round;
    final workshop = sheet == SheetStyle.harborWorkshop;
    for (final span in spans) {
      paint.strokeWidth = workshop
          ? workshopBeamWidth(span.strength)
          : 1 + 2 * span.strength;
      canvas.drawLine(span.from, span.to, paint);
      if (span.blocked) {
        canvas.drawCircle(
          span.to,
          workshop ? paint.strokeWidth / 2 + .8 : 2.5,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SignalLight oldDelegate) =>
      sheet != oldDelegate.sheet || !listEquals(spans, oldDelegate.spans);
}

class _CableTouchTarget extends CustomPainter {
  const _CableTouchTarget(this.routes, this.link);

  final List<SignalCablePath> routes;
  final SignalLink link;

  @override
  bool hitTest(Offset point) => signalCableAt(routes, point) == link;

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(_CableTouchTarget oldDelegate) => false;
}

class _SignalAnnotations extends CustomPainter {
  const _SignalAnnotations({
    required this.strings,
    required this.geometry,
    required this.sheet,
    required this.state,
    required this.positions,
    required this.routes,
    required this.preview,
    required this.lightSpans,
    required this.jacks,
    required this.inspectedPart,
    required this.awardBounds,
  });

  final SignalBoardGeometry geometry;
  final SheetStyle sheet;
  final SignalBoardState state;
  final Map<String, SignalPoint> positions;
  final List<SignalCablePath> routes;
  final SignalCablePath? preview;
  final List<_SignalLightSpan> lightSpans;
  final List<Offset> jacks;
  final String? inspectedPart;
  final Rect? awardBounds;

  @override
  void paint(Canvas canvas, Size size) {
    final step = geometry.tile.shortestSide;
    final radius = (step * .19).clamp(6.0, 9.0);
    final reach = step * .22;
    final board = state.board;
    final segments = [
      for (final span in lightSpans) (span.from, span.to),
      for (final route in [...routes, ?preview])
        for (var i = 1; i < route.points.length; i++)
          (route.points[i - 1], route.points[i]),
    ];
    final readouts = [
      for (final device in board.devices)
        if (device.opticKind == null && positions.containsKey(device.id))
          geometry.partBounds(positions[device.id]!).topLeft +
              geometry
                  .readoutBounds(
                    device,
                    flipped: state.flipped.contains(device.id),
                  )
                  .center,
    ];
    final annotations = DraftingAnnotations(
      bounds: Offset.zero & size,
      traces: segments,
      obstacles: [
        for (final point in positions.values)
          Rect.fromCenter(
            center: geometry
                .project(point)
                .translate(0, geometry.tile.height * .08),
            width: geometry.partSize.width * .76,
            height: geometry.partSize.height * .77,
          ),
        for (final jack in jacks) Rect.fromCircle(center: jack, radius: 4),
        ?awardBounds,
        for (final wall in board.radioWalls) geometry.wallBounds(wall),
        for (final zone in board.interferenceZones)
          geometry.interferenceBounds(zone),
        for (final jack in board.feedthroughs.keys)
          geometry.feedthroughBounds(jack),
      ],
      leaderObstacles: [
        for (final jack in jacks) (center: jack, radius: 4.0),
        for (final reading in readouts) (center: reading, radius: step * .18),
      ],
    );
    _paintObstacleLabels(canvas, annotations);
    annotations.paintPartCallouts(
      canvas,
      [
        for (final device in board.devices)
          if (positions.containsKey(device.id))
            (
              label: board.partLabel(device.id),
              anchor: geometry.project(positions[device.id]!),
              reach: reach,
              preferredOffset: null,
              reachAt: null,
            ),
      ],
      radius: radius,
      gaps: [
        if (!sheet.showsDraftingNotes) step * .12,
        step * .32,
        step * .50,
        step * .70,
        step * .94,
        step * 1.18,
      ],
      sheet: sheet,
    );

    if (!sheet.showsDraftingNotes) return;

    // Write the evaluator's jack-to-jack length alongside the inspected
    // lead. The small bends on the sheet are routing marks.
    final route = routes
        .where(
          (route) =>
              route.link.from == inspectedPart ||
              route.link.to == inspectedPart,
        )
        .firstOrNull;
    if (route == null) return;
    final length = state.board.distance(
      route.link,
      positions,
      flipped: state.flipped,
      type: state.leadType(route.link),
    );
    final label = strings.translate('{length} TILES', {
      'length': length.toStringAsFixed(2),
    });
    final spans = [
      for (var i = 1; i < route.points.length; i++)
        (route.points[i - 1], route.points[i]),
    ]..sort((a, b) => (b.$2 - b.$1).distance.compareTo((a.$2 - a.$1).distance));
    final lettering = layoutDraftingLettering(
      label,
      size: 10,
      color: sheet.ink,
    );
    final note = annotations.placeLabel(lettering.size, [
      for (final (from, to) in spans)
        if ((to - from).distance >= 27)
          for (final sign in [-1, 1])
            (from + to) / 2 +
                ((to - from).dx.abs() > (to - from).dy.abs()
                    ? Offset(0, sign * 15.0)
                    : Offset(sign * (lettering.width / 2 + 8), 0)),
    ]);
    if (note != null) lettering.paint(canvas, note.topLeft);
    lettering.dispose();
  }

  final GameStrings strings;

  void _paintObstacleLabels(Canvas canvas, DraftingAnnotations annotations) {
    final board = state.board;
    final zones = sheet.showsDraftingNotes
        ? board.interferenceZones
        : const <math.Rectangle<double>>[];
    for (final zone in zones) {
      final area = geometry.interferenceBounds(zone);
      final text = layoutDraftingLettering(
        strings.translate('INTERFERENCE'),
        size: 9,
        color: sheet.ink,
      );
      final gap = text.height / 2 + 5;
      final label = annotations.placeLabel(text.size, [
        area.bottomCenter.translate(0, gap),
        area.topCenter.translate(0, -gap),
        area.centerRight.translate(text.width / 2 + 5, 0),
        area.centerLeft.translate(-text.width / 2 - 5, 0),
      ]);
      if (label != null) text.paint(canvas, label.topLeft);
      text.dispose();
    }
    for (final MapEntry(key: jack, value: types)
        in board.feedthroughs.entries) {
      final box = geometry.feedthroughBounds(jack);
      final text = layoutDraftingLettering(
        [
          for (final type in LeadType.values)
            if (types.contains(type))
              strings.translate(type.label).toUpperCase(),
        ].join(' / '),
        size: 9,
        color: sheet.ink,
      );
      final width = text.width / 2 + box.width / 2 + 12;
      final label = annotations.placeLabel(text.size, [
        for (final dy in [19.0, 29.0, -19.0, -29.0])
          for (final dx in [width, -width]) box.center.translate(dx, dy),
      ]);
      if (label != null) {
        final right = label.center.dx > box.center.dx;
        final below = label.center.dy > box.center.dy;
        final start = below
            ? (right ? box.bottomRight : box.bottomLeft)
            : (right ? box.topRight : box.topLeft);
        final end = right
            ? label.centerLeft.translate(-2, 0)
            : label.centerRight.translate(2, 0);
        canvas.drawLine(
          start,
          end,
          Paint()
            ..color = sheet.fineRule
            ..strokeWidth = .8,
        );
        text.paint(canvas, label.topLeft);
      }
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_SignalAnnotations oldDelegate) =>
      strings != oldDelegate.strings ||
      geometry.tile != oldDelegate.geometry.tile ||
      sheet != oldDelegate.sheet ||
      state != oldDelegate.state ||
      positions != oldDelegate.positions ||
      routes != oldDelegate.routes ||
      !listEquals(lightSpans, oldDelegate.lightSpans) ||
      preview != oldDelegate.preview ||
      inspectedPart != oldDelegate.inspectedPart ||
      awardBounds != oldDelegate.awardBounds;
}

class _SignalGrid extends CustomPainter {
  const _SignalGrid(this.geometry, this.board, this.sheet, this.artwork);

  final SignalBoardGeometry geometry;
  final SignalBoard board;
  final SheetStyle sheet;
  final ui.Image? artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = draftingGridMargins.deflateRect(Offset.zero & size);
    final grid = geometry.bounds.shift(frame.topLeft);
    paintDraftingGrid(
      canvas,
      grid: grid,
      frame: frame,
      tile: geometry.tile,
      columns: board.size.round(),
      rows: board.height.round(),
      sheet: sheet,
      size: 10,
    );
    for (final wall in board.radioWalls) {
      final bounds = geometry.wallBounds(wall).shift(frame.topLeft);
      if (wall.material == BarrierMaterial.concrete) {
        paintConcreteBarrier(canvas, bounds, sheet);
      } else if (sheet == SheetStyle.harborWorkshop ||
          sheet == SheetStyle.brass) {
        paintMeshBarrier(canvas, bounds, sheet);
      } else {
        final mesh = Paint()
          ..color = sheet.fineRule
          ..strokeWidth = 1.1;
        for (var y = bounds.top; y < bounds.bottom; y += 4) {
          canvas.drawLine(
            Offset(bounds.left, y),
            Offset(bounds.right, y),
            mesh,
          );
        }
        canvas.drawRect(bounds, mesh..style = PaintingStyle.stroke);
      }
    }
    for (final zone in board.interferenceZones) {
      final area = geometry.interferenceBounds(zone).shift(frame.topLeft);
      paintInterferenceZone(canvas, area, sheet);
    }
    for (final jack in board.feedthroughs.keys) {
      final box = geometry.feedthroughBounds(jack).shift(frame.topLeft);
      if (artwork case final image?) {
        BrassSymbols.paintFeedthrough(canvas, image, box);
      } else {
        paintFeedthrough(canvas, box, sheet);
      }
    }
  }

  @override
  bool shouldRepaint(_SignalGrid oldDelegate) =>
      geometry.bounds != oldDelegate.geometry.bounds ||
      board != oldDelegate.board ||
      sheet != oldDelegate.sheet ||
      artwork != oldDelegate.artwork;
}

class _CablePreview extends CustomPainter {
  const _CablePreview(this.path, this.sheet, {required this.rejected});

  final Path path;
  final SheetStyle sheet;
  final bool rejected;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2
      ..color = rejected ? sheet.stamp : sheet.ink;
    final line = path.computeMetrics().firstOrNull;
    if (line == null) return;
    for (var start = 0.0; start < line.length; start += 8) {
      canvas.drawPath(line.extractPath(start, start + 4), paint);
    }
  }

  @override
  bool shouldRepaint(_CablePreview oldDelegate) =>
      path != oldDelegate.path ||
      sheet != oldDelegate.sheet ||
      rejected != oldDelegate.rejected;
}

class _SignalPlacementRing extends CustomPainter {
  const _SignalPlacementRing(this.center, this.valid, this.radius, this.sheet);

  final Offset center;
  final bool valid;
  final double radius;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) => paintPlacementRing(
    canvas,
    center,
    valid: valid,
    radius: radius,
    sheet: sheet,
  );

  @override
  bool shouldRepaint(_SignalPlacementRing oldDelegate) =>
      center != oldDelegate.center ||
      valid != oldDelegate.valid ||
      radius != oldDelegate.radius ||
      sheet != oldDelegate.sheet;
}

class _RadioCoverage extends CustomPainter {
  const _RadioCoverage({
    required this.origin,
    required this.tile,
    required this.range,
    required this.loss,
    required this.obstacles,
    required this.traces,
    required this.emitted,
    required this.sheet,
  });

  final Offset origin;
  final double tile;
  final int range;
  final RadioLoss loss;
  final List<Rect> obstacles;
  final List<(Offset, Offset)> traces;
  final double? emitted;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    Rect at(int step) => Rect.fromCircle(center: origin, radius: tile * step);
    final power = emitted ?? 0;
    for (var step = 1; step <= range; step++) {
      final distance = step - .5;
      final strength = power > 0
          ? radioStrength(power, distance, loss: loss) / power
          : 1 - distance / range;
      final outer = at(step);
      final band = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(outer);
      if (step > 1) band.addOval(at(step - 1));
      canvas.drawPath(
        band,
        Paint()..color = sheet.beam.withValues(alpha: .10 * strength),
      );
      canvas.drawCircle(
        origin,
        tile * step,
        Paint()
          ..color = sheet.beam.withValues(alpha: .22 + .40 * strength)
          ..strokeWidth = step == range ? 1.5 : 1
          ..style = PaintingStyle.stroke,
      );
    }
    if (loss != RadioLoss.perRing10 || emitted == null) return;
    final annotations = DraftingAnnotations(
      bounds: Offset.zero & size,
      obstacles: obstacles,
      traces: traces,
    );
    for (var step = 1; step <= range; step++) {
      final value = radioStrength(power, step.toDouble(), loss: loss);
      final label = layoutDraftingLettering(
        '${formatDraftingNumber(value)} u',
        size: 11,
        color: sheet.ink,
      );
      final at = annotations.placeLabel(label.size, [
        for (final degrees in [-45, 45, -90, 90, -135, 135, 0, 180])
          origin +
              Offset.fromDirection(degrees * math.pi / 180, tile * (step - .5)),
      ]);
      if (at != null) {
        canvas.drawRect(at.inflate(2), Paint()..color = sheet.paper);
        label.paint(canvas, at.topLeft);
      }
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_RadioCoverage oldDelegate) =>
      origin != oldDelegate.origin ||
      tile != oldDelegate.tile ||
      range != oldDelegate.range ||
      loss != oldDelegate.loss ||
      !listEquals(obstacles, oldDelegate.obstacles) ||
      !listEquals(traces, oldDelegate.traces) ||
      emitted != oldDelegate.emitted ||
      sheet != oldDelegate.sheet;
}
