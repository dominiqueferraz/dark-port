import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart';
import '../tutorial.dart';

const firstReflectionBoard = OpticalLevel(
  title: 'First Reflection',
  laser: FloorPoint(-5.25, -2.37),
  laserFoot: FloorPoint(-5.775, -2.37),
  direction: BeamDirection.east,
  receivers: [
    OpticalReceiver('Latch', FloorPoint(1.05, 3.177), BeamDirection.north),
  ],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(-.525, -.795), turned: true),
  ],
  floor: math.Rectangle<double>(-6.3, -4.47, 12.6, 7.647),
);

final lightFirstReflection = EndlessLevel(
  group: EndlessGroup.light,
  number: 1,
  title: firstReflectionBoard.title,
  section: 'A',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.first-reflection',
    firstReflectionBoard,
    objective: 'Light the latch.',
    goal: 'Get the laser beam into the latch.',
    notes: const [
      'Drag the mirror until a placement ring appears. Tap it to turn.',
      'Pinch the board to zoom in, then drag open space to scroll.',
    ],
    hints: const [
      'Look at the laser’s beam and the opening on the latch.',
      'A mirror turns the beam 90°. Its diagonal determines the direction.',
      'Place the mirror on the beam directly below the latch. Tap it to turn the beam toward the opening.',
    ],
  ),
);

const _routingFloor = math.Rectangle<double>(0, 0, 12, 8);

const aroundTheBaffleBoard = OpticalLevel(
  title: 'Around the Baffle',
  laser: FloorPoint(2, .65),
  laserFoot: FloorPoint(2, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch', FloorPoint(9, 6.75), BeamDirection.north),
  ],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(3, 4), turned: true),
    Optic('M2', OpticKind.mirror, FloorPoint(10, 3), turned: true),
  ],
  blocks: [math.Rectangle<double>(5.75, 3.55, .5, 4.45)],
  floor: _routingFloor,
  tileSize: 1,
);

final lightAroundTheBaffle = EndlessLevel(
  group: EndlessGroup.light,
  number: 2,
  title: aroundTheBaffleBoard.title,
  section: 'A',
  role: EndlessRole.test,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.around-the-baffle',
    aroundTheBaffleBoard,
    objective: 'Light the latch across the baffle.',
    goal: 'Deliver light to the latch on the other side.',
    hints: const [
      'Look for clear space around the baffle.',
      'A baffle stops light. A mirror can turn the beam before it hits.',
      'Turn the beam across below the baffle, then turn it up into the latch.',
    ],
  ),
);

const backDoorBoard = OpticalLevel(
  title: 'Back Door',
  laser: FloorPoint(1, 2),
  laserFoot: FloorPoint(.5, 2),
  direction: BeamDirection.east,
  receivers: [OpticalReceiver('Latch', FloorPoint(7, 6), BeamDirection.west)],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(3, 5)),
    Optic('M2', OpticKind.mirror, FloorPoint(8, 4)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightBackDoor = EndlessLevel(
  group: EndlessGroup.light,
  number: 3,
  title: backDoorBoard.title,
  section: 'A',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.back-door',
    backDoorBoard,
    objective: 'Light the latch.',
    goal: 'Get the laser beam into the latch.',
    hints: const [
      'Check which side of the latch has the opening.',
      'The latch only reads light entering its opening. Its housing stops light from other directions.',
      'Let the beam pass the latch, then use both mirrors to turn it back into the opening.',
    ],
  ),
);

const _lowerBaffle = math.Rectangle<double>(4.75, 1.55, .5, 2.90);

const longWayRoundBoard = OpticalLevel(
  title: 'Long Way Round',
  laser: FloorPoint(1, 2),
  laserFoot: FloorPoint(.5, 2),
  direction: BeamDirection.east,
  receivers: [
    OpticalReceiver('Latch', FloorPoint(10, 6.75), BeamDirection.north),
  ],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(2.5, 6.5), turned: true),
    Optic('M2', OpticKind.mirror, FloorPoint(6.5, 2.5), turned: true),
    Optic('M3', OpticKind.mirror, FloorPoint(10.5, 3.5), turned: true),
  ],
  blocks: [_lowerBaffle, math.Rectangle<double>(7.75, 5.55, .5, 2.45)],
  floor: _routingFloor,
  tileSize: 1,
);

const _serviceGapStar = 'service-gap';

String? _longWayRoundStar(OpticalTrace trace) =>
    trace.segments.any(
      (beam) =>
          beam.from.x < _lowerBaffle.left &&
          beam.to.x > _lowerBaffle.right &&
          beam.from.y < _lowerBaffle.top &&
          beam.to.y < _lowerBaffle.top,
    )
    ? _serviceGapStar
    : null;

final lightLongWayRound = EndlessLevel(
  group: EndlessGroup.light,
  number: 4,
  title: longWayRoundBoard.title,
  section: 'A',
  role: EndlessRole.review,
  par: (measure: ParMeasure.parts, target: 3),
  solutionConditions: const {
    _serviceGapStar: 'Guide the beam through the gap below the first baffle.',
  },
  classifyOpticalSolution: _longWayRoundStar,
  lesson: OpticalLesson(
    'light.long-way-round',
    longWayRoundBoard,
    objective: 'Light the latch beyond the baffles.',
    goal: 'Deliver light to the latch on the other side.',
    hints: const [
      'Look for a lane that stays clear across the board.',
      'A beam runs straight until it meets a part. The lane across must clear both baffles.',
      'Turn up before the first baffle, cross between the two ends, then turn up into the latch.',
    ],
  ),
);

const dividedBeamBoard = OpticalLevel(
  title: 'A Divided Beam',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch I', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver('Latch II', FloorPoint(9, 6.75), BeamDirection.north),
  ],
  goal: {0, 1},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 2), turned: true),
    Optic('M1', OpticKind.mirror, FloorPoint(8.5, 4.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightDividedBeam = EndlessLevel(
  group: EndlessGroup.light,
  number: 5,
  title: dividedBeamBoard.title,
  section: 'B',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.divided-beam',
    dividedBeamBoard,
    objective: 'Light both latches.',
    goal: 'Light Latch I and Latch II at the same time.',
    notes: const [
      'Drag the splitter or mirror to move it. Tap either part to turn it.',
      'Open Parts to check how much light reaches each latch.',
    ],
    hints: const [
      'Follow the two beams leaving the splitter.',
      'A splitter makes two thinner beams. Half goes straight and half turns 90°.',
      'Turn the splitter to send its side beam toward Latch II. Put the mirror on that beam directly below the latch to turn it up.',
    ],
  ),
);

const straightAndTurnedBoard = OpticalLevel(
  title: 'Straight and Turned',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch I', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver('Latch II', FloorPoint(10, 3), BeamDirection.east),
  ],
  goal: {0, 1},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(6.5, 1.5), turned: true),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightStraightAndTurned = EndlessLevel(
  group: EndlessGroup.light,
  number: 6,
  title: straightAndTurnedBoard.title,
  section: 'B',
  role: EndlessRole.test,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.straight-and-turned',
    straightAndTurnedBoard,
    objective: 'Light both latches with one splitter.',
    goal: 'Light Latch I and Latch II at the same time.',
    hints: const [
      'Look at the openings on both latches.',
      'The straight half stays in the laser lane. The other half leaves at a right angle.',
      'Put the splitter where the laser lane meets the row of Latch II. Turn the side beam toward its opening.',
    ],
  ),
);

const halfPowerBoard = OpticalLevel(
  title: 'Half Power',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver(
      'Latch',
      FloorPoint(9, 4),
      BeamDirection.east,
      requiredPower: 50,
    ),
  ],
  goal: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(3, 4)),
    Optic('S1', OpticKind.splitter, FloorPoint(7, 1.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightHalfPower = EndlessLevel(
  group: EndlessGroup.light,
  number: 7,
  title: halfPowerBoard.title,
  section: 'B',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.half-power',
    halfPowerBoard,
    objective: 'Deliver exactly 50 u to the latch.',
    goal: 'Deliver exactly 50 u to the latch.',
    hints: const [
      'Open Parts and compare the reading at the latch with its target.',
      'The mirror turns the full 100 u. Either output of a splitter carries half the incoming power.',
      'Move the mirror out of the way and put the splitter in its place. Use the turned half to feed the latch.',
    ],
  ),
);

const quarterSharesBoard = OpticalLevel(
  title: 'Quarter Shares',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver(
      'Latch I',
      FloorPoint(3, 6.75),
      BeamDirection.north,
      requiredPower: 50,
    ),
    OpticalReceiver(
      'Latch II',
      FloorPoint(10, 3),
      BeamDirection.east,
      requiredPower: 25,
    ),
    OpticalReceiver(
      'Latch III',
      FloorPoint(7, 6.75),
      BeamDirection.north,
      requiredPower: 25,
    ),
  ],
  goal: {0, 1, 2},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 3), turned: true),
    Optic('S2', OpticKind.splitter, FloorPoint(8.5, 1.5), turned: true),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightQuarterShares = EndlessLevel(
  group: EndlessGroup.light,
  number: 8,
  title: quarterSharesBoard.title,
  section: 'B',
  role: EndlessRole.test,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.quarter-shares',
    quarterSharesBoard,
    objective: 'Deliver 50 u, 25 u and 25 u.',
    goal: 'Feed Latch I with 50 u and Latches II and III with 25 u each.',
    hints: const [
      'Check which latch needs a full half of the laser’s power.',
      'A splitter on a 50 u branch makes two 25 u beams. Keep the other branch at 50 u.',
      'Turn the first splitter right. Place the second on that side beam directly below Latch III and turn half of it up.',
    ],
  ),
);

const twoBranchesTwoBendsBoard = OpticalLevel(
  title: 'Two Branches, Two Bends',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch I', FloorPoint(9, 6), BeamDirection.east),
    OpticalReceiver('Latch II', FloorPoint(9, 4), BeamDirection.north),
  ],
  goal: {0, 1},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 4)),
    Optic('M1', OpticKind.mirror, FloorPoint(4.5, 6.5), turned: true),
    Optic('M2', OpticKind.mirror, FloorPoint(9.5, 1.5)),
  ],
  blocks: [math.Rectangle<double>(5.75, 2.55, .5, 2.9)],
  floor: _routingFloor,
  tileSize: 1,
);

final lightTwoBranchesTwoBends = EndlessLevel(
  group: EndlessGroup.light,
  number: 9,
  title: twoBranchesTwoBendsBoard.title,
  section: 'B',
  role: EndlessRole.review,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.two-branches-two-bends',
    twoBranchesTwoBendsBoard,
    objective: 'Guide both halves around the baffle.',
    goal: 'Light Latch I and Latch II at the same time.',
    hints: const [
      'Trace a clear lane from each latch’s opening back toward the laser.',
      'Each branch needs a clear lane past the baffle and one mirror turn.',
      'Split below the baffle and turn the side beam up into Latch II. Turn the straight beam right above the baffle into Latch I.',
    ],
  ),
);

final lightGroup = List<EndlessLevel>.unmodifiable([
  lightFirstReflection,
  lightAroundTheBaffle,
  lightBackDoor,
  lightLongWayRound,
  lightDividedBeam,
  lightStraightAndTurned,
  lightHalfPower,
  lightQuarterShares,
  lightTwoBranchesTwoBends,
]);
