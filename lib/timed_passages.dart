part of 'junction_maze.dart';

final _timedSheets = [
  _chart(
    group: 6,
    slot: 1,
    progressId: 'timed-open-beat',
    title: 'Open Beat',
    objective: 'Fit the shutter and deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 8,
    frames: const [(Cell(3, 0), 3, false)],
    rows: const ['..┌─h───┐', '..│.....│', '╶─x──h──O', '..╵......'],
    source: const Cell(0, 2),
    heading: 0,
    stock: const {BuildTool.shutter: 1},
    fixtures: const [
      FiberReceiver(Cell(7, 0), 0, FiberPart.token),
      FiberReceiver.collector(Cell(8, 2), [0, 1], part: FiberPart.receiver),
    ],
  ),
  _chart(
    group: 6,
    slot: 2,
    progressId: 'timed-one-beat-later',
    title: 'One Beat Later',
    objective: 'Time the 1 to pass the printed shutter and light R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 9,
    frames: const [],
    rows: const [
      '...╷......',
      '...│...╷..',
      '...├───b─╴',
      '...│...│..',
      '...└───┘..',
    ],
    source: const Cell(9, 2),
    heading: 2,
    stock: const {BuildTool.delayCoil: 1},
    fixtures: const [
      FiberReceiver(Cell(6, 4), 2, FiberPart.token),
      FiberReceiver(Cell(4, 4), 2, FiberPart.delayCoil),
      FiberReceiver(Cell(3, 2), 3, FiberPart.turn),
      FiberReceiver(Cell(3, 1), 3, FiberPart.shutter, opensOnOdd: false),
      FiberReceiver(Cell(3, 0), 3, FiberPart.receiver),
    ],
  ),
];
