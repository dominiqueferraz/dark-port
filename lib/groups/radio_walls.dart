part of 'radio_group.dart';

final radioBlindCorner = _radioPuzzle(
  number: 9,
  id: 'blind-corner',
  title: 'Blind Corner',
  section: 'C',
  role: EndlessRole.intro,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 2),
    _mast(const SignalPoint(2.5, 1.5), 5),
  ],
  antennas: [_antenna(const SignalPoint(6.5, 2.5), 10)],
  walls: const [RadioWall(4.5, 0, 2.5)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 10 u to the antenna.',
  notes: const [
    'Each radio hop travels in a straight line. Concrete can block an antenna even inside the rings.',
    'Tap the antenna to check what stopped its signal.',
  ],
  hints: const [
    'Compare the end of the concrete wall with the antenna’s position.',
    'The broadcaster can send past the end of the wall from the lower half of the grid.',
    'Place the broadcaster one step down and right of the feed, then patch it.',
  ],
);

final radioTwoMasts = _radioPuzzle(
  number: 10,
  id: 'two-masts',
  title: 'Two Masts',
  section: 'C',
  role: EndlessRole.test,
  width: 10,
  leadCount: 3,
  trunkCount: 1,
  equipment: [
    _feed(const SignalPoint(.5, 2.5), 2, strength: 120),
    const SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(2.5, 2.5),
      splitter: SplitterType.twoWay,
      fixed: true,
    ),
    _mast(const SignalPoint(3.5, 1.5), 4, id: 'mastWest', fixed: true),
    _mast(const SignalPoint(7.5, 2.5), 4, id: 'mastEast', fixed: true),
  ],
  antennas: [
    _antenna(const SignalPoint(1.5, 1.5), 40, id: 'west', name: 'West'),
    _antenna(const SignalPoint(6.5, 1.5), 30, id: 'east', name: 'East'),
  ],
  walls: const [RadioWall(5, 0, 5)],
  feedthroughs: {
    const SignalPoint(5, 2.5): const {LeadType.trunk},
  },
  initialLinks: const [
    (from: 'feed', to: 'splitter', input: 0, output: 0),
    (from: 'splitter', to: 'mastWest', input: 0, output: 1),
  ],
  objective: 'Keep both sides online.',
  goal: 'Deliver at least 40 u to West and 30 u to East.',
  hints: const [
    'Look at the feedthrough and the unpowered mast on the far side.',
    'The concrete stops radio. An aligned trunk lead can carry power through the marked socket.',
    'Connect the splitter’s straight output to the east mast through the trunk feedthrough.',
  ],
);

final radioThroughTheMesh = _radioPuzzle(
  number: 11,
  id: 'through-the-mesh',
  title: 'Through the Mesh',
  section: 'C',
  role: EndlessRole.twist,
  width: 11,
  leadCount: 2,
  equipment: [
    _feed(const SignalPoint(1.5, 4.5), 2, strength: 100),
    const SignalDevice(
      'emitter',
      'Light emitter',
      SignalDeviceKind.lightEmitter,
      SignalPoint(3.5, 4.5),
      fixed: true,
    ),
    const SignalDevice(
      'mirror',
      'Mirror',
      SignalDeviceKind.mirror,
      SignalPoint(5.5, 4.5),
    ),
    const SignalDevice(
      'pickup',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(5.5, 1.5),
      lightDirection: BeamDirection.north,
      fixed: true,
    ),
    _mast(const SignalPoint(6.5, 1.5), 4, fixed: true),
  ],
  antennas: [_antenna(const SignalPoint(9.5, 1.5), 70)],
  walls: const [RadioWall(7.5, 0, 5, material: BarrierMaterial.mesh)],
  initialLinks: const [
    (from: 'feed', to: 'emitter', input: 0, output: 0),
    (from: 'pickup', to: 'mast', input: 0, output: 0),
  ],
  initialFlipped: const {'mirror'},
  objective: 'Bring the antenna online across the mesh.',
  goal: 'Deliver at least 70 u to the antenna.',
  hints: const [
    'Follow the light to the mesh. Check the pickup’s marked opening.',
    'Turn the light into the pickup on this side. A powered mast can send radio through the mesh.',
    'Place the mirror directly below the pickup on the emitter’s row. Turn it so the beam goes up.',
  ],
);

final radioRelayMast = _radioPuzzle(
  number: 12,
  id: 'relay-mast',
  title: 'Relay Mast',
  section: 'C',
  role: EndlessRole.review,
  width: 11,
  leadCount: 4,
  trunkCount: 1,
  parLeads: 2,
  equipment: [
    _feed(const SignalPoint(1.5, 3.5), 6, strength: 100),
    const SignalDevice(
      'relay',
      'Relay',
      SignalDeviceKind.relay,
      SignalPoint(4.5, 3.5),
      cableRange: 5,
    ),
    const SignalDevice(
      'pad',
      'Pad',
      SignalDeviceKind.attenuator,
      SignalPoint(7.5, 3.5),
      adjustableLoss: true,
      fixed: true,
    ),
    _mast(const SignalPoint(8.5, 3.5), 4, fixed: true),
  ],
  antennas: [_antenna(const SignalPoint(10.5, 3.5), 65, maximum: 70)],
  walls: const [RadioWall(5.5, 0, 5)],
  feedthroughs: {
    const SignalPoint(5.5, 2.5): const {LeadType.patch},
    const SignalPoint(5.5, 3.5): const {LeadType.trunk},
  },
  initialLinks: const [(from: 'pad', to: 'mast', input: 0, output: 0)],
  objective: 'Bring the antenna into its band.',
  goal: 'Deliver 65–70 u to the antenna.',
  hints: const [
    'Compare the two feedthroughs and check the antenna’s target band.',
    'A patch lead detours to the upper opening. A trunk can take the straight crossing.',
    'Patch through the relay or connect the feed straight to the pad with a trunk. Set the pad to 10 u loss.',
  ],
);
