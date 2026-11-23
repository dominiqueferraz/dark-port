part of 'wire_group.dart';

final wireCableGolf = _wireLevel(
  number: 11,
  section: 'C',
  role: EndlessRole.review,
  id: 'cable-golf',
  title: 'Cable Golf',
  objective: 'Power four lamps with short leads.',
  goal: 'Power all four lamps with 90–110 u each.',
  hints: const [
    'Check the total cable length in Hint after a successful layout.',
    'Compare the socket-to-socket lengths. Mirroring a bolted part can save cable.',
    'Use Feed E for the left lamps. Put Feed F below Lamp C, then face each lamp’s input toward its nearest output.',
  ],
  width: 8,
  height: 6,
  parts: [
    _feed('E', 2.5, 2.5, reach: 5, outputs: 2),
    _feed('F', 6.5, 3.5, reach: 4, outputs: 2, fixed: false),
  ],
  lamps: [
    _lamp('A', 1.5, 1.5),
    _lamp('B', 1.5, 4.5),
    _lamp('C', 6.5, 1.5),
    _lamp('D', 7.5, 3.5),
  ],
  patch: 4,
  cablePar: 522,
);

final wireLongCorridor = _wireLevel(
  number: 19,
  section: 'E',
  role: EndlessRole.review,
  id: 'long-corridor',
  title: 'Long Corridor',
  objective: 'Power the local and remote lamps.',
  goal: 'Power Lamps A and B with 90–110 u each.',
  hints: const [
    'Check which opening can be reached from Feed C and which output can serve the local lamp.',
    'Start with the shielded leg and leave the long relay on the trunk’s row. The patch lead can turn toward the remote lamp.',
    'Use Feed C’s upper socket for Lamp A. Put Relay D just inside the middle room on the trunk’s row, then put Relay E on that same row beyond the trunk wall.',
  ],
  width: 14,
  height: 6,
  parts: [
    _feed('C', 2.5, 3.5, reach: 5, outputs: 2),
    _relay('D', 6.5, 3.5, reach: 6),
    _relay('E', 10.5, 3.5, reach: 4),
  ],
  lamps: [_lamp('A', 2.5, 1.5), _lamp('B', 12.5, 2.5)],
  patch: 2,
  shielded: 1,
  trunk: 1,
  walls: const [RadioWall(4, 0, 6), RadioWall(8, 0, 6)],
  feedthroughs: {
    SignalPoint(4, 3.5): const {LeadType.shielded},
    SignalPoint(8, 1.5): const {LeadType.trunk},
  },
);

final wireBorrowedReach = _wireLevel(
  number: 12,
  section: 'C',
  role: EndlessRole.review,
  id: 'borrowed-reach',
  title: 'Borrowed Reach',
  objective: 'Carry the feed across the open gap.',
  goal: 'Power Lamp E with 90–110 u.',
  hints: const [
    'Follow the emitter’s heading and look at the pickup’s opening.',
    'The emitter and pickup each need a cable. Light can reach across the middle gap.',
    'Power Emitter B. Turn its beam north under Pickup D with Mirror C, then cable the pickup to Lamp E.',
  ],
  width: 12,
  height: 6,
  parts: [
    _feed('A', 1.5, 4.5),
    const SignalDevice(
      'emitterB',
      'Emitter B',
      SignalDeviceKind.lightEmitter,
      SignalPoint(3.5, 4.5),
      fixed: true,
    ),
    const SignalDevice(
      'mirrorC',
      'Mirror C',
      SignalDeviceKind.mirror,
      SignalPoint(4.5, 2.5),
    ),
    const SignalDevice(
      'pickupD',
      'Pickup D',
      SignalDeviceKind.lightPickup,
      SignalPoint(7.5, 1.5),
      lightDirection: BeamDirection.north,
      fixed: true,
    ),
  ],
  lamps: [_lamp('E', 10.5, 1.5)],
  patch: 2,
);

final wireTwoExits = _wireLevel(
  number: 20,
  section: 'F',
  role: EndlessRole.review,
  id: 'two-exits',
  title: 'Two Exits',
  objective: 'Serve both lamps from one beam.',
  goal: 'Power Lamps A and B with 45–55 u each.',
  hints: const [
    'Compare the approaches marked on both pickups.',
    'An optical splitter keeps one half straight and turns the other half. Each pickup can cable its half onward.',
    'Power Emitter D. Split the beam directly below Pickup F. Wire Pickup F to Lamp A and Pickup G to Lamp B.',
  ],
  width: 14,
  height: 5,
  parts: [
    _feed('C', 1.5, 3.5),
    const SignalDevice(
      'emitterD',
      'Emitter D',
      SignalDeviceKind.lightEmitter,
      SignalPoint(3.5, 3.5),
      fixed: true,
    ),
    const SignalDevice(
      'splitterE',
      'Splitter E',
      SignalDeviceKind.opticalSplitter,
      SignalPoint(5.5, 2.5),
    ),
    const SignalDevice(
      'pickupF',
      'Pickup F',
      SignalDeviceKind.lightPickup,
      SignalPoint(7.5, 1),
      lightDirection: BeamDirection.north,
      fixed: true,
    ),
    const SignalDevice(
      'pickupG',
      'Pickup G',
      SignalDeviceKind.lightPickup,
      SignalPoint(10.5, 3.5),
      fixed: true,
    ),
  ],
  lamps: [_lamp('A', 9.5, 1, half: true), _lamp('B', 12.5, 3.5, half: true)],
  patch: 3,
);
