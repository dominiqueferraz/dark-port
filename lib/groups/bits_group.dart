import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart';
import '../optical_data.dart';
import '../tutorial.dart';

part 'bits_invert.dart';
part 'bits_repeat.dart';
part 'bits_logic.dart';
part 'bits_send.dart';
part 'bits_practice.dart';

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
    laserPayload: OpticalBit.one,
    editableBit: true,
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8, 3.5),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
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
    'A black dot is [0] at 0 V. A white dot is [1] at 5 V. Tap the laser to send 0 V. The matcher fills when [0] arrives.',
  ],
  hints: const [
    'Compare the laser’s bit with the matcher’s target.',
    'A lit beam can carry a black [0] or a white [1].',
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
        payload: OpticalBit.zero,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(7, 1.5),
        BeamDirection.south,
        requiredPayload: OpticalBit.zero,
      ),
    ],
    goal: {0},
    initial: [Optic('M1', OpticKind.mirror, FloorPoint(7, 4.5), turned: true)],
    mounts: {
      'M1': [(position: FloorPoint(7, 4.5), intersection: true)],
    },
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  objective: 'Deliver a zero to the lit matcher.',
  goal: 'The matcher needs [0]. Plain light reads No data.',
  hints: const [
    'Compare the two beams above the matcher.',
    'Light without a bit cannot match [0].',
    'Place the mirror on the beam carrying [0] and turn it into the matcher.',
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
    laserPayload: OpticalBit.zero,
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
        requiredPayload: OpticalBit.zero,
      ),
    ],
    goal: {2},
    dark: {0},
    initial: [
      Optic('M1', OpticKind.mirror, FloorPoint(3.5, 4.5)),
      Optic('M2', OpticKind.mirror, FloorPoint(5, 6), turned: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 0,
  hasParChallenge: true,
  fixtureRevision: 2,
  objective: 'Send a saved zero.',
  goal:
      'The remote matcher needs [0] while the register’s data input is quiet.',
  notes: const [
    'A powered register stores incoming bits automatically. Tap the register to send its saved bit.',
  ],
  hints: const [
    'Find the power jack at the top of the register.',
    'Once powered, the register saves the arriving bit. Cutting the data beam leaves the saved bit in place.',
    'Place a mirror above the power jack and turn it to feed the register. Once the bit is stored, stop the data beam with the other mirror. Return both mirrors to the tray for zero active Parts, then tap the register.',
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
    laserPayload: OpticalBit.zero,
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.5, 2),
        BeamDirection.east,
        requiredPower: 50,
        requiredPayload: OpticalBit.zero,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.5, 5),
        BeamDirection.east,
        requiredPower: 50,
        requiredPayload: OpticalBit.zero,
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
    laserPayload: OpticalBit.one,
    additionalSources: [
      OpticalSource(
        'Second feed',
        FloorPoint(4, 1.5),
        FloorPoint(4, 1),
        BeamDirection.north,
        payload: OpticalBit.one,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.5, 4.75),
        BeamDirection.east,
        requiredPower: 200,
        requiredPayload: OpticalBit.one,
      ),
    ],
    goal: {0},
    initial: [Optic('M1', OpticKind.mirror, FloorPoint(4, 4.5), turned: true)],
    // Both incoming lanes need to fit one aperture. Keep the intermediate
    // starting point available alongside the regular grid.
    mounts: {
      'M1': [(position: FloorPoint(4, 4.5), intersection: true)],
    },
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  fixtureRevision: 2,
  objective: 'Bring two agreeing bits to the matcher.',
  goal: 'The matcher needs [1] at 200 u.',
  notes: const [
    'Two matching bits keep one value and add their strength. The matcher fills its circle at 200 u.',
  ],
  hints: const [
    'The first beam already gives the matcher [1] at 100 u.',
    'When both arrivals carry [1], the matcher still reads [1].',
    'Place and turn the mirror to bring the second beam into the matcher.',
  ],
);

final bitsConflictingLight = _level(
  6,
  'bits.conflicting-light',
  'B',
  EndlessRole.twist,
  const OpticalLevel(
    title: 'Conflicting Light',
    laser: FloorPoint(1.5, 5),
    laserFoot: FloorPoint(1, 5),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.zero,
    additionalSources: [
      OpticalSource(
        'One feed',
        FloorPoint(3.5, 1.5),
        FloorPoint(3.5, 1),
        BeamDirection.north,
        payload: OpticalBit.one,
      ),
      OpticalSource(
        'Plain light',
        FloorPoint(6.5, 1.5),
        FloorPoint(6.5, 1),
        BeamDirection.north,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.5, 4.75),
        BeamDirection.east,
        requiredPower: 200,
        requiredPayload: OpticalBit.zero,
      ),
    ],
    goal: {0},
    initial: [Optic('M1', OpticKind.mirror, FloorPoint(3.5, 4.5))],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  objective: 'Clear the bit conflict.',
  goal: 'The matcher needs [0] at 200 u.',
  hints: const [
    'The matcher needs 200 u carrying [0]. Check the bit on each source.',
    'Plain light can raise the strength while leaving the zero intact.',
    'Turn the plain beam into the matcher so it adds to the direct zero.',
  ],
);

final bitsSharedSupply = _level(
  7,
  'bits.shared-supply',
  'B',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Shared Supply',
    laser: FloorPoint(1.5, 3),
    laserFoot: FloorPoint(1, 3),
    direction: BeamDirection.east,
    additionalSources: [
      OpticalSource(
        'Zero feed',
        FloorPoint(1.5, 3.5),
        FloorPoint(1, 3.5),
        BeamDirection.east,
        payload: OpticalBit.zero,
      ),
      OpticalSource(
        'One feed',
        FloorPoint(5.5, 1.5),
        FloorPoint(5.5, 1),
        BeamDirection.north,
        payload: OpticalBit.one,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Zero matcher',
        FloorPoint(8.5, 3.25),
        BeamDirection.east,
        requiredPower: 150,
        requiredPayload: OpticalBit.zero,
      ),
      OpticalReceiver(
        'One matcher',
        FloorPoint(5.25, 6),
        BeamDirection.north,
        requiredPower: 150,
        requiredPayload: OpticalBit.one,
      ),
    ],
    goal: {0, 1},
    initial: [Optic('S1', OpticKind.splitter, FloorPoint(3, 3), turned: true)],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 1,
  objective: 'Give both bits enough light.',
  goal: 'Deliver [0] and [1] to their matchers at 150 u each.',
  hints: const [
    'The two bit feeds already reach their own matchers.',
    'Each matcher needs one 50 u share of the plain beam.',
    'Move the splitter below the upper matcher, then turn its branch upward.',
  ],
);

const _wordHousing = math.Rectangle<double>(8.76, 1.74, .8, 4.52);

OpticalLevel _wordBoard(
  String title,
  OpticalWord target,
  List<Optic> parts, {
  List<math.Rectangle<double>> blocks = const [],
}) => OpticalLevel(
  title: title,
  laser: const FloorPoint(1.2, 2),
  laserFoot: const FloorPoint(.7, 2),
  direction: BeamDirection.east,
  laserPayload: OpticalBit.zero,
  receivers: const [
    OpticalReceiver('b3', FloorPoint(8.72, 6), BeamDirection.east),
    OpticalReceiver('b2', FloorPoint(8.72, 5), BeamDirection.east),
    OpticalReceiver('b1', FloorPoint(8.72, 4), BeamDirection.east),
    OpticalReceiver('b0', FloorPoint(8.72, 2), BeamDirection.east),
  ],
  goal: const {},
  initial: parts,
  blocks: blocks,
  wordMatcher: OpticalWordMatcher(
    lanes: (0, 1, 2, 3),
    target: target,
    body: _wordHousing,
  ),
  floor: _floor,
  tileSize: 1,
);

final bitsOnlyOne = _level(
  19,
  'bits.only-one',
  'E',
  EndlessRole.intro,
  _wordBoard('Only One', const OpticalWord(2), const [
    Optic('S1', OpticKind.splitter, FloorPoint(3, 2)),
    Optic('S2', OpticKind.splitter, FloorPoint(3, 4)),
    Optic('S3', OpticKind.splitter, FloorPoint(5, 5), inTray: true),
    Optic('M1', OpticKind.mirror, FloorPoint(3, 6)),
    Optic('I1', OpticKind.inverter, FloorPoint(2, 2)),
  ]),
  parts: 5,
  fixtureRevision: 2,
  objective: 'Make exactly one bit a one.',
  goal: 'Build [0 0 1 0] at the word matcher.',
  notes: const [
    'Drag the splitter onto the grid. Return loose parts to the tray to take them off the board. Tap the tray header to open or collapse it.',
    'The matcher reads its four inputs from top to bottom. When a bit changes, its lane briefly highlights.',
  ],
  hints: const [
    'Trace the arrivals back to the laser. What changes them all into ones?',
    'Make a copy for the empty lane. Look for a separate path that feeds just the bit that needs to change.',
    'Split the upward path at the height of b2. Move the inverter onto the horizontal b1 branch.',
  ],
);

final bitsTwoForOne = _level(
  20,
  'bits.two-for-one',
  'E',
  EndlessRole.twist,
  _wordBoard('Two for One', const OpticalWord(12), const [
    Optic('S1', OpticKind.splitter, FloorPoint(4, 2)),
    Optic('S2', OpticKind.splitter, FloorPoint(7, 2)),
    Optic('S3', OpticKind.splitter, FloorPoint(4, 5)),
    Optic('M1', OpticKind.mirror, FloorPoint(4, 6), inTray: true),
    Optic('M2', OpticKind.mirror, FloorPoint(7, 4), inTray: true),
    Optic('I1', OpticKind.inverter, FloorPoint(6, 5), inTray: true),
  ]),
  parts: 6,
  fixtureRevision: 2,
  objective: 'Make two ones with one inverter.',
  goal: 'Build [1 1 0 0] at the word matcher.',
  hints: const [
    'Use the mirrors to turn the remaining beams into the matcher. Which two lanes need the same change?',
    'Those two bits share one path before their last split.',
    'Move the inverter onto the upward branch between the two left splitters. Tap it to open the vertical path.',
  ],
);

final bitsAlternating = _level(
  21,
  'bits.alternating',
  'E',
  EndlessRole.review,
  _wordBoard(
    'Alternating Bits',
    const OpticalWord(5),
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(3, 2)),
      Optic('S2', OpticKind.splitter, FloorPoint(3, 4), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(3, 6), inTray: true),
      Optic('M2', OpticKind.mirror, FloorPoint(7, 5), inTray: true),
      Optic('S3', OpticKind.splitter, FloorPoint(5, 2), inTray: true),
      Optic('I1', OpticKind.inverter, FloorPoint(2, 2), inTray: true),
    ],
    blocks: const [math.Rectangle<double>(4.65, 4.55, 1.5, .32)],
  ),
  parts: 6,
  fixtureRevision: 2,
  objective: 'Make alternating bits from one zero.',
  goal: 'Build [0 1 0 1] at the word matcher.',
  hints: const [
    'Send the turned branch to the two lanes that need zeros.',
    'The straight branch can supply both ones if its copy goes up beyond the baffle.',
    'Line up the right-hand splitter and mirror beyond the baffle. Put the inverter between the two splitters on the laser’s beam.',
  ],
);

final bitsBranchOut = _level(
  9,
  'bits.branch-out',
  'C',
  EndlessRole.intro,
  const OpticalLevel(
    title: 'Branch Out',
    laser: FloorPoint(1.2, 2),
    laserFoot: FloorPoint(.7, 2),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.one,
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.8, 2),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.8, 4),
        BeamDirection.east,
        requiredPayload: OpticalBit.one,
        requiredPower: 25,
      ),
      OpticalReceiver(
        'Upper matcher',
        FloorPoint(4, 6),
        BeamDirection.north,
        requiredPayload: OpticalBit.one,
        requiredPower: 25,
      ),
    ],
    goal: {0, 1, 2},
    initial: [
      Optic('S1', OpticKind.splitter, FloorPoint(4, 2)),
      Optic('S2', OpticKind.splitter, FloorPoint(4, 4), turned: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Make three copies from one bit.',
  goal: 'Deliver [1] to all three matchers at their marked strengths.',
  notes: const [
    'Each line carries one bit. One splitter makes two copies, one per outlet. A second splitter can copy just one of those branches.',
  ],
  hints: const [
    'Trace the paths to the three matchers. Keep the direct path to the lower matcher open.',
    'The upper splitter copies the first branch again.',
    'Place the upper splitter so its extra copy goes right.',
  ],
);

final bitsWrongLane = _level(
  10,
  'bits.wrong-lane',
  'C',
  EndlessRole.twist,
  const OpticalLevel(
    title: 'Wrong Lane',
    laser: FloorPoint(1.2, 3),
    laserFoot: FloorPoint(.7, 3),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.one,
    additionalSources: [
      OpticalSource(
        'Zero feed',
        FloorPoint(1.2, 5),
        FloorPoint(.7, 5),
        BeamDirection.east,
        payload: OpticalBit.zero,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Near matcher',
        FloorPoint(8.8, 3),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
        requiredPower: 50,
      ),
      OpticalReceiver(
        'Far matcher',
        FloorPoint(8.8, 5),
        BeamDirection.east,
        requiredPayload: OpticalBit.zero,
        requiredPower: 50,
      ),
    ],
    goal: {0, 1},
    initial: [
      Optic(
        'S1',
        OpticKind.splitter,
        FloorPoint(4, 5),
        turned: true,
        inTray: true,
      ),
      Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(4, 3),
        turned: true,
        inTray: true,
      ),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 2,
  objective: 'Replace the bit on the lower lane.',
  goal: 'Deliver [0] at 50 u to both matchers.',
  hints: const [
    'The lower lane carries a one at 100 u. The matcher needs a zero at 50 u.',
    'Keep one copy of the upper zero and turn the other toward the lower lane.',
    'Split the upper beam and put the mirror at the crossing with the lower beam.',
  ],
);

final bitsAuditPair = _level(
  11,
  'bits.audit-pair-lanes',
  'C',
  EndlessRole.review,
  const OpticalLevel(
    title: 'Audit Pair',
    laser: FloorPoint(4.42, 4),
    laserFoot: FloorPoint(3.92, 4),
    direction: BeamDirection.east,
    laserPayload: OpticalBit.one,
    additionalSources: [
      OpticalSource(
        'Zero feed',
        FloorPoint(4.42, 3),
        FloorPoint(3.92, 3),
        BeamDirection.east,
        payload: OpticalBit.zero,
      ),
    ],
    receivers: [
      OpticalReceiver(
        'Upper audit matcher',
        FloorPoint(6, 6.15),
        BeamDirection.north,
        requiredPayload: OpticalBit.one,
        requiredPower: 100,
      ),
      OpticalReceiver(
        'Lower audit matcher',
        FloorPoint(6, 1.1),
        BeamDirection.south,
        requiredPayload: OpticalBit.zero,
        requiredPower: 100,
      ),
    ],
    goal: {0, 1},
    blocks: [
      math.Rectangle<double>(3.1, 2.55, .65, 1.93),
      math.Rectangle<double>(5.52, 2.61, .25, .24),
    ],
    initial: [
      Optic('M1', OpticKind.mirror, FloorPoint(8, 3)),
      Optic('M2', OpticKind.mirror, FloorPoint(8, 4), turned: true),
      Optic('M3', OpticKind.mirror, FloorPoint(6, 4), turned: true),
    ],
    floor: _floor,
    tileSize: 1,
  ),
  parts: 3,
  objective: 'Send two audit bits to their matchers.',
  goal: 'Deliver [1] above and [0] below at 100 u each.',
  hints: const [
    'Trace the direct one and find a way to return the zero along the same row.',
    'The two beams arrive from opposite directions. Both faces of the mirror turn light.',
    'Place and turn the middle mirror to send the one up and the returning zero down.',
  ],
);

EndlessLevel _level(
  int number,
  String id,
  String section,
  EndlessRole role,
  OpticalLevel board, {
  required int parts,
  bool hasParChallenge = false,
  int fixtureRevision = 1,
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
  fixtureRevision: fixtureRevision,
  par: (measure: ParMeasure.parts, target: parts),
  hasParChallenge: hasParChallenge,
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
  bitsConflictingLight,
  bitsSharedSupply,
  bitsBrownout,
  bitsBranchOut,
  bitsWrongLane,
  bitsAuditPair,
  bitsMirrorRegister,
  bitsInverter,
  bitsBeforeOrAfter,
  bitsQuietInput,
  bitsLiveCopy,
  bitsAuditRegister,
  bitsLiveHandoff,
  bitsOnlyOne,
  bitsTwoForOne,
  bitsAlternating,
  bitsCompactCopy,
  bitsPoweredCopy,
  bitsTwoCopies,
  bitsBoostOne,
  bitsAroundBothSides,
  bitsDarkAudit,
  bitsBothOnes,
  bitsDarkIsMissing,
  bitsSharedPermit,
  bitsExactlyOne,
  bitsCompareCopies,
  bitsChangeDetector,
  bitsEitherInput,
  bitsSameBitStops,
  bitsSendToOne,
  bitsTwoSaved,
  bitsThreeDesks,
]);
