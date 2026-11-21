part of 'bits_group.dart';

OpticalRegister _registerAt(
  double x,
  double y, {
  int input = 0,
  int width = 1,
  OpticalPayload? stored,
}) => OpticalRegister(
  input: input,
  powerInput: input + 1,
  output: OpticalSource(
    'Register',
    FloorPoint(x + .54, y),
    FloorPoint(x, y),
    BeamDirection.east,
  ),
  width: width,
  initialValue: stored,
);

List<OpticalReceiver> _registerInlets(OpticalRegister register) {
  final center = register.output.foot;
  return [
    OpticalReceiver(
      'Register',
      FloorPoint(center.x - .36, center.y),
      BeamDirection.east,
    ),
    OpticalReceiver(
      'Power',
      FloorPoint(center.x, center.y + .54),
      BeamDirection.south,
    ),
  ];
}

OpticalSelector _selectorAt(int input, double x, double a, double b) {
  final low = math.min(a, b);
  final high = math.max(a, b);
  return OpticalSelector(
    input: input,
    a: OpticalSource(
      'Route A',
      FloorPoint(x + 1.12, a),
      FloorPoint(x + 1.12, a),
      BeamDirection.east,
    ),
    b: OpticalSource(
      'Route B',
      FloorPoint(x + 1.12, b),
      FloorPoint(x + 1.12, b),
      BeamDirection.east,
    ),
    body: math.Rectangle<double>(x, low - .36, 1.1, high - low + .72),
  );
}

OpticalReceiver _selectorInlet(OpticalSelector selector) => OpticalReceiver(
  'Optical selector',
  FloorPoint(
    selector.body.left - .03,
    (selector.a.position.y + selector.b.position.y) / 2,
  ),
  BeamDirection.east,
);

OpticalLevel _twoStops(
  String title,
  OpticalReceiver targetA,
  List<Optic> mirrors,
) {
  final register = _registerAt(3.5, 3.5, stored: _zero);
  final selector = _selectorAt(2, 5.65, 4.5, 2.5);
  return OpticalLevel(
    title: title,
    laser: const FloorPoint(.9, 1.2),
    laserFoot: const FloorPoint(1.3, 1.2),
    direction: BeamDirection.west,
    laserPower: 0,
    register: register,
    selector: selector,
    receivers: [
      ..._registerInlets(register),
      _selectorInlet(selector),
      targetA,
      const OpticalReceiver(
        'Lower desk',
        FloorPoint(8.9, 2.5),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    goal: const {},
    dark: const {0},
    sendSteps: const [
      (routeB: false, accept: {3}, quiet: {4}),
      (routeB: true, accept: {4}, quiet: {3}),
    ],
    initial: mirrors,
    floor: _floor,
    tileSize: 1,
  );
}

final bitsSameBitStops = _level(
  28,
  'bits.same-bit-two-stops',
  'I',
  EndlessRole.intro,
  _twoStops(
    'Same Bit, Two Stops',
    const OpticalReceiver(
      'Upper desk',
      FloorPoint(8.9, 4.5),
      BeamDirection.east,
      requiredPayload: _zero,
    ),
    const [],
  ),
  parts: 0,
  objective: 'Send the same saved zero to two desks.',
  goal: 'Send [0] to A first, then to B. The other desk stays quiet on each send.',
  notes: const [
    'Tap the register to send on A. Tap the selector to choose B, then tap the same register again. State shows the accepted sends.',
  ],
  hints: const [
    'The register already has a zero saved.',
    'The selector sets the destination for the next send.',
    'Send from the register with A selected. Switch to B and send again.',
  ],
);

final bitsSendToOne = _level(
  29,
  'bits.send-to-one',
  'I',
  EndlessRole.twist,
  _twoStops(
    'Send to One',
    const OpticalReceiver(
      'Upper desk',
      FloorPoint(7.5, 5.5),
      BeamDirection.west,
      requiredPayload: _zero,
    ),
    const [
      Optic('M1', OpticKind.mirror, FloorPoint(9.5, 4.5), inTray: true),
      Optic(
        'M2',
        OpticKind.mirror,
        FloorPoint(9.5, 5.5),
        turned: true,
        inTray: true,
      ),
    ],
  ),
  parts: 2,
  objective: 'Send to one desk at a time.',
  goal: 'Set up both routes, then send to A and B in order. The other desk stays quiet.',
  hints: const [
    'The upper desk faces away from its beam.',
    'Take A past the desk and turn the beam back into its opening.',
    'Place two mirrors at the far right, then send on A and on B without moving them.',
  ],
);

final bitsTwoSaved = _level(
  30,
  'bits.two-saved-copies',
  'I',
  EndlessRole.review,
  _twoRegisters(),
  parts: 0,
  objective: 'Send from two independent registers.',
  goal: 'Store a zero in each register. Clear both data inputs, then tap either register to send both copies.',
  hints: const [
    'The power feeds are already connected. Each register needs its own zero.',
    'Split the zero and turn its upper copy into the second register.',
    'Once both values are stored, return the first mirror to the tray and send. Stow the other routing parts for par.',
  ],
);

OpticalLevel _twoRegisters() {
  final lower = _registerAt(6, 2.5);
  final upper = _registerAt(8, 5.5, input: 2);
  return OpticalLevel(
    title: 'Two Saved Copies',
    laser: const FloorPoint(2.5, 1.2),
    laserFoot: const FloorPoint(2.5, .7),
    direction: BeamDirection.north,
    laserPayload: _zero,
    editableBit: true,
    additionalSources: const [
      OpticalSource(
        'Lower power',
        FloorPoint(6, 4.2),
        FloorPoint(6, 4.7),
        BeamDirection.south,
      ),
      OpticalSource(
        'Upper power',
        FloorPoint(8, 6.65),
        FloorPoint(8, 6.9),
        BeamDirection.south,
      ),
    ],
    register: lower,
    additionalRegisters: [upper],
    receivers: [
      ..._registerInlets(lower),
      ..._registerInlets(upper),
      const OpticalReceiver(
        'Lower desk',
        FloorPoint(8.75, 2.5),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
      const OpticalReceiver(
        'Upper desk',
        FloorPoint(9.35, 5.5),
        BeamDirection.east,
        requiredPayload: _zero,
      ),
    ],
    goal: const {4, 5},
    dark: const {0, 2},
    requiresSend: true,
    blocks: const [math.Rectangle<double>(4.3, 3.03, .44, 1.95)],
    initial: const [
      Optic('M1', OpticKind.mirror, FloorPoint(2.5, 2.5)),
      Optic('S1', OpticKind.splitter, FloorPoint(3.5, 2.5), inTray: true),
      Optic('M2', OpticKind.mirror, FloorPoint(3.5, 5.5), inTray: true),
    ],
    floor: _floor,
    tileSize: 1,
  );
}

final bitsThreeDesks = _level(
  31,
  'bits.three-desks',
  'I',
  EndlessRole.capstone,
  _threeDesks(),
  parts: 2,
  objective: 'Send one saved word to three desks.',
  goal: 'Store [0 1 0 0], then cut capture power and change the live word to [0 0 1 0]. Send to the local desk on A, then both remote desks on B.',
  notes: const [
    'Set up the remote route before sending. Tap the word source to switch the live word. The stored word changes only while capture power is on.',
  ],
  hints: const [
    'Power the register long enough to store the first word. Read the stored value in State.',
    'Turn power off before changing the source. Use a repeater on B to send two 40 u copies.',
    'Stow the power mirror after capture. Place the repeater on the B beam and turn its upper copy over the baffle. Change the live word, then send A followed by B.',
  ],
);

OpticalLevel _threeDesks() {
  final register = _registerAt(4, 3.5, width: 4);
  final selector = _selectorAt(2, 5.5, 2.5, 4.5);
  return OpticalLevel(
    title: 'Three Desks',
    laser: const FloorPoint(1.2, 3.5),
    laserFoot: const FloorPoint(.7, 3.5),
    direction: BeamDirection.east,
    laserPayload: _auditWord,
    alternateWord: const OpticalWord(2),
    additionalSources: const [
      OpticalSource(
        'Power',
        FloorPoint(1.7, 6),
        FloorPoint(1.2, 6),
        BeamDirection.east,
      ),
    ],
    register: register,
    selector: selector,
    receivers: [
      ..._registerInlets(register),
      _selectorInlet(selector),
      const OpticalReceiver(
        'Local desk',
        FloorPoint(9.1, 2.5),
        BeamDirection.east,
        requiredPayload: _auditWord,
      ),
      const OpticalReceiver(
        'Remote desk',
        FloorPoint(9.1, 4.5),
        BeamDirection.east,
        requiredPayload: _auditWord,
        minimumPower: 35,
      ),
      const OpticalReceiver(
        'Upper desk',
        FloorPoint(9.1, 5.5),
        BeamDirection.east,
        requiredPayload: _auditWord,
        minimumPower: 35,
      ),
    ],
    goal: const {},
    sendWithoutPower: true,
    liveInputOnSend: const OpticalWord(2),
    sendSteps: const [
      (routeB: false, accept: {3}, quiet: {4, 5}),
      (routeB: true, accept: {4, 5}, quiet: {3}),
    ],
    initial: const [
      Optic('M1', OpticKind.mirror, FloorPoint(4, 6)),
      Optic('R1', OpticKind.repeater, FloorPoint(7.5, 4.5), inTray: true),
      Optic('M2', OpticKind.mirror, FloorPoint(7.5, 5.5), inTray: true),
    ],
    blocks: const [math.Rectangle<double>(8.3, 4.93, .57, .2)],
    floor: _floor,
    tileSize: 1,
  );
}

final _sendBoards = [
  bitsSameBitStops,
  bitsSendToOne,
  bitsTwoSaved,
  bitsThreeDesks,
];
