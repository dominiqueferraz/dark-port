import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';

const railBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 1), 1)],
      junctions: [],
      beats: 7,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 7), 1)],
      junctions: [],
      beats: 33,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 1), 1)],
      junctions: [],
      beats: 16,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 7), 1)],
      junctions: [],
      beats: 68,
      stars: 5,
    ),
  ],
];
