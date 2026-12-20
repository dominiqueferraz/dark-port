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
  [
    (
      fits: [(BuildTool.copy, Cell(3, 4), 2)],
      junctions: [(Cell(1, 2), 1)],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [(BuildTool.copy, Cell(3, 4), 1)],
      junctions: [(Cell(1, 2), 2)],
      beats: 23,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.delayCoil, Cell(5, 2), 1)],
      junctions: [(Cell(4, 2), 1), (Cell(2, 3), 1)],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [(BuildTool.delayCoil, Cell(13, 7), 1)],
      junctions: [(Cell(4, 2), 2), (Cell(2, 3), 2)],
      beats: 25,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(6, 3), 1),
        (BuildTool.sorter, Cell(11, 3), 1),
        (BuildTool.delayCoil, Cell(4, 0), 1),
        (BuildTool.shutter, Cell(11, 4), 2),
        (BuildTool.shutter, Cell(14, 3), 1),
      ],
      junctions: [(Cell(2, 3), 1)],
      beats: 26,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.sorter, Cell(11, 3), 1),
        (BuildTool.shutter, Cell(11, 4), 1),
        (BuildTool.shutter, Cell(14, 3), 2),
      ],
      junctions: [(Cell(2, 3), 2)],
      beats: 29,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(4, 2), 1),
        (BuildTool.shutter, Cell(11, 4), 1),
      ],
      junctions: [(Cell(4, 4), 2), (Cell(2, 2), 2)],
      beats: 14,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.delayCoil, Cell(8, 2), 1),
        (BuildTool.shutter, Cell(11, 4), 2),
      ],
      junctions: [(Cell(4, 4), 1), (Cell(2, 2), 1)],
      beats: 17,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(11, 3), 2),
        (BuildTool.tripSwitch, Cell(8, 7), 1),
        (BuildTool.delayCoil, Cell(8, 5), 1),
      ],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(11, 3), 2),
        (BuildTool.tripSwitch, Cell(8, 7), 1),
        (BuildTool.delayCoil, Cell(11, 4), 1),
      ],
      junctions: [(Cell(9, 3), 1)],
      beats: 45,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.delayCoil, Cell(3, 4), 1),
        (BuildTool.shutter, Cell(6, 6), 2),
      ],
      junctions: [],
      beats: 22,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.delayCoil, Cell(6, 2), 1),
        (BuildTool.shutter, Cell(6, 6), 1),
      ],
      junctions: [(Cell(4, 2), 1)],
      beats: 25,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.delayCoil, Cell(3, 2), 1),
        (BuildTool.shutter, Cell(6, 6), 1),
      ],
      junctions: [],
      beats: 21,
      stars: 3,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(6, 6), 1),
        (BuildTool.shutter, Cell(8, 7), 2),
      ],
      junctions: [(Cell(4, 3), 1)],
      beats: 25,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(7, 6), 1),
        (BuildTool.shutter, Cell(8, 7), 1),
        (BuildTool.delayCoil, Cell(3, 6), 1),
      ],
      junctions: [(Cell(4, 3), 2)],
      beats: 26,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(4, 2), 2),
        (BuildTool.invert, Cell(4, 3), 1),
        (BuildTool.delayCoil, Cell(5, 2), 1),
      ],
      junctions: [],
      beats: 14,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.junction, Cell(4, 2), 3),
        (BuildTool.invert, Cell(4, 3), 1),
        (BuildTool.write, Cell(3, 1), 1),
        (BuildTool.delayCoil, Cell(5, 4), 1),
      ],
      junctions: [],
      beats: 18,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.delayCoil, Cell(7, 2), 1)],
      junctions: [(Cell(2, 3), 1), (Cell(6, 2), 1)],
      beats: 16,
      stars: 3,
    ),
    (
      fits: [],
      junctions: [(Cell(2, 3), 2), (Cell(6, 2), 2)],
      beats: 19,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.invert, Cell(2, 3), 1),
        (BuildTool.shutter, Cell(12, 5), 1),
      ],
      junctions: [(Cell(4, 1), 1)],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(6, 2), 1),
        (BuildTool.shutter, Cell(12, 5), 2),
      ],
      junctions: [(Cell(4, 1), 2)],
      beats: 22,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.delayCoil, Cell(6, 7), 1),
        (BuildTool.clock, Cell(12, 6), 2),
        (BuildTool.copy, Cell(3, 6), 2),
        (BuildTool.tripSwitch, Cell(12, 4), 1),
      ],
      junctions: [],
      beats: 26,
      stars: 1,
    ),
    (
      fits: [
        (BuildTool.delayCoil, Cell(3, 7), 1),
        (BuildTool.clock, Cell(3, 9), 2),
        (BuildTool.copy, Cell(3, 6), 2),
        (BuildTool.tripSwitch, Cell(9, 7), 1),
      ],
      junctions: [],
      beats: 24,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(7, 9), 2),
        (BuildTool.delayCoil, Cell(3, 9), 1),
        (BuildTool.copy, Cell(3, 6), 2),
        (BuildTool.tripSwitch, Cell(7, 10), 1),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.and, Cell(8, 4), 1),
        (BuildTool.delayCoil, Cell(3, 7), 1),
      ],
      junctions: [],
      beats: 28,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.xor, Cell(8, 4), 4),
        (BuildTool.delayCoil, Cell(11, 3), 1),
      ],
      junctions: [(Cell(2, 5), 1)],
      beats: 32,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(6, 4), 1),
        (BuildTool.shutter, Cell(13, 2), 1),
        (BuildTool.copy, Cell(2, 4), 2),
      ],
      junctions: [],
      beats: 18,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(3, 7), 2),
        (BuildTool.delayCoil, Cell(6, 4), 1),
        (BuildTool.shutter, Cell(13, 2), 1),
        (BuildTool.copy, Cell(2, 4), 2),
        (BuildTool.tripSwitch, Cell(10, 1), 1),
      ],
      junctions: [],
      beats: 28,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.invert, Cell(10, 3), 1),
        (BuildTool.delayCoil, Cell(6, 1), 1),
      ],
      junctions: [(Cell(3, 3), 1), (Cell(6, 4), 2)],
      beats: 23,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(10, 3), 1),
        (BuildTool.delayCoil, Cell(6, 5), 1),
      ],
      junctions: [(Cell(3, 3), 2), (Cell(6, 4), 1)],
      beats: 27,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 0), 1),
        (BuildTool.delayCoil, Cell(4, 7), 1),
      ],
      junctions: [(Cell(2, 4), 1), (Cell(4, 2), 2), (Cell(9, 6), 1)],
      beats: 31,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 0), 1),
        (BuildTool.delayCoil, Cell(7, 6), 1),
        (BuildTool.invert, Cell(3, 1), 2),
        (BuildTool.invert, Cell(10, 2), 1),
      ],
      junctions: [(Cell(2, 4), 2), (Cell(4, 2), 1), (Cell(9, 6), 1)],
      beats: 35,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.junction, Cell(4, 0), 3),
        (BuildTool.shutter, Cell(5, 2), 2),
        (BuildTool.delayCoil, Cell(9, 6), 1),
      ],
      junctions: [(Cell(3, 5), 1)],
      beats: 32,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.shutter, Cell(5, 2), 1),
        (BuildTool.delayCoil, Cell(9, 6), 1),
      ],
      junctions: [(Cell(3, 5), 2)],
      beats: 43,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.junction, Cell(6, 0), 3),
        (BuildTool.delayCoil, Cell(5, 1), 1),
        (BuildTool.shutter, Cell(2, 0), 2),
        (BuildTool.invert, Cell(4, 2), 1),
        (BuildTool.delayCoil, Cell(6, 2), 1),
        (BuildTool.tripSwitch, Cell(8, 5), 2),
      ],
      junctions: [],
      beats: 43,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.shutter, Cell(2, 0), 2),
        (BuildTool.invert, Cell(4, 2), 1),
        (BuildTool.delayCoil, Cell(6, 2), 1),
        (BuildTool.tripSwitch, Cell(8, 5), 2),
      ],
      junctions: [],
      beats: 53,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(5, 0), 2),
        (BuildTool.delayCoil, Cell(7, 1), 1),
        (BuildTool.shutter, Cell(6, 3), 2),
        (BuildTool.tripSwitch, Cell(4, 2), 1),
        (BuildTool.read, Cell(4, 3), 1),
      ],
      junctions: [],
      beats: 26,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(1, 0), 2),
        (BuildTool.delayCoil, Cell(6, 0), 1),
        (BuildTool.shutter, Cell(6, 3), 1),
        (BuildTool.tripSwitch, Cell(4, 3), 1),
        (BuildTool.read, Cell(4, 2), 2),
      ],
      junctions: [],
      beats: 27,
      stars: 5,
    ),
  ],
];
