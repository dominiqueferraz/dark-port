import 'package:dark_port/placement_nodes.dart';
import 'package:dark_port/signal_board.dart';

final _positions = buildPlacementNodes(
  origin: const SignalPoint(0, 0),
  tileSize: 1,
  columns: 6,
  rows: 6,
);

final cableTestBoard = SignalBoard(
  size: 6,
  height: 6,
  goals: [],
  placementNodes: _positions,
  initialLinks: [(from: 'feed', to: 'lampOne', input: 0, output: 0)],
  devices: [
    SignalDevice(
      'feed',
      'Feed',
      SignalDeviceKind.transmitter,
      SignalPoint(.5, 1.5),
      strength: 100,
      cableRange: 6,
    ),
    SignalDevice(
      'lampOne',
      'Lamp one',
      SignalDeviceKind.receiver,
      SignalPoint(4.5, 1.5),
      minimumStrength: 100,
    ),
    SignalDevice(
      'lampTwo',
      'Lamp two',
      SignalDeviceKind.receiver,
      SignalPoint(4.5, 3.5),
      minimumStrength: 100,
    ),
  ],
);

final radioTestBoard = SignalBoard(
  size: 6,
  height: 6,
  goals: [],
  placementNodes: _positions,
  devices: [
    SignalDevice(
      'feed',
      'Feed',
      SignalDeviceKind.transmitter,
      SignalPoint(.5, 1.5),
      strength: 100,
      cableRange: 2,
    ),
    SignalDevice(
      'broadcaster',
      'Broadcaster',
      SignalDeviceKind.broadcaster,
      SignalPoint(1.5, 1.5),
      radioRange: 4,
    ),
  ],
);
