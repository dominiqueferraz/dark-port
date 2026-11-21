part of 'bits_group.dart';

OpticalLevel _repeatBoard(
  String title,
  OpticalBit payload,
  List<OpticalReceiver> receivers,
  List<Optic> parts, {
  Set<int> goals = const {0, 1},
  Set<int> dark = const {},
  List<math.Rectangle<double>> blocks = const [],
  double power = 40,
  double tile = 1,
}) => OpticalLevel(
  title: title,
  laser: const FloorPoint(1.2, 2),
  laserFoot: const FloorPoint(.7, 2),
  direction: BeamDirection.east,
  laserPayload: payload,
  laserPower: power,
  receivers: receivers,
  goal: goals,
  dark: dark,
  initial: parts,
  blocks: blocks,
  floor: _floor,
  tileSize: tile,
);

final bitsPoweredCopy = _level(
  18,
  'bits.powered-copy',
  'F',
  EndlessRole.intro,
  _repeatBoard(
    'Powered Copy',
    OpticalBit.zero,
    const [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.7, 2),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
        minimumPower: 35,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(4, 5.8),
        BeamDirection.north,
        requiredPayload: OpticalBit.zero,
        minimumPower: 35,
      ),
    ],
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2)),
      Optic('R1', OpticKind.repeater, FloorPoint(4, 2), inTray: true),
    ],
  ),
  parts: 1,
  objective: 'Send two full-strength copies.',
  goal: 'Both matchers need [0] at 35 u or more.',
  notes: const [
    'The installed splitter leaves both copies weak. A powered repeater sends 40 u through each outlet.',
  ],
  hints: const [
    'Compare the readings at the two matchers.',
    'The splitter divides the strength. The powered repeater gives each copy its full output.',
    'Return the splitter to the tray and put the repeater in its place.',
  ],
);

final bitsTwoCopies = _level(
  19,
  'bits.two-copies-one-reading',
  'F',
  EndlessRole.test,
  _repeatBoard(
    'Two Copies, One Reading',
    OpticalBit.one,
    const [
      OpticalReceiver(
        'Recorder',
        FloorPoint(8.75, 5.25),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 80,
      ),
    ],
    const [
      Optic('R1', OpticKind.repeater, FloorPoint(3, 2)),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 5)),
      Optic('M2', OpticKind.mirror, FloorPoint(7, 2), inTray: true),
      Optic('M3', OpticKind.mirror, FloorPoint(7, 5.5), inTray: true),
    ],
    goals: const {0},
    tile: .5,
    blocks: const [math.Rectangle<double>(4.3, 2.6, 1.5, 1.95)],
  ),
  parts: 4,
  objective: 'Bring two copies into one aperture.',
  goal: 'The recorder needs [1] at 80 u.',
  hints: const [
    'The recorder already sees one copy at 40 u.',
    'Bring the lower copy up on the far side of the baffle. Crossing the other beam leaves both copies intact.',
    'Turn the lower copy up, then turn it right just above the other beam.',
  ],
);

final bitsBoostOne = _level(
  20,
  'bits.boost-one-branch',
  'F',
  EndlessRole.twist,
  _repeatBoard(
    'Boost One Branch',
    OpticalBit.zero,
    const [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.7, 2),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
        requiredPower: 25,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(4, 6),
        BeamDirection.north,
        requiredPayload: OpticalBit.zero,
        minimumPower: 35,
      ),
    ],
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2)),
      Optic('R1', OpticKind.repeater, FloorPoint(2, 2)),
    ],
    power: 50,
  ),
  parts: 2,
  objective: 'Boost only the far copy.',
  goal: 'Deliver [0] to both matchers. The near one needs exactly 25 u and the far one needs at least 35 u.',
  hints: const [
    'The two matchers need different strengths.',
    'Split the original 50 u and keep one 25 u share unchanged.',
    'Move the repeater onto the vertical branch and rotate its inlet toward the splitter.',
  ],
);

final bitsAroundBothSides = _level(
  21,
  'bits.around-both-sides',
  'F',
  EndlessRole.review,
  _repeatBoard(
    'Around Both Sides',
    OpticalBit.one,
    const [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.7, 2),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        minimumPower: 35,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.7, 5),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        minimumPower: 35,
      ),
      OpticalReceiver('Guard', FloorPoint(5, 3.9), BeamDirection.north),
    ],
    const [
      Optic('R1', OpticKind.repeater, FloorPoint(5, 2)),
      Optic('M1', OpticKind.mirror, FloorPoint(5, 5)),
    ],
    dark: const {2},
    blocks: const [math.Rectangle<double>(6.1, 2.43, .65, 2.14)],
  ),
  parts: 2,
  objective: 'Copy a bit past both ends of the baffle.',
  goal: 'Deliver [1] to both matchers at 35 u or more. Keep the guard dark.',
  hints: const [
    'The guard intercepts the upward copy.',
    'Move the repeater so that outlet faces a clear column.',
    'Slide the repeater left along the laser beam and line up the upper mirror above it.',
  ],
);

final _repeatBoards = [
  bitsPoweredCopy,
  bitsTwoCopies,
  bitsBoostOne,
  bitsAroundBothSides,
];
