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

final lightGroup = List<EndlessLevel>.unmodifiable([
  lightFirstReflection,
  lightAroundTheBaffle,
  lightBackDoor,
  lightLongWayRound,
  lightDividedBeam,
]);
