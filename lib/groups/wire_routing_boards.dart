part of 'wire_group.dart';

SignalDevice _feed(
  String letter,
  double x,
  double y, {
  int reach = 3,
  int outputs = 1,
  bool fixed = true,
}) => SignalDevice(
  'feed$letter',
  'Feed $letter',
  SignalDeviceKind.transmitter,
  SignalPoint(x, y),
  strength: 100,
  cableRange: reach,
  transmitterOutputs: outputs,
  fixed: fixed,
);

SignalDevice _lamp(String letter, double x, double y, {bool half = false}) =>
    SignalDevice(
      'lamp$letter',
      'Lamp $letter',
      SignalDeviceKind.receiver,
      SignalPoint(x, y),
      minimumStrength: half ? 45 : 90,
      maximumStrength: half ? 55 : 110,
      fixed: true,
    );

SignalDevice _relay(
  String letter,
  double x,
  double y, {
  int reach = 3,
  bool fixed = false,
}) => SignalDevice(
  'relay$letter',
  'Relay $letter',
  SignalDeviceKind.relay,
  SignalPoint(x, y),
  cableRange: reach,
  fixed: fixed,
);

EndlessLevel _wireLevel({
  required int number,
  required String section,
  required EndlessRole role,
  required String id,
  required String title,
  required String objective,
  required String goal,
  required List<String> hints,
  required double width,
  required List<SignalDevice> parts,
  required List<SignalDevice> lamps,
  required int patch,
  double height = 5,
  int shielded = 0,
  int trunk = 0,
  List<RadioWall> walls = const [],
  Map<SignalPoint, Set<LeadType>> feedthroughs = const {},
  List<math.Rectangle<double>> interference = const [],
  List<SignalLink> startingLeads = const [],
  List<String> notes = const [],
  int? leadsPar,
  int? cablePar,
  bool preview = false,
  EndlessLevel? parent,
  String? sideLabel,
}) => EndlessLevel(
  group: EndlessGroup.wire,
  number: number,
  section: section,
  role: role,
  title: title,
  par: cablePar == null
      ? (
          measure: ParMeasure.leads,
          target: leadsPar ?? patch + shielded + trunk,
        )
      : (measure: ParMeasure.cable, target: cablePar),
  parent: parent,
  sideLabel: sideLabel,
  lesson: WiredLesson(
    'wire.$id',
    SignalBoard(
      size: width,
      height: height,
      placementNodes: const [],
      previewCables: preview,
      devices: [...parts, ...lamps],
      goals: lamps,
      initialLinks: startingLeads,
      patchLeadStock: patch,
      shieldedLeadStock: shielded,
      trunkLeadStock: trunk,
      radioWalls: walls,
      feedthroughs: Map.unmodifiable(feedthroughs),
      interferenceZones: interference,
    ),
    title: title,
    objective: objective,
    goal: goal,
    notes: notes,
    hints: hints,
  ),
);

final wireDeadRelay = _wireLevel(
  number: 6,
  section: 'B',
  role: EndlessRole.twist,
  id: 'dead-relay',
  title: 'Dead Relay',
  objective: 'Restore the dark lamp.',
  goal: 'Power Lamps A and B with 90–110 u each.',
  hints: const [
    'Check the two ends of the quiet lead.',
    'A relay needs an incoming signal before its output can carry one.',
    'Use the free output on Feed C to supply Relay D. Leave the other two leads in place.',
  ],
  width: 8,
  parts: [_feed('C', 1.5, 3.5, outputs: 2), _relay('D', 4.5, 3.5, fixed: true)],
  lamps: [_lamp('A', 1.5, 1.5), _lamp('B', 7.5, 3.5)],
  patch: 3,
  startingLeads: const [
    (from: 'feedC', to: 'lampA', input: 0, output: 1),
    (from: 'relayD', to: 'lampB', input: 0, output: 0),
  ],
);

final wireRelayChain = _wireLevel(
  number: 7,
  section: 'B',
  role: EndlessRole.review,
  id: 'relay-chain',
  title: 'Relay Chain',
  objective: 'Carry the feed to the far lamp.',
  goal: 'Power Lamp D with 90–110 u.',
  hints: const [
    'Check the gaps between the feed, the two relays, and the lamp.',
    'Each relay starts a leg with its own reach. Use the longer reach where the gap is largest.',
    'Place Relay B three columns right of Feed A. Place Relay C three columns farther along the same row, then wire the three legs in order.',
  ],
  width: 12,
  parts: [
    _feed('A', 1.5, 1.5),
    _relay('B', 3.5, 3.5),
    _relay('C', 8.5, 3.5, reach: 4),
  ],
  lamps: [_lamp('D', 10.5, 2.5)],
  patch: 3,
);

final wireFeedthrough = _wireLevel(
  number: 8,
  section: 'C',
  role: EndlessRole.intro,
  id: 'feedthrough',
  title: 'Feedthrough',
  objective: 'Get power across the wall.',
  goal: 'Power Lamp B with 90–110 u.',
  notes: const [
    'A lead crosses a wall through its marked opening. The bends on either side count toward its length.',
    'Select both sockets to preview the route. Tap the second socket again to install the lead.',
  ],
  hints: const [
    'Look at the marked opening above the two parts.',
    'The cable length includes the detour through the opening.',
    'Select Feed A and Lamp B. Confirm the lead after checking the bend through the opening.',
  ],
  width: 8,
  preview: true,
  parts: [_feed('A', 1.5, 2.5, reach: 6)],
  lamps: [_lamp('B', 6, 2.5)],
  patch: 1,
  walls: const [RadioWall(4, 0, 5)],
  feedthroughs: {
    SignalPoint(4, 1.5): const {LeadType.patch},
  },
);

final wireCloseButWalled = _wireLevel(
  number: 9,
  section: 'C',
  role: EndlessRole.twist,
  id: 'close-but-walled',
  title: 'Close but Walled',
  objective: 'Choose a feed for the lamp.',
  goal: 'Power Lamp C with 90–110 u.',
  hints: const [
    'Both feeds have the same reach. Check their positions relative to the opening.',
    'A short gap across a wall can need a long lead if the opening is far away.',
    'Connect Feed B to Lamp C through the lower opening.',
  ],
  width: 7,
  parts: [_feed('A', 3, 1.5, reach: 4), _feed('B', 3.5, 4.5, reach: 4)],
  lamps: [_lamp('C', 5, 1.5)],
  patch: 1,
  walls: const [RadioWall(4, 0, 5)],
  feedthroughs: {
    SignalPoint(4, 4.5): const {LeadType.patch},
  },
);

final wireTwoRooms = _wireLevel(
  number: 10,
  section: 'C',
  role: EndlessRole.review,
  id: 'two-rooms',
  title: 'Two Rooms',
  objective: 'Power both rooms.',
  goal: 'Power Lamps A and B with 90–110 u each.',
  hints: const [
    'Check which lamp could use a direct lead.',
    'A relay after the opening gives the far lamp its own cable leg.',
    'Use the upper output for Lamp A. Place Relay D just beyond the opening on its row, and use the other output for the relay and Lamp B.',
  ],
  width: 10,
  parts: [
    _feed('C', 1.5, 3.5, reach: 4, outputs: 2),
    _relay('D', 6.5, 1.5, reach: 4),
  ],
  lamps: [_lamp('A', 2.5, 1.5), _lamp('B', 8.5, 2.5)],
  patch: 3,
  walls: const [RadioWall(4, 0, 5)],
  feedthroughs: {
    SignalPoint(4, 3.5): const {LeadType.patch},
  },
);

final wireShieldedLead = _wireLevel(
  number: 11,
  section: 'D',
  role: EndlessRole.intro,
  id: 'shielded-lead',
  title: 'Shielded Lead',
  objective: 'Serve a lamp on each side of the interference.',
  goal: 'Power Lamps A and B with 90–110 u each.',
  notes: const [
    'A lead through a hatched interference zone needs shielding. The preview shows the lead type.',
    'Use the patch lead on the clear side. A shielded lead can reach up to four units, within the output’s own reach.',
  ],
  hints: const [
    'Look at the hatched strip and the two leads in stock.',
    'Use shielding for the lead that crosses the strip. Keep the other lead clear.',
    'Put Feed C just left of the strip on Lamp B’s row. Use one output for each lamp and check the preview for each lead.',
  ],
  width: 10,
  parts: [_feed('C', 2.5, 2.5, reach: 6, outputs: 2, fixed: false)],
  lamps: [_lamp('A', 1.5, 1.5), _lamp('B', 8.5, 3.5)],
  patch: 1,
  shielded: 1,
  interference: const [math.Rectangle(5.25, 0, .75, 5)],
);

final wireShieldCap = _wireLevel(
  number: 12,
  section: 'D',
  role: EndlessRole.twist,
  id: 'shield-cap',
  title: 'Shield Cap',
  objective: 'Reach the lamp across the interference.',
  goal: 'Power Lamp C with 90–110 u.',
  hints: const [
    'The transmitter can reach the lamp on a clear route. Check the shielded lead’s own limit.',
    'Use a patch lead to reach a relay before the strip. The shielded leg then has less distance to cover.',
    'Place Relay B just to the left of the strip on Feed A’s row. Connect A to B, then B to Lamp C.',
  ],
  width: 10,
  parts: [_feed('A', 1.5, 2.5, reach: 8), _relay('B', 3.5, 1.5, reach: 5)],
  lamps: [_lamp('C', 8.5, 2.5)],
  patch: 1,
  shielded: 1,
  interference: const [math.Rectangle(5, 0, 1, 5)],
);

final wireNoisyCorridor = _wireLevel(
  number: 13,
  section: 'D',
  role: EndlessRole.review,
  id: 'noisy-corridor',
  title: 'Noisy Corridor',
  objective: 'Reach the lamp beyond both strips.',
  goal: 'Power Lamp C with 90–110 u.',
  hints: const [
    'Find the clean pocket between the two strips and follow the wall opening.',
    'Each strip needs a shielded leg. The relay must be close enough to both ends after the first leg crosses the wall.',
    'Place Relay B on the opening’s row, between the wall and the right strip. Patch Feed A to the relay and the relay to Lamp C.',
  ],
  width: 10,
  parts: [_feed('A', 1.5, 3.5, reach: 6), _relay('B', 4, 1, reach: 5)],
  lamps: [_lamp('C', 8.5, 2.5)],
  patch: 1,
  shielded: 2,
  leadsPar: 2,
  walls: const [RadioWall(4.75, 0, 5)],
  feedthroughs: {
    SignalPoint(4.75, 3.5): const {LeadType.shielded},
  },
  interference: const [
    math.Rectangle(2.75, 0, .75, 5),
    math.Rectangle(6, 0, .75, 5),
  ],
);

final wireTrunkLine = _wireLevel(
  number: 14,
  section: 'E',
  role: EndlessRole.intro,
  id: 'trunk-line',
  title: 'Trunk Line',
  objective: 'Power the lamp across the partition.',
  goal: 'Power Lamp B with 90–110 u.',
  notes: const [
    'A trunk lead passes through a matching opening in one straight run. It can reach up to six units.',
    'Both sockets must line up with the opening. Preview the lead before confirming.',
  ],
  hints: const [
    'Compare the height of each output with the opening and Lamp B’s input.',
    'A trunk lead needs a straight line through the opening.',
    'Connect Feed A’s lower socket to Lamp B and confirm the trunk lead.',
  ],
  width: 9,
  parts: [_feed('A', 1.5, 2.5, reach: 8, outputs: 2)],
  lamps: [_lamp('B', 7.5, 2.5)],
  patch: 0,
  trunk: 1,
  walls: const [RadioWall(4, 0, 5)],
  feedthroughs: {
    SignalPoint(4, 2.5): const {LeadType.trunk},
  },
);

final wireOutOfLine = _wireLevel(
  number: 15,
  section: 'E',
  role: EndlessRole.twist,
  id: 'out-of-line',
  title: 'Out of Line',
  objective: 'Reach the offset lamp.',
  goal: 'Power Lamp C with 90–110 u.',
  hints: const [
    'Check the opening’s row before placing the relay close to the lamp.',
    'Keep the trunk straight. Let the other leg make the turn.',
    'Put Relay B on Feed A’s row, near the end of trunk reach on the far side. Use a patch lead for the turn to Lamp C.',
  ],
  width: 11,
  parts: [_feed('A', 2, 2.5, reach: 6), _relay('B', 7.5, 3.5)],
  lamps: [_lamp('C', 9.5, 3.5)],
  patch: 1,
  trunk: 1,
  walls: const [RadioWall(4.5, 0, 5)],
  feedthroughs: {
    SignalPoint(4.5, 2.5): const {LeadType.trunk},
  },
);

final wireMixedLeads = _wireLevel(
  number: 16,
  section: 'E',
  role: EndlessRole.capstone,
  id: 'mixed-leads',
  title: 'Mixed Leads',
  objective: 'Carry the feed through all three rooms.',
  goal: 'Power Lamp D with 90–110 u.',
  hints: const [
    'Read the two wall openings and the interference strip between them.',
    'Use the patch opening first. After the shielded leg, align the long-range relay with the trunk opening.',
    'Place Relay B just beyond the first wall, level with Feed A. Place Relay C just before the second wall, level with Lamp D. Connect the three legs in order.',
  ],
  width: 14,
  height: 6,
  parts: [
    _feed('A', 2, 2.5, reach: 4),
    _relay('B', 3, 3, reach: 4),
    _relay('C', 7, 2, reach: 6),
  ],
  lamps: [_lamp('D', 12.5, 3.5)],
  patch: 1,
  shielded: 1,
  trunk: 1,
  walls: const [RadioWall(4, 0, 6), RadioWall(8, 0, 6)],
  feedthroughs: {
    SignalPoint(4, 1.5): const {LeadType.patch},
    SignalPoint(8, 3.5): const {LeadType.trunk},
  },
  interference: const [math.Rectangle(5.25, 0, 1, 6)],
);
