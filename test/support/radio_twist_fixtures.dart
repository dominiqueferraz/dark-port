import 'package:dark_port/radio_propagation.dart';
import 'package:dark_port/signal_board.dart';

import 'wire_fixtures.dart' show lead;

const sharedAirWin = SignalPoint(6.5, 3.5);
const quietSectorWin = SignalPoint(2.5, 1.5);

SignalDevice _feed(
  String id,
  SignalPoint position, {
  int channel = 12,
  double strength = 60,
}) => SignalDevice(
  id,
  'Feed',
  SignalDeviceKind.transmitter,
  position,
  channel: channel,
  strength: strength,
  fixed: true,
);

SignalDevice _mast(
  String id,
  SignalPoint position,
  int coverage, {
  bool fixed = false,
}) => SignalDevice(
  id,
  'Broadcaster',
  SignalDeviceKind.broadcaster,
  position,
  radioRange: coverage,
  fixed: fixed,
);

SignalDevice _antenna(
  String id,
  String name,
  SignalPoint position, {
  int channel = 12,
  double? minimum,
  double? maximum,
  bool quiet = false,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.antenna,
  position,
  channel: channel,
  minimumStrength: minimum,
  maximumStrength: maximum,
  mustBeQuiet: quiet,
  fixed: true,
);

SignalBoard _board(
  List<SignalDevice> equipment,
  List<SignalDevice> goals,
  List<SignalLink> links, {
  List<RadioWall> walls = const [],
}) => SignalBoard(
  size: 8,
  height: 5,
  placementNodes: const [],
  devices: [...equipment, ...goals],
  goals: goals,
  initialLinks: links,
  patchLeadStock: links.length,
  radioWalls: walls,
  radioLoss: RadioLoss.perRing10,
);

SignalBoard sharedAirBoard({int otherChannel = 9}) => _board(
  [
    _feed('feedWest', const SignalPoint(1.5, 2.5)),
    _mast('mastWest', const SignalPoint(2.5, 2.5), 4, fixed: true),
    _feed('feedEast', const SignalPoint(5.5, 1.5), channel: otherChannel),
    _mast('mastEast', const SignalPoint(5.5, 2.5), 5),
  ],
  [
    _antenna(
      'west',
      'West',
      const SignalPoint(4.5, 2.5),
      minimum: 40,
      maximum: 40,
    ),
    _antenna(
      'east',
      'East',
      const SignalPoint(7.5, 4.5),
      channel: 9,
      minimum: 40,
    ),
  ],
  [lead('feedWest', 'mastWest'), lead('feedEast', 'mastEast')],
);

SignalBoard quietSectorBoard() => _board(
  [
    _feed('feed', const SignalPoint(2.5, 2.5), strength: 100),
    _mast('mast', const SignalPoint(2.5, .5), 7),
  ],
  [
    _antenna('target', 'Antenna', const SignalPoint(5.5, .5), minimum: 60),
    _antenna('guard', 'Guard', const SignalPoint(5.5, 1.5), quiet: true),
  ],
  [lead('feed', 'mast')],
  walls: const [RadioWall(5, 1.4, 4)],
);

SignalBoard paddedMastBoard() => _board(
  [
    _feed('feed', const SignalPoint(1.5, 2.5)),
    const SignalDevice(
      'pad',
      'Pad',
      SignalDeviceKind.attenuator,
      SignalPoint(2.5, 2.5),
      adjustableLoss: true,
      fixed: true,
    ),
    _mast('mast', const SignalPoint(3.5, 2.5), 4, fixed: true),
  ],
  [
    _antenna('target', 'Antenna', const SignalPoint(5.5, 2.5), minimum: 20),
    _antenna('guard', 'Guard', const SignalPoint(7.5, 2.5), quiet: true),
  ],
  [lead('feed', 'pad'), lead('pad', 'mast')],
);
