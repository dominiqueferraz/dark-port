import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';

final materialFinaleBuilds = <List<ReplayRoute>>[
  const [
    (
      fits: [
        (BuildTool.mirror, Cell(4, 3), 1),
        (BuildTool.xor, Cell(10, 3), 1),
      ],
      junctions: [],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.mirror, Cell(4, 3), 2),
        (BuildTool.and, Cell(10, 3), 1),
      ],
      junctions: [(Cell(1, 5), 2)],
      beats: 24,
      stars: 5,
    ),
  ],
  const [
    (
      fits: [
        (BuildTool.copperScreen, Cell(6, 4), 1),
        (BuildTool.glassWedge, Cell(10, 7), 2),
      ],
      junctions: [],
      beats: 30,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copperScreen, Cell(6, 4), 1),
        (BuildTool.glassWedge, Cell(10, 7), 1),
      ],
      junctions: [(Cell(4, 1), 2), (Cell(8, 4), 1)],
      beats: 34,
      stars: 5,
    ),
  ],
  const [
    (
      fits: [
        (BuildTool.detector, Cell(4, 2), 1),
        (BuildTool.invert, Cell(3, 3), 2),
      ],
      junctions: [(Cell(1, 0), 2)],
      beats: 17,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.detector, Cell(8, 2), 1),
        (BuildTool.invert, Cell(2, 4), 1),
      ],
      junctions: [],
      beats: 40,
      stars: 5,
    ),
  ],
  const [
    (
      fits: [
        (BuildTool.glassBlock, Cell(4, 1), 1),
        (BuildTool.mirror, Cell(6, 1), 1),
        (BuildTool.delayCoil, Cell(4, 2), 1),
      ],
      junctions: [(Cell(1, 1), 1), (Cell(11, 1), 2), (Cell(8, 0), 2)],
      beats: 26,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassBlock, Cell(4, 1), 1),
        (BuildTool.mirror, Cell(6, 1), 1),
      ],
      junctions: [],
      beats: 38,
      stars: 5,
    ),
  ],
  const [
    (
      fits: [
        (BuildTool.glassWedge, Cell(5, 2), 2),
        (BuildTool.mirror, Cell(7, 2), 2),
        (BuildTool.shutter, Cell(2, 4), 1),
      ],
      junctions: [],
      beats: 17,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassWedge, Cell(5, 2), 1),
        (BuildTool.mirror, Cell(7, 2), 2),
        (BuildTool.copperScreen, Cell(1, 4), 1),
        (BuildTool.invert, Cell(5, 5), 1),
        (BuildTool.shutter, Cell(2, 4), 2),
      ],
      junctions: [(Cell(1, 1), 2)],
      beats: 86,
      stars: 5,
    ),
  ],
];
