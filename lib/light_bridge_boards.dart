import 'optical_bay.dart';
import 'signal_board.dart';

const _feed = SignalDevice(
  'feed',
  'Feed',
  SignalDeviceKind.transmitter,
  SignalPoint(.5, 1),
  strength: 60,
  cableRange: 1,
  fixed: true,
);
const _emitter = SignalDevice(
  'emitter',
  'Cabled light emitter',
  SignalDeviceKind.lightEmitter,
  SignalPoint(2.24, 1),
  fixed: true,
);
const _firstTurn = [
  (position: SignalPoint(4, 1), intersection: false),
  (position: SignalPoint(6, 1), intersection: false),
];
const _southPickup = SignalDevice(
  'pickup',
  'Light pickup',
  SignalDeviceKind.lightPickup,
  SignalPoint(4, 4.36),
  cableRange: 1,
  fixed: true,
  lightDirection: BeamDirection.south,
);
const _bridgeLoad = SignalDevice(
  'load',
  'Remote load',
  SignalDeviceKind.receiver,
  SignalPoint(5.74, 4.36),
  minimumStrength: 60,
  maximumStrength: 60,
  fixed: true,
);

const cornerMirrorBridgeBoard = SignalBoard(
  devices: [
    _feed,
    _emitter,
    SignalDevice(
      'mirror',
      'Mirror',
      SignalDeviceKind.mirror,
      SignalPoint(6, 1),
      mounts: _firstTurn,
    ),
    _southPickup,
    _bridgeLoad,
  ],
  goals: [_bridgeLoad],
  size: 7,
  height: 5.5,
  placementNodes: _firstTurn,
  patchLeadStock: 2,
);

const _secondTurn = [
  (position: SignalPoint(4, 3), intersection: false),
  (position: SignalPoint(6, 5), intersection: false),
];
const _pickupLanes = [
  (position: SignalPoint(8.36, 3), intersection: false),
  (position: SignalPoint(8.36, 5), intersection: false),
];
const _mastLanes = [
  (position: SignalPoint(10.10, 3), intersection: false),
  (position: SignalPoint(10.10, 5), intersection: false),
];
const _edgeAntenna = SignalDevice(
  'serviceAntenna',
  'Service antenna',
  SignalDeviceKind.antenna,
  SignalPoint(14.10, 5),
  minimumStrength: 40,
  fixed: true,
);
const edgeOfCoverageBridgeBoard = SignalBoard(
  devices: [
    _feed,
    _emitter,
    SignalDevice(
      'mirrorA',
      'Mirror I',
      SignalDeviceKind.mirror,
      SignalPoint(4, 1),
      mounts: _firstTurn,
    ),
    SignalDevice(
      'mirrorB',
      'Mirror II',
      SignalDeviceKind.mirror,
      SignalPoint(4, 3),
      mounts: _secondTurn,
    ),
    SignalDevice(
      'pickup',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(8.36, 3),
      cableRange: 1,
      mounts: _pickupLanes,
    ),
    SignalDevice(
      'broadcaster',
      'Broadcaster',
      SignalDeviceKind.broadcaster,
      SignalPoint(10.10, 3),
      radioRange: 4,
      mounts: _mastLanes,
    ),
    _edgeAntenna,
  ],
  goals: [_edgeAntenna],
  size: 15,
  height: 6,
  placementNodes: [
    ..._firstTurn,
    ..._secondTurn,
    ..._pickupLanes,
    ..._mastLanes,
  ],
  initialFlipped: {'mirrorB'},
  patchLeadStock: 2,
  // The mesh fence stops light and passes radio. The pickup stays on the
  // near side, so the antenna remains at the edge of coverage.
  radioWalls: [RadioWall(9, 0, 6, material: BarrierMaterial.mesh)],
);

const _cornerMastLanes = [
  (position: SignalPoint(5.24, 2.86), intersection: false),
  (position: SignalPoint(5.74, 3.36), intersection: false),
];
const _cornerAntenna = SignalDevice(
  'cornerAntenna',
  'Corner antenna',
  SignalDeviceKind.antenna,
  SignalPoint(8.24, 3.36),
  minimumStrength: 35,
  fixed: true,
);
const blindCornerBridgeBoard = SignalBoard(
  devices: [
    _feed,
    _emitter,
    SignalDevice(
      'mirror',
      'Mirror',
      SignalDeviceKind.mirror,
      SignalPoint(6, 1),
      mounts: _firstTurn,
    ),
    SignalDevice(
      'pickup',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(4, 3.36),
      cableRange: 1,
      fixed: true,
      lightDirection: BeamDirection.south,
    ),
    SignalDevice(
      'spareFeed',
      'Spare feed',
      SignalDeviceKind.transmitter,
      SignalPoint(3.10, 2.30),
      channel: 9,
      strength: 60,
      fixed: true,
    ),
    SignalDevice(
      'broadcaster',
      'Broadcaster',
      SignalDeviceKind.broadcaster,
      SignalPoint(5.24, 2.86),
      radioRange: 4,
      mounts: _cornerMastLanes,
    ),
    _cornerAntenna,
  ],
  goals: [_cornerAntenna],
  size: 9,
  height: 4.5,
  placementNodes: [..._firstTurn, ..._cornerMastLanes],
  patchLeadStock: 2,
  radioWalls: [RadioWall(6.5, 2.5, 3.2)],
);

const _splitterMark = [(position: SignalPoint(4, 1), intersection: false)];
const _branchTurns = [
  (position: SignalPoint(4, 3), intersection: false),
  (position: SignalPoint(4, 4.5), intersection: false),
];
const _branchPickupLanes = [
  (position: SignalPoint(7.36, 3), intersection: false),
  (position: SignalPoint(7.36, 4.5), intersection: false),
];
const _localHalf = SignalDevice(
  'localLoad',
  'Local load',
  SignalDeviceKind.receiver,
  SignalPoint(9.10, 1),
  minimumStrength: 50,
  maximumStrength: 50,
  fixed: true,
);
const _remoteHalf = SignalDevice(
  'remoteLoad',
  'Remote load',
  SignalDeviceKind.receiver,
  SignalPoint(9.10, 4.5),
  minimumStrength: 50,
  maximumStrength: 50,
  fixed: true,
);
const splitBridgeBoard = SignalBoard(
  devices: [
    SignalDevice(
      'feed',
      'Feed',
      SignalDeviceKind.transmitter,
      SignalPoint(.5, 1),
      strength: 100,
      cableRange: 1,
      fixed: true,
    ),
    _emitter,
    SignalDevice(
      'beamSplitter',
      'Beam splitter',
      SignalDeviceKind.opticalSplitter,
      SignalPoint(4, 1),
      mounts: _splitterMark,
    ),
    SignalDevice(
      'mirror',
      'Mirror',
      SignalDeviceKind.mirror,
      SignalPoint(4, 3),
      mounts: _branchTurns,
    ),
    SignalDevice(
      'localPickup',
      'Local pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(7.36, 1),
      cableRange: 1,
      fixed: true,
    ),
    SignalDevice(
      'pickup',
      'Light pickup',
      SignalDeviceKind.lightPickup,
      SignalPoint(7.36, 3),
      cableRange: 1,
      mounts: _branchPickupLanes,
    ),
    _localHalf,
    _remoteHalf,
  ],
  goals: [_localHalf, _remoteHalf],
  size: 10,
  height: 5.5,
  placementNodes: [..._splitterMark, ..._branchTurns, ..._branchPickupLanes],
  patchLeadStock: 3,
);
