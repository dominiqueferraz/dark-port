part of 'bits_group.dart';

final bitsCompactCopy = _level(
  22,
  'bits.compact-copy',
  'E',
  EndlessRole.review,
  _wordBoard(
    'Compact Copy',
    const OpticalWord(3),
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 2)),
      Optic('S2', OpticKind.splitter, FloorPoint(3, 5)),
      Optic('S3', OpticKind.splitter, FloorPoint(7, 2), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 6)),
      Optic('M2', OpticKind.mirror, FloorPoint(7, 4), inTray: true),
      Optic('I1', OpticKind.inverter, FloorPoint(5, 2), inTray: true),
    ],
    blocks: const [math.Rectangle<double>(4.65, 3.05, 1.23, 1.48)],
  ),
  parts: 6,
  objective: 'Build a compact word around the baffle.',
  goal: 'Build [0 0 1 1] from a single zero.',
  hints: const [
    'Route zeros to the upper two matchers and check what needs to reach the lower two.',
    'The two ones can share a route before their last split.',
    'Invert the bottom branch and split it beyond the baffle. Turn the new copy into b1.',
  ],
);

final bitsMirrorRegister = _level(
  12,
  'bits.mirror-register',
  'C',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Mirror Register',
    laser: FloorPoint(1.2, 4),
    laserFoot: FloorPoint(.7, 4),
    direction: BeamDirection.east,
    laserPayload: _one,
    additionalSources: [
      OpticalSource(
        'Return bit',
        FloorPoint(8.1, 4),
        FloorPoint(8.6, 4),
        BeamDirection.west,
        payload: _zero,
      ),
      OpticalSource(
        'Upper bit',
        FloorPoint(1.2, 6),
        FloorPoint(.7, 6),
        BeamDirection.east,
        payload: _zero,
      ),
      OpticalSource(
        'Lower bit',
        FloorPoint(1.2, 2),
        FloorPoint(.7, 2),
        BeamDirection.east,
        payload: _one,
      ),
    ],
    receivers: [
      OpticalReceiver('b3', FloorPoint(8.72, 6), BeamDirection.east),
      OpticalReceiver('b2', FloorPoint(8.72, 5), BeamDirection.east),
      OpticalReceiver('b1', FloorPoint(8.72, 3), BeamDirection.east),
      OpticalReceiver('b0', FloorPoint(8.72, 2), BeamDirection.east),
    ],
    wordMatcher: OpticalWordMatcher(
      lanes: (0, 1, 2, 3),
      target: OpticalWord(5),
      body: _wordHousing,
    ),
    goal: {},
    initial: [
      Optic('M1', OpticKind.mirror, FloorPoint(5, 4), turned: true),
      Optic('M2', OpticKind.mirror, FloorPoint(5, 5)),
      Optic('M3', OpticKind.mirror, FloorPoint(5, 3), turned: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 3,
  objective: 'Restore the two middle lanes.',
  goal: 'Build [0 1 0 1] at the word matcher.',
  hints: const [
    'Check which bit belongs in each of the two middle lanes.',
    'The mirror between the two sources receives light on both faces.',
    'Set the upper and lower return turns, then place and turn the middle mirror.',
  ],
);

final bitsDarkAudit = _level(
  27,
  'bits.dark-audit-bit',
  'F',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Dark Audit',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: _one,
    receivers: [
      OpticalReceiver(
        'Recorder',
        FloorPoint(8.8, 2),
        BeamDirection.east,
        requiredPayload: _one,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Audit matcher',
        FloorPoint(4, 5.9),
        BeamDirection.north,
        requiredPayload: _one,
        requiredPower: 25,
      ),
      OpticalReceiver('East guard', FloorPoint(8.7, 4), BeamDirection.east),
      OpticalReceiver('West guard', FloorPoint(1.25, 4), BeamDirection.west),
    ],
    goal: {0, 1},
    dark: {2, 3},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2), inTray: true),
      Optic('S2', OpticKind.splitter, FloorPoint(4, 4), fixed: true),
      Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(6, 4),
        turned: true,
        inTray: true,
      ),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Copy the audit bit with both guards dark.',
  goal: 'Deliver [1] to the recorder at 50 u and to the audit matcher at 25 u. Keep both guards dark.',
  hints: const [
    'The upper splitter has one outlet aimed at a guard.',
    'Feed both destinations, then trace the spare share.',
    'Split the laser below the bolted splitter. Turn the spare share away with a mirror.',
  ],
);

final bitsLiveCopy = _level(
  16,
  'bits.live-copy',
  'D',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Live Copy',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: _zero,
    receivers: [
      OpticalReceiver('Alarm', FloorPoint(8.8, 2), BeamDirection.east),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.8, 5),
        BeamDirection.east,
        requiredPayload: _zero,
        requiredPower: 50,
      ),
    ],
    goal: {1},
    alarms: {0},
    blocks: [math.Rectangle<double>(6.2, 2.56, .42, 1.86)],
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(4, 5), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Copy a bit from a live alarm line.',
  goal: 'Keep the alarm lit through every edit. Deliver [0] at 50 u.',
  hints: const [
    'The alarm depends on the straight beam.',
    'Split before turning anything away from the alarm row.',
    'Place the splitter on the lower row and the mirror directly above it on the upper row.',
  ],
);

final bitsBrownout = _level(
  8,
  'bits.brownout',
  'B',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Brownout',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: _zero,
    additionalSources: [
      OpticalSource(
        'Plain light',
        FloorPoint(1.2, 5.5),
        FloorPoint(.7, 5.5),
        BeamDirection.east,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.7, 2),
        BeamDirection.east,
        requiredPayload: _zero,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.7, 5.25),
        BeamDirection.east,
        requiredPayload: _zero,
        requiredPower: 100,
      ),
      OpticalReceiver('Guard', FloorPoint(5.5, 6.6), BeamDirection.north),
    ],
    goal: {0, 1},
    dark: {2},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 2)),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 5)),
      Optic('S2', OpticKind.splitter, FloorPoint(5.5, 5.5)),
    ],
    floor: _floor,
    tileSize: .5,
  ),
  parts: 3,
  objective: 'Top up only the weak branch.',
  goal: 'Deliver [0] at exactly 50 u to the near matcher and 100 u to the far matcher. Keep the guard dark.',
  hints: const [
    'The far matcher needs one 50 u share of plain light.',
    'Split the plain beam and use its straight share. The spare share must miss the guard.',
    'Place the upper splitter where its upward share clears the guard.',
  ],
);

final bitsEitherInput = _level(
  34,
  'bits.either-input',
  'H',
  EndlessRole.review,
  _logicBoard(
    'Either Input',
    _zero,
    3.5,
    const [
      OpticalSource(
        'Second bit',
        FloorPoint(1.2, 2.5),
        FloorPoint(.7, 2.5),
        BeamDirection.east,
        payload: _zero,
      ),
    ],
    [_eastGate(OpticalLogic.and, 5.2, 3)],
    const [
      OpticalReceiver(
        'Matcher',
        FloorPoint(9.1, 3),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    const [
      Optic('I1', OpticKind.inverter, FloorPoint(3.5, 3.5), inTray: true),
      Optic('I2', OpticKind.inverter, FloorPoint(3.5, 2.5), inTray: true),
      Optic('I3', OpticKind.inverter, FloorPoint(8, 3), inTray: true),
    ],
    cases: [
      for (final a in _bitValues)
        for (final b in _bitValues)
          (
            sources: {0: a, 1: b},
            receivers: {2: a == _one || b == _one ? _one : _zero},
          ),
    ],
  ),
  parts: 3,
  objective: 'Build OR from AND and three inverters.',
  goal: 'Deliver [1] when either input is [1]. Deliver [0] when both are [0]. Pass all four cases.',
  hints: const [
    'OR gives zero only when both inputs are zero.',
    'Flip each input so the pair of zeros becomes two ones at AND.',
    'Put an inverter on each input beam and the final inverter after AND.',
  ],
);

final bitsLiveHandoff = _level(
  18,
  'bits.live-handoff',
  'D',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Live Handoff',
    laser: FloorPoint(3, .7),
    laserFoot: FloorPoint(3, .2),
    direction: BeamDirection.north,
    laserPayload: _zero,
    additionalSources: [
      OpticalSource(
        'Standby laser',
        FloorPoint(9, .7),
        FloorPoint(9, .2),
        BeamDirection.north,
      ),
    ],
    receivers: [
      OpticalReceiver('Alarm', FloorPoint(3, 6.7), BeamDirection.north),
      OpticalReceiver(
        'Near matcher',
        FloorPoint(6, 4.5),
        BeamDirection.north,
        requiredPayload: _zero,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.65, 2),
        BeamDirection.east,
        requiredPayload: _zero,
        requiredPower: 50,
      ),
    ],
    goal: {1, 2},
    alarms: {0},
    initial: [
      Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(9, 5),
        turned: true,
        inTray: true,
      ),
      Optic(
        'M2',
        OpticKind.mirror,
        FloorPoint(3, 5),
        turned: true,
        inTray: true,
      ),
      Optic('M3', OpticKind.mirror, FloorPoint(3, 2), inTray: true),
      Optic('S1', OpticKind.splitter, FloorPoint(6, 2), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 4,
  objective: 'Keep the alarm lit while sending two copies.',
  goal: 'Deliver [0] at 50 u to both matchers. Keep the alarm lit through every edit.',
  hints: const [
    'Both matchers need the bit feed. Trace the standby beam as well.',
    'Give the alarm the standby beam before turning the bit away. Split the bit on its new row.',
    'Turn the standby beam left, then up into the alarm. Turn the bit east below the handoff and split it directly below the near matcher.',
  ],
);
