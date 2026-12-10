import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';

const materialWorkshopBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [
        (BuildTool.mirror, Cell(10, 2), 1),
        (BuildTool.laser, Cell(7, 2), 1),
        (BuildTool.turn, Cell(4, 2), 1),
      ],
      junctions: [],
      beats: 14,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.mirror, Cell(10, 2), 2),
        (BuildTool.laser, Cell(7, 2), 1),
        (BuildTool.turn, Cell(4, 2), 1),
      ],
      junctions: [(Cell(1, 2), 1)],
      beats: 20,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassWedge, Cell(8, 1), 2),
        (BuildTool.copy, Cell(5, 1), 2),
        (BuildTool.xor, Cell(15, 1), 1),
      ],
      junctions: [(Cell(8, 3), 1)],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassWedge, Cell(8, 1), 1),
        (BuildTool.copy, Cell(5, 1), 2),
        (BuildTool.xor, Cell(15, 1), 1),
      ],
      junctions: [(Cell(1, 1), 2)],
      beats: 25,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassWedge, Cell(4, 3), 1),
        (BuildTool.tripSwitch, Cell(17, 4), 1),
      ],
      junctions: [(Cell(10, 2), 2)],
      beats: 40,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassWedge, Cell(4, 3), 2),
        (BuildTool.tripSwitch, Cell(17, 4), 1),
      ],
      junctions: [(Cell(3, 6), 1), (Cell(10, 6), 1)],
      beats: 42,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copperScreen, Cell(9, 1), 1),
        (BuildTool.copy, Cell(1, 2), 2),
        (BuildTool.mirror, Cell(14, 2), 1),
      ],
      junctions: [],
      beats: 23,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copperScreen, Cell(9, 3), 1),
        (BuildTool.copy, Cell(1, 2), 2),
        (BuildTool.mirror, Cell(14, 3), 2),
      ],
      junctions: [(Cell(2, 2), 1), (Cell(5, 5), 2)],
      beats: 27,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.glassBlock, Cell(8, 4), 1),
        (BuildTool.mirror, Cell(10, 4), 1),
        (BuildTool.copy, Cell(1, 4), 2),
        (BuildTool.and, Cell(15, 5), 2),
      ],
      junctions: [],
      beats: 22,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.glassBlock, Cell(8, 4), 2),
        (BuildTool.mirror, Cell(10, 4), 1),
        (BuildTool.copy, Cell(1, 4), 2),
        (BuildTool.and, Cell(15, 5), 2),
      ],
      junctions: [(Cell(2, 4), 1), (Cell(6, 7), 1), (Cell(12, 2), 2)],
      beats: 30,
      stars: 5,
    ),
  ],
];
