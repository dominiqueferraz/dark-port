import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';

const materialApplicationBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [
        (BuildTool.mirror, Cell(7, 2), 1),
        (BuildTool.invert, Cell(2, 2), 1),
      ],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.mirror, Cell(7, 2), 2),
        (BuildTool.mirror, Cell(7, 4), 2),
        (BuildTool.invert, Cell(12, 4), 1),
      ],
      junctions: [(Cell(1, 2), 1)],
      beats: 21,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassWedge, Cell(6, 1), 2),
        (BuildTool.detector, Cell(11, 0), 1),
      ],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassWedge, Cell(6, 1), 1),
        (BuildTool.detector, Cell(16, 3), 1),
      ],
      junctions: [(Cell(1, 1), 2)],
      beats: 16,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copperScreen, Cell(4, 1), 1),
        (BuildTool.laser, Cell(7, 0), 1),
      ],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copperScreen, Cell(4, 3), 1),
        (BuildTool.laser, Cell(7, 4), 1),
      ],
      junctions: [(Cell(1, 2), 1)],
      beats: 17,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassBlock, Cell(7, 4), 1),
        (BuildTool.write, Cell(1, 3), 1),
      ],
      junctions: [],
      beats: 10,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassBlock, Cell(7, 4), 2),
        (BuildTool.write, Cell(1, 3), 1),
      ],
      junctions: [(Cell(2, 3), 1)],
      beats: 20,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassWedge, Cell(5, 1), 2),
        (BuildTool.copy, Cell(1, 1), 4),
        (BuildTool.xor, Cell(13, 1), 1),
        (BuildTool.straight, Cell(12, 3), 2),
      ],
      junctions: [(Cell(2, 1), 2), (Cell(12, 5), 1)],
      beats: 17,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassWedge, Cell(5, 1), 1),
        (BuildTool.copy, Cell(1, 1), 4),
        (BuildTool.xor, Cell(13, 1), 1),
      ],
      junctions: [],
      beats: 23,
      stars: 5,
    ),
  ],
];
