import 'dart:math' as math;

import 'optical_bay.dart';

const _floor = math.Rectangle<double>(-5.25, -4.2, 10.5, 7.35);
const _laser = FloorPoint(0, -3.5);
const _laserFoot = FloorPoint(0, -3.95);
const _center = FloorPoint(0, 0);
const _parkedCase = FloorPoint(2.1, -2.1);
const workbenchSocket = Optic('W1', OpticKind.workbenchSplitter, _center);

const workbenchTestBoard = OpticalLevel(
  title: 'Test bench',
  laser: _laser,
  laserFoot: _laserFoot,
  direction: BeamDirection.north,
  receivers: [],
  goal: {},
  initial: [workbenchSocket],
  floor: _floor,
  mounts: {
    'W1': [(position: _center, intersection: true)],
  },
);

OpticalLevel aimedWorkbenchBench(
  OpticalLevel bench,
  BeamDirection travel, {
  List<math.Rectangle<double>> blocks = const [],
}) {
  if (travel == bench.direction && blocks.isEmpty) return bench;
  return OpticalLevel(
    title: bench.title,
    laser: travel == bench.direction
        ? bench.laser
        : FloorPoint(-travel.x * 2.55, -travel.y * 2.55),
    laserFoot: travel == bench.direction
        ? bench.laserFoot
        : FloorPoint(-travel.x * 2.95, -travel.y * 2.95),
    direction: travel,
    receivers: bench.receivers,
    goal: bench.goal,
    initial: bench.initial,
    floor: bench.floor,
    mounts: bench.mounts,
    blocks: [...bench.blocks, ...blocks],
  );
}

const _ahead = OpticalReceiver(
  'Straight latch',
  FloorPoint(0, 3.15),
  BeamDirection.north,
  requiredPower: 50,
);
const _right = OpticalReceiver(
  'Right latch',
  FloorPoint(3.15, 3.15),
  BeamDirection.northEast,
  requiredPower: 50,
);

final workbenchDiagonalBench = OpticalLevel(
  title: 'Diagonal Latch',
  laser: _laser,
  laserFoot: _laserFoot,
  direction: BeamDirection.north,
  receivers: const [_ahead, _right],
  goal: const {0, 1},
  initial: [workbenchSocket.at(_parkedCase)],
  floor: _floor,
  mounts: const {
    'W1': [(position: _center, intersection: true)],
  },
);
