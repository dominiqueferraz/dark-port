part of 'light_group.dart';

const fourLampsBoard = OpticalLevel(
  title: 'Four Lamps',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver(
      'Latch E',
      FloorPoint(3, 6.75),
      BeamDirection.north,
      requiredPower: 25,
    ),
    OpticalReceiver(
      'Latch F',
      FloorPoint(7, 5),
      BeamDirection.east,
      requiredPower: 25,
    ),
    OpticalReceiver(
      'Latch G',
      FloorPoint(9, 6.75),
      BeamDirection.north,
      requiredPower: 25,
    ),
    OpticalReceiver(
      'Latch H',
      FloorPoint(11, 3),
      BeamDirection.east,
      requiredPower: 25,
    ),
  ],
  goal: {0, 1, 2, 3},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 3), turned: true),
    Optic('S2', OpticKind.splitter, FloorPoint(5.5, 2.5)),
    Optic('S3', OpticKind.splitter, FloorPoint(8.5, 5.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightFourLamps = EndlessLevel(
  group: EndlessGroup.light,
  number: 19,
  sideLabel: 'A',
  parent: lightQuarterShares,
  title: fourLampsBoard.title,
  role: EndlessRole.optional,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.four-lamps',
    fourLampsBoard,
    objective: 'Bring all four latches to 25 u.',
    goal: 'Deliver exactly 25 u to each of the four latches.',
    hints: const [
      'Compare all four latch targets with the laser’s output.',
      'Each half of the original beam can be split into two equal quarters.',
      'Turn the first splitter right. Split its straight branch on the row of Latch F, and its turned branch directly below Latch G.',
    ],
  ),
);

const hallOfMirrorsBoard = OpticalLevel(
  title: 'Hall of Mirrors',
  laser: FloorPoint(1, 2),
  laserFoot: FloorPoint(.5, 2),
  direction: BeamDirection.east,
  receivers: [
    OpticalReceiver('Latch', FloorPoint(10, 6.75), BeamDirection.north),
  ],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(3.5, 6.5), turned: true),
    Optic('M2', OpticKind.mirror, FloorPoint(6.5, 2.5), turned: true),
    Optic('M3', OpticKind.mirror, FloorPoint(10.5, 3.5), turned: true),
    Optic('M4', OpticKind.mirror, FloorPoint(11, 5)),
  ],
  blocks: [
    math.Rectangle<double>(1.75, 2.45, .5, 3.8),
    _lowerBaffle,
    math.Rectangle<double>(7.75, 5.55, .5, 2.45),
    math.Rectangle<double>(8.75, 0, .5, 3.5),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightHallOfMirrors = EndlessLevel(
  group: EndlessGroup.light,
  number: 20,
  sideLabel: 'B',
  parent: lightLongWayRound,
  title: hallOfMirrorsBoard.title,
  role: EndlessRole.optional,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.hall-of-mirrors',
    hallOfMirrorsBoard,
    objective: 'Light the latch beyond the baffles.',
    goal: 'Deliver light to the latch on the other side.',
    hints: const [
      'Look for the lane that clears all four baffles.',
      'Work back from the latch and keep a clear turn into its opening.',
      'Send the beam up before the middle baffle, cross between the upper and lower barriers, then turn up into the latch.',
    ],
  ),
);

const returnSignalBoard = OpticalLevel(
  title: 'Return Signal',
  laser: FloorPoint(1, 4),
  laserFoot: FloorPoint(.5, 4),
  direction: BeamDirection.east,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(11, 4),
      FloorPoint(11.5, 4),
      BeamDirection.west,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver(
      'Latch E',
      FloorPoint(9, 6),
      BeamDirection.east,
      requiredPower: 100,
    ),
    OpticalReceiver(
      'Latch F',
      FloorPoint(6, 1.25),
      BeamDirection.south,
      requiredPower: 50,
    ),
  ],
  goal: {0, 1},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(4.5, 2.5), turned: true),
    Optic('M2', OpticKind.mirror, FloorPoint(9.5, 5.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightReturnSignal = EndlessLevel(
  group: EndlessGroup.light,
  number: 21,
  sideLabel: 'C',
  parent: lightSealedBay,
  title: returnSignalBoard.title,
  role: EndlessRole.challenge,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.return-signal',
    returnSignalBoard,
    objective: 'Guide both opposing beams into their latches.',
    goal: 'Feed Latch E with 100 u and Latch F with 50 u.',
    hints: const [
      'Trace the 50 u latch’s opening back to the row shared by the lasers.',
      'One mirror can catch both lasers. The stronger beam still needs a second turn.',
      'Turn Laser B down into Latch F with the shared mirror. Turn Laser A right on Latch E’s row with the other mirror.',
    ],
  ),
);

const spareQuarterBoard = OpticalLevel(
  title: 'Spare Quarter',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver(
      'Latch D',
      FloorPoint(9, 3),
      BeamDirection.east,
      requiredPower: 50,
    ),
    OpticalReceiver(
      'Latch E',
      FloorPoint(3, 6.75),
      BeamDirection.north,
      requiredPower: 25,
    ),
    OpticalReceiver('Guard F', FloorPoint(1, 5), BeamDirection.west),
    OpticalReceiver('Guard G', FloorPoint(8.5, 5), BeamDirection.east),
  ],
  goal: {0, 1},
  dark: {2, 3},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 3)),
    Optic('S2', OpticKind.splitter, FloorPoint(3, 5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightSpareQuarter = EndlessLevel(
  group: EndlessGroup.light,
  number: 22,
  sideLabel: 'D',
  parent: lightSealedBay,
  title: spareQuarterBoard.title,
  role: EndlessRole.challenge,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.spare-quarter',
    spareQuarterBoard,
    objective: 'Power both latches and keep both guards dark.',
    goal: 'Feed Latch D with 50 u and Latch E with 25 u. Keep Guards F and G at 0 u.',
    hints: const [
      'Follow the spare quarter and check what lies on either side of its splitter.',
      'The 25 u latch fixes the beam’s column. The second split can happen on a different row.',
      'Leave the first splitter on Latch D’s row. Move the second up or down the beam until its side branch misses both guards.',
    ],
  ),
);

const darkHandoffBoard = OpticalLevel(
  title: 'Dark Handoff',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(11, 5),
      FloorPoint(11.5, 5),
      BeamDirection.west,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver('Alarm', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver(
      'Latch F',
      FloorPoint(7, 2),
      BeamDirection.east,
      requiredPower: 100,
    ),
    OpticalReceiver('Guard G', FloorPoint(1.25, 5), BeamDirection.west),
  ],
  goal: {1},
  alarms: {0},
  dark: {2},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(5.5, 1.5)),
    Optic('M2', OpticKind.mirror, FloorPoint(7.5, 6.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightDarkHandoff = EndlessLevel(
  group: EndlessGroup.light,
  number: 23,
  sideLabel: 'E',
  parent: lightSealedBay,
  title: darkHandoffBoard.title,
  role: EndlessRole.challenge,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.dark-handoff',
    darkHandoffBoard,
    objective:
        'Feed the latch. Keep the alarm live and finish with the guard dark.',
    goal: 'Feed Latch F with 100 u, keep the alarm lit after every move, and finish with Guard G at 0 u.',
    hints: const [
      'Check which laser powers the alarm and which lights the guard at the start.',
      'A single mirror can transfer the alarm to the second laser. The guard can stay lit during that move.',
      'Aim a mirror so Laser B turns up at the crossing. Once the alarm has its new feed, turn Laser A right into Latch F to clear the guard.',
    ],
  ),
);
