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
  inverter('Bit inverter'),
  repeater('Powered repeater');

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

  BeamDirection get repeaterInput =>
      turned ? BeamDirection.north : BeamDirection.east;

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
    this.width = 1,
    this.initialValue,
  });

  final int input;
  final int powerInput;
  final OpticalSource output;
  final int width;
  final OpticalPayload? initialValue;

  bool isPowered(OpticalTrace trace) => trace.lit.contains(powerInput);

  bool owns(int receiver) => receiver == input || receiver == powerInput;

  OpticalBit? indicator(OpticalTrace trace) =>
      switch (trace.receivedPayload(input)) {
        final OpticalBit bit => width == 1 ? bit : OpticalBit.conflict,
        OpticalWord() => width == 4 ? OpticalBit.one : OpticalBit.conflict,
        _ => null,
      };

  OpticalData capture(OpticalTrace trace, OpticalData data) {
    if (!isPowered(trace) || data.sent) return data;
    final value = trace.receivedPayload(input);
    if (value == null || value.width != width) return data;
    return data.store(input, value);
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

enum OpticalLogic {
  and('AND'),
  xor('XOR');

  const OpticalLogic(this.label);

  final String label;

  OpticalBit? evaluate(OpticalPayload? a, OpticalPayload? b) {
    if (a is! OpticalBit || !a.isValue || b is! OpticalBit || !b.isValue) {
      return null;
    }
    final one = switch (this) {
      and => a == OpticalBit.one && b == OpticalBit.one,
      xor => a != b,
    };
    return one ? OpticalBit.one : OpticalBit.zero;
  }
}

class OpticalGate {
  const OpticalGate(
    this.logic, {
    required this.a,
    required this.b,
    required this.output,
    required this.body,
  });

  final OpticalLogic logic;
  final int a;
  final int b;
  final OpticalSource output;
  final math.Rectangle<double> body;

  String get label => switch (logic) {
    OpticalLogic.and => 'AND gate',
    OpticalLogic.xor => 'XOR gate',
  };

  bool owns(int receiver) => receiver == a || receiver == b;
}

class OpticalSelector {
  const OpticalSelector({
    required this.input,
    required this.a,
    required this.b,
    required this.body,
  });

  final int input;
  final OpticalSource a;
  final OpticalSource b;
  final math.Rectangle<double> body;
}

typedef OpticalSendStep = ({bool routeB, Set<int> accept, Set<int> quiet});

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
    this.minimumPower,
    this.requiredPayload,
  });

  final String label;
  final FloorPoint position;
  final BeamDirection incoming;
  final double? requiredPower;
  final double? minimumPower;
  final OpticalPayload? requiredPayload;
}

typedef GridSpot = PlacementNode;

typedef OpticalCase = ({
  Map<int, OpticalBit> sources,
  Map<int, OpticalBit> receivers,
});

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
    this.alternateWord,
    this.register,
    this.additionalRegisters = const [],
    this.selector,
    this.sendSteps = const [],
    this.requiresSend = false,
    this.sendWithoutPower = false,
    this.liveInputOnSend,
    this.wordMatcher,
    this.unpacker,
    this.gates = const [],
    this.cases = const [],
    this.additionalSources = const [],
    this.barriers = const [],
    this.antennas = const [],
    this.tileSize = bayTileSize,
  }) : assert(!editableBit || laserPayload is OpticalBit),
       assert(liveInputOnSend == null || register != null);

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
  final OpticalWord? alternateWord;
  final OpticalRegister? register;
  final List<OpticalRegister> additionalRegisters;
  final OpticalSelector? selector;
  final List<OpticalSendStep> sendSteps;
  final bool requiresSend;
  final bool sendWithoutPower;
  final OpticalPayload? liveInputOnSend;
  final OpticalWordMatcher? wordMatcher;
  final OpticalUnpacker? unpacker;
  final List<OpticalGate> gates;
  final List<OpticalCase> cases;
  final List<OpticalSource> additionalSources;
  final List<OpticalBarrier> barriers;
  final List<OpticalAntenna> antennas;
  final double tileSize;

  OpticalData get initialData {
    if (registers.isEmpty) return emptyOpticalData;
    final data = OpticalData(
      memory: Map.unmodifiable({
        for (final slot in registers) slot.input: ?slot.initialValue,
      }),
    );
    return capture(traceOptics(this, initial, data: data), data);
  }

  OpticalData capture(OpticalTrace trace, OpticalData data) =>
      registers.fold(data, (captured, slot) => slot.capture(trace, captured));

  OpticalData send(List<Optic> layout, OpticalData data) {
    if (data.memory.isEmpty) return data;
    final next = data.forSend();
    if (data.acceptedSends >= sendSteps.length) return next;
    final step = sendSteps[data.acceptedSends];
    final trace = traceOptics(this, layout, data: next);
    return trace.acceptsSend(this, step) ? data.forSend(accepted: true) : next;
  }

  bool get hasData =>
      laserPayload != null ||
      register != null ||
      additionalRegisters.isNotEmpty ||
      selector != null ||
      wordMatcher != null ||
      unpacker != null ||
      gates.isNotEmpty ||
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
    for (final slot in registers) {
      yield slot.output;
    }
    if (unpacker case final fixture?) yield* fixture.outputSources;
    for (final gate in gates) {
      yield gate.output;
    }
    if (selector case final lever?) {
      yield lever.a;
      yield lever.b;
    }
  }

  List<OpticalRegister> get registers => [?register, ...additionalRegisters];

  int get registerSourceStart => 1 + additionalSources.length;

  int get unpackerSourceStart => registerSourceStart + registers.length;

  OpticalRegister? registerFor(int receiver) =>
      registers.where((slot) => slot.owns(receiver)).firstOrNull;

  int get gateSourceStart => unpackerSourceStart + (unpacker == null ? 0 : 4);
  int get selectorSourceStart => gateSourceStart + gates.length;

  bool internalInput(int index) =>
      registerFor(index) != null ||
      wordMatcher?.owns(index) == true ||
      unpacker?.input == index ||
      selector?.input == index ||
      gates.any((gate) => gate.owns(index));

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
    for (final gate in gates) {
      yield gate.body;
    }
    if (selector case final lever?) yield lever.body;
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
    this.opticalLoop = false,
    this.gateOutputs = const {},
    this.repeaterOutputs = const {},
    this.derivedInputs = const {},
    this.derivedParts = const {},
    this.caseResults = const [],
    this.sent = false,
    this.sentToB = false,
    this.acceptedSends = 0,
  }) : segments = List.unmodifiable(segments),
       lit = Set.unmodifiable(lit);

  final List<BeamSegment> segments;
  final Set<int> lit;
  final Map<String, ConverterInput> converterInputs;
  final List<OpticalRadioHop> radioHops;
  final List<OpticalRadioReading> radioReadings;
  final bool fabricatedPartsInstalled;
  final List<OpticalPayload?> sourcePayloads;
  final bool opticalLoop;
  final Map<int, OpticalPayload> gateOutputs;
  final Map<String, OpticalPayload> repeaterOutputs;
  final Map<int, List<int>> derivedInputs;
  final Map<int, String> derivedParts;
  final List<bool> caseResults;
  final bool sent;
  final bool sentToB;
  final int acceptedSends;

  OpticalPayload? receivedPayload(int receiver) =>
      _receivedPayload(segments, receiver);

  OpticalBit? receivedBit(int receiver) => switch (receivedPayload(receiver)) {
    final OpticalBit bit => bit,
    _ => null,
  };

  OpticalWord? receivedWord(OpticalWordMatcher matcher) => OpticalWord.pack([
    for (final input in matcher.inputs) receivedPayload(input),
  ]);

  List<OpticalPayload?> unpackedLanes(OpticalLevel level) => sourcePayloads
      .skip(level.unpackerSourceStart)
      .take(4)
      .toList(growable: false);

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

  bool meetsGoal(OpticalLevel level, int receiver, {OpticalPayload? expected}) {
    if (level.dark.contains(receiver)) return !lit.contains(receiver);
    final sensor = level.receivers[receiver];
    if (expected ?? sensor.requiredPayload case final target?
        when receivedPayload(receiver) != target) {
      return false;
    }
    final power = sensor.requiredPower;
    if (power != null) {
      return (receivedPower(receiver) * 100 - power).abs() < _epsilon;
    }
    final minimum = sensor.minimumPower;
    if (minimum != null) {
      return receivedPower(receiver) * 100 + _epsilon >= minimum;
    }
    return lit.contains(receiver);
  }

  bool solves(OpticalLevel level) =>
      fabricatedPartsInstalled &&
      !opticalLoop &&
      caseResults.every((passed) => passed) &&
      (!level.requiresSend || sent) &&
      (level.sendSteps.isEmpty ||
          acceptedSends == level.sendSteps.length &&
              acceptsSend(level, level.sendSteps.last)) &&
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

  bool acceptsSend(OpticalLevel level, OpticalSendStep step) =>
      sent &&
      sentToB == step.routeB &&
      !opticalLoop &&
      (!level.sendWithoutPower || !level.registers.any(isRegisterPowered)) &&
      (level.liveInputOnSend == null ||
          receivedPayload(level.register!.input) == level.liveInputOnSend) &&
      step.accept.every((receiver) => meetsGoal(level, receiver)) &&
      step.quiet.every((receiver) => !lit.contains(receiver));

  bool isRegisterPowered(OpticalRegister register) => register.isPowered(this);
}

OpticalPayload? _receivedPayload(List<BeamSegment> segments, int receiver) =>
    _combinePayloads(segments.where((beam) => beam.receiver == receiver));

OpticalPayload? _combinePayloads(Iterable<BeamSegment> arrivals) {
  OpticalPayload? result;
  for (final beam in arrivals) {
    if (beam.strength <= 0) continue;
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
  final caseResults = [
    for (final probe in level.cases)
      _passesOpticalCase(level, layout, data, probe),
  ];
  return _evaluateOptics(level, layout, data, caseResults: caseResults);
}

bool _passesOpticalCase(
  OpticalLevel level,
  List<Optic> layout,
  OpticalData data,
  OpticalCase probe,
) {
  final trace = _evaluateOptics(
    level,
    layout,
    data,
    sourceOverrides: probe.sources,
  );
  return !trace.opticalLoop &&
      probe.receivers.entries.every(
        (entry) => trace.meetsGoal(level, entry.key, expected: entry.value),
      );
}

OpticalTrace _evaluateOptics(
  OpticalLevel level,
  List<Optic> layout,
  OpticalData data, {
  Map<int, OpticalBit> sourceOverrides = const {},
  List<bool> caseResults = const [],
}) {
  final sources = level.traceSources.toList();
  final primaryCount = level.unpackerSourceStart;
  final firstRepeater = sources.length;
  final placed = layout.where((optic) => !optic.inTray).toList();
  final repeaters = placed
      .where((optic) => optic.kind == OpticKind.repeater)
      .toList();
  final converters = placed.where((optic) => optic.converter != null).toList();
  final obstacles = level.lightObstacles.toList(growable: false);
  final processors = <_OpticalProcessor>[
    if (level.unpacker case final fixture?)
      _OpticalProcessor(
        sources: List.generate(4, (lane) => primaryCount + lane),
        inputs: [fixture.input],
        evaluate: (arrivals) => switch (_combinePayloads(arrivals)) {
          final OpticalWord word => [
            for (var lane = 0; lane < 4; lane++) word.bitAt(lane),
          ],
          _ => const [],
        },
      ),
    for (final (index, gate) in level.gates.indexed)
      _OpticalProcessor(
        sources: [level.gateSourceStart + index],
        inputs: [gate.a, gate.b],
        evaluate: (arrivals) => [
          gate.logic.evaluate(
            _receivedPayload(arrivals, gate.a),
            _receivedPayload(arrivals, gate.b),
          ),
        ],
      ),
    if (level.selector case final selector?)
      _OpticalProcessor(
        sources: [level.selectorSourceStart, level.selectorSourceStart + 1],
        inputs: [selector.input],
        evaluate: (arrivals) {
          final value = _combinePayloads(arrivals);
          if (value?.isValue != true) return const [];
          return (data.sent ? data.sentToB : data.selectorB)
              ? [null, value]
              : [value, null];
        },
        preserveStrength: true,
      ),
    for (final (index, repeater) in repeaters.indexed)
      _OpticalProcessor(
        sources: [firstRepeater + 2 * index, firstRepeater + 2 * index + 1],
        optic: repeater.id,
        evaluate: (arrivals) {
          final value = _combinePayloads(arrivals);
          return value?.isValue == true ? [value, value] : const [];
        },
      ),
  ];
  for (final repeater in repeaters) {
    for (final direction in [
      repeater.repeaterInput,
      repeater.repeaterInput.turn(-2),
    ]) {
      sources.add(
        OpticalSource(
          'Powered repeater',
          repeater.position,
          repeater.position,
          direction,
          power: 40,
        ),
      );
    }
  }
  final payloads = [
    for (final (index, source) in sources.take(primaryCount).indexed)
      if (sourceOverrides[index] case final bit?)
        bit
      else if (index >= level.registerSourceStart)
        data.sent
            ? data.memory[level
                  .registers[index - level.registerSourceStart]
                  .input]
            : null
      else if (index == 0 && (level.editableBit || level.alternateWord != null))
        data.source ?? source.payload
      else
        source.payload,
  ];
  final roots = [
    for (final (index, source) in sources.take(primaryCount).indexed)
      if (source.power > 0 &&
          (index < level.registerSourceStart || payloads[index] != null))
        _launch(index, source, payloads[index]),
  ];
  final primary = _traceRays(
    level,
    placed,
    sources.take(primaryCount),
    obstacles,
    roots.toList(),
  );
  var segments = primary;
  var outputs = <int, OpticalPayload>{};
  var feedback = false;
  if (processors.isNotEmpty) {
    final owner = {
      for (final processor in processors)
        for (final source in processor.sources) source: processor,
    };
    var outputStrengths = <int, double>{};
    for (var pass = 0; pass <= processors.length; pass++) {
      final arrivals = {
        for (final processor in processors)
          processor: segments.where(processor.accepts).toList(),
      };
      final next = <int, OpticalPayload>{};
      final nextStrengths = <int, double>{};
      for (final processor in processors) {
        for (final (index, value)
            in processor.evaluate(arrivals[processor]!).indexed) {
          if (value != null) {
            final source = processor.sources[index];
            next[source] = value;
            nextStrengths[source] = processor.preserveStrength
                ? arrivals[processor]!.fold(
                    0.0,
                    (power, beam) => power + beam.strength,
                  )
                : sources[source].power / 100;
          }
        }
      }
      // Visit feeders before their descendants, both to diagnose feedback
      // and to keep the animation ordered from the source to each outlet.
      final order = <_OpticalProcessor>[];
      final visiting = <_OpticalProcessor>{};
      bool resolve(_OpticalProcessor processor) {
        if (order.contains(processor)) return true;
        if (!visiting.add(processor)) return false;
        for (final beam in arrivals[processor]!) {
          final feeder = owner[beam.source];
          if (feeder != null && !resolve(feeder)) return false;
        }
        visiting.remove(processor);
        order.add(processor);
        return true;
      }

      final settled =
          _sameOutputs(next, outputs) &&
          _sameOutputs(nextStrengths, outputStrengths);
      if (!processors.every(resolve) || pass == processors.length && !settled) {
        feedback = true;
        segments = primary;
        outputs = {};
        break;
      }
      if (settled) {
        if (outputs.isNotEmpty) {
          final ranks = {
            for (final (index, processor) in order.indexed)
              for (final outlet in processor.sources) outlet: index,
          };
          final byOrder = <int, List<BeamSegment>>{};
          for (final beam in segments) {
            (byOrder[ranks[beam.source] ?? -1] ??= []).add(beam);
          }
          segments = [
            for (var index = -1; index < order.length; index++)
              ...?byOrder[index],
          ];
        }
        break;
      }
      outputs = next;
      outputStrengths = nextStrengths;
      segments = _traceRays(
        level,
        placed,
        sources.take(primaryCount),
        obstacles,
        [
          ...roots,
          for (final entry in outputs.entries)
            _launch(
              entry.key,
              sources[entry.key],
              entry.value,
              owner[entry.key]!.optic,
              outputStrengths[entry.key],
            ),
        ],
      );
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
    segments.map((beam) => beam.receiver).nonNulls.toSet(),
    sourcePayloads: List.unmodifiable([
      for (var index = 0; index < firstRepeater; index++)
        index < primaryCount ? payloads[index] : outputs[index],
    ]),
    opticalLoop: feedback,
    gateOutputs: {
      for (final (index, gate) in level.gates.indexed)
        gate.a: ?outputs[level.gateSourceStart + index],
    },
    repeaterOutputs: {
      for (final (index, repeater) in repeaters.indexed)
        repeater.id: ?outputs[firstRepeater + 2 * index],
    },
    derivedInputs: {
      for (final processor in processors)
        for (final source in processor.sources) source: processor.inputs,
    },
    derivedParts: {
      for (final processor in processors)
        if (processor.optic case final optic?)
          for (final source in processor.sources) source: optic,
    },
    caseResults: List.unmodifiable(caseResults),
    sent: data.sent,
    sentToB: data.sentToB,
    acceptedSends: data.acceptedSends,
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

class _OpticalProcessor {
  const _OpticalProcessor({
    required this.sources,
    this.inputs = const [],
    this.optic,
    this.preserveStrength = false,
    required this.evaluate,
  });

  final List<int> sources;
  final List<int> inputs;
  final String? optic;
  final bool preserveStrength;
  final List<OpticalPayload?> Function(List<BeamSegment>) evaluate;

  bool accepts(BeamSegment segment) =>
      !segment.blocked &&
      (inputs.contains(segment.receiver) ||
          optic != null && segment.toOptic == optic);
}

bool _sameOutputs<T>(Map<int, T> a, Map<int, T> b) =>
    a.length == b.length &&
    a.entries.every((entry) => b[entry.key] == entry.value);

_Ray _launch(
  int index,
  OpticalSource source,
  OpticalPayload? value, [
  String? optic,
  double? power,
]) => (
  from: source.position,
  direction: source.direction,
  strength: power ?? source.power / 100,
  previous: optic,
  source: index,
  payload: value,
);

List<BeamSegment> _traceRays(
  OpticalLevel level,
  List<Optic> placed,
  Iterable<OpticalSource> sources,
  List<math.Rectangle<double>> obstacles,
  List<_Ray> pending,
) {
  final segments = <BeamSegment>[];
  final visited = <(int, String, BeamDirection, int, int, OpticalPayload?)>{};
  final activeSources = sources.indexed;
  for (var index = 0; index < pending.length && index < 128; index++) {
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
      if (optic.kind == OpticKind.repeater) {
        input(optic.position, optic.repeaterInput, optic: optic);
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
    final struck = hit;
    if (blocked ||
        struck == null ||
        struck.converter != null ||
        struck.kind == OpticKind.repeater) {
      continue;
    }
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
      OpticKind.converter ||
      OpticKind.repeater => const <(BeamDirection, double)>[],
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
  return segments;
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
