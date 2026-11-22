part of 'wire_group.dart';

const _pickupFloor = math.Rectangle<double>(0, 0, 10, 7);
const _firstPickup = (from: 'pickupA', to: 'lampB', input: 0, output: 0);

SignalDevice _pickup(String letter, double x, double y, {int reach = 3}) =>
    SignalDevice(
      'pickup$letter',
      'Pickup $letter',
      SignalDeviceKind.transmitter,
      SignalPoint(x, y),
      cableRange: reach,
      fixed: true,
    );

final wireLitZero = EndlessLevel(
  group: EndlessGroup.wire,
  number: 17,
  title: 'Lit Zero',
  section: 'F',
  role: EndlessRole.intro,
  prerequisites: [wireMixedLeads],
  par: (measure: ParMeasure.leads, target: 1),
  lesson: OpticalLesson(
    'wire.lit-zero',
    const OpticalLevel(
      title: 'Lit Zero',
      laser: FloorPoint(1.2, 3),
      laserFoot: FloorPoint(.7, 3),
      direction: BeamDirection.east,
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
      floor: _pickupFloor,
      tileSize: 1,
    ),
    wiredBoard: SignalBoard(
      size: 7,
      height: 5,
      placementNodes: const [],
      initialLinks: const [_firstPickup],
      patchLeadStock: 1,
      devices: [_pickup('A', 2.5, 2.5), _lamp('B', 5.5, 2.5)],
      goals: [_lamp('B', 5.5, 2.5)],
    ),
    wiredFeeds: const {'pickupA': 0},
    objective: 'Power the wired lamp through Pickup A.',
    goal: 'Deliver [0] to Pickup A and power Lamp B with 90–110 u.',
    notes: const [
      'The Optical and Wired views share Pickup A. A matching bit lets the pickup pass the beam’s power to its cable.',
      'The cable is in place. Tap the laser to change its bit.',
    ],
    hints: const [
      'Read the bit at Pickup A.',
      'The pickup needs a lit zero. The cable is already connected.',
      'Tap the laser to send [0] into the pickup.',
    ],
  ),
);

final wireAcrossTheGap = EndlessLevel(
  group: EndlessGroup.wire,
  number: 18,
  title: 'Across the Gap',
  section: 'F',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.leads, target: 1),
  lesson: OpticalLesson(
    'wire.across-the-gap',
    const OpticalLevel(
      title: 'Across the Gap',
      laser: FloorPoint(1.2, 2),
      laserFoot: FloorPoint(.7, 2),
      direction: BeamDirection.east,
      additionalSources: [
        OpticalSource(
          'Zero feed',
          FloorPoint(2, 6.2),
          FloorPoint(2, 6.7),
          BeamDirection.south,
          payload: OpticalBit.zero,
        ),
      ],
      receivers: [
        OpticalReceiver(
          'Pickup A',
          FloorPoint(8.75, 2),
          BeamDirection.east,
          requiredPayload: OpticalBit.zero,
        ),
      ],
      goal: {0},
      initial: [
        Optic(
          'M1',
          OpticKind.mirror,
          FloorPoint(2, 2),
          turned: true,
          inTray: true,
        ),
      ],
      floor: _pickupFloor,
      tileSize: 1,
    ),
    wiredBoard: SignalBoard(
      size: 7,
      height: 5,
      placementNodes: const [],
      patchLeadStock: 1,
      devices: [_pickup('A', 2.5, 2.5), _lamp('B', 5.5, 2.5)],
      goals: [_lamp('B', 5.5, 2.5)],
    ),
    wiredFeeds: const {'pickupA': 0},
    objective: 'Power Lamp B across the gap.',
    goal: 'Deliver [0] to Pickup A and power Lamp B with 90–110 u.',
    hints: const [
      'Both beams have power. Read what arrives at the pickup.',
      'A mirror can turn the zero into the pickup and screen the plain feed.',
      'Turn the descending zero east at the crossing. In Wired, connect Pickup A to Lamp B.',
    ],
  ),
);

final wireSplitDispatch = EndlessLevel(
  group: EndlessGroup.wire,
  number: 19,
  title: 'Split Dispatch',
  section: 'F',
  role: EndlessRole.capstone,
  prerequisites: [wireAcrossTheGap],
  par: (measure: ParMeasure.leads, target: 2),
  lesson: OpticalLesson(
    'wire.split-dispatch',
    const OpticalLevel(
      title: 'Split Dispatch',
      laser: FloorPoint(1.2, 2),
      laserFoot: FloorPoint(.7, 2),
      direction: BeamDirection.east,
      laserPayload: OpticalBit.zero,
      receivers: [
        OpticalReceiver(
          'Pickup A',
          FloorPoint(8.75, 2),
          BeamDirection.east,
          requiredPayload: OpticalBit.zero,
          requiredPower: 50,
        ),
        OpticalReceiver(
          'Pickup B',
          FloorPoint(8.75, 5),
          BeamDirection.east,
          requiredPayload: OpticalBit.one,
          requiredPower: 50,
        ),
      ],
      goal: {0, 1},
      blocks: [math.Rectangle<double>(4.6, 2.74, .55, 1.62)],
      initial: [
        Optic('S1', OpticKind.splitter, FloorPoint(3, 2)),
        Optic('M1', OpticKind.mirror, FloorPoint(3, 5), inTray: true),
        Optic('I1', OpticKind.inverter, FloorPoint(6, 5), inTray: true),
      ],
      floor: _pickupFloor,
      tileSize: 1,
    ),
    wiredBoard: SignalBoard(
      size: 10,
      height: 6,
      placementNodes: const [],
      patchLeadStock: 1,
      trunkLeadStock: 1,
      devices: [
        _pickup('A', 1.5, 2.5, reach: 6),
        _pickup('B', 1.5, 4.5),
        _lamp('C', 7.5, 2.5, half: true),
        _lamp('D', 4.5, 4.5, half: true),
      ],
      goals: [
        _lamp('C', 7.5, 2.5, half: true),
        _lamp('D', 4.5, 4.5, half: true),
      ],
      radioWalls: const [RadioWall(5.5, 0, 6)],
      feedthroughs: {
        const SignalPoint(5.5, 2.5): const {LeadType.trunk},
      },
    ),
    wiredFeeds: const {'pickupA': 0, 'pickupB': 1},
    objective: 'Power two lamps from one optical bit.',
    goal: 'Deliver [0] to Pickup A and [1] to Pickup B. Power both lamps with 45–55 u.',
    hints: const [
      'The straight half already reaches Pickup A. Trace the other half.',
      'Invert only the branch feeding Pickup B. Check the marked opening in Wired.',
      'Turn the upper half toward Pickup B and invert it on that row. Use a trunk lead for Lamp C and a patch lead for Lamp D.',
    ],
  ),
);
