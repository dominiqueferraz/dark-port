import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart';
import '../tutorial.dart';

part 'light_practice_boards.dart';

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
      'Drag the mirror from the tray until a placement ring appears. Tap it to turn.',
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
    OpticalReceiver('Latch A', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver('Latch B', FloorPoint(9, 6.75), BeamDirection.north),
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
  number: 7,
  title: dividedBeamBoard.title,
  section: 'B',
  role: EndlessRole.test,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.divided-beam',
    dividedBeamBoard,
    objective: 'Light both latches.',
    goal: 'Light Latch A and Latch B at the same time.',
    hints: const [
      'Follow the two beams leaving the splitter.',
      'A splitter makes two thinner beams. Half goes straight and half turns 90°.',
      'Place and turn the splitter to send its side beam toward Latch B. Put the mirror on that beam directly below the latch to turn it up.',
    ],
  ),
);

const straightAndTurnedBoard = OpticalLevel(
  title: 'Straight and Turned',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch A', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver('Latch B', FloorPoint(10, 3), BeamDirection.east),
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
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.straight-and-turned',
    straightAndTurnedBoard,
    objective: 'Light both latches with one splitter.',
    goal: 'Light Latch A and Latch B at the same time.',
    notes: const [
      'A splitter sends half the beam straight and turns the other half. Drag it to place it, then tap it to turn it.',
      'Open State to check how much light reaches each latch.',
    ],
    hints: const [
      'Look at the openings on both latches.',
      'The straight half stays in the laser lane. The other half leaves at a right angle.',
      'Put the splitter where the laser lane meets the row of Latch B. Turn the side beam toward its opening.',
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
  number: 8,
  title: halfPowerBoard.title,
  hasParChallenge: true,
  section: 'B',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.half-power',
    halfPowerBoard,
    objective: 'Deliver exactly 50 u to the latch.',
    goal: 'Deliver exactly 50 u to the latch.',
    hints: const [
      'Watch the power reading beside the latch as you change the beam. Aim for 50 u.',
      'The mirror turns the full 100 u. Either output of a splitter carries half the incoming power.',
      'Put the splitter on the laser beam in line with the latch. Use the turned half to feed the latch.',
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
      'Latch A',
      FloorPoint(3, 6.75),
      BeamDirection.north,
      requiredPower: 50,
    ),
    OpticalReceiver(
      'Latch B',
      FloorPoint(10, 3),
      BeamDirection.east,
      requiredPower: 25,
    ),
    OpticalReceiver(
      'Latch C',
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
  number: 9,
  title: quarterSharesBoard.title,
  section: 'B',
  role: EndlessRole.test,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.quarter-shares',
    quarterSharesBoard,
    objective: 'Deliver 50 u, 25 u and 25 u.',
    goal: 'Feed Latch A with 50 u and Latches B and C with 25 u each.',
    hints: const [
      'Check which latch needs a full half of the laser’s power.',
      'A splitter on a 50 u branch makes two 25 u beams. Keep the other branch at 50 u.',
      'Place the first splitter so its side beam points right. Place the second on that beam directly below Latch C and turn half of it up.',
    ],
  ),
);

const twoBranchesTwoBendsBoard = OpticalLevel(
  title: 'Two Branches, Two Bends',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  receivers: [
    OpticalReceiver('Latch A', FloorPoint(9, 6), BeamDirection.east),
    OpticalReceiver('Latch B', FloorPoint(9, 4), BeamDirection.north),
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
  number: 11,
  title: twoBranchesTwoBendsBoard.title,
  section: 'B',
  role: EndlessRole.review,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.two-branches-two-bends',
    twoBranchesTwoBendsBoard,
    objective: 'Guide both halves around the baffle.',
    goal: 'Light Latch A and Latch B at the same time.',
    hints: const [
      'Trace a clear lane from each latch’s opening back toward the laser.',
      'Each branch needs a clear lane past the baffle and one mirror turn.',
      'Split below the baffle and turn the side beam up into Latch B. Turn the straight beam right above the baffle into Latch A.',
    ],
  ),
);

const crossingLanesBoard = OpticalLevel(
  title: 'Crossing Lanes',
  laser: FloorPoint(.9, 4),
  laserFoot: FloorPoint(.4, 4),
  direction: BeamDirection.east,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(4, .65),
      FloorPoint(4, .15),
      BeamDirection.north,
    ),
  ],
  receivers: [
    OpticalReceiver('Latch D', FloorPoint(11, 4), BeamDirection.east),
    OpticalReceiver('Latch E', FloorPoint(9, 6), BeamDirection.east),
  ],
  goal: {0, 1},
  initial: [Optic('M1', OpticKind.mirror, FloorPoint(7.5, 1.5), turned: true)],
  floor: _routingFloor,
  tileSize: 1,
);

final lightCrossingLanes = EndlessLevel(
  group: EndlessGroup.light,
  number: 12,
  title: crossingLanesBoard.title,
  section: 'C',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.crossing-lanes',
    crossingLanesBoard,
    objective: 'Light both latches with one mirror.',
    goal: 'Light Latch D and Latch E at the same time.',
    notes: const [
      'Two beams can cross without changing direction or losing power.',
      'Drag the mirror to move it. Tap it to turn.',
    ],
    hints: const [
      'Follow the beam that already reaches a latch.',
      'An empty crossing leaves both beams alone. A mirror there catches both.',
      'Leave the crossing clear. Move the mirror farther up the upright beam and turn it right into Latch E.',
    ],
  ),
);

const lightBothFacesBoard = OpticalLevel(
  title: 'Both Faces',
  laser: FloorPoint(.9, 4),
  laserFoot: FloorPoint(.4, 4),
  direction: BeamDirection.east,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(11.1, 4),
      FloorPoint(11.6, 4),
      BeamDirection.west,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver(
      'Latch D',
      FloorPoint(6, 6.75),
      BeamDirection.north,
      requiredPower: 100,
    ),
    OpticalReceiver(
      'Latch E',
      FloorPoint(6, 1.25),
      BeamDirection.south,
      requiredPower: 50,
    ),
  ],
  goal: {0, 1},
  initial: [Optic('M1', OpticKind.mirror, FloorPoint(5, 4), turned: true)],
  floor: _routingFloor,
  tileSize: 1,
);

final lightBothFaces = EndlessLevel(
  group: EndlessGroup.light,
  number: 13,
  title: lightBothFacesBoard.title,
  section: 'C',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 1),
  lesson: OpticalLesson(
    'light.both-faces',
    lightBothFacesBoard,
    objective: 'Feed both latches with one mirror.',
    goal: 'Feed Latch D with 100 u and Latch E with 50 u.',
    hints: const [
      'Compare the two lasers and both latch targets in State.',
      'Both faces of a mirror reflect. The same diagonal bends opposing beams in opposite directions.',
      'Place the mirror between the latches, where it can catch both beams. Turn the stronger beam up and the weaker beam down.',
    ],
  ),
);

const oneMirrorOneSplitterBoard = OpticalLevel(
  title: 'One Mirror, One Splitter',
  laser: FloorPoint(3, .65),
  // Keep the nearby snap points valid when centering the laser housing.
  laserFoot: FloorPoint(3, -.1),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(8.5, .65),
      FloorPoint(8.5, .15),
      BeamDirection.north,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver(
      'Latch E',
      FloorPoint(11, 3.75),
      BeamDirection.east,
      requiredPower: 100,
    ),
    OpticalReceiver(
      'Latch F',
      FloorPoint(3, 6.5),
      BeamDirection.north,
      requiredPower: 50,
    ),
  ],
  goal: {0, 1},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 3)),
    Optic('M1', OpticKind.mirror, FloorPoint(8, 2), turned: true),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightOneMirrorOneSplitter = EndlessLevel(
  group: EndlessGroup.light,
  number: 15,
  title: oneMirrorOneSplitterBoard.title,
  section: 'C',
  role: EndlessRole.review,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.one-mirror-one-splitter',
    oneMirrorOneSplitterBoard,
    objective: 'Bring both latches to their target readings.',
    goal: 'Feed Latch E with 100 u and Latch F with 50 u.',
    hints: const [
      'Look at the opening on Latch E and compare the readings beside both latches.',
      'The shared inlet shows where separate beams enter the same latch. Two 50 u beams together give 100 u.',
      'Center the splitter on the stronger beam and send its turned half into Latch E. Center the mirror on the weaker beam and turn it into the same opening.',
    ],
  ),
);

final lightInterlock = EndlessLevel(
  group: EndlessGroup.light,
  number: 16,
  title: 'The Interlock',
  section: 'D',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.interlock',
    sealedOpticalBay,
    objective: 'Light both latches. Keep the alarm lit.',
    goal: 'Light Latch A and Latch B. Keep the alarm lit after every move.',
    notes: const [
      'The alarm starts lit. If a move cuts its beam, undo or reset to recover.',
      'Drag a part to move it. Tap a mirror or splitter to turn it.',
    ],
    hints: const [
      'Follow the beam that is already keeping the alarm lit.',
      'A splitter keeps part of the beam going straight to the alarm. A mirror turns the whole beam away.',
      'Split the alarm beam above the baffle. Split the turned branch again to reach Latch A, then turn the remaining half up into Latch B.',
    ],
  ),
);

const holdTheLineBoard = OpticalLevel(
  title: 'Hold the Line',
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
      FloorPoint(9, 3),
      BeamDirection.east,
      requiredPower: 100,
    ),
  ],
  goal: {1},
  alarms: {0},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(7.5, 1.5)),
    Optic('M2', OpticKind.mirror, FloorPoint(8.5, 6.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightHoldTheLine = EndlessLevel(
  group: EndlessGroup.light,
  number: 17,
  title: holdTheLineBoard.title,
  section: 'D',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.hold-the-line',
    holdTheLineBoard,
    objective: 'Feed the latch. Keep the alarm lit.',
    goal: 'Feed Latch F with 100 u and keep the alarm lit after every move.',
    hints: const [
      'Find the beam that can take over the alarm while the other feeds the latch.',
      'Set up the replacement feed before diverting the one that keeps the alarm lit.',
      'Place a mirror clear of the live beams and turn it to aim Laser B into the alarm. Slide it onto the crossing. Only then turn Laser A into Latch F with the other mirror.',
    ],
  ),
);

const alarmWatchBoard = OpticalLevel(
  title: 'Alarm Watch',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(9, .65),
      FloorPoint(9, .15),
      BeamDirection.north,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver('Alarm', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver(
      'Latch G',
      FloorPoint(10.5, 2),
      BeamDirection.east,
      requiredPower: 100,
    ),
    OpticalReceiver(
      'Latch H',
      FloorPoint(9, 6.75),
      BeamDirection.north,
      requiredPower: 25,
    ),
  ],
  goal: {1, 2},
  alarms: {0},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(7.5, 6.5), turned: true),
    Optic('M1', OpticKind.mirror, FloorPoint(5.5, 1.5)),
    Optic('M2', OpticKind.mirror, FloorPoint(6.5, 3.5), turned: true),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightAlarmWatch = EndlessLevel(
  group: EndlessGroup.light,
  number: 18,
  title: alarmWatchBoard.title,
  section: 'D',
  role: EndlessRole.review,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.alarm-watch',
    alarmWatchBoard,
    objective: 'Light both latches. Keep the alarm lit.',
    goal: 'Feed Latch G with 100 u and Latch H with 25 u. Keep the alarm lit after every move.',
    hints: const [
      'Compare the two laser outputs with the latch targets in State.',
      'Stage the sideways feed to the alarm before putting a mirror on the live line. Divert the original feed only after the alarm has its replacement.',
      'Split Laser B toward the live line above Latch G. Catch that branch with a mirror and turn it up into the alarm. Use the other mirror to turn Laser A into Latch G.',
    ],
  ),
);

const keepItDarkBoard = OpticalLevel(
  title: 'Keep It Dark',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(9, .65),
      FloorPoint(9, .15),
      BeamDirection.north,
    ),
  ],
  receivers: [
    OpticalReceiver(
      'Latch E',
      FloorPoint(7, 3),
      BeamDirection.east,
      requiredPower: 50,
    ),
    OpticalReceiver(
      'Latch F',
      FloorPoint(9, 6.75),
      BeamDirection.north,
      requiredPower: 50,
    ),
    OpticalReceiver('Guard G', FloorPoint(11.25, 3), BeamDirection.east),
  ],
  goal: {0, 1},
  dark: {2},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 3)),
    Optic('S2', OpticKind.splitter, FloorPoint(9, 3)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightKeepItDark = EndlessLevel(
  group: EndlessGroup.light,
  number: 19,
  title: keepItDarkBoard.title,
  section: 'E',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.keep-it-dark',
    keepItDarkBoard,
    objective: 'Keep the guard dark and power both latches.',
    goal: 'Feed Latches E and F with 50 u each. Keep Guard G at 0 u.',
    notes: const [
      'A guard must read 0 u. A lit guard blocks the solve. You can keep editing to clear it.',
      'Read the live strength beside each latch and the guard.',
    ],
    hints: const [
      'Check which laser could send a turned half into Guard G.',
      'Turning a splitter changes the side beam and keeps the straight beam going.',
      'Place a splitter on Laser B and turn it so its side beam points away from the guard.',
    ],
  ),
);

const ownShadowBoard = OpticalLevel(
  title: 'Own Shadow',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(8.31, .65),
      FloorPoint(8.31, .15),
      BeamDirection.north,
      power: 50,
    ),
  ],
  receivers: [
    OpticalReceiver('Latch E', FloorPoint(6.5, 4), BeamDirection.east),
    OpticalReceiver('Guard F', FloorPoint(8.31, 6.75), BeamDirection.north),
  ],
  goal: {0},
  dark: {1},
  initial: [
    Optic('M1', OpticKind.mirror, FloorPoint(4.5, 1.5)),
    Optic('M2', OpticKind.mirror, FloorPoint(7, 5)),
  ],
  blocks: [math.Rectangle<double>(8.72, .85, .4, 5.95)],
  floor: _routingFloor,
  tileSize: 1,
);

final lightOwnShadow = EndlessLevel(
  group: EndlessGroup.light,
  number: 20,
  title: ownShadowBoard.title,
  section: 'E',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.parts, target: 2),
  lesson: OpticalLesson(
    'light.own-shadow',
    ownShadowBoard,
    objective: 'Light the latch and keep the guard dark.',
    goal: 'Light Latch E while keeping Guard F at 0 u.',
    hints: const [
      'Look at the narrow space beside the beam aimed at the guard.',
      'A beam stops when it hits a mirror’s body outside the reflecting face.',
      'Slide one mirror along the left side of the baffle until its rim clips Laser B’s beam. Turn Laser A into Latch E with the other mirror.',
    ],
  ),
);

const lightSealedBayBoard = OpticalLevel(
  title: 'Sealed Bay',
  laser: FloorPoint(3, .65),
  laserFoot: FloorPoint(3, .15),
  direction: BeamDirection.north,
  sourceLabel: 'A',
  additionalSources: [
    OpticalSource(
      'B',
      FloorPoint(9, .65),
      FloorPoint(9, .15),
      BeamDirection.north,
    ),
  ],
  receivers: [
    OpticalReceiver('Alarm', FloorPoint(3, 6.75), BeamDirection.north),
    OpticalReceiver(
      'Latch G',
      FloorPoint(9, 6.75),
      BeamDirection.north,
      requiredPower: 50,
    ),
    OpticalReceiver(
      'Latch H',
      FloorPoint(7, 2),
      BeamDirection.east,
      requiredPower: 100,
    ),
    OpticalReceiver('Guard I', FloorPoint(1.25, 4), BeamDirection.west),
  ],
  goal: {1, 2},
  alarms: {0},
  dark: {3},
  initial: [
    Optic('S1', OpticKind.splitter, FloorPoint(7.5, 5.5), turned: true),
    Optic('S2', OpticKind.splitter, FloorPoint(5.5, 6.5)),
    Optic('M1', OpticKind.mirror, FloorPoint(5.5, 1.5)),
  ],
  floor: _routingFloor,
  tileSize: 1,
);

final lightSealedBay = EndlessLevel(
  group: EndlessGroup.light,
  number: 23,
  title: lightSealedBayBoard.title,
  section: 'E',
  role: EndlessRole.capstone,
  par: (measure: ParMeasure.parts, target: 3),
  lesson: OpticalLesson(
    'light.sealed-bay',
    lightSealedBayBoard,
    objective: 'Light both latches. Keep the alarm lit and the guard dark.',
    goal: 'Feed Latch G with 50 u and Latch H with 100 u. Keep the alarm lit after every move and Guard I at 0 u to finish.',
    hints: const [
      'Trace the alarm’s current feed and look for a clear lane away from the guard.',
      'Split Laser B twice to feed the upper latch and the alarm. Check where the spare branch goes before diverting Laser A.',
      'Place left-turning splitters on both laser lanes at the same height, above the guard. Once Laser B reaches the alarm, use the mirror to turn Laser A right into Latch H.',
    ],
  ),
);

final lightGroup = List<EndlessLevel>.unmodifiable([
  lightFirstReflection,
  lightAroundTheBaffle,
  lightBackDoor,
  lightLongWayRound,
  lightHallOfMirrors,
  lightStraightAndTurned,
  lightDividedBeam,
  lightHalfPower,
  lightQuarterShares,
  lightFourLamps,
  lightTwoBranchesTwoBends,
  lightCrossingLanes,
  lightBothFaces,
  lightReturnSignal,
  lightOneMirrorOneSplitter,
  lightInterlock,
  lightHoldTheLine,
  lightAlarmWatch,
  lightKeepItDark,
  lightOwnShadow,
  lightSpareQuarter,
  lightDarkHandoff,
  lightSealedBay,
]);
