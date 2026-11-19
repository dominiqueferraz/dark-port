import 'dart:math' as math;

import 'endless_boards.dart';
import 'optical_bay.dart';
import 'placement_nodes.dart';
import 'signal_board.dart';

const _localSixty = SignalDevice(
  'localLoad',
  'Local load',
  SignalDeviceKind.receiver,
  SignalPoint(3.5, 1.5),
  minimumStrength: 60,
  maximumStrength: 60,
  fixed: true,
);
const _fadingMastMarks = [
  (position: SignalPoint(4.5, 3.5), intersection: false),
  (position: SignalPoint(5.5, 3.5), intersection: false),
];
const _fadingAntenna = SignalDevice(
  'serviceAntenna',
  'Service antenna',
  SignalDeviceKind.antenna,
  SignalPoint(9.5, 3.5),
  minimumStrength: 40,
  fixed: true,
);
const fadingSplitBoard = SignalBoard(
  devices: [
    SignalDevice(
      'feed',
      'Feed',
      SignalDeviceKind.transmitter,
      SignalPoint(.5, 2.5),
      strength: 120,
      fixed: true,
      cableRange: 2,
    ),
    SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(2.5, 2.5),
      splitter: SplitterType.twoWay,
      cableRange: 4,
      fixed: true,
    ),
    _localSixty,
    SignalDevice(
      'broadcaster',
      'Broadcaster',
      SignalDeviceKind.broadcaster,
      SignalPoint(4.5, 3.5),
      radioRange: 6,
      mounts: _fadingMastMarks,
    ),
    _fadingAntenna,
  ],
  goals: [_localSixty, _fadingAntenna],
  size: 10,
  height: 4.5,
  placementNodes: _fadingMastMarks,
  patchLeadStock: 3,
);

final relayShelfBridgeBoard = _relayShelfBridge();

SignalBoard _relayShelfBridge() {
  final old = relayShelfBoard;
  const shift = SignalPoint(3, 0);
  const mirrorMarks = [
    (position: SignalPoint(3.63, 3.5), intersection: false),
    (position: SignalPoint(4.5, 3.5), intersection: false),
  ];
  const feed = SignalDevice(
    'feed',
    'Feed',
    SignalDeviceKind.transmitter,
    SignalPoint(.5, 3.5),
    strength: 60,
    fixed: true,
    cableRange: 1,
  );
  const emitter = SignalDevice(
    'emitter',
    'Cabled light emitter',
    SignalDeviceKind.lightEmitter,
    SignalPoint(2.24, 3.5),
    fixed: true,
  );
  final shifted = [
    for (final part in old.devices.skip(1))
      SignalDevice(
        part.id,
        part.name,
        part.kind,
        part.kind == SignalDeviceKind.relay
            ? const SignalPoint(5, 2.12)
            : part.initialPosition + shift,
        cableRange: part.cableRange,
        radioRange: part.radioRange,
        minimumStrength: part.minimumStrength,
        fixed: part.fixed,
        mounts: [
          for (final node in part.mounts ?? const <PlacementNode>[])
            (position: node.position + shift, intersection: node.intersection),
        ],
      ),
  ];
  return SignalBoard(
    devices: [
      feed,
      emitter,
      SignalDevice(
        'mirror',
        'Mirror',
        SignalDeviceKind.mirror,
        mirrorMarks.last.position,
        mounts: mirrorMarks,
      ),
      const SignalDevice(
        'pickup',
        'Light pickup',
        SignalDeviceKind.lightPickup,
        SignalPoint(3.63, .75),
        lightDirection: BeamDirection.north,
        cableRange: 4,
        fixed: true,
      ),
      ...shifted,
    ],
    goals: [shifted.last],
    size: 14,
    height: 4.5,
    placementNodes: [
      ...mirrorMarks,
      for (final node in old.placementNodes)
        (position: node.position + shift, intersection: node.intersection),
    ],
    patchLeadStock: 2,
    shieldedLeadStock: 1,
    interference: const math.Rectangle(7, .4, .75, .7),
    radioWalls: const [RadioWall(7.5, 0, 4.5)],
    feedthroughs: {
      const SignalPoint(7.5, .75): const {LeadType.shielded},
    },
  );
}

const _quietMastMarks = [
  (position: SignalPoint(1.5, .5), intersection: false),
  (position: SignalPoint(1.5, 1.5), intersection: false),
  (position: SignalPoint(4.5, 2.5), intersection: false),
];
const _quietLoad = SignalDevice(
  'localLoad',
  'Local load',
  SignalDeviceKind.receiver,
  SignalPoint(4.5, 3.5),
  minimumStrength: 60,
  maximumStrength: 60,
  fixed: true,
);
final quietSectorSplitBoard = SignalBoard(
  devices: [
    const SignalDevice(
      'feed',
      'Feed',
      SignalDeviceKind.transmitter,
      SignalPoint(.5, 3),
      strength: 120,
      cableRange: 2,
      fixed: true,
    ),
    const SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(2.5, 2.5),
      splitter: SplitterType.twoWay,
      cableRange: 4,
      fixed: true,
    ),
    const SignalDevice(
      'broadcaster',
      'Broadcaster',
      SignalDeviceKind.broadcaster,
      SignalPoint(1.5, .5),
      radioRange: 5,
      mounts: _quietMastMarks,
    ),
    _quietLoad,
    ...quietSectorBoard.goals,
  ],
  goals: [_quietLoad, ...quietSectorBoard.goals],
  size: 7,
  height: 4.5,
  placementNodes: _quietMastMarks,
  patchLeadStock: 3,
  radioWalls: quietSectorBoard.radioWalls,
);

final twoMastsRoutingBoard = _twoMastsTravel();

SignalBoard _twoMastsTravel() {
  final old = twoMastsBoard;
  const shelves = [
    (position: SignalPoint(8.74, 1.5), intersection: false),
    (position: SignalPoint(8.74, 2.5), intersection: false),
  ];
  return SignalBoard(
    size: old.size,
    height: old.height,
    placementNodes: [...old.placementNodes, ...shelves],
    patchLeadStock: old.patchLeadStock,
    trunkLeadStock: old.trunkLeadStock,
    feedthroughs: old.feedthroughs,
    radioWalls: old.radioWalls,
    devices: [
      for (final part in old.devices)
        if (part.id == 'remoteMast')
          const SignalDevice(
            'remoteMast',
            'Remote mast',
            SignalDeviceKind.broadcaster,
            SignalPoint(8.74, 1.5),
            radioRange: 6,
            mounts: shelves,
          )
        else
          part,
    ],
    goals: old.goals,
  );
}
