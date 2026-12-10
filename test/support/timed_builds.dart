import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';

const timedBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.shutter, Cell(5, 2), 1)],
      junctions: [],
      beats: 8,
      stars: 3,
    ),
    (
      fits: [(BuildTool.shutter, Cell(4, 0), 2)],
      junctions: [(Cell(2, 2), 1)],
      beats: 12,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.delayCoil, Cell(5, 2), 1)],
      junctions: [(Cell(7, 2), 1)],
      beats: 9,
      stars: 3,
    ),
    (fits: [], junctions: [(Cell(7, 2), 2)], beats: 13, stars: 5),
  ],
  [
    (
      fits: [(BuildTool.delayCoil, Cell(6, 3), 1)],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [(BuildTool.delayCoil, Cell(3, 5), 1)],
      junctions: [(Cell(10, 3), 2)],
      beats: 29,
      stars: 5,
    ),
  ],
];
