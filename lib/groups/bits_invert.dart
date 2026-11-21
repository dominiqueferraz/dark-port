part of 'bits_group.dart';

final bitsInverter = _level(
  14,
  'bits.inverter',
  'E',
  EndlessRole.intro,
  const OpticalLevel(
    title: 'Bit Inverter',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.zero,
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(4, 6),
        BeamDirection.north,
        requiredPayload: OpticalBit.one,
        requiredPower: 100,
      ),
    ],
    goal: {0},
    initial: [
      Optic(
        'I1',
        OpticKind.inverter,
        FloorPoint(4, 4),
        turned: true,
        fixed: true,
      ),
      Optic('M1', OpticKind.mirror, FloorPoint(4, 2), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  objective: 'Turn a zero into a one.',
  goal: 'Deliver [1] at 100 u.',
  notes: const [
    'A lit bit entering the inverter leaves with the opposite value. The beam keeps its strength.',
  ],
  hints: const [
    'Find the open sides of the inverter.',
    'Turn the laser beam up into the lower opening.',
    'Place the mirror on the beam directly below the inverter.',
  ],
);

final bitsBeforeOrAfter = _level(
  15,
  'bits.before-or-after',
  'E',
  EndlessRole.test,
  const OpticalLevel(
    title: 'Before or After',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.zero,
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.75, 2),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.75, 5),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 50,
      ),
    ],
    goal: {0, 1},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2)),
      Optic('M1', OpticKind.mirror, FloorPoint(4, 5), inTray: true),
      Optic('I1', OpticKind.inverter, FloorPoint(2, 2)),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 3,
  objective: 'Flip just one copy.',
  goal: 'Deliver [0] nearby and [1] farther away at 50 u each.',
  hints: const [
    'The near matcher currently reads [1].',
    'Split the zero before doing any inversion.',
    'Turn the upper branch toward the far matcher. Put the inverter on that branch alone.',
  ],
);

final bitsQuietInput = _level(
  16,
  'bits.quiet-input',
  'E',
  EndlessRole.twist,
  const OpticalLevel(
    title: 'A Quiet Input',
    laser: FloorPoint(6, 1.2),
    laserFoot: FloorPoint(6, .7),
    direction: BeamDirection.north,
    laserPayload: OpticalBit.zero,
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.8, 5),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 100,
      ),
    ],
    goal: {0},
    initial: [
      Optic('I1', OpticKind.inverter, FloorPoint(6, 5)),
      Optic('M1', OpticKind.mirror, FloorPoint(6, 5), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Give the inverter a live input.',
  goal: 'Deliver a lit [1] at 100 u.',
  hints: const [
    'An inverter with no incoming bit leaves its output quiet.',
    'The source reaches the inverter from the side. Its open ends face across the beam.',
    'Move the inverter down and turn its open sides toward the laser. Put the mirror at the turn into the matcher.',
  ],
);

final bitsAuditRegister = _level(
  17,
  'bits.audit-register',
  'E',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Audit Register',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: _auditWord,
    unpacker: OpticalUnpacker(
      input: 0,
      body: math.Rectangle<double>(2.55, 5.55, 5.35, 1),
      lanes: (
        (position: FloorPoint(4.5, 5.53), direction: BeamDirection.south),
        (position: FloorPoint(5.5, 5.53), direction: BeamDirection.south),
        (position: FloorPoint(6.5, 5.53), direction: BeamDirection.south),
        (position: FloorPoint(7.5, 5.53), direction: BeamDirection.south),
      ),
    ),
    receivers: [
      OpticalReceiver(
        'Four-bit unpacker',
        FloorPoint(3, 5.52),
        BeamDirection.north,
      ),
      OpticalReceiver('Alarm', FloorPoint(9.1, 2), BeamDirection.east),
      OpticalReceiver(
        'Recorder',
        FloorPoint(8.5, 4),
        BeamDirection.east,
        requiredPayload: _auditWord,
        requiredPower: 25,
      ),
      OpticalReceiver(
        'Audit matcher',
        FloorPoint(5.5, 3),
        BeamDirection.south,
        requiredPayload: OpticalBit.zero,
        requiredPower: 100,
      ),
    ],
    goal: {2, 3},
    alarms: {1},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 2), inTray: true),
      Optic('S2', OpticKind.splitter, FloorPoint(3, 4), inTray: true),
      Optic(
        'I1',
        OpticKind.inverter,
        FloorPoint(5.5, 4.5),
        turned: true,
        inTray: true,
      ),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 2), inTray: true),
    ],
    blocks: [
      math.Rectangle<double>(4.29, 5.06, .42, .22),
      math.Rectangle<double>(6.29, 5.06, .42, .22),
      math.Rectangle<double>(7.29, 5.06, .42, .22),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 3,
  objective: 'Audit a word without dropping the alarm.',
  goal: 'Keep the alarm lit. Deliver [0 1 0 0] to the recorder and [0] to the audit matcher.',
  hints: const [
    'Leave the straight path to the alarm open.',
    'Split the first branch again so the unpacker and recorder each get the word.',
    'Place one splitter on the source beam and the next directly above it, level with the recorder. Invert b2 below the unpacker.',
  ],
);

final _invertBoards = [
  bitsInverter,
  bitsBeforeOrAfter,
  bitsQuietInput,
  bitsAuditRegister,
];
