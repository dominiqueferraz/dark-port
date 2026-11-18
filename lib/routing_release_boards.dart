import 'assembly.dart';
import 'optical_bay.dart';
import 'signal_board.dart';

const _mirrorMarks = [
  (position: SignalPoint(4, 1), intersection: false),
  (position: SignalPoint(5, 1), intersection: false),
];
const _pickup = SignalDevice(
  'pickup',
  'Light pickup',
  SignalDeviceKind.lightPickup,
  SignalPoint(4, 3.36),
  fixed: true,
  lightDirection: BeamDirection.south,
  cableRange: 3,
);
const _main = SignalDevice(
  'mainFeed',
  'Main feed',
  SignalDeviceKind.transmitter,
  SignalPoint(5, 3.5),
  fixed: true,
  strength: 100,
  cableRange: 1,
);
const _emitter = SignalDevice(
  'emitter',
  'Cabled light emitter',
  SignalDeviceKind.lightEmitter,
  SignalPoint(2.24, 1),
  fixed: true,
);
const _mirror = SignalDevice(
  'mirror',
  'Mirror',
  SignalDeviceKind.mirror,
  SignalPoint(5, 1),
  mounts: _mirrorMarks,
);
const _loadA = SignalDevice(
  'loadA',
  'Load A',
  SignalDeviceKind.receiver,
  SignalPoint(8.5, 3.5),
  fixed: true,
  minimumStrength: 50,
  maximumStrength: 50,
);
const _loadB = SignalDevice(
  'loadB',
  'Load B',
  SignalDeviceKind.receiver,
  SignalPoint(8.5, 2),
  fixed: true,
  minimumStrength: 50,
  maximumStrength: 50,
);
const _mastMarks = [
  (position: SignalPoint(8.5, 4.5), intersection: false),
  (position: SignalPoint(8.5, 3.5), intersection: false),
];
const _mast = SignalDevice(
  'broadcaster',
  'Broadcaster',
  SignalDeviceKind.broadcaster,
  SignalPoint(8.5, 4.5),
  radioRange: 4,
  mounts: _mastMarks,
);
const _target = SignalDevice(
  'target',
  'Remote antenna',
  SignalDeviceKind.antenna,
  SignalPoint(12.5, 3.5),
  fixed: true,
  minimumStrength: 55,
);
const _guard = SignalDevice(
  'guard',
  'Protected antenna',
  SignalDeviceKind.antenna,
  SignalPoint(11.5, 4.5),
  fixed: true,
  mustBeQuiet: true,
);

SignalBoard _release({required bool remote}) => SignalBoard(
  size: remote ? 13.5 : 9.5,
  height: 5.5,
  devices: [
    _main,
    SignalDevice(
      'enableFeed',
      'Enable feed',
      SignalDeviceKind.transmitter,
      const SignalPoint(.5, 1),
      fixed: true,
      strength: remote ? 20 : 60,
      cableRange: 1,
    ),
    _emitter,
    _mirror,
    _pickup,
    SignalDevice(
      'case',
      'Wired assembly',
      SignalDeviceKind.assemblyCase,
      const SignalPoint(6.5, 3.5),
      fixed: true,
      dualInput: true,
      caseOutputs: remote ? 1 : 2,
      cableRange: 3,
    ),
    if (remote) ...const [_mast, _target, _guard] else ...const [
      _loadA,
      _loadB,
    ],
  ],
  goals: remote ? const [_target, _guard] : const [_loadA, _loadB],
  placementNodes: [..._mirrorMarks, if (remote) ..._mastMarks],
  showPlacementNodes: true,
  patchLeadStock: remote ? 4 : 5,
  radioWalls: remote
      ? const [RadioWall(3.5, 1.6, 2.8), RadioWall(10.5, 3.85, 4.32)]
      : const [],
  fabrication: remote
      ? const AssemblyFixture(feeds: [100, 20], targets: [75])
      : const AssemblyFixture(feeds: [100, 60], targets: [50, 50]),
  testFeeds: const ['mainFeed', 'enableFeed'],
);

final twinReleaseRoutingBoard = _release(remote: false);
final dimmedReleaseRoutingBoard = _release(remote: true);
