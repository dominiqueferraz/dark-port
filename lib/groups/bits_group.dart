import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart';
import '../optical_data.dart';
import '../tutorial.dart';

const _floor = math.Rectangle<double>(0, 0, 10, 7);

final bitsOneBit = _level(
  1,
  'bits.one-bit',
  'A',
  EndlessRole.intro,
  const OpticalLevel(
    title: 'One Bit',
    laser: FloorPoint(2, 3.5),
    laserFoot: FloorPoint(1.5, 3.5),
    direction: BeamDirection.east,
    laserBit: OpticalBit.one,
    editableBit: true,
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8, 3.5),
        BeamDirection.east,
        requiredBit: OpticalBit.zero,
      ),
    ],
    goal: {0},
    initial: [],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 0,
  objective: 'Deliver a zero.',
  goal: 'The matcher needs [0].',
  notes: const [
    'Tap the laser to send [0] along the lit beam. The matcher fills its circle when the bit arrives and matches.',
  ],
  hints: const [
    'Compare the laser’s bit with the matcher’s target.',
    'A lit beam can carry either [0] or [1].',
    'Tap the laser once.',
  ],
);

final bitsLitBlank = _level(
  2,
  'bits.lit-blank',
  'A',
  EndlessRole.test,
  const OpticalLevel(
    title: 'A Lit Blank',
    laser: FloorPoint(1.5, 4.5),
    laserFoot: FloorPoint(1, 4.5),
    direction: BeamDirection.east,
    additionalSources: [
      OpticalSource(
        'Zero feed',
        FloorPoint(1.5, 6),
        FloorPoint(1, 6),
        BeamDirection.east,
        bit: OpticalBit.zero,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(7, 1.5),
        BeamDirection.south,
        requiredBit: OpticalBit.zero,
      ),
    ],
    goal: {0},
    initial: [Optic('M1', OpticKind.mirror, FloorPoint(7, 4.5), turned: true)],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  objective: 'Deliver a zero to the lit matcher.',
  goal: 'The matcher needs [0]. Plain light reads No data.',
  hints: const [
    'Compare the two beams above the matcher.',
    'Light without a bit cannot match [0].',
    'Move the mirror straight up to the beam carrying [0].',
  ],
);

final bitsSendAgain = _level(
  3,
  'bits.send-again-powered',
  'A',
  EndlessRole.twist,
  const OpticalLevel(
    title: 'Send Again',
    laser: FloorPoint(3.5, 1.5),
    laserFoot: FloorPoint(3.5, 1),
    direction: BeamDirection.north,
    laserBit: OpticalBit.zero,
    additionalSources: [
      OpticalSource(
        'Power',
        FloorPoint(8.5, 6),
        FloorPoint(9, 6),
        BeamDirection.west,
      ),
    ],
    register: OpticalRegister(
      input: 0,
      powerInput: 1,
      output: OpticalSource(
        'Register',
        FloorPoint(5.55, 4.5),
        FloorPoint(5, 4.5),
        BeamDirection.east,
      ),
    ),
    receivers: [
      OpticalReceiver('Register', FloorPoint(4.65, 4.5), BeamDirection.east),
      OpticalReceiver('Power', FloorPoint(5, 5.15), BeamDirection.south),
      OpticalReceiver(
        'Remote matcher',
        FloorPoint(8.5, 4.5),
        BeamDirection.east,
        requiredBit: OpticalBit.zero,
      ),
    ],
    goal: {2},
    dark: {0},
    initial: [
      Optic('M1', OpticKind.mirror, FloorPoint(3.5, 4.5), fixed: true),
      Optic(
        'M2',
        OpticKind.mirror,
        FloorPoint(5, 6),
        turned: true,
        fixed: true,
      ),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 0,
  objective: 'Send a saved zero.',
  goal:
      'The remote matcher needs [0] while the register’s data input is quiet.',
  notes: const [
    'A powered register stores incoming bits automatically. Tap the register to send its saved bit.',
  ],
  hints: const [
    'Find the power jack at the top of the register.',
    'Once powered, the register saves the arriving bit. Cutting the data beam leaves the saved bit in place.',
    'Turn the upper mirror to power the register. Then turn the other mirror away and tap the register.',
  ],
);

final bitsCopyLight = _level(
  4,
  'bits.copy-light',
  'A',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Copy Light',
    laser: FloorPoint(1.5, 2),
    laserFoot: FloorPoint(1, 2),
    direction: BeamDirection.east,
    laserBit: OpticalBit.zero,
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.5, 2),
        BeamDirection.east,
        requiredPower: 50,
        requiredBit: OpticalBit.zero,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.5, 5),
        BeamDirection.east,
        requiredPower: 50,
        requiredBit: OpticalBit.zero,
      ),
    ],
    goal: {0, 1},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 1)),
      Optic('M1', OpticKind.mirror, FloorPoint(6, 5)),
    ],
    blocks: [math.Rectangle<double>(5.25, 3, .5, 1.55)],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Copy the bit to both matchers.',
  goal: 'Each matcher needs [0] at 50 u.',
  hints: const [
    'The near matcher is already on the straight path.',
    'A splitter halves the power. Each half still carries the whole bit.',
    'Split before the baffle, then turn the upper copy toward the far matcher.',
  ],
);

final bitsSameBitTwice = _level(
  5,
  'bits.same-bit-twice',
  'B',
  EndlessRole.intro,
  const OpticalLevel(
    title: 'Same Bit Twice',
    laser: FloorPoint(1.5, 5),
    laserFoot: FloorPoint(1, 5),
    direction: BeamDirection.east,
    laserPower: 50,
    laserBit: OpticalBit.one,
    additionalSources: [
      OpticalSource(
        'Second feed',
        FloorPoint(4, 1.5),
        FloorPoint(4, 1),
        BeamDirection.north,
        bit: OpticalBit.one,
        power: 50,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.5, 4.75),
        BeamDirection.east,
        requiredPower: 100,
        requiredBit: OpticalBit.one,
      ),
    ],
    goal: {0},
    initial: [
      Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(4, 4.5),
        turned: true,
        fixed: true,
      ),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 0,
  objective: 'Bring two agreeing bits to the matcher.',
  goal: 'The matcher needs [1] at 100 u.',
  notes: const [
    'Two matching bits keep one value and add their strength. The matcher fills its circle at 100 u.',
  ],
  hints: const [
    'The first beam already gives the matcher [1] at 50 u.',
    'When both arrivals carry [1], the matcher still reads [1].',
    'Tap the mirror to turn the second beam into the matcher.',
  ],
);

EndlessLevel _level(
  int number,
  String id,
  String section,
  EndlessRole role,
  OpticalLevel board, {
  required int parts,
  required String objective,
  required String goal,
  List<String> notes = const [],
  required List<String> hints,
}) => EndlessLevel(
  group: EndlessGroup.bits,
  number: number,
  title: board.title,
  section: section,
  role: role,
  teachingBoard: number == 3,
  par: (measure: ParMeasure.parts, target: parts),
  lesson: OpticalLesson(
    id,
    board,
    objective: objective,
    goal: goal,
    notes: notes,
    hints: hints,
  ),
);

final bitsGroup = List<EndlessLevel>.unmodifiable([
  bitsOneBit,
  bitsLitBlank,
  bitsSendAgain,
  bitsCopyLight,
  bitsSameBitTwice,
]);
