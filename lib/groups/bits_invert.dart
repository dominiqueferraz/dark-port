part of 'bits_group.dart';

final bitsInverter = _level(
  11,
  'bits.inverter',
  'D',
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
  12,
  'bits.before-or-after',
  'D',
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
  13,
  'bits.quiet-input',
  'D',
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
  14,
  'bits.audit-register-bit',
  'D',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Audit Register',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.one,
    receivers: [
      OpticalReceiver('Alarm', FloorPoint(9.1, 2), BeamDirection.east),
      OpticalReceiver(
        'Recorder',
        FloorPoint(8.5, 4),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 25,
      ),
      OpticalReceiver(
        'Audit matcher',
        FloorPoint(3, 6.1),
        BeamDirection.north,
        requiredPayload: OpticalBit.zero,
        requiredPower: 25,
      ),
    ],
    goal: {1, 2},
    alarms: {0},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 2), inTray: true),
      Optic('S2', OpticKind.splitter, FloorPoint(3, 4), inTray: true),
      Optic(
        'I1',
        OpticKind.inverter,
        FloorPoint(3, 5),
        turned: true,
        inTray: true,
      ),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 2), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 3,
  objective: 'Audit a bit without dropping the alarm.',
  goal: 'Keep the alarm lit. Deliver [1] to the recorder and [0] to the audit matcher.',
  hints: const [
    'Leave the straight path to the alarm open.',
    'Split the first branch again so the recorder and audit matcher each get a copy.',
    'Place one splitter on the source beam and the next directly above it, level with the recorder. Invert the upward copy.',
  ],
);

final _invertBoards = [
  bitsInverter,
  bitsBeforeOrAfter,
  bitsQuietInput,
  bitsAuditRegister,
];
