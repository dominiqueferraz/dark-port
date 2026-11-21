import 'dart:math' as math;

import 'fabrication_socket.dart';
import 'optical_data.dart';
import 'part_references.dart';
import 'placement_nodes.dart';
import 'radio_propagation.dart';
import 'splitter_blueprint.dart';

typedef FloorPoint = math.Point<double>;

enum BeamDirection {
  north(0, 1),
  northEast(math.sqrt1_2, math.sqrt1_2),
  east(1, 0),
  southEast(math.sqrt1_2, -math.sqrt1_2),
  south(0, -1),
  southWest(-math.sqrt1_2, -math.sqrt1_2),
  west(-1, 0),
  northWest(-math.sqrt1_2, math.sqrt1_2);

  const BeamDirection(this.x, this.y);
  final double x;
  final double y;

  BeamDirection turn(int steps) => values[(index + steps) % values.length];

  BeamDirection reflected(bool turned, {bool axial = false}) =>
      values[((turned ? 6 : 2) + (axial ? 2 : 0) - index) % values.length];

  BeamDirection get opposite =>
      values[(index + values.length ~/ 2) % values.length];
}

enum OpticKind {
  splitter('Splitter'),
  mirror('Mirror'),
  workbenchSplitter('Workbench splitter'),
  converter('Optical-to-radio converter'),
  inverter('Bit inverter');

  const OpticKind(this.label);
  final String label;
}

extension SplitterFacing on SplitterBlueprint {
  BeamDirection get forward => BeamDirection.north.turn(turns * 2);

  BeamDirection inputDirection({bool mirrored = false}) =>
      forward.turn(mirrored ? -inputAim.steps : inputAim.steps);

  BeamDirection outputDirection(SplitterPort port, {bool mirrored = false}) =>
      forward.turn(mirrored ? -port.steps : port.steps);
}

class Optic {
  const Optic(
    this.id,
    this.kind,
    this.position, {
    this.turned = false,
    this.fixed = false,
    this.inTray = false,
    this.blueprint,
    this.converter,
    this.axialMirror = false,
  });

  final String id;
  final OpticKind kind;
  final FloorPoint position;
  final bool turned;
  final bool fixed;
  final bool inTray;
  final SplitterBlueprint? blueprint;
  final OpticalConverter? converter;
  final bool axialMirror;

  bool get canTurn => converter == null;

  FloorPoint get face => axialMirror
      ? (turned ? const FloorPoint(0, 1) : const FloorPoint(1, 0))
      : FloorPoint(1, turned ? -1 : 1);

  FabricationSocket<SplitterBlueprint>? get fabricationSocket =>
      kind == OpticKind.workbenchSplitter ? splitterFabricationSocket : null;

  Optic at(FloorPoint position, {bool inTray = false}) => Optic(
    id,
    kind,
    position,
    turned: turned,
    fixed: fixed,
    inTray: inTray,
    blueprint: blueprint,
    converter: converter,
    axialMirror: axialMirror,
  );
  Optic rotate() => Optic(
    id,
    kind,
    position,
    turned: !turned,
    fixed: fixed,
    inTray: inTray,
    blueprint: blueprint,
    converter: converter,
    axialMirror: axialMirror,
  );
  Optic fit(SplitterBlueprint design) => Optic(
    id,
    kind,
    position,
    turned: turned,
    fixed: fixed,
    inTray: inTray,
    blueprint: design,
    axialMirror: axialMirror,
  );
}

class OpticalSource {
  const OpticalSource(
    this.label,
    this.position,
    this.foot,
    this.direction, {
    this.power = 100,
    this.payload,
  });

  final String label;
  final FloorPoint position;
  final FloorPoint foot;
  final BeamDirection direction;
  final double power;
  final OpticalPayload? payload;
}

class OpticalRegister {
  const OpticalRegister({
    required this.input,
    required this.powerInput,
    required this.output,
  });

  final int input;
  final int powerInput;
  final OpticalSource output;

  bool isPowered(OpticalTrace trace) => trace.lit.contains(powerInput);

  bool owns(int receiver) => receiver == input || receiver == powerInput;

  OpticalData capture(OpticalTrace trace, OpticalData data) {
    if (!isPowered(trace) || data.sent) return data;
    final bit = trace.receivedBit(input);
    if (bit == null || !bit.isValue) return data;
    return (sourceBit: data.sourceBit, storedBit: bit, sent: false);
  }
}

/// The four fixed apertures read the word from most to least significant bit.
class OpticalWordMatcher {
  const OpticalWordMatcher({
    required this.lanes,
    required this.target,
    required this.body,
  });

  final (int, int, int, int) lanes;
  final OpticalWord target;
  final math.Rectangle<double> body;

  List<int> get inputs => [lanes.$1, lanes.$2, lanes.$3, lanes.$4];

  bool owns(int receiver) => inputs.contains(receiver);
}

typedef OpticalOutlet = ({FloorPoint position, BeamDirection direction});

/// A powered fixture whose four outlets emit b3, b2, b1 and b0 in order.
class OpticalUnpacker {
  const OpticalUnpacker({
    required this.input,
    required this.body,
    required this.lanes,
    this.power = 100,
  }) : assert(power > 0);

  final int input;
  final math.Rectangle<double> body;
  final (OpticalOutlet, OpticalOutlet, OpticalOutlet, OpticalOutlet) lanes;
  final double power;

  static String laneLabel(int lane) => 'b${3 - lane}';

  List<OpticalOutlet> get outputs => [lanes.$1, lanes.$2, lanes.$3, lanes.$4];

  Iterable<OpticalSource> get outputSources => outputs.indexed.map(
    (entry) => OpticalSource(
      laneLabel(entry.$1),
      entry.$2.position,
      entry.$2.position,
      entry.$2.direction,
      power: power,
    ),
  );
}

typedef ConverterLane = ({BeamDirection incoming, BeamDirection outgoing});

class OpticalConverter {
  const OpticalConverter({
    required this.channel,
    required this.reach,
    required this.lanes,
    this.power,
    this.requiredSource,
  });

  final int channel;
  final double reach;
  final double? power;
  final Map<FloorPoint, ConverterLane> lanes;
  final String? requiredSource;

  ConverterLane laneAt(FloorPoint position) =>
      lanes[position] ?? lanes.values.first;
}

class OpticalAntenna {
  const OpticalAntenna(
    this.label,
    this.position, {
    required this.channel,
    required this.minimum,
    this.mustBeQuiet = false,
  });

  final String label;
  final FloorPoint position;
  final int channel;
  final double minimum;
  final bool mustBeQuiet;
}

enum BarrierMaterial { concrete, mesh }

typedef OpticalBarrier = ({
  math.Rectangle<double> bounds,
  BarrierMaterial material,
});

class OpticalReceiver {
  const OpticalReceiver(
    this.label,
    this.position,
    this.incoming, {
    this.requiredPower,
    this.requiredPayload,
  });

  final String label;
  final FloorPoint position;
  final BeamDirection incoming;
  final double? requiredPower;
  final OpticalPayload? requiredPayload;
}

typedef GridSpot = PlacementNode;

const bayTileSize = 1.05;

class OpticalLevel {
  const OpticalLevel({
    required this.title,
    required this.laser,
    required this.laserFoot,
    required this.direction,
    required this.receivers,
    required this.goal,
    required this.initial,
    required this.floor,
    this.alarms = const {},
    this.dark = const {},
    this.blocks = const [],
    this.mounts = const {},
    this.sourceLabel = 'Laser',
    this.laserPower = 100,
    this.laserPayload,
    this.editableBit = false,
    this.register,
    this.wordMatcher,
    this.unpacker,
    this.additionalSources = const [],
    this.barriers = const [],
    this.antennas = const [],
    this.tileSize = bayTileSize,
  }) : assert(!editableBit || laserPayload is OpticalBit);

  final String title;
  final FloorPoint laser;
  final FloorPoint laserFoot;
  final BeamDirection direction;
  final List<OpticalReceiver> receivers;
  final Set<int> goal;

  /// Receivers that must stay powered until the level is solved.
  final Set<int> alarms;
  final Set<int> dark;
  final List<math.Rectangle<double>> blocks;
  final List<Optic> initial;
  final math.Rectangle<double> floor;
  final Map<String, List<GridSpot>> mounts;
  final String sourceLabel;
  final double laserPower;
  final OpticalPayload? laserPayload;
  final bool editableBit;
  final OpticalRegister? register;
  final OpticalWordMatcher? wordMatcher;
  final OpticalUnpacker? unpacker;
  final List<OpticalSource> additionalSources;
  final List<OpticalBarrier> barriers;
  final List<OpticalAntenna> antennas;
  final double tileSize;

  OpticalData get initialData =>
      register?.capture(traceOptics(this, initial), emptyOpticalData) ??
      emptyOpticalData;

  bool get hasData =>
      laserPayload != null ||
      register != null ||
      wordMatcher != null ||
      unpacker != null ||
      additionalSources.any((source) => source.payload != null);

  Iterable<OpticalSource> get sources sync* {
    yield OpticalSource(
      sourceLabel,
      laser,
      laserFoot,
      direction,
      power: laserPower,
      payload: laserPayload,
    );
    yield* additionalSources;
  }

  Iterable<OpticalSource> get traceSources sync* {
    yield* sources;
    if (register case final slot?) yield slot.output;
    if (unpacker case final fixture?) yield* fixture.outputSources;
  }

  int? get registerSource => register == null ? null : sources.length;

  int get unpackerSourceStart =>
      1 + additionalSources.length + (register == null ? 0 : 1);

  bool internalInput(int index) =>
      register?.owns(index) == true ||
      wordMatcher?.owns(index) == true ||
      unpacker?.input == index;

  static final _partLabels = Expando<List<String>>();

  List<String> get _references => _partLabels[this] ??= partReferences([
    for (final source in sources) source.label,
    for (final optic in initial) optic.kind.label,
    for (final receiver in receivers) receiver.label,
    for (final antenna in antennas) antenna.label,
  ]);

  int get _firstOptic => additionalSources.length + 1;
  int get _firstReceiver => _firstOptic + initial.length;

  String sourcePartLabel(int index) => _references[index];

  String opticPartLabel(String id) {
    final (index, _) = initial.indexed.firstWhere((entry) => entry.$2.id == id);
    return _references[_firstOptic + index];
  }

  String receiverPartLabel(int index) => _references[_firstReceiver + index];

  String antennaPartLabel(int index) =>
      _references[_firstReceiver + receivers.length + index];

  Iterable<math.Rectangle<double>> get lightObstacles sync* {
    yield* blocks;
    if (wordMatcher case final part?) yield part.body;
    if (unpacker case final part?) yield part.body;
    for (final barrier in barriers) {
      yield barrier.bounds;
    }
  }

  static const opticRadius = .34;

  Iterable<GridSpot> get placementSpots => mounts.isEmpty
      ? _gridSpots
      : mounts.values.expand((spots) => spots).toSet();

  Iterable<GridSpot> get _gridSpots => buildPlacementNodes(
    origin: FloorPoint(floor.left, floor.top),
    tileSize: tileSize,
    columns: (floor.width / tileSize).ceil(),
    rows: (floor.height / tileSize).ceil(),
  ).where((spot) => _onDeck(spot.position));

  static final _freeSpots = Expando<List<GridSpot>>();

  // Placement checks read this on every drag frame, so build it once.
  Iterable<GridSpot> get freeSpots => _freeSpots[this] ??= List.unmodifiable({
    ...placementSpots,
    if (mounts.isNotEmpty) ..._gridSpots,
  });

  bool canMove(Optic optic) => !optic.fixed;

  bool canStow(Optic optic) => canMove(optic);

  bool _onDeck(FloorPoint p) =>
      p.x >= floor.left + opticRadius &&
      p.x <= floor.right - opticRadius &&
      p.y >= floor.top + opticRadius &&
      p.y <= floor.bottom - opticRadius;

  GridSpot? snapAt(FloorPoint p, {double maxDistance = double.infinity}) {
    if (!floor.containsPoint(p)) return null;
    return nearestPlacementNode(p, freeSpots, maxDistance: maxDistance);
  }

  bool canPlace(Optic optic, List<Optic> layout) {
    final p = optic.position;
    final authored =
        mounts[optic.id]?.any((spot) => p.distanceTo(spot.position) < 1e-8) ??
        false;
    return canMove(optic) &&
        !optic.inTray &&
        _onDeck(p) &&
        (authored || snapAt(p, maxDistance: 1e-8) != null) &&
        lightObstacles.every(
          (block) => !math.Rectangle<double>(
            block.left - opticRadius,
            block.top - opticRadius,
            block.width + opticRadius * 2,
            block.height + opticRadius * 2,
          ).containsPoint(p),
        ) &&
        sources.every((source) => p.distanceTo(source.foot) >= .77) &&
        receivers.every(
          (receiver) => p.distanceTo(receiver.position) >= opticRadius,
        ) &&
        antennas.every(
          (antenna) => p.distanceTo(antenna.position) >= opticRadius,
        ) &&
        layout.every(
          (other) =>
              other.id == optic.id ||
              other.inTray ||
              p.distanceTo(other.position) >= opticRadius * 2,
        );
  }
}

// Twelve tiles wide so the bay fills a landscape drawing sheet.
const _floor = math.Rectangle<double>(-6.3, -4.47, 12.6, 7.647);

const sealedOpticalBay = OpticalLevel(
  title: 'The interlock',
  laser: FloorPoint(-3.15, -3.126),
  laserFoot: FloorPoint(-3.15, -3.65),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Alarm', FloorPoint(-3.15, 3.177), BeamDirection.north),
    OpticalReceiver('Latch A', FloorPoint(-1.05, 3.177), BeamDirection.north),
    OpticalReceiver('Latch B', FloorPoint(3.15, 3.177), BeamDirection.north),
  ],
  goal: {1, 2},
  alarms: {0},
  blocks: [math.Rectangle<double>(-1.65, -.42, 3.75, .30)],
  initial: [
    Optic('S2', OpticKind.splitter, FloorPoint(-1.575, -2.895), turned: true),
    Optic('S1', OpticKind.splitter, FloorPoint(-.525, 1.305)),
    Optic('M2', OpticKind.mirror, FloorPoint(2.625, -1.845), turned: true),
  ],
  floor: _floor,
);

typedef BeamSegment = ({
  FloorPoint from,
  FloorPoint to,
  double strength,
  int? receiver,
  String? fromOptic,
  String? toOptic,
  String? blockingOptic,
  bool blocked,
  int source,
  OpticalPayload? payload,
});

class OpticalTrace {
  OpticalTrace(
    List<BeamSegment> segments,
    Set<int> lit, {
    this.converterInputs = const {},
    this.radioHops = const [],
    this.radioReadings = const [],
    this.fabricatedPartsInstalled = true,
    this.sourcePayloads = const [],
    this.unpackerLoop = false,
  }) : segments = List.unmodifiable(segments),
       lit = Set.unmodifiable(lit);

  final List<BeamSegment> segments;
  final Set<int> lit;
  final Map<String, ConverterInput> converterInputs;
  final List<OpticalRadioHop> radioHops;
  final List<OpticalRadioReading> radioReadings;
  final bool fabricatedPartsInstalled;
  final List<OpticalPayload?> sourcePayloads;
  final bool unpackerLoop;

  OpticalPayload? receivedPayload(int receiver) =>
      _receivedPayload(segments, receiver);

  OpticalBit? receivedBit(int receiver) => switch (receivedPayload(receiver)) {
    final OpticalBit bit => bit,
    _ => null,
  };

  OpticalWord? receivedWord(OpticalWordMatcher matcher) => OpticalWord.pack([
    for (final input in matcher.inputs) receivedPayload(input),
  ]);

  List<OpticalPayload?> unpackedLanes(OpticalLevel level) =>
      sourcePayloads.skip(level.unpackerSourceStart).toList(growable: false);

  double receivedPower(int receiver) => segments
      .where((beam) => beam.receiver == receiver)
      .fold(0.0, (power, beam) => power + beam.strength);

  Iterable<({int index, FloorPoint point})> get crossings sync* {
    for (final (index, beam) in segments.indexed) {
      final along = beam.to - beam.from;
      for (final other in segments.take(index)) {
        final across = other.to - other.from;
        final determinant = _cross(along, across);
        if (determinant.abs() < _epsilon) continue;
        final offset = other.from - beam.from;
        final t = _cross(offset, across) / determinant;
        final u = _cross(offset, along) / determinant;
        // Endpoints are junctions, so only mark intersections between rays.
        if (_insideRay(t) && _insideRay(u)) {
          yield (index: index, point: beam.from + along * t);
        }
      }
    }
  }

  MatcherState matcherState(OpticalLevel level, int receiver) =>
      switch (receivedPayload(receiver)) {
        null => MatcherState.waiting,
        OpticalBit.conflict => MatcherState.conflict,
        _ =>
          meetsGoal(level, receiver)
              ? MatcherState.accepted
              : MatcherState.rejected,
      };

  bool interruptsAlarm(OpticalLevel level) => !lit.containsAll(level.alarms);

  bool meetsGoal(OpticalLevel level, int receiver) {
    if (level.dark.contains(receiver)) return !lit.contains(receiver);
    final sensor = level.receivers[receiver];
    if (sensor.requiredPayload case final target?
        when receivedPayload(receiver) != target) {
      return false;
    }
    final power = sensor.requiredPower;
    return power == null
        ? lit.contains(receiver)
        : (receivedPower(receiver) * 100 - power).abs() < _epsilon;
  }

  bool solves(OpticalLevel level) =>
      fabricatedPartsInstalled &&
      !unpackerLoop &&
      !interruptsAlarm(level) &&
      level.goal.every((index) => meetsGoal(level, index)) &&
      (level.wordMatcher == null ||
          receivedWord(level.wordMatcher!) == level.wordMatcher!.target) &&
      lit.intersection(level.dark).isEmpty &&
      radioReadings.length == level.antennas.length &&
      radioReadings.indexed.every((item) {
        final (index, reading) = item;
        return level.antennas[index].mustBeQuiet
            ? reading.power <= _epsilon
            : reading.status == RadioReception.accepted;
      });
}

OpticalPayload? _receivedPayload(List<BeamSegment> segments, int receiver) {
  OpticalPayload? result;
  for (final beam in segments) {
    if (beam.receiver != receiver) continue;
    final payload = beam.payload;
    if (payload == null) continue;
    if (result != null && result != payload) return OpticalBit.conflict;
    result = payload;
  }
  return result;
}

enum ConverterReception {
  quiet('No light at the input'),
  wrongSource('Wrong laser'),
  wrongPower('Input strength does not match'),
  accepted('Transmitting');

  const ConverterReception(this.label);
  final String label;
}

typedef ConverterInput = ({
  double power,
  String? source,
  ConverterReception status,
});

enum RadioReception {
  quiet('No radio signal'),
  outOfRange('Out of coverage'),
  blocked('Blocked by concrete'),
  wrongChannel('Wrong channel'),
  weak('Too weak'),
  accepted('Accepted');

  const RadioReception(this.label);
  final String label;
}

typedef OpticalRadioReading = ({
  double power,
  RadioReception status,
  OpticalRadioHop? hop,
  double? distance,
});

typedef OpticalRadioHop = ({
  String converter,
  String source,
  FloorPoint from,
  FloorPoint to,
  BeamDirection direction,
  double emitted,
  int channel,
  double reach,
  double? blockedDistance,
});

typedef _Ray = ({
  FloorPoint from,
  BeamDirection direction,
  double strength,
  String? previous,
  int source,
  OpticalPayload? payload,
});

bool _insideRay(double value) => value > _epsilon && value < 1 - _epsilon;

double _cross(FloorPoint a, FloorPoint b) => a.x * b.y - a.y * b.x;

/// The interval where the ray intersects a slab along one axis.
(double, double) _raySlab(double start, double step, double low, double high) {
  if (step == 0) {
    return start < low || start > high
        ? (double.infinity, double.negativeInfinity)
        : (double.negativeInfinity, double.infinity);
  }
  final a = (low - start) / step;
  final b = (high - start) / step;
  return a <= b ? (a, b) : (b, a);
}

(double, double) _rayBounds(
  FloorPoint origin,
  BeamDirection direction,
  math.Rectangle<double> rect,
) {
  final (xEnter, xExit) = _raySlab(
    origin.x,
    direction.x,
    rect.left,
    rect.right,
  );
  final (yEnter, yExit) = _raySlab(
    origin.y,
    direction.y,
    rect.top,
    rect.bottom,
  );
  return (math.max(xEnter, yEnter), math.min(xExit, yExit));
}

const _epsilon = .0001;
const _halfOptic = .28;
const _receiverHalfWidth = .34;

const _receiverDepth = .22;
const _antennaHalfWidth = .24;
const _laserHalfWidth = .24;

double _dot(FloorPoint a, FloorPoint b) => a.x * b.x + a.y * b.y;

/// Measure the ray's passage through the opaque housing behind an aperture.
(double, double) _housingBounds(
  _Ray ray,
  FloorPoint aperture,
  BeamDirection incoming, {
  required double depth,
  required double halfWidth,
}) {
  final axis = FloorPoint(incoming.x, incoming.y);
  final step = FloorPoint(ray.direction.x, ray.direction.y);
  final offset = ray.from - aperture;
  final (front, back) = _raySlab(
    _dot(offset, axis),
    _dot(step, axis),
    0,
    depth,
  );
  final (left, right) = _raySlab(
    _cross(offset, axis),
    _cross(step, axis),
    -halfWidth,
    halfWidth,
  );
  return (math.max(front, left), math.min(back, right));
}

double? _entry((double, double) bounds) {
  final (near, far) = bounds;
  if (near > far || far <= 0) return null;
  return math.max(0, near);
}

(double, double) _partBounds(_Ray ray, FloorPoint center, double radius) {
  final offset = center - ray.from;
  final heading = FloorPoint(ray.direction.x, ray.direction.y);
  final along = _dot(offset, heading);
  final across = _cross(offset, heading);
  final halfChordSquared = radius * radius - across * across;
  if (halfChordSquared < 0) return (double.infinity, double.negativeInfinity);
  final halfChord = math.sqrt(halfChordSquared);
  return (along - halfChord, along + halfChord);
}

// Each leg stops at its first contact. Correctly approached apertures accept
// the ray. The opaque face takes precedence when contacts tie.
OpticalTrace traceOptics(
  OpticalLevel level,
  List<Optic> layout, {
  OpticalData data = emptyOpticalData,
}) {
  final sources = level.traceSources.toList(growable: false);
  final registerIndex = level.registerSource;
  final unpacker = level.unpacker;
  final firstOutlet = level.unpackerSourceStart;
  final activeSources = sources.take(firstOutlet).indexed;
  final payloads = <OpticalPayload?>[
    for (final (index, source) in sources.indexed)
      if (index == 0 && level.editableBit)
        data.sourceBit ?? source.payload
      else if (index == registerIndex)
        data.sent ? data.storedBit : null
      else
        source.payload,
  ];
  final obstacles = level.lightObstacles.toList(growable: false);
  final placed = layout.any((optic) => optic.inTray)
      ? layout.where((optic) => !optic.inTray).toList()
      : layout;
  final converters = placed.where((optic) => optic.converter != null).toList();
  final pending = <_Ray>[
    for (final (index, source) in activeSources)
      if (index != registerIndex || (data.sent && data.storedBit != null))
        (
          from: source.position,
          direction: source.direction,
          strength: source.power / 100,
          previous: null,
          source: index,
          payload: payloads[index],
        ),
  ];
  final segments = <BeamSegment>[];
  final lit = <int>{};
  final visited = <(int, String, BeamDirection, int, int, OpticalPayload?)>{};
  int? unpackedAt;
  var unpackerLoop = false;

  for (var index = 0; index < 128; index++) {
    if (index == pending.length) {
      // Resolve every simultaneous arrival before emitting any lanes.
      if (unpacker == null || unpackedAt != null) break;
      final word = _receivedPayload(segments, unpacker.input);
      if (word is! OpticalWord) break;
      unpackedAt = segments.length;
      for (final (lane, outlet) in unpacker.outputs.indexed) {
        final outputIndex = firstOutlet + lane;
        final payload = word.bitAt(lane);
        payloads[outputIndex] = payload;
        pending.add((
          from: outlet.position,
          direction: outlet.direction,
          strength: unpacker.power / 100,
          previous: null,
          source: outputIndex,
          payload: payload,
        ));
      }
    }
    final ray = pending[index];
    final direction = ray.direction;
    final origin = ray.from;
    var (_, distance) = _rayBounds(origin, direction, level.floor);
    Optic? hit;
    int? receiver;
    String? blockingOptic;
    var blocked = false;
    final heading = FloorPoint(direction.x, direction.y);

    void contact(
      double at, {
      int? sensor,
      Optic? optic,
      bool hitHousing = false,
      String? blocker,
    }) {
      if (at > distance + _epsilon) return;
      final opaque = hitHousing || (sensor == null && optic == null);
      if (at >= distance - _epsilon &&
          (blocked || (!opaque && (hit != null || receiver != null)))) {
        return;
      }
      distance = math.min(distance, at);
      blocked = opaque;
      receiver = sensor;
      hit = optic;
      blockingOptic = blocker;
    }

    void opaque((double, double) bounds, {Optic? optic, String? blocker}) {
      if (_entry(bounds) case final entry?) {
        contact(
          entry,
          optic: optic,
          hitHousing: true,
          blocker: blocker ?? optic?.id,
        );
      }
    }

    void input(
      FloorPoint point,
      BeamDirection incoming, {
      int? sensor,
      Optic? optic,
    }) {
      final offset = point - origin;
      final along = _dot(offset, heading);
      if (direction == incoming &&
          along > _epsilon &&
          _cross(offset, heading).abs() <= _receiverHalfWidth) {
        contact(along, sensor: sensor, optic: optic);
        return;
      }
      opaque(
        _housingBounds(
          ray,
          point,
          incoming,
          depth: _receiverDepth,
          halfWidth: _receiverHalfWidth,
        ),
        blocker: optic?.id,
      );
    }

    for (final (i, sensor) in level.receivers.indexed) {
      input(sensor.position, sensor.incoming, sensor: i);
    }

    for (final block in obstacles) {
      opaque(_rayBounds(origin, direction, block));
    }
    for (final antenna in level.antennas) {
      opaque(_partBounds(ray, antenna.position, _antennaHalfWidth));
    }
    for (final (i, source) in activeSources) {
      if (i == ray.source && ray.previous == null) continue;
      final axis = FloorPoint(source.direction.x, source.direction.y);
      final depth = _dot(source.position - source.foot, axis) + .18;
      opaque(
        _housingBounds(
          ray,
          source.position,
          source.direction.opposite,
          depth: depth,
          halfWidth: _laserHalfWidth,
        ),
      );
    }

    for (final optic in placed) {
      if (optic.id == ray.previous) {
        continue;
      }
      if (optic.fabricationSocket != null && optic.blueprint == null) {
        opaque(
          _partBounds(ray, optic.position, OpticalLevel.opticRadius),
          optic: optic,
        );
        continue;
      }
      final offset = optic.position - origin;
      if (optic.converter case final converter?) {
        input(
          optic.position,
          converter.laneAt(optic.position).incoming,
          optic: optic,
        );
        continue;
      }
      if (optic.kind == OpticKind.inverter) {
        final axis = optic.turned ? BeamDirection.north : BeamDirection.east;
        final along = _dot(offset, heading);
        if ((direction == axis || direction == axis.opposite) &&
            along > _epsilon &&
            _cross(offset, heading).abs() <= _halfOptic) {
          contact(along, optic: optic);
        } else {
          opaque(
            _partBounds(ray, optic.position, OpticalLevel.opticRadius),
            blocker: optic.id,
          );
        }
        continue;
      }
      if (optic.blueprint case final design?) {
        final along = _dot(offset, heading);
        if (direction == design.inputDirection(mirrored: optic.turned) &&
            along > _epsilon &&
            _cross(offset, heading).abs() <= _halfOptic) {
          contact(along, optic: optic);
        } else {
          opaque(
            _partBounds(ray, optic.position, OpticalLevel.opticRadius),
            optic: optic,
          );
        }
        continue;
      }
      final face = optic.face;
      final determinant = _cross(heading, face);
      if (determinant.abs() > _epsilon) {
        final along = _cross(offset, face) / determinant;
        final across = _cross(offset, heading) / determinant;
        if (along > _epsilon && across.abs() <= _halfOptic) {
          contact(along, optic: optic);
          continue;
        }
      }
      opaque(
        _partBounds(ray, optic.position, OpticalLevel.opticRadius),
        blocker: optic.id,
      );
    }

    if (distance <= _epsilon) continue;
    final end = FloorPoint(
      origin.x + direction.x * distance,
      origin.y + direction.y * distance,
    );
    segments.add((
      from: origin,
      to: end,
      strength: ray.strength,
      receiver: receiver,
      fromOptic: ray.previous,
      toOptic: hit?.id,
      blockingOptic: blockingOptic,
      blocked: blocked,
      source: ray.source,
      payload: ray.payload,
    ));
    if (receiver case final accepted?) {
      if (accepted == unpacker?.input && ray.source >= firstOutlet) {
        // Returning one of the derived bits would invalidate its own input.
        unpackerLoop = true;
        segments.removeRange(unpackedAt!, segments.length);
        lit
          ..clear()
          ..addAll(segments.map((beam) => beam.receiver).nonNulls);
        payloads.fillRange(firstOutlet, payloads.length, null);
        break;
      }
      lit.add(accepted);
    }
    final struck = hit;
    if (blocked || struck == null || struck.converter != null) continue;
    final state = (
      ray.source,
      struck.id,
      direction,
      (end.x * 10000).round(),
      (end.y * 10000).round(),
      ray.payload,
    );
    if (!visited.add(state)) continue;

    final payload = ray.payload;
    if (struck.kind == OpticKind.inverter &&
        (payload is! OpticalBit || !payload.isValue)) {
      continue;
    }
    final outputs = switch (struck.kind) {
      OpticKind.mirror => [
        (
          direction.reflected(struck.turned, axial: struck.axialMirror),
          ray.strength,
        ),
      ],
      OpticKind.splitter => [
        (direction.reflected(struck.turned), ray.strength / 2),
        (direction, ray.strength / 2),
      ],
      OpticKind.workbenchSplitter => [
        for (final (port, power) in struck.blueprint!.emit(ray.strength))
          (
            struck.blueprint!.outputDirection(port, mirrored: struck.turned),
            power,
          ),
      ],
      OpticKind.converter => const <(BeamDirection, double)>[],
      OpticKind.inverter => [(direction, ray.strength)],
    };
    for (final (output, power) in outputs) {
      pending.add((
        from: end,
        direction: output,
        strength: power,
        previous: struck.id,
        source: ray.source,
        payload: struck.kind == OpticKind.inverter
            ? (payload as OpticalBit).inverted()
            : payload,
      ));
    }
  }
  final inputs = {
    for (final optic in converters)
      optic.id: _converterInput(optic, segments, sources),
  };
  final hops = [
    for (final optic in converters)
      if (inputs[optic.id] case final input?
          when input.status == ConverterReception.accepted)
        _transmit(level, optic, input),
  ];
  return OpticalTrace(
    segments,
    lit,
    sourcePayloads: List.unmodifiable(payloads),
    unpackerLoop: unpackerLoop,
    fabricatedPartsInstalled: level.initial
        .where((optic) => optic.fabricationSocket != null)
        .every(
          (mount) => placed.any(
            (optic) => optic.id == mount.id && optic.blueprint != null,
          ),
        ),
    converterInputs: Map.unmodifiable(inputs),
    radioHops: List.unmodifiable(hops),
    radioReadings: List.unmodifiable([
      for (final antenna in level.antennas) _receive(antenna, hops),
    ]),
  );
}

ConverterInput _converterInput(
  Optic optic,
  List<BeamSegment> segments,
  List<OpticalSource> sources,
) {
  final converter = optic.converter!;
  ConverterInput input = (
    power: 0,
    source: null,
    status: ConverterReception.quiet,
  );
  for (final beam in segments.where((beam) => beam.toOptic == optic.id)) {
    final source = sources[beam.source].label;
    final power = beam.strength * 100;
    final status =
        converter.requiredSource != null && converter.requiredSource != source
        ? ConverterReception.wrongSource
        : converter.power != null && (power - converter.power!).abs() > _epsilon
        ? ConverterReception.wrongPower
        : ConverterReception.accepted;
    final candidate = (power: power, source: source, status: status);
    if (status == ConverterReception.accepted) return candidate;
    if (power > input.power) input = candidate;
  }
  return input;
}

OpticalRadioHop _transmit(
  OpticalLevel level,
  Optic optic,
  ConverterInput input,
) {
  final converter = optic.converter!;
  final direction = converter.laneAt(optic.position).outgoing;
  final (_, exit) = _rayBounds(optic.position, direction, level.floor);
  double? blockedDistance;
  for (final barrier in level.barriers) {
    if (barrier.material != BarrierMaterial.concrete) continue;
    final (entry, exit) = _rayBounds(optic.position, direction, barrier.bounds);
    if (entry > _epsilon &&
        entry <= exit &&
        (blockedDistance == null || entry < blockedDistance)) {
      blockedDistance = entry;
    }
  }
  final length = math.min(
    math.min(exit, converter.reach),
    blockedDistance ?? double.infinity,
  );
  return (
    converter: optic.id,
    source: input.source!,
    from: optic.position,
    to: optic.position + FloorPoint(direction.x, direction.y) * length,
    direction: direction,
    emitted: input.power,
    channel: converter.channel,
    reach: converter.reach,
    blockedDistance: blockedDistance,
  );
}

OpticalRadioReading _receive(
  OpticalAntenna antenna,
  List<OpticalRadioHop> hops,
) {
  OpticalRadioReading reading = (
    power: 0,
    status: RadioReception.quiet,
    hop: null,
    distance: null,
  );
  for (final hop in hops) {
    final heading = FloorPoint(hop.direction.x, hop.direction.y);
    final offset = antenna.position - hop.from;
    final distance = offset.x * heading.x + offset.y * heading.y;
    if (distance <= _epsilon || _cross(offset, heading).abs() > _epsilon) {
      continue;
    }
    final arriving = radioStrength(hop.emitted, distance);
    final status = distance > hop.reach + _epsilon
        ? RadioReception.outOfRange
        : (hop.blockedDistance ?? double.infinity) <= distance
        ? RadioReception.blocked
        : hop.channel != antenna.channel
        ? RadioReception.wrongChannel
        : arriving < antenna.minimum - _epsilon
        ? RadioReception.weak
        : RadioReception.accepted;
    final power =
        status == RadioReception.accepted || status == RadioReception.weak
        ? arriving
        : 0.0;
    if (status.index > reading.status.index ||
        status == reading.status && power > reading.power) {
      reading = (power: power, status: status, hop: hop, distance: distance);
    }
  }
  return reading;
}
