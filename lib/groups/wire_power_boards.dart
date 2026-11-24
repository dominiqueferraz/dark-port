part of 'wire_group.dart';

SignalDevice _powerFeed(
  String id,
  String name,
  double x,
  double y,
  double strength, {
  int reach = 3,
  bool adjustable = false,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.transmitter,
  SignalPoint(x, y),
  strength: strength,
  cableRange: reach,
  adjustableLoss: adjustable,
  fixed: true,
  alternateTint: id == 'pilot',
);

SignalDevice _powerLoad(
  String id,
  String name,
  double x,
  double y,
  double minimum,
  double maximum, {
  bool dual = false,
  String? source,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.receiver,
  SignalPoint(x, y),
  minimumStrength: minimum,
  maximumStrength: maximum,
  requiredSource: source,
  dualInput: dual,
  fixed: true,
);

SignalDevice _split(
  String id,
  double x,
  double y,
  SplitterType type, {
  int? reach,
  bool fixed = true,
}) => SignalDevice(
  id,
  type.label,
  SignalDeviceKind.splitter,
  SignalPoint(x, y),
  splitter: type,
  cableRange: reach,
  fixed: fixed,
);

SignalDevice _pad(double x, double y, int loss) => SignalDevice(
  'pad',
  'Attenuator',
  SignalDeviceKind.attenuator,
  SignalPoint(x, y),
  attenuation: loss,
  adjustableLoss: true,
  fixed: true,
);

SignalLink _powerLink(
  String from,
  String to, {
  int output = 0,
  int input = 0,
}) => (from: from, to: to, output: output, input: input);

EndlessLevel _powerLevel(
  int number,
  String id,
  String title,
  String section,
  EndlessRole role, {
  required double width,
  required List<SignalDevice> devices,
  required List<SignalDevice> goals,
  required int leads,
  int? stock,
  bool hasParChallenge = false,
  double height = 5,
  List<SignalLink> links = const [],
  Set<String> flipped = const {},
  ({SignalDevice blocker, String source})? alarm,
  Map<String, Set<String>> cases = const {},
  Map<String, String> bonuses = const {},
  String? Function(SignalBoardState)? classify,
  bool preview = false,
  required String objective,
  required String goal,
  List<String> notes = const [],
  required List<String> hints,
}) => EndlessLevel(
  group: EndlessGroup.wire,
  number: number,
  title: title,
  section: section,
  role: role,
  par: (measure: ParMeasure.leads, target: leads),
  hasParChallenge: hasParChallenge,
  solutionConditions: bonuses,
  classifyWiredSolution: classify,
  lesson: WiredLesson(
    'wire.$id',
    SignalBoard(
      size: width,
      height: height,
      placementNodes: const [],
      devices: devices,
      goals: goals,
      initialLinks: links,
      initialFlipped: flipped,
      alarm: alarm,
      feedCases: cases,
      patchLeadStock: stock ?? leads,
      previewCables: preview,
    ),
    title: title,
    objective: objective,
    goal: goal,
    notes: notes,
    hints: hints,
  ),
);

final wireSplitRatings = _splitRatings();
EndlessLevel _splitRatings() {
  final a = _powerLoad('loadA', 'Load A', 5.5, .5, 90, 110);
  final b = _powerLoad('loadB', 'Load B', 5.5, 2.5, 45, 60);
  return _powerLevel(
    21,
    'split-ratings',
    'Split Ratings',
    'F',
    EndlessRole.intro,
    width: 6,
    leads: 4,
    devices: [
      _powerFeed('beacon', 'Beacon', .5, 2.5, 300),
      _split('three', 2.5, 2.5, SplitterType.threeWay),
      _split('two', 4.5, 2.5, SplitterType.twoWay),
      a,
      b,
    ],
    goals: [a, b],
    links: [
      _powerLink('beacon', 'three'),
      _powerLink('three', 'loadA', output: 1),
      _powerLink('three', 'two'),
    ],
    objective: 'Bring both loads online.',
    goal: 'Deliver 90–110 u to Load A and 45–60 u to Load B.',
    notes: const [
      'A wired splitter divides power by its number of outputs. Follow the installed leads in State and connect the missing lead.',
    ],
    hints: const [
      'Read the outputs of the two splitters in State.',
      'The two-way splitter divides one 100 u share again.',
      'Connect a 50 u output from the two-way splitter to Load B.',
    ],
  );
}

final wireFanOut = _fanOut();
EndlessLevel _fanOut() {
  final loads = [
    _powerLoad('east', 'East', 6.5, 2.5, 75, 75),
    _powerLoad('north', 'North', 3.5, .5, 75, 75),
    _powerLoad('south', 'South', 3.5, 4.5, 75, 75),
    _powerLoad('west', 'West', .5, 4.5, 75, 75),
  ];
  return _powerLevel(
    22,
    'four-way-fan-out',
    'Four-way Fan-out',
    'F',
    EndlessRole.test,
    width: 7,
    leads: 5,
    devices: [
      _powerFeed('beacon', 'Beacon', .5, 2.5, 300),
      _split('four', 3.5, 2.5, SplitterType.fourWay),
      ...loads,
    ],
    goals: loads,
    links: [
      _powerLink('beacon', 'four'),
      _powerLink('four', 'east'),
      _powerLink('four', 'north', output: 1),
    ],
    objective: 'Power four loads from one feed.',
    goal: 'Deliver exactly 75 u to each load.',
    hints: const [
      'Compare the occupied and empty outputs in State.',
      'Every socket gets the same share as the first two.',
      'Connect the remaining splitter outputs to South and West.',
    ],
  );
}

final wireUnusedShare = _unusedShare();
EndlessLevel _unusedShare() {
  final a = _powerLoad('loadA', 'Load A', 6.5, 1.5, 100, 100);
  final b = _powerLoad('loadB', 'Load B', 6.5, 3.5, 100, 100);
  return _powerLevel(
    23,
    'unused-share',
    'Unused Share',
    'F',
    EndlessRole.twist,
    width: 7,
    leads: 3,
    devices: [
      _powerFeed('beacon', 'Beacon', .5, 2.5, 300, reach: 6),
      _split('two', 3.5, 1.5, SplitterType.twoWay),
      _split('three', 3.5, 3.5, SplitterType.threeWay, reach: 6),
      a,
      b,
    ],
    goals: [a, b],
    links: [_powerLink('beacon', 'two'), _powerLink('two', 'loadA')],
    objective: 'Bring both loads to their exact ratings.',
    goal: 'Deliver exactly 100 u to each load.',
    hints: const [
      'Load A has one lead and already reads too high.',
      'A share depends on the number of sockets, including empty ones.',
      'Move Beacon’s lead to the three-way splitter, then use two of its outputs.',
    ],
  );
}

final wireNightLights = _nightLights();
EndlessLevel _nightLights() {
  final loads = [
    _powerLoad('loadA', 'Load A', 7.5, .5, 75, 150),
    _powerLoad('loadB', 'Load B', 7.5, 2.5, 75, 150),
    _powerLoad('loadC', 'Load C', 7.5, 4.5, 75, 150),
  ];
  return _powerLevel(
    24,
    'night-lights',
    'Night Lights',
    'F',
    EndlessRole.review,
    width: 8,
    leads: 4,
    stock: 5,
    hasParChallenge: true,
    preview: true,
    devices: [
      _powerFeed('beacon', 'Beacon', .5, 2.5, 300, reach: 6),
      _split('three', 4.5, 2.5, SplitterType.threeWay, reach: 7),
      _split('first', 3.5, 1.5, SplitterType.twoWay, reach: 7),
      _split('second', 5.5, 3.5, SplitterType.twoWay, reach: 7),
      ...loads,
    ],
    goals: loads,
    bonuses: const {
      'balanced': 'Feed all three loads from one three-way splitter.',
      'cascade':
          'Feed one load from the first split and two from a second split.',
    },
    classify: (state) {
      final liveInputs = state.deliveries.keys.where(
        (link) => loads.any((load) => link.to == load.id),
      );
      return liveInputs.every((link) => link.from == 'three')
          ? 'balanced'
          : 'cascade';
    },
    objective: 'Light all three loads.',
    goal: 'Keep each load between 75 and 150 u.',
    hints: const [
      'Compare the total supply to each load’s accepted range.',
      'The load accepts both an equal third and a quarter or half of the original feed.',
      'Try the three-way splitter for equal shares, or split one of the two-way’s outputs again.',
    ],
  );
}

final wireBenchPad = _benchPad();
EndlessLevel _benchPad() {
  final meter = _powerLoad('meter', 'Meter', 6.5, 2.5, 10, 10);
  return _powerLevel(
    28,
    'bench-pad',
    'Bench Pad',
    'H',
    EndlessRole.intro,
    width: 7,
    leads: 2,
    devices: [_powerFeed('feed', 'Feed', 1.5, 2.5, 20), _pad(4, 2.5, 0), meter],
    goals: [meter],
    links: [_powerLink('feed', 'pad'), _powerLink('pad', 'meter')],
    objective: 'Bring the meter to its marked reading.',
    goal: 'Deliver exactly 10 u to the meter.',
    notes: const [
      'A pad subtracts a fixed amount from the input. Hold the pad to choose its loss.',
      'If the loss uses all the incoming power, the output goes quiet.',
    ],
    hints: const [
      'The meter already has more than its target.',
      'Compare the pad’s input and output.',
      'Hold the pad and set its loss to 10 u.',
    ],
  );
}

final wireEitherFeed = _eitherFeed();
EndlessLevel _eitherFeed() {
  final meter = _powerLoad('meter', 'Meter', 3.5, 2.5, 30, 70, dual: true);
  return _powerLevel(
    29,
    'either-feed',
    'Either Feed',
    'H',
    EndlessRole.test,
    width: 7,
    leads: 2,
    devices: [
      _powerFeed('feedA', 'Feed A', 1, 2.5, 45, adjustable: true),
      _powerFeed('feedB', 'Feed B', 6, 2.5, 45, adjustable: true),
      meter,
    ],
    goals: [meter],
    links: [
      _powerLink('feedA', 'meter'),
      _powerLink('feedB', 'meter', input: 1),
    ],
    flipped: const {'feedB'},
    cases: const {
      'Feed A alone': {'feedB'},
      'Feed B alone': {'feedA'},
      'Both feeds': {},
    },
    objective: 'Keep the meter in band in all three feed states.',
    goal: 'Deliver 30–70 u with A alone, B alone and both feeds on one layout.',
    hints: const [
      'Open State to compare the three readings.',
      'The two inputs add. Each feed also needs enough power by itself.',
      'Hold each feed and reduce it by 10 u, to 35 u.',
    ],
  );
}

final wireKeepalive = _keepalive();
EndlessLevel _keepalive() {
  final blocker = _powerLoad(
    'alarmBlocker',
    'Alarm blocker',
    2.5,
    2.5,
    25,
    35,
    dual: true,
  );
  final service = _powerLoad(
    'service',
    'Service',
    1.5,
    3.5,
    30,
    30,
    source: 'pilot',
  );
  return _powerLevel(
    30,
    'keepalive',
    'Keepalive',
    'H',
    EndlessRole.twist,
    width: 9,
    leads: 3,
    devices: [
      _powerFeed('pilot', 'Pilot', .5, 2.5, 30, adjustable: true),
      _powerFeed('beacon', 'Beacon', 7.5, 2.5, 25),
      _pad(5, 2.5, 20),
      blocker,
      service,
    ],
    goals: [service],
    alarm: (blocker: blocker, source: 'beacon'),
    flipped: const {'beacon', 'pad'},
    links: [
      _powerLink('pilot', 'alarmBlocker'),
      _powerLink('beacon', 'pad'),
      _powerLink('pad', 'alarmBlocker', input: 1),
    ],
    objective: 'Hand off the live alarm and free Pilot for Service.',
    goal: 'Keep the alarm at 25–35 u through every edit. Finish with Beacon alone at the alarm and Pilot delivering 30 u to Service.',
    hints: const [
      'Read both inputs and the combined alarm strength in State.',
      'Lower Pilot before raising the standby feed. Alternate the changes so the sum stays in band.',
      'Lower Pilot to 20 u. Reduce pad loss to 10 u. Lower Pilot to 10 u, then set pad loss to zero. Repatch Pilot to Service at 30 u.',
    ],
  );
}

final wireTestLine = _testLine();
EndlessLevel _testLine() {
  final blocker = _powerLoad(
    'alarmBlocker',
    'Alarm blocker',
    2.5,
    5.5,
    25,
    35,
    dual: true,
  );
  final service = _powerLoad(
    'service',
    'Service',
    1.5,
    4.5,
    30,
    30,
    source: 'pilot',
  );
  final recorder = _powerLoad('recorder', 'Recorder', 5.5, .5, 90, 110);
  final terminal = _powerLoad('terminal', 'Terminal', 9.5, 2.5, 45, 60);
  return _powerLevel(
    31,
    'test-line',
    'Test Line',
    'H',
    EndlessRole.capstone,
    width: 10,
    height: 7,
    leads: 8,
    devices: [
      _powerFeed('beacon', 'Beacon', .5, 2.5, 300, reach: 6),
      _powerFeed('pilot', 'Pilot', .5, 5.5, 30, adjustable: true),
      _split('three', 3.5, 2.5, SplitterType.threeWay, reach: 7),
      _split('two', 5.5, 1.5, SplitterType.twoWay, reach: 3, fixed: false),
      _split('four', 6.5, 5.5, SplitterType.fourWay, reach: 3),
      _pad(4.5, 5.5, 20),
      blocker,
      service,
      recorder,
      terminal,
    ],
    goals: [recorder, terminal, service],
    alarm: (blocker: blocker, source: 'beacon'),
    flipped: const {'four', 'pad'},
    links: [_powerLink('pilot', 'alarmBlocker')],
    objective: 'Restore the test line and transfer the live alarm.',
    goal: 'Deliver 90–110 u to Recorder and 45–60 u to Terminal. Hold the alarm at 25–35 u with Beacon alone at the end. Deliver 30 u from Pilot to Service.',
    hints: const [
      'Work backward from the three strength bands. Keep Pilot connected to the alarm while building the other feeds.',
      'Beacon’s first split makes 100 u shares. Use one directly, halve one and quarter the last. The pad lets the alarm take its share in stages.',
      'Move the two-way toward Terminal. Cable Beacon through the three-way, then through the four-way and pad to the alarm. Repeat the Keepalive handoff and reconnect Pilot to Service.',
    ],
  );
}
