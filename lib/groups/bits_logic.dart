part of 'bits_group.dart';

const _zero = OpticalBit.zero;
const _one = OpticalBit.one;
const _bitValues = [_zero, _one];

OpticalGate _eastGate(OpticalLogic logic, double x, double y, {int a = 0}) =>
    OpticalGate(
      logic,
      a: a,
      b: a + 1,
      body: math.Rectangle<double>(x, y - .85, 1.5, 1.7),
      output: OpticalSource(
        logic.label,
        FloorPoint(x + 1.53, y),
        FloorPoint(x + 1.53, y),
        BeamDirection.east,
      ),
    );

List<OpticalReceiver> _gateInputs(OpticalGate gate) => [
  OpticalReceiver(
    'Gate inlet',
    FloorPoint(gate.body.left - .03, gate.output.position.y + .5),
    BeamDirection.east,
  ),
  OpticalReceiver(
    'Gate inlet',
    FloorPoint(gate.body.left - .03, gate.output.position.y - .5),
    BeamDirection.east,
  ),
];

OpticalLevel _logicBoard(
  String title,
  OpticalBit first,
  double row,
  List<OpticalSource> sources,
  List<OpticalGate> gates,
  List<OpticalReceiver> targets,
  List<Optic> parts, {
  List<OpticalCase> cases = const [],
  List<math.Rectangle<double>> blocks = const [],
}) => OpticalLevel(
  title: title,
  laser: FloorPoint(1.2, row),
  laserFoot: FloorPoint(.7, row),
  direction: BeamDirection.east,
  laserPayload: first,
  additionalSources: sources,
  gates: gates,
  receivers: [for (final gate in gates) ..._gateInputs(gate), ...targets],
  goal: {
    for (var index = 0; index < targets.length; index++)
      gates.length * 2 + index,
  },
  initial: parts,
  cases: cases,
  blocks: blocks,
  floor: _floor,
  tileSize: 1,
);

final bitsBothOnes = _level(
  22,
  'bits.both-ones',
  'G',
  EndlessRole.intro,
  _logicBoard(
    'Both Ones',
    _one,
    3.5,
    const [
      OpticalSource(
        'Second bit',
        FloorPoint(3.5, 1.2),
        FloorPoint(3.5, .7),
        BeamDirection.north,
        payload: _one,
      ),
    ],
    [_eastGate(OpticalLogic.and, 5, 3)],
    const [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.8, 3),
        BeamDirection.east,
        requiredPayload: _one,
      ),
    ],
    const [Optic('M1', OpticKind.mirror, FloorPoint(3.5, 2.5), inTray: true)],
  ),
  parts: 1,
  objective: 'Give AND two ones.',
  goal: 'Deliver [1] from the AND gate.',
  notes: const [
    'AND needs a lit bit at both inputs. Its output is [1] only when both inputs read [1].',
  ],
  hints: const [
    'Input A already reads [1]. Input B is quiet.',
    'Turn the second [1] toward the lower opening.',
    'Place the mirror where the vertical beam crosses the row of input B.',
  ],
);

final bitsDarkIsMissing = _level(
  23,
  'bits.dark-is-missing',
  'G',
  EndlessRole.twist,
  _logicBoard(
    'Dark Is Missing',
    _zero,
    3.5,
    const [
      OpticalSource(
        'Second bit',
        FloorPoint(3.5, 1.2),
        FloorPoint(3.5, .7),
        BeamDirection.north,
        payload: _one,
      ),
    ],
    [_eastGate(OpticalLogic.and, 5.5, 3)],
    const [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.8, 3),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    const [Optic('M1', OpticKind.mirror, FloorPoint(3.5, 3.5))],
  ),
  parts: 1,
  objective: 'Deliver a zero from AND.',
  goal: 'Both inputs need a bit before AND can deliver [0].',
  hints: const [
    'Check which opening the second beam reaches.',
    'An empty input leaves AND quiet, even with a zero at the other input.',
    'Move the mirror down to the row of input B. Keep input A on its own row.',
  ],
);

final bitsSharedPermit = _level(
  24,
  'bits.shared-permit',
  'G',
  EndlessRole.review,
  _logicBoard(
    'Shared Permit',
    _one,
    2.5,
    const [
      OpticalSource(
        'Lower request',
        FloorPoint(1.2, 1.5),
        FloorPoint(.7, 1.5),
        BeamDirection.east,
        payload: _one,
      ),
      OpticalSource(
        'Upper request',
        FloorPoint(5.4, 4.5),
        FloorPoint(4.9, 4.5),
        BeamDirection.east,
        payload: _one,
      ),
    ],
    [
      _eastGate(OpticalLogic.and, 5.1, 2),
      _eastGate(OpticalLogic.and, 6.65, 5, a: 2),
    ],
    const [
      OpticalReceiver(
        'Lower matcher',
        FloorPoint(8.8, 2),
        BeamDirection.east,
        requiredPayload: _one,
      ),
      OpticalReceiver(
        'Upper matcher',
        FloorPoint(9.2, 5),
        BeamDirection.east,
        requiredPayload: _one,
      ),
    ],
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(3.5, 2.5), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(3.5, 5.5), inTray: true),
    ],
    blocks: const [math.Rectangle<double>(4.15, 3.1, .42, 1.95)],
    cases: [
      for (final permit in _bitValues)
        for (final lower in _bitValues)
          for (final upper in _bitValues)
            (
              sources: {0: permit, 1: lower, 2: upper},
              receivers: {
                4: permit == _one ? lower : _zero,
                5: permit == _one ? upper : _zero,
              },
            ),
    ],
  ),
  parts: 2,
  objective: 'Share one permit between two gates.',
  goal: 'Each AND needs its own request and a copy of the permit. Pass every input case on one layout.',
  hints: const [
    'Both request beams already reach B.',
    'The straight permit copy can reach the lower gate. Turn the other copy around the baffle.',
    'Put the splitter on the permit beam and place a mirror above it on the upper A row.',
  ],
);

final bitsExactlyOne = _level(
  25,
  'bits.exactly-one',
  'H',
  EndlessRole.intro,
  _logicBoard(
    'Exactly One',
    _one,
    4.5,
    const [
      OpticalSource(
        'Reference bit',
        FloorPoint(3.5, 6.4),
        FloorPoint(3.5, 6.8),
        BeamDirection.south,
        payload: _zero,
      ),
    ],
    [_eastGate(OpticalLogic.xor, 5.5, 4)],
    const [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.9, 4),
        BeamDirection.east,
        requiredPayload: _one,
      ),
    ],
    const [
      Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(3.5, 3.5),
        turned: true,
        inTray: true,
      ),
    ],
  ),
  parts: 1,
  objective: 'Compare two different bits.',
  goal: 'Deliver [1] from the XOR gate.',
  notes: const [
    'XOR needs a valid bit at each input. Different bits give [1]. Matching bits give a lit [0].',
  ],
  hints: const [
    'Input A already reads [1]. Find the reference zero.',
    'Let the reference beam cross the first beam before turning it.',
    'Put the mirror where the descending beam crosses the row of input B.',
  ],
);

final bitsCompareCopies = _level(
  26,
  'bits.compare-copies',
  'H',
  EndlessRole.twist,
  _logicBoard(
    'Compare Copies',
    _one,
    2.5,
    const [],
    [_eastGate(OpticalLogic.xor, 6, 3)],
    const [
      OpticalReceiver(
        'Matcher',
        FloorPoint(8.8, 3),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(3.5, 2.5), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(3.5, 3.5), inTray: true),
    ],
    blocks: const [math.Rectangle<double>(4.2, 2.91, 1, .18)],
  ),
  parts: 2,
  objective: 'Make XOR compare identical copies.',
  goal: 'Deliver a lit [0] from the two copies of [1].',
  hints: const [
    'One lit input leaves the result quiet.',
    'Send a separate copy to each input. Equal bits produce a zero.',
    'Split on the lower beam and turn the copy right along the upper row.',
  ],
);

final bitsChangeDetector = _level(
  27,
  'bits.change-detector',
  'H',
  EndlessRole.review,
  _logicBoard(
    'Change Detector',
    _one,
    2.5,
    const [
      OpticalSource(
        'Reference bit',
        FloorPoint(1.2, 3.5),
        FloorPoint(.7, 3.5),
        BeamDirection.east,
        payload: _one,
      ),
    ],
    [_eastGate(OpticalLogic.xor, 5.5, 4)],
    const [
      OpticalReceiver(
        'Local monitor',
        FloorPoint(8.8, 2.5),
        BeamDirection.east,
        requiredPayload: _one,
      ),
      OpticalReceiver(
        'Far monitor',
        FloorPoint(8.8, 4),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    const [
      Optic('S1', OpticKind.splitter, FloorPoint(2.5, 2.5), inTray: true),
      Optic('M1', OpticKind.mirror, FloorPoint(2.5, 4.5), inTray: true),
    ],
    cases: [
      for (final live in _bitValues)
        for (final reference in _bitValues)
          (
            sources: {0: live, 1: reference},
            receivers: {2: live, 3: live == reference ? _zero : _one},
          ),
    ],
  ),
  parts: 2,
  objective: 'Compare the live bit with its reference.',
  goal: 'Copy the live bit to the near monitor. Show the difference at the far monitor in all four cases.',
  hints: const [
    'The reference beam already reaches B.',
    'Keep the straight live copy on the lower row. Let the other copy cross the reference before turning.',
    'Split the live beam and place the turn on the upper A row, beyond the crossing.',
  ],
);

final _andBoards = [bitsBothOnes, bitsDarkIsMissing, bitsSharedPermit];
final _xorBoards = [bitsExactlyOne, bitsCompareCopies, bitsChangeDetector];
