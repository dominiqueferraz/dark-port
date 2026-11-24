part of 'radio_group.dart';

SignalDevice _guard(SignalPoint position, {int channel = 12}) => SignalDevice(
  'guard',
  'Guard',
  SignalDeviceKind.antenna,
  position,
  channel: channel,
  mustBeQuiet: true,
  fixed: true,
);

final radioQuietAntenna = _radioPuzzle(
  number: 13,
  id: 'quiet-antenna',
  title: 'Quiet Antenna',
  section: 'D',
  role: EndlessRole.intro,
  equipment: [
    _feed(const SignalPoint(2.5, 2.5), 3),
    _mast(const SignalPoint(4.5, 2.5), 4),
  ],
  antennas: [
    _antenna(const SignalPoint(6.5, 2.5), 20, id: 'target'),
    _guard(const SignalPoint(4.5, .5)),
  ],
  objective: 'Bring the antenna online and keep the guard quiet.',
  goal: 'Deliver at least 20 u to the antenna and 0 u to Guard.',
  notes: const [
    'A guard can block completion even when the other antenna has enough power.',
    'Check the guard’s reading in State as you change the coverage.',
  ],
  hints: const [
    'Compare the outer ring with both receivers.',
    'Only the antenna needs to be inside coverage.',
    'Patch the broadcaster one step right and two steps down from the feed.',
  ],
);

final radioQuietSector = _radioPuzzle(
  number: 14,
  id: 'quiet-sector',
  title: 'Quiet Sector',
  section: 'D',
  role: EndlessRole.twist,
  equipment: [
    _feed(const SignalPoint(2.5, 2.5), 3, strength: 100),
    _mast(const SignalPoint(2.5, .5), 7),
  ],
  antennas: [
    _antenna(const SignalPoint(5.5, .5), 60, id: 'target'),
    _guard(const SignalPoint(5.5, 1.5)),
  ],
  walls: const [RadioWall(5, 1.4, 4)],
  objective: 'Bring the antenna online and keep the guard quiet.',
  goal: 'Deliver at least 60 u to the antenna and 0 u to Guard.',
  hints: const [
    'Trace a straight line from the broadcaster to each receiver.',
    'The concrete can screen the guard while the antenna has a clear path.',
    'Patch the broadcaster one step above the feed.',
  ],
);

final radioPaddedMast = _radioPuzzle(
  number: 15,
  id: 'padded-mast',
  title: 'Padded Mast',
  section: 'D',
  role: EndlessRole.twist,
  leadCount: 2,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 3),
    const SignalDevice(
      'pad',
      'Pad',
      SignalDeviceKind.attenuator,
      SignalPoint(2.5, 2.5),
      adjustableLoss: true,
      fixed: true,
    ),
    _mast(const SignalPoint(3.5, 2.5), 4, fixed: true),
  ],
  antennas: [
    _antenna(const SignalPoint(5.5, 2.5), 20, id: 'target'),
    _guard(const SignalPoint(7.5, 2.5)),
  ],
  initialLinks: const [
    (from: 'feed', to: 'pad', input: 0, output: 0),
    (from: 'pad', to: 'mast', input: 0, output: 0),
  ],
  objective: 'Bring the antenna online and keep the guard quiet.',
  goal: 'Deliver at least 20 u to the antenna and 0 u to Guard.',
  hints: const [
    'Compare the broadcaster’s inner and outer ring readings.',
    'Reducing the feed can make the guard’s ring quiet while the antenna still has power.',
    'Hold the pad and set it to 20 u loss.',
  ],
);

final radioCoverageGolf = _radioPuzzle(
  number: 16,
  id: 'coverage-golf',
  title: 'Coverage Golf',
  section: 'D',
  role: EndlessRole.review,
  width: 11,
  leadCount: 3,
  parLeads: 2,
  equipment: [
    _feed(const SignalPoint(4.5, 2.5), 6, strength: 100),
    const SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(5.5, 3.5),
      splitter: SplitterType.twoWay,
      fixed: true,
    ),
    const SignalDevice(
      'pad',
      'Pad',
      SignalDeviceKind.attenuator,
      SignalPoint(5.5, 1.5),
      adjustableLoss: true,
      fixed: true,
    ),
    _mast(const SignalPoint(3.5, 2.5), 5, id: 'mastWest'),
    _mast(const SignalPoint(7.5, 2.5), 5, id: 'mastEast'),
  ],
  antennas: [
    _antenna(
      const SignalPoint(1.5, 1.5),
      20,
      id: 'northWest',
      name: 'Northwest',
    ),
    _antenna(
      const SignalPoint(1.5, 3.5),
      20,
      id: 'southWest',
      name: 'Southwest',
    ),
    _antenna(
      const SignalPoint(5.5, 2.5),
      50,
      id: 'center',
      name: 'Center',
      maximum: 60,
    ),
    _antenna(
      const SignalPoint(9.5, 1.5),
      20,
      id: 'northEast',
      name: 'Northeast',
    ),
    _antenna(
      const SignalPoint(9.5, 3.5),
      20,
      id: 'southEast',
      name: 'Southeast',
    ),
  ],
  objective: 'Cover all five antennas.',
  goal: 'Deliver 50–60 u to Center and at least 20 u to each corner.',
  hints: const [
    'Center has an upper limit. Compare it with what the corners need.',
    'Two 50 u shares can cover the corners and add at Center. One mast needs an intermediate rating.',
    'Patch one split share to each side, or set the pad to 20 u and put a single mast two steps above Center.',
  ],
);

final radioCrowdedAir = EndlessLevel(
  group: EndlessGroup.radio,
  number: 17,
  title: 'Crowded Air',
  section: 'D',
  role: EndlessRole.review,
  par: (measure: ParMeasure.leads, target: 3),
  lesson: OpticalLesson(
    'radio.crowded-air',
    const OpticalLevel(
      title: 'Crowded Air',
      laser: FloorPoint(1.2, 3),
      laserFoot: FloorPoint(.7, 3),
      direction: BeamDirection.east,
      laserPower: 60,
      laserPayload: OpticalBit.one,
      editableBit: true,
      receivers: [
        OpticalReceiver(
          'Pickup A',
          FloorPoint(8.75, 3),
          BeamDirection.east,
          requiredPayload: OpticalBit.zero,
        ),
      ],
      goal: {0},
      initial: [],
      floor: math.Rectangle<double>(0, 0, 10, 7),
      tileSize: 1,
    ),
    wiredBoard: SignalBoard(
      size: 10,
      height: 5,
      placementNodes: const [],
      radioLoss: RadioLoss.perRing10,
      previewCables: true,
      patchLeadStock: 3,
      initialLinks: const [
        (from: 'feed12', to: 'mastWest', input: 0, output: 0),
        (from: 'pickup', to: 'mastCenter', input: 0, output: 0),
      ],
      devices: [
        _feed(const SignalPoint(1.5, 1.5), 2, id: 'feed12'),
        _mast(const SignalPoint(3.5, 1.5), 4, id: 'mastWest', fixed: true),
        const SignalDevice(
          'pickup',
          'Pickup A',
          SignalDeviceKind.transmitter,
          SignalPoint(1.5, 3.5),
          channel: 9,
          cableRange: 4,
          fixed: true,
        ),
        _mast(const SignalPoint(4.5, 3.5), 3, id: 'mastCenter', fixed: true),
        _feed(const SignalPoint(6.5, .5), 4, id: 'feed6', channel: 6),
        _mast(const SignalPoint(7.5, 2.5), 4, id: 'mastEast', fixed: true),
        ..._crowdedAirGoals,
      ],
      goals: _crowdedAirGoals,
    ),
    wiredFeeds: const {'pickup': 0},
    objective: 'Bring three channels online and keep the guard quiet.',
    goal: 'Deliver at least 40 u to West and East, 30 u to Center, and 0 u to Guard.',
    hints: const [
      'Compare the bit at Pickup A with its target. Then check the channels in Wired.',
      'The center mast gets its feed from the optical pickup. The guard listens on channel 9.',
      'Send a lit zero to Pickup A. In Wired, patch the channel-6 feed to the east mast.',
    ],
  ),
);

final _crowdedAirGoals = [
  _antenna(const SignalPoint(5.5, 1.5), 40, id: 'west', name: 'West'),
  _antenna(
    const SignalPoint(6.5, 4.5),
    30,
    id: 'center',
    name: 'Center',
    channel: 9,
  ),
  _antenna(
    const SignalPoint(9.5, 2.5),
    40,
    id: 'east',
    name: 'East',
    channel: 6,
  ),
  _guard(const SignalPoint(8.5, 3.5), channel: 9),
];

final radioTwinReturns = _radioPuzzle(
  number: 18,
  id: 'twin-returns',
  title: 'Twin Returns',
  section: 'D',
  role: EndlessRole.review,
  width: 11,
  leadCount: 4,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 2, id: 'feed12'),
    _feed(const SignalPoint(9.5, 2.5), 2, id: 'feed9', channel: 9),
    const SignalDevice(
      'emitterWest',
      'Light emitter',
      SignalDeviceKind.lightEmitter,
      SignalPoint(3.5, 2.5),
      fixed: true,
    ),
    const SignalDevice(
      'emitterEast',
      'Light emitter',
      SignalDeviceKind.lightEmitter,
      SignalPoint(7.5, 2.5),
      lightDirection: BeamDirection.west,
      fixed: true,
    ),
    const SignalDevice(
      'mirror',
      'Mirror',
      SignalDeviceKind.mirror,
      SignalPoint(5.5, 2.5),
    ),
    const SignalDevice(
      'pickupNorth',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(5.5, .5),
      lightDirection: BeamDirection.north,
      fixed: true,
    ),
    const SignalDevice(
      'pickupSouth',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(5.5, 4.5),
      lightDirection: BeamDirection.south,
      fixed: true,
    ),
    _mast(const SignalPoint(6.5, .5), 3, id: 'mastNorth', fixed: true),
    _mast(const SignalPoint(6.5, 4.5), 3, id: 'mastSouth', fixed: true),
  ],
  antennas: [
    _antenna(const SignalPoint(9.5, .5), 30, id: 'north', name: 'North'),
    _antenna(
      const SignalPoint(9.5, 4.5),
      30,
      id: 'south',
      name: 'South',
      channel: 9,
    ),
  ],
  initialFlipped: const {'mirror', 'feed9'},
  initialLinks: const [
    (from: 'feed12', to: 'emitterWest', input: 0, output: 0),
    (from: 'feed9', to: 'emitterEast', input: 0, output: 0),
    (from: 'pickupNorth', to: 'mastNorth', input: 0, output: 0),
    (from: 'pickupSouth', to: 'mastSouth', input: 0, output: 0),
  ],
  objective: 'Bring North and South online.',
  goal:
      'Deliver at least 30 u on channel 12 to North and on channel 9 to South.',
  hints: const [
    'Trace the two facing emitters and the channels their pickups need.',
    'One mirror can turn both beams. The wrong diagonal swaps their destinations.',
    'Place the mirror midway between the emitters. Turn the west beam north and the east beam south.',
  ],
);

const _watchAlarm = SignalDevice(
  'alarm',
  'Alarm blocker',
  SignalDeviceKind.receiver,
  SignalPoint(4.5, 3.5),
  minimumStrength: 25,
  maximumStrength: 60,
  dualInput: true,
  fixed: true,
);

final radioOnWatch = _radioPuzzle(
  number: 19,
  id: 'on-watch',
  title: 'On Watch',
  section: 'D',
  role: EndlessRole.review,
  leadCount: 2,
  equipment: [
    _feed(
      const SignalPoint(1.5, 2.5),
      5,
      id: 'pilot',
      name: 'Pilot',
      strength: 30,
    ),
    _feed(
      const SignalPoint(1.5, 4.5),
      4,
      id: 'standby',
      name: 'Standby',
      strength: 30,
    ),
    _watchAlarm,
    _mast(const SignalPoint(5.5, 1.5), 2),
  ],
  antennas: [
    _antenna(const SignalPoint(6.5, 1.5), 20),
    _guard(const SignalPoint(7.5, 3.5)),
  ],
  alarm: (blocker: _watchAlarm, source: 'standby'),
  initialLinks: const [(from: 'pilot', to: 'alarm', input: 0, output: 0)],
  objective: 'Free the original feed for the radio mast.',
  goal: 'Keep the alarm at 25–60 u. Finish with Standby on the alarm, 20 u at the antenna, and Guard at 0 u.',
  hints: const [
    'Check the alarm’s second input before moving its original lead.',
    'Two 30 u feeds can overlap in the alarm’s band during a handoff.',
    'Connect Standby to the spare alarm input. Move Pilot’s lead to a mast one step left of the antenna.',
  ],
);

final radioCellPlan = _radioPuzzle(
  number: 20,
  id: 'cell-plan',
  title: 'Cell Plan',
  section: 'D',
  role: EndlessRole.capstone,
  width: 14,
  leadCount: 5,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 2, id: 'feed12', strength: 120),
    const SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(3.5, 2.5),
      splitter: SplitterType.twoWay,
      fixed: true,
    ),
    _mast(const SignalPoint(3.5, .5), 5, id: 'mastWest', fixed: true),
    _mast(const SignalPoint(6.5, 3.5), 5, id: 'mastMiddle'),
    _feed(const SignalPoint(5.5, 4.5), 3, id: 'feed9', channel: 9),
    const SignalDevice(
      'relay',
      'Relay',
      SignalDeviceKind.relay,
      SignalPoint(8.5, 4.5),
    ),
    _mast(const SignalPoint(11.5, 4.5), 4, id: 'mastEast', fixed: true),
  ],
  antennas: [
    _antenna(
      const SignalPoint(1.5, .5),
      40,
      id: 'west',
      name: 'West',
      maximum: 40,
    ),
    _antenna(const SignalPoint(7.5, 2.5), 50, id: 'middle', name: 'Middle'),
    _antenna(
      const SignalPoint(13.5, 4.5),
      40,
      id: 'east',
      name: 'East',
      channel: 9,
    ),
    _guard(const SignalPoint(9.5, 2.5)),
  ],
  walls: const [RadioWall(8.5, 0, 3.2)],
  initialLinks: const [
    (from: 'feed12', to: 'splitter', input: 0, output: 0),
    (from: 'splitter', to: 'mastWest', input: 0, output: 1),
  ],
  objective: 'Bring three antennas online and keep the guard quiet.',
  goal: 'Hold West at 40 u, deliver at least 50 u to Middle and 40 u to East, and keep Guard at 0 u.',
  hints: const [
    'Look for the antenna that already has part of its required strength. Check the guard’s path from a second mast.',
    'Use the free splitter share behind the screen. Reach the east mast with a separate relay leg.',
    'Patch a mast three steps right and one step down from the splitter. Put the relay halfway between the channel-9 feed and the east mast.',
  ],
);
