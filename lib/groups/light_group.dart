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

final lightGroup = List<EndlessLevel>.unmodifiable([lightFirstReflection]);
