import 'dart:math' as math;

import 'assembly.dart';
import 'optical_bay.dart';
import 'part_references.dart';
import 'placement_nodes.dart';
import 'radio_propagation.dart';

enum SignalDeviceKind {
  transmitter,
  splitter,
  attenuator,
  relay,
  receiver,
  broadcaster,
  antenna,
  lightEmitter,
  lightPickup,
  mirror,
  opticalSplitter,
  assemblyCase,
}

const signalLossSteps = [0, 10, 20];

enum SplitterType {
  twoWay('2-way splitter', 2, 6),
  threeWay('3-way splitter', 3, 4),
  fourWay('4-way splitter', 4, 7);

  const SplitterType(this.label, this.outputs, this.range);

  final String label;
  final int outputs;
  final int range;

  /// Digits and a slash let the drawing font shape a diagonal fraction.
  String get fraction => '1/$outputs';
}

typedef SignalPoint = math.Point<double>;
typedef SignalSocket = ({String id, bool output, int index});

class SignalDevice {
  const SignalDevice(
    this.id,
    this.name,
    this.kind,
    this.initialPosition, {
    this.channel = 12,
    this.strength = 0,
    this.minimumStrength,
    this.maximumStrength,
    this.requiredSource,
    this.cableRange,
    this.transmitterOutputs = 1,
    this.radioRange = 0,
    this.splitter,
    this.dualInput = false,
    this.attenuation = 0,
    this.adjustableLoss = false,
    this.fixed = false,
    this.alternateTint = false,
    this.mounts,
    this.mustBeQuiet = false,
    this.tripStrength,
    this.lightDirection = BeamDirection.east,
    this.caseOutputs = 1,
  }) : assert(
         transmitterOutputs == 1 ||
             kind == SignalDeviceKind.transmitter && transmitterOutputs == 2,
       );

  final String id;
  final String name;
  final SignalDeviceKind kind;
  final SignalPoint initialPosition;
  final int channel;
  final double strength;
  final double? minimumStrength;
  final double? maximumStrength;
  final String? requiredSource;
  final int? cableRange;
  final int transmitterOutputs;
  final int radioRange;
  final SplitterType? splitter;
  final bool dualInput;
  final int attenuation;
  final bool adjustableLoss;
  final bool fixed;
  final bool alternateTint;
  final List<PlacementNode>? mounts;
  final bool mustBeQuiet;
  final int caseOutputs;
  final double? tripStrength;

  /// Outgoing heading for an emitter, incoming heading for a pickup.
  final BeamDirection lightDirection;
  SignalPoint get lightApertureOffset {
    final sign = kind == SignalDeviceKind.lightEmitter ? 1.0 : -1.0;
    return SignalPoint(lightDirection.x, -lightDirection.y) * (.36 * sign);
  }

  int get range => cableRange ?? splitter?.range ?? 3;
  List<int> get lossOptions => adjustableLoss ? signalLossSteps : const [];

  bool get protected => mustBeQuiet || tripStrength != null;

  bool trips(SignalDelivery delivery) =>
      delivery.channel == channel &&
      delivery.strength > 0 &&
      (mustBeQuiet ||
          (tripStrength != null && delivery.strength >= tripStrength!));

  OpticKind? get opticKind => switch (kind) {
    SignalDeviceKind.mirror => OpticKind.mirror,
    SignalDeviceKind.opticalSplitter => OpticKind.splitter,
    _ => null,
  };
  bool get canTurn => opticKind != null;
  bool get canFlip =>
      (fixed || mounts == null) &&
      kind != SignalDeviceKind.broadcaster &&
      (hasInput || outputs > 0);
  bool get hasInput => switch (kind) {
    SignalDeviceKind.transmitter ||
    SignalDeviceKind.antenna ||
    SignalDeviceKind.lightPickup ||
    SignalDeviceKind.mirror ||
    SignalDeviceKind.opticalSplitter => false,
    _ => true,
  };
  int get inputs => !hasInput ? 0 : (dualInput ? 2 : 1);
  int get outputs => switch (kind) {
    SignalDeviceKind.transmitter => transmitterOutputs,
    SignalDeviceKind.attenuator ||
    SignalDeviceKind.relay ||
    SignalDeviceKind.lightPickup => 1,
    SignalDeviceKind.splitter => splitter!.outputs,
    SignalDeviceKind.assemblyCase => caseOutputs,
    SignalDeviceKind.receiver ||
    SignalDeviceKind.antenna ||
    SignalDeviceKind.broadcaster ||
    SignalDeviceKind.lightEmitter ||
    SignalDeviceKind.mirror ||
    SignalDeviceKind.opticalSplitter => 0,
  };

  Iterable<SignalSocket> get sockets sync* {
    for (var index = 0; index < inputs; index++) {
      yield (id: id, output: false, index: index);
    }
    for (var index = 0; index < outputs; index++) {
      yield (id: id, output: true, index: index);
    }
  }

  SignalReading read(SignalDelivery? delivery) {
    if (delivery == null) return SignalReading.quiet;
    if (delivery.channel != channel) return SignalReading.wrongChannel;
    if (requiredSource != null && delivery.source != requiredSource) {
      return SignalReading.wrongSource;
    }
    return _readStrength(delivery.strength);
  }

  SignalReading _readStrength(double strength) {
    if (minimumStrength case final minimum? when strength < minimum - 1e-9) {
      return SignalReading.weak;
    }
    if (maximumStrength case final maximum? when strength > maximum + 1e-9) {
      return SignalReading.strong;
    }
    return SignalReading.accepted;
  }
}

typedef SignalLink = ({String from, String to, int input, int output});
typedef SignalDelivery = ({
  String source,
  int channel,
  double strength,
  int hop,
});
typedef SignalLightTrace = ({
  List<SignalDevice> emitters,
  List<SignalDevice> pickups,
  OpticalTrace paths,
});

typedef AlarmPower = ({
  double strength,
  Set<String> sources,
  SignalReading reading,
});

enum SignalReading { quiet, wrongChannel, wrongSource, weak, strong, accepted }

enum LinkIssue {
  direction('Connect an output to an input.'),
  range('That input is out of range.'),
  stock('No patch leads left. Disconnect a cable to free one.'),
  interference('Shielded lead required.'),
  trunk('A trunk lead needs two sockets in a straight line.'),
  feedthrough('The wall needs a matching feedthrough.'),
  occupied('That output is wired. Choose a free output.'),
  inputOccupied('That alarm input is wired. Use the other input.'),
  unsafeBypass('This bypass would take the alarm blocker out of range.'),
  cycle('That cable would create a loop.');

  const LinkIssue(this.message);

  final String message;
}

enum LeadType {
  patch('Patch lead'),
  shielded('Shielded lead', 4),
  trunk('Trunk lead', 6);

  const LeadType(this.label, [this.cap]);

  final String label;
  final int? cap;
}

/// The route calculated for a pair of sockets on an obstacle sheet.
class CableRoute {
  const CableRoute(this.points);

  final List<SignalPoint> points;
  bool get isStraight => points.length == 2;

  double get length {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      final delta = points[i] - points[i - 1];
      total += delta.x.abs() + delta.y.abs();
    }
    return total;
  }
}

/// A vertical concrete barrier in board coordinates, with y increasing down.
class RadioWall {
  const RadioWall(
    this.x,
    this.top,
    this.bottom, {
    this.material = BarrierMaterial.concrete,
  });

  final double x;
  final double top;
  final double bottom;
  final BarrierMaterial material;

  double? _intercept(SignalPoint origin, SignalPoint target) {
    final dx = target.x - origin.x;
    final dy = target.y - origin.y;
    if (dx == 0) {
      if (origin.x != x) return null;
      if (origin.y >= top && origin.y <= bottom) return 0;
      if (origin.y < top && target.y >= top) return (top - origin.y) / dy;
      if (origin.y > bottom && target.y <= bottom) {
        return (bottom - origin.y) / dy;
      }
      return null;
    }
    final progress = (x - origin.x) / dx;
    if (progress < 0 || progress > 1) return null;
    final y = origin.y + dy * progress;
    return y >= top && y <= bottom ? progress : null;
  }
}

typedef RadioPath = ({double distance, bool inRange, SignalPoint? blockedAt});

class SignalBoard {
  const SignalBoard({
    required this.devices,
    required this.goals,
    required this.size,
    required this.height,
    required this.placementNodes,
    this.previewCables = false,
    this.alarm,
    this.initialLinks = const [],
    this.initialFlipped = const {},
    this.patchLeadStock,
    this.shieldedLeadStock = 0,
    this.trunkLeadStock = 0,
    this.radioWalls = const [],
    this.radioLoss = RadioLoss.perStep5,
    this.interferenceZones = const [],
    this.feedthroughs = const {},
    this.fabrication,
    this.testFeeds = const [],
    this.feedCases = const {},
  });

  final List<SignalDevice> devices;
  final List<SignalDevice> goals;
  final double size;
  final double height;
  final List<PlacementNode> placementNodes;
  final bool previewCables;
  bool get confirmsCables =>
      previewCables || shieldedLeadStock > 0 || trunkLeadStock > 0;
  final ({SignalDevice blocker, String source})? alarm;
  final List<SignalLink> initialLinks;
  final Set<String> initialFlipped;
  final int? patchLeadStock;
  final int shieldedLeadStock;
  final int trunkLeadStock;
  final List<RadioWall> radioWalls;
  final RadioLoss radioLoss;
  bool get hasCableObstacles =>
      interferenceZones.isNotEmpty ||
      radioWalls.isNotEmpty ||
      feedthroughs.isNotEmpty ||
      trunkLeadStock > 0 ||
      shieldedLeadStock > 0;
  final List<math.Rectangle<double>> interferenceZones;
  final Map<SignalPoint, Set<LeadType>> feedthroughs;
  final AssemblyFixture? fabrication;
  final List<String> testFeeds;

  /// Additional required evaluations, keyed by their State labels.
  /// Each case lists the sources that are off in that evaluation.
  final Map<String, Set<String>> feedCases;

  /// Trace possible optical connections. Wired power is applied afterward.
  SignalLightTrace? lightTrace(
    Map<String, SignalPoint> positions,
    Set<String> flipped,
  ) {
    final deployed = devices.where(
      (device) => positions.containsKey(device.id),
    );
    final emitters = deployed
        .where((device) => device.kind == SignalDeviceKind.lightEmitter)
        .toList(growable: false);
    if (emitters.isEmpty) return null;
    final pickups = deployed
        .where((device) => device.kind == SignalDeviceKind.lightPickup)
        .toList(growable: false);
    FloorPoint opticalPoint(SignalPoint point) => FloorPoint(point.x, -point.y);
    FloorPoint center(SignalDevice device) =>
        opticalPoint(positions[device.id]!);
    FloorPoint aperture(SignalDevice device) =>
        opticalPoint(positions[device.id]! + device.lightApertureOffset);
    final optics = [
      for (final device in deployed)
        if (device.opticKind case final kind?)
          Optic(
            device.id,
            kind,
            center(device),
            turned: flipped.contains(device.id),
          ),
    ];
    final first = emitters.first;
    final level = OpticalLevel(
      title: '',
      laser: aperture(first),
      laserFoot: center(first),
      direction: first.lightDirection,
      sourceLabel: first.id,
      additionalSources: [
        for (final emitter in emitters.skip(1))
          OpticalSource(
            emitter.id,
            aperture(emitter),
            center(emitter),
            emitter.lightDirection,
          ),
      ],
      receivers: [
        for (final pickup in pickups)
          OpticalReceiver(pickup.id, aperture(pickup), pickup.lightDirection),
      ],
      goal: const {},
      initial: optics,
      floor: math.Rectangle(0, -height, size, height),
      blocks: [
        for (final wall in radioWalls)
          math.Rectangle(
            wall.x - .065,
            -wall.bottom,
            .13,
            wall.bottom - wall.top,
          ),
        for (final device in deployed)
          if (device.opticKind == null &&
              device.kind != SignalDeviceKind.lightEmitter &&
              device.kind != SignalDeviceKind.lightPickup)
            math.Rectangle(
              center(device).x - .23,
              center(device).y - .19,
              .46,
              .38,
            ),
      ],
    );
    return (
      emitters: emitters,
      pickups: pickups,
      paths: traceOptics(level, optics),
    );
  }

  int? leadStock(LeadType type) => switch (type) {
    LeadType.patch => patchLeadStock,
    LeadType.shielded => shieldedLeadStock,
    LeadType.trunk => trunkLeadStock,
  };

  int leadReach(String from, LeadType type) {
    final reach = device(from)!.range;
    return math.min(reach, type.cap ?? reach);
  }

  static const partSize = .88;
  static const edgeInset = .5;
  static const inputOffset = SignalPoint(-.37, 0);
  static const secondInputOffset = SignalPoint(-.37, .15);
  static const outputOffset = SignalPoint(.37, 0);
  static const cableLead = .08;

  static SignalPoint socketOffset(
    SignalSocket socket, {
    required bool flipped,
  }) => socket.output
      ? outputPort(socket.index, flipped: flipped)
      : inputPort(socket.index, flipped: flipped);

  static SignalPoint inputPort(int input, {bool flipped = false}) {
    final offset = input == 0 ? inputOffset : secondInputOffset;
    return flipped ? SignalPoint(-offset.x, offset.y) : offset;
  }

  static SignalPoint outputPort(int output, {bool flipped = false}) {
    final offset = switch (output) {
      1 => const SignalPoint(.29, -.36),
      2 => const SignalPoint(.29, .36),
      3 => const SignalPoint(.37, .15),
      _ => outputOffset,
    };
    return flipped ? SignalPoint(-offset.x, offset.y) : offset;
  }

  static SignalPoint outputDirection(int output, {bool flipped = false}) =>
      switch (output) {
        1 => const SignalPoint(0, -1),
        2 => const SignalPoint(0, 1),
        _ => SignalPoint(flipped ? -1 : 1, 0),
      };

  Map<String, SignalPoint> get initialPositions => {
    for (final device in devices) device.id: device.initialPosition,
  };

  static final _partLabels = Expando<Map<String, String>>();

  Map<String, String> _buildPartLabels() {
    final references = partReferences(devices.map((device) => device.name));
    return {
      for (final (index, device) in devices.indexed)
        device.id: references[index],
    };
  }

  /// The same letter is used on the drawing and in the parts list.
  String partLabel(String id) =>
      (_partLabels[this] ??= _buildPartLabels())[id]!;

  SignalDevice? device(String id) =>
      devices.where((device) => device.id == id).firstOrNull;

  Iterable<PlacementNode> get gridNodes => {
    ...placementNodes,
    for (final part in devices) ...?part.mounts,
    ...buildPlacementNodes(
      origin: const SignalPoint(0, 0),
      tileSize: 1,
      columns: size.ceil(),
      rows: height.ceil(),
    ),
  }.where((node) => _insideGrid(node.position));

  bool _insideGrid(SignalPoint point) =>
      point.x >= edgeInset &&
      point.x <= size - edgeInset &&
      point.y >= edgeInset &&
      point.y <= height - edgeInset;

  PlacementNode? snapAt(
    SignalPoint point, {
    double maxDistance = double.infinity,
  }) => math.Rectangle<double>(0, 0, size, height).containsPoint(point)
      ? nearestPlacementNode(point, gridNodes, maxDistance: maxDistance)
      : null;

  /// Fixture marks are replay and authoring landmarks. They do not limit play.
  List<PlacementNode> mountsFor(String? id) =>
      device(id ?? '')?.mounts ?? placementNodes;

  bool canStow(SignalDevice device) =>
      !device.fixed &&
      !goals.any((goal) => goal.id == device.id) &&
      device.id != alarm?.blocker.id;

  bool canMove(
    String id,
    SignalPoint point,
    Map<String, SignalPoint> positions,
  ) {
    final part = device(id);
    return part != null &&
        !part.fixed &&
        _insideGrid(point) &&
        positions.entries.every(
          (entry) =>
              entry.key == id ||
              (entry.value.x - point.x).abs() >= partSize ||
              (entry.value.y - point.y).abs() >= partSize,
        ) &&
        radioWalls.every(
          (wall) =>
              (wall.x - point.x).abs() >= partSize / 2 ||
              point.y + partSize / 2 <= wall.top ||
              point.y - partSize / 2 >= wall.bottom,
        );
  }

  ({SignalPoint from, SignalPoint to}) linkPorts(
    SignalLink link,
    Map<String, SignalPoint> positions, {
    Set<String> flipped = const {},
  }) => (
    from:
        positions[link.from]! +
        outputPort(link.output, flipped: flipped.contains(link.from)),
    to:
        positions[link.to]! +
        inputPort(link.input, flipped: flipped.contains(link.to)),
  );

  double distance(
    SignalLink link,
    Map<String, SignalPoint> positions, {
    Set<String> flipped = const {},
    LeadType type = LeadType.patch,
  }) {
    final route = cableRoute(link, positions, flipped: flipped, type: type);
    if (route != null) return route.length;
    final ports = linkPorts(link, positions, flipped: flipped);
    final offset = ports.to - ports.from;
    return offset.x.abs() + offset.y.abs();
  }

  bool inReach(
    SignalLink link,
    Map<String, SignalPoint> positions, {
    Set<String> flipped = const {},
  }) =>
      distance(link, positions, flipped: flipped) <=
      device(link.from)!.range + 1e-9;

  CableRoute? cableRoute(
    SignalLink link,
    Map<String, SignalPoint> positions, {
    Set<String> flipped = const {},
    LeadType type = LeadType.patch,
  }) {
    if (!hasCableObstacles) return null;
    final (from: from, to: to) = linkPorts(link, positions, flipped: flipped);
    CableRoute bendAtX(double x) =>
        CableRoute([from, SignalPoint(x, from.y), SignalPoint(x, to.y), to]);
    CableRoute bendAtY(double y) =>
        CableRoute([from, SignalPoint(from.x, y), SignalPoint(to.x, y), to]);

    final midpoint = (from + to) * .5;
    final verticalOutput = outputDirection(link.output).y != 0;
    final aligned =
        (from.x - to.x).abs() < 1e-9 || (from.y - to.y).abs() < 1e-9;
    final preferred = aligned
        ? CableRoute([from, to])
        : verticalOutput
        ? bendAtY(to.y)
        : bendAtX(midpoint.x);
    if (type == LeadType.trunk || _passesWalls(preferred, type)) {
      return preferred;
    }

    // Try bends near either socket and aligned openings. Keep the route
    // between the endpoints so every candidate has the same lead length.
    final lead =
        math.min(cableLead, (to.x - from.x).abs() / 2) *
        (to.x > from.x ? 1 : -1);
    final alternatives = [
      bendAtX(from.x + lead),
      bendAtX(to.x - lead),
      bendAtY(midpoint.y),
      for (final opening in feedthroughs.keys)
        if (opening.y >= math.min(from.y, to.y) &&
            opening.y <= math.max(from.y, to.y))
          bendAtY(opening.y),
    ];
    return alternatives
            .where((route) => _passesWalls(route, type))
            .firstOrNull ??
        _routeThroughWalls(from, to, type) ??
        preferred;
  }

  CableRoute? _routeThroughWalls(
    SignalPoint from,
    SignalPoint to,
    LeadType type,
  ) {
    final left = math.min(from.x, to.x);
    final right = math.max(from.x, to.x);
    final direction = from.x < to.x ? 1 : -1;
    final columns =
        radioWalls
            .map((wall) => wall.x)
            .where((x) => left < x && x < right)
            .toSet()
            .toList()
          ..sort((a, b) => direction * a.compareTo(b));
    if (columns.isEmpty) return null;

    // Between wall columns the cable can change rows freely. Keep the
    // shortest path to each exit row before considering the next column.
    var routes = [
      CableRoute([from]),
    ];
    var previousX = from.x;
    for (final x in columns) {
      final walls = radioWalls.where((wall) => wall.x == x);
      final rows = {
        from.y,
        to.y,
        for (final wall in walls) ...[
          if (wall.top > cableLead) wall.top - cableLead,
          if (wall.bottom < height - cableLead) wall.bottom + cableLead,
        ],
        for (final MapEntry(key: jack, value: types) in feedthroughs.entries)
          if (jack.x == x && types.contains(type)) jack.y,
      };
      final bend = (previousX + x) / 2;
      routes = [
        for (final row in rows)
          ?_shortestRoute([
            for (final route in routes)
              CableRoute([
                ...route.points,
                SignalPoint(bend, route.points.last.y),
                SignalPoint(bend, row),
                SignalPoint(x, row),
              ]),
          ], type),
      ];
      if (routes.isEmpty) return null;
      previousX = x;
    }
    final bend = (previousX + to.x) / 2;
    final route = _shortestRoute([
      for (final route in routes)
        CableRoute([
          ...route.points,
          SignalPoint(bend, route.points.last.y),
          SignalPoint(bend, to.y),
          to,
        ]),
    ], type);
    if (route == null) return null;
    return CableRoute([
      for (final (index, point) in route.points.indexed)
        if (index == 0 || point != route.points[index - 1]) point,
    ]);
  }

  CableRoute? _shortestRoute(List<CableRoute> routes, LeadType type) {
    CableRoute? best;
    for (final route in routes) {
      if ((best == null || route.length < best.length) &&
          _passesWalls(route, type)) {
        best = route;
      }
    }
    return best;
  }

  bool _passesWalls(CableRoute route, LeadType type) {
    for (var i = 1; i < route.points.length; i++) {
      final a = route.points[i - 1];
      final b = route.points[i];
      if (a == b) continue;
      for (final wall in radioWalls) {
        final intercept = wall._intercept(a, b);
        if (intercept == null) continue;
        if ((a.x - b.x).abs() < 1e-9) return false;
        final hit = a + (b - a) * intercept;
        if (!feedthroughs.entries.any(
          (entry) => _samePoint(hit, entry.key) && entry.value.contains(type),
        )) {
          return false;
        }
      }
    }
    return true;
  }

  static bool _samePoint(SignalPoint a, SignalPoint b) =>
      a.squaredDistanceTo(b) < 1e-16;

  LinkIssue? cableIssue(
    SignalLink link,
    Map<String, SignalPoint> positions, {
    Set<String> flipped = const {},
    LeadType type = LeadType.patch,
  }) {
    final route = cableRoute(link, positions, flipped: flipped, type: type);
    final ports = linkPorts(link, positions, flipped: flipped);
    final offset = ports.to - ports.from;
    final length = route?.length ?? (offset.x.abs() + offset.y.abs());
    if (length > leadReach(link.from, type) + 1e-9) return LinkIssue.range;
    if (type == LeadType.trunk && (route == null || !route.isStraight)) {
      return LinkIssue.trunk;
    }
    if (route == null) return null;
    if (type != LeadType.shielded) {
      for (final zone in interferenceZones) {
        for (var i = 1; i < route.points.length; i++) {
          if (_crossesZone(route.points[i - 1], route.points[i], zone)) {
            return LinkIssue.interference;
          }
        }
      }
    }
    if (!_passesWalls(route, type)) return LinkIssue.feedthrough;
    return null;
  }

  static bool _crossesZone(
    SignalPoint a,
    SignalPoint b,
    math.Rectangle<double> zone,
  ) => (a.y - b.y).abs() < 1e-9
      ? a.y >= zone.top &&
            a.y <= zone.bottom &&
            math.min(a.x, b.x) < zone.right &&
            math.max(a.x, b.x) > zone.left
      : a.x >= zone.left &&
            a.x <= zone.right &&
            math.min(a.y, b.y) < zone.bottom &&
            math.max(a.y, b.y) > zone.top;

  LinkIssue? linkIssue(
    List<SignalLink> links,
    SignalLink proposed, {
    required Map<String, SignalPoint> positions,
    Set<String> flipped = const {},
    bool checkReach = true,
    LeadType type = LeadType.patch,
    Map<SignalLink, LeadType> leadTypes = const {},
  }) {
    final from = device(proposed.from);
    final to = device(proposed.to);
    if (from == null ||
        to == null ||
        proposed.output < 0 ||
        proposed.output >= from.outputs ||
        proposed.input < 0 ||
        proposed.input >= to.inputs) {
      return LinkIssue.direction;
    }
    if (to.dualInput &&
        links.any(
          (link) =>
              link.to == proposed.to &&
              link.input == proposed.input &&
              link != proposed,
        )) {
      return LinkIssue.inputOccupied;
    }
    if (checkReach) {
      final issue = cableIssue(
        proposed,
        positions,
        flipped: flipped,
        type: type,
      );
      if (issue != null) return issue;
    }
    final remaining = links.where(
      (link) => link.to != proposed.to || link.input != proposed.input,
    );
    if (remaining.any(
      (link) => link.from == proposed.from && link.output == proposed.output,
    )) {
      return LinkIssue.occupied;
    }
    if (leadStock(type) case final stock?
        when remaining
                .where((link) => (leadTypes[link] ?? LeadType.patch) == type)
                .length >=
            stock) {
      return LinkIssue.stock;
    }
    final downstream = [proposed.to];
    final visited = <String>{};
    while (downstream.isNotEmpty) {
      final current = downstream.removeLast();
      if (current == proposed.from) return LinkIssue.cycle;
      if (visited.add(current)) {
        downstream.addAll(
          remaining
              .where((link) => link.from == current)
              .map((link) => link.to),
        );
      }
    }
    return null;
  }

  /// The installed lead to remove when skipping the last pad on an alarm feed.
  SignalLink? attenuatorBypass(List<SignalLink> links, SignalLink proposed) {
    if (proposed.to != alarm?.blocker.id) return null;
    final feed = links
        .where((link) => link.to == proposed.to && link.input == proposed.input)
        .firstOrNull;
    if (feed == null ||
        device(feed.from)?.kind != SignalDeviceKind.attenuator) {
      return null;
    }
    return links
        .where(
          (link) =>
              link.from == proposed.from &&
              link.output == proposed.output &&
              link.to == feed.from,
        )
        .firstOrNull;
  }

  Map<SignalLink, SignalDelivery> evaluate(
    List<SignalLink> links, {
    required Map<String, SignalPoint> positions,
    Set<String> flipped = const {},
    Map<String, int> losses = const {},
    Map<SignalLink, LeadType> leadTypes = const {},
    SignalLightTrace? light,
    Map<String, double> sourceStrengths = const {},
    AssemblyBlueprint? assembly,
    Set<String> mutedSources = const {},
  }) {
    for (final type in LeadType.values) {
      if (leadStock(type) case final stock?
          when links
                  .where((link) => (leadTypes[link] ?? LeadType.patch) == type)
                  .length >
              stock) {
        return const {};
      }
    }
    final active = {
      for (final device in devices)
        if (positions.containsKey(device.id)) device.id: device,
    };
    final outputs = <String, List<SignalLink>>{};
    for (final link in links) {
      if (active.containsKey(link.from) &&
          active.containsKey(link.to) &&
          cableIssue(
                link,
                positions,
                flipped: flipped,
                type: leadTypes[link] ?? LeadType.patch,
              ) ==
              null) {
        (outputs[link.from] ??= []).add(link);
      }
    }
    final deliveries = <SignalLink, SignalDelivery>{};
    final optical = light ?? lightTrace(positions, flipped);

    void propagate(String from, SignalDelivery delivery, {int? socket}) {
      if (delivery.strength <= 0) return;
      for (final link in outputs[from] ?? const <SignalLink>[]) {
        if ((socket != null && link.output != socket) ||
            deliveries.containsKey(link)) {
          continue;
        }
        deliveries[link] = delivery;
        final next = active[link.to]!;
        if (next.outputs > 0 && next.kind != SignalDeviceKind.assemblyCase) {
          propagate(next.id, (
            source: delivery.source,
            channel: delivery.channel,
            strength: delivery.strength / next.outputs - lossFor(next, losses),
            hop: delivery.hop + 1,
          ));
        } else if (optical != null &&
            next.kind == SignalDeviceKind.lightEmitter) {
          final sourceIndex = optical.emitters.indexOf(next);
          for (final beam in optical.paths.segments) {
            final receiver = beam.receiver;
            if (beam.source != sourceIndex || receiver == null) continue;
            final pickup = optical.pickups[receiver];
            final throughLight = (
              from: next.id,
              to: pickup.id,
              input: 0,
              output: lightOutput,
            );
            if (deliveries.containsKey(throughLight)) continue;
            final received = (
              source: delivery.source,
              channel: delivery.channel,
              strength: delivery.strength * beam.strength,
              hop: delivery.hop + 1,
            );
            deliveries[throughLight] = received;
            propagate(pickup.id, received);
          }
        }
      }
    }

    for (final source in active.values) {
      if (mutedSources.contains(source.id)) continue;
      if (source.kind == SignalDeviceKind.transmitter ||
          sourceStrengths.containsKey(source.id) ||
          source.kind == SignalDeviceKind.lightPickup && source.strength > 0) {
        propagate(source.id, (
          source: source.id,
          channel: source.channel,
          strength:
              (sourceStrengths[source.id] ?? source.strength) -
              lossFor(source, losses),
          hop: 0,
        ));
      }
    }
    final housing = active.values
        .where((part) => part.kind == SignalDeviceKind.assemblyCase)
        .firstOrNull;
    if (housing != null &&
        assembly != null &&
        fabrication?.accepts(assembly) == true) {
      final inputs = [
        for (var port = 0; port < housing.inputs; port++)
          deliveries.entries
              .where(
                (entry) =>
                    entry.key.to == housing.id && entry.key.input == port,
              )
              .firstOrNull
              ?.value,
      ];
      final outgoing = assembly.evaluate([
        for (final feed in inputs) feed?.strength ?? 0,
      ], housing.outputs);
      for (final (socket, strength) in outgoing.indexed) {
        propagate(housing.id, (
          source: housing.id,
          channel: housing.channel,
          strength: strength,
          hop:
              1 +
              inputs.fold<int>(0, (hop, feed) => math.max(hop, feed?.hop ?? 0)),
        ), socket: socket);
      }
    }
    for (final broadcaster in active.values.where(
      (device) => device.kind == SignalDeviceKind.broadcaster,
    )) {
      final feed = deliveries.entries
          .where((entry) => entry.key.to == broadcaster.id)
          .firstOrNull
          ?.value;
      if (feed == null) continue;
      for (final antenna in active.values.where(
        (device) => device.kind == SignalDeviceKind.antenna,
      )) {
        final path = radioPath(broadcaster, antenna, positions);
        final strength = radioStrength(
          feed.strength,
          path.distance,
          loss: radioLoss,
        );
        if (path.inRange && path.blockedAt == null && strength > 0) {
          deliveries[(
            from: broadcaster.id,
            to: antenna.id,
            input: 0,
            output: radioOutput,
          )] = (
            source: feed.source,
            channel: feed.channel,
            strength: strength,
            hop: feed.hop + 1,
          );
        }
      }
    }
    return Map.unmodifiable(deliveries);
  }

  // Radio deliveries share receiver evaluation, but never use a cable socket.
  static const radioOutput = -1;
  static const lightOutput = -2;

  RadioPath radioPath(
    SignalDevice broadcaster,
    SignalDevice antenna,
    Map<String, SignalPoint> positions,
  ) {
    final origin = positions[broadcaster.id]!;
    final target = positions[antenna.id]!;
    final delta = target - origin;
    final distance = origin.distanceTo(target);
    double? hit;
    for (final wall in radioWalls) {
      if (wall.material == BarrierMaterial.mesh) continue;
      final progress = wall._intercept(origin, target);
      if (progress != null && (hit == null || progress < hit)) hit = progress;
    }
    return (
      distance: distance,
      inRange: distance <= broadcaster.radioRange + 1e-9,
      blockedAt: hit == null ? null : origin + delta * hit,
    );
  }

  Iterable<MapEntry<SignalLink, SignalDelivery>> radioArrivals(
    SignalDevice antenna,
    Map<SignalLink, SignalDelivery> deliveries,
  ) => deliveries.entries.where(
    (entry) => entry.key.output == radioOutput && entry.key.to == antenna.id,
  );

  AlarmPower antennaPower(
    SignalDevice antenna,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final arrivals = radioArrivals(antenna, deliveries);
    final sources = <String>{};
    var strength = 0.0;
    for (final entry in arrivals) {
      final delivery = entry.value;
      if (delivery.channel != antenna.channel) continue;
      strength += delivery.strength;
      sources.add(delivery.source);
    }
    return (
      strength: strength,
      sources: sources,
      reading: sources.isEmpty
          ? arrivals.isEmpty
                ? SignalReading.quiet
                : SignalReading.wrongChannel
          : antenna.requiredSource != null &&
                (sources.length != 1 ||
                    !sources.contains(antenna.requiredSource))
          ? SignalReading.wrongSource
          : antenna._readStrength(strength),
    );
  }

  bool antennaMeetsTarget(SignalDevice antenna, AlarmPower power) =>
      switch ((antenna.mustBeQuiet, antenna.tripStrength)) {
        (true, _) => power.strength == 0,
        (_, final trip?) => power.strength < trip,
        _ => power.reading == SignalReading.accepted,
      };

  int lossFor(SignalDevice device, Map<String, int> losses) =>
      device.adjustableLoss
      ? losses[device.id] ?? device.attenuation
      : device.attenuation;

  SignalDelivery? alarmFeed(
    Map<SignalLink, SignalDelivery> deliveries,
    int input,
  ) => deliveries.entries
      .where(
        (entry) =>
            entry.key.to == alarm?.blocker.id && entry.key.input == input,
      )
      .firstOrNull
      ?.value;

  AlarmPower? alarmPower(Map<SignalLink, SignalDelivery> deliveries) {
    final blocker = alarm?.blocker;
    return blocker == null ? null : joinedPower(blocker, deliveries);
  }

  AlarmPower joinedPower(
    SignalDevice receiver,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final sources = <String>{};
    var strength = 0.0;
    var wrongChannel = false;
    for (final MapEntry(key: link, value: delivery) in deliveries.entries) {
      if (link.to != receiver.id) continue;
      sources.add(delivery.source);
      strength += delivery.strength;
      wrongChannel |= delivery.channel != receiver.channel;
    }
    return (
      strength: strength,
      sources: sources,
      reading: sources.isEmpty
          ? SignalReading.quiet
          : wrongChannel
          ? SignalReading.wrongChannel
          : receiver.requiredSource != null &&
                (sources.length != 1 ||
                    !sources.contains(receiver.requiredSource))
          ? SignalReading.wrongSource
          : receiver._readStrength(strength),
    );
  }

  bool interruptsAlarm(Map<SignalLink, SignalDelivery> deliveries) =>
      (alarmPower(deliveries)?.reading ?? SignalReading.accepted) !=
      SignalReading.accepted;

  bool solves(Map<SignalLink, SignalDelivery> deliveries) {
    final power = alarmPower(deliveries);
    return (power == null ||
            power.reading == SignalReading.accepted &&
                power.sources.length == 1 &&
                power.sources.contains(alarm!.source)) &&
        goals.every((goal) {
          if (goal.kind == SignalDeviceKind.antenna &&
              radioLoss == RadioLoss.perRing10) {
            return antennaMeetsTarget(goal, antennaPower(goal, deliveries));
          }
          final incoming = deliveries.entries.where(
            (entry) => entry.key.to == goal.id,
          );
          return goal.protected
              ? !incoming.any((entry) => goal.trips(entry.value))
              : goal.dualInput
              ? joinedPower(goal, deliveries).reading == SignalReading.accepted
              : incoming.any(
                  (entry) => goal.read(entry.value) == SignalReading.accepted,
                );
        });
  }
}
