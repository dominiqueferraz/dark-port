import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

/// Each action is a tray choice, a sheet cell and a tap count.
typedef FitAction = (BuildTool, Cell, int);
const groupBuilds = <int, List<List<FitAction>>>{
  2: [
    [(BuildTool.elbow, Cell(8, 4), 4)],
    [(BuildTool.elbow, Cell(8, 4), 1)],
  ],
  4: [
    [
      (BuildTool.elbow, Cell(6, 6), 3),
      (BuildTool.elbow, Cell(8, 8), 3),
      (BuildTool.invert, Cell(6, 3), 2),
    ],
    [
      (BuildTool.elbow, Cell(6, 6), 2),
      (BuildTool.elbow, Cell(8, 8), 2),
      (BuildTool.invert, Cell(6, 11), 1),
    ],
  ],
  5: [
    [(BuildTool.elbow, Cell(7, 6), 3), (BuildTool.elbow, Cell(8, 5), 3)],
    [(BuildTool.straight, Cell(7, 6), 1), (BuildTool.straight, Cell(8, 5), 2)],
  ],
  6: [
    [
      (BuildTool.straight, Cell(6, 6), 1),
      (BuildTool.straight, Cell(8, 5), 2),
      (BuildTool.straight, Cell(9, 6), 1),
      (BuildTool.clock, Cell(12, 7), 1),
    ],
    [
      (BuildTool.elbow, Cell(6, 6), 2),
      (BuildTool.elbow, Cell(8, 5), 1),
      (BuildTool.elbow, Cell(9, 6), 4),
      (BuildTool.clock, Cell(7, 13), 1),
    ],
  ],
  7: [
    [
      (BuildTool.straight, Cell(6, 5), 2),
      (BuildTool.elbow, Cell(6, 6), 3),
      (BuildTool.elbow, Cell(8, 5), 4),
      (BuildTool.straight, Cell(8, 8), 1),
      (BuildTool.elbow, Cell(9, 6), 4),
      (BuildTool.straight, Cell(9, 8), 1),
      (BuildTool.invert, Cell(6, 3), 2),
      (BuildTool.invert, Cell(8, 3), 1),
    ],
    [
      (BuildTool.elbow, Cell(6, 5), 4),
      (BuildTool.straight, Cell(6, 6), 1),
      (BuildTool.straight, Cell(8, 5), 2),
      (BuildTool.elbow, Cell(8, 8), 3),
      (BuildTool.straight, Cell(9, 6), 1),
      (BuildTool.elbow, Cell(9, 8), 4),
      (BuildTool.invert, Cell(6, 3), 2),
      (BuildTool.invert, Cell(8, 3), 1),
    ],
  ],
  8: [
    [
      (BuildTool.straight, Cell(6, 5), 1),
      (BuildTool.invert, Cell(5, 0), 1),
      (BuildTool.invert, Cell(7, 0), 1),
    ],
    [
      (BuildTool.straight, Cell(6, 5), 1),
      (BuildTool.invert, Cell(5, 0), 1),
      (BuildTool.invert, Cell(7, 0), 1),
    ],
  ],
  9: [
    [
      (BuildTool.elbow, Cell(5, 6), 2),
      (BuildTool.straight, Cell(9, 6), 1),
      (BuildTool.clock, Cell(12, 7), 2),
      (BuildTool.clock, Cell(7, 12), 2),
    ],
    [
      (BuildTool.straight, Cell(5, 6), 1),
      (BuildTool.elbow, Cell(9, 6), 4),
      (BuildTool.clock, Cell(7, 12), 1),
    ],
  ],
  10: [
    [
      (BuildTool.straight, Cell(5, 6), 1),
      (BuildTool.elbow, Cell(7, 7), 4),
      (BuildTool.invert, Cell(12, 6), 1),
    ],
    [
      (BuildTool.elbow, Cell(5, 6), 2),
      (BuildTool.straight, Cell(7, 7), 1),
      (BuildTool.invert, Cell(12, 8), 2),
    ],
  ],
  11: [
    [
      (BuildTool.straight, Cell(7, 8), 1),
      (BuildTool.straight, Cell(17, 6), 1),
      (BuildTool.clock, Cell(7, 12), 2),
    ],
    [
      (BuildTool.elbow, Cell(7, 8), 4),
      (BuildTool.elbow, Cell(17, 6), 1),
      (BuildTool.clock, Cell(7, 12), 2),
    ],
  ],
  12: [
    [
      (BuildTool.straight, Cell(6, 5), 2),
      (BuildTool.elbow, Cell(18, 6), 3),
      (BuildTool.clock, Cell(7, 12), 2),
      (BuildTool.clock, Cell(19, 2), 1),
    ],
    [
      (BuildTool.elbow, Cell(6, 5), 1),
      (BuildTool.straight, Cell(18, 6), 2),
      (BuildTool.clock, Cell(7, 12), 2),
      (BuildTool.clock, Cell(19, 12), 2),
    ],
  ],
  13: [
    [
      (BuildTool.straight, Cell(7, 5), 1),
      (BuildTool.straight, Cell(12, 5), 1),
      (BuildTool.clock, Cell(9, 10), 1),
    ],
    [
      (BuildTool.elbow, Cell(7, 5), 3),
      (BuildTool.elbow, Cell(12, 5), 4),
      (BuildTool.clock, Cell(9, 10), 1),
    ],
  ],
  14: [
    [
      (BuildTool.straight, Cell(7, 6), 1),
      (BuildTool.elbow, Cell(8, 6), 3),
      (BuildTool.straight, Cell(18, 7), 2),
      (BuildTool.clock, Cell(7, 1), 2),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(11, 6), 1),
      (BuildTool.invert, Cell(15, 6), 1),
    ],
    [
      (BuildTool.elbow, Cell(7, 6), 2),
      (BuildTool.elbow, Cell(8, 6), 4),
      (BuildTool.straight, Cell(18, 7), 2),
      (BuildTool.clock, Cell(7, 1), 2),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(6, 3), 1),
      (BuildTool.invert, Cell(20, 3), 2),
    ],
  ],
  16: [
    [
      (BuildTool.straight, Cell(5, 6), 1),
      (BuildTool.elbow, Cell(6, 6), 3),
      (BuildTool.elbow, Cell(7, 6), 1),
      (BuildTool.straight, Cell(8, 9), 2),
      (BuildTool.straight, Cell(19, 6), 1),
      (BuildTool.clock, Cell(7, 1), 1),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(8, 11), 1),
      (BuildTool.invert, Cell(6, 11), 2),
    ],
    [
      (BuildTool.elbow, Cell(5, 6), 2),
      (BuildTool.elbow, Cell(6, 6), 4),
      (BuildTool.elbow, Cell(7, 6), 2),
      (BuildTool.elbow, Cell(8, 9), 2),
      (BuildTool.straight, Cell(19, 6), 1),
      (BuildTool.clock, Cell(7, 1), 2),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(8, 11), 1),
      (BuildTool.invert, Cell(6, 11), 2),
    ],
  ],
  17: [
    [
      (BuildTool.elbow, Cell(7, 7), 3),
      (BuildTool.straight, Cell(19, 8), 1),
      (BuildTool.elbow, Cell(20, 8), 2),
      (BuildTool.clock, Cell(7, 1), 1),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(18, 2), 1),
      (BuildTool.invert, Cell(13, 8), 2),
    ],
    [
      (BuildTool.elbow, Cell(7, 7), 3),
      (BuildTool.elbow, Cell(19, 8), 3),
      (BuildTool.elbow, Cell(20, 8), 1),
      (BuildTool.clock, Cell(7, 1), 1),
      (BuildTool.clock, Cell(19, 1), 2),
      (BuildTool.invert, Cell(18, 2), 1),
      (BuildTool.invert, Cell(19, 13), 2),
    ],
  ],
  18: [
    [
      (BuildTool.straight, Cell(6, 10), 1),
      (BuildTool.straight, Cell(9, 10), 1),
      (BuildTool.clock, Cell(6, 5), 1),
    ],
    [
      (BuildTool.elbow, Cell(6, 10), 3),
      (BuildTool.elbow, Cell(9, 10), 4),
      (BuildTool.clock, Cell(6, 5), 1),
    ],
  ],
  19: [
    [
      (BuildTool.straight, Cell(6, 5), 1),
      (BuildTool.straight, Cell(10, 5), 1),
      (BuildTool.clock, Cell(11, 5), 1),
      (BuildTool.clock, Cell(17, 8), 1),
      (BuildTool.invert, Cell(26, 11), 1),
    ],
    [
      (BuildTool.elbow, Cell(6, 5), 3),
      (BuildTool.elbow, Cell(10, 5), 4),
      (BuildTool.clock, Cell(11, 5), 1),
      (BuildTool.clock, Cell(17, 8), 1),
      (BuildTool.invert, Cell(26, 11), 1),
    ],
    [
      (BuildTool.straight, Cell(6, 5), 1),
      (BuildTool.straight, Cell(10, 5), 1),
      (BuildTool.clock, Cell(11, 5), 1),
      (BuildTool.clock, Cell(17, 8), 1),
      (BuildTool.invert, Cell(8, 5), 1),
    ],
  ],
  20: [
    [
      (BuildTool.straight, Cell(3, 4), 1),
      (BuildTool.straight, Cell(5, 4), 1),
      (BuildTool.straight, Cell(21, 4), 1),
      (BuildTool.straight, Cell(23, 4), 1),
      (BuildTool.clock, Cell(13, 4), 1),
      (BuildTool.clock, Cell(16, 7), 1),
      (BuildTool.invert, Cell(26, 4), 2),
    ],
    [
      (BuildTool.elbow, Cell(3, 4), 2),
      (BuildTool.elbow, Cell(5, 4), 1),
      (BuildTool.straight, Cell(21, 4), 1),
      (BuildTool.straight, Cell(23, 4), 1),
      (BuildTool.clock, Cell(13, 4), 1),
      (BuildTool.clock, Cell(16, 7), 1),
      (BuildTool.invert, Cell(26, 4), 2),
    ],
    [
      (BuildTool.straight, Cell(3, 4), 1),
      (BuildTool.straight, Cell(5, 4), 1),
      (BuildTool.elbow, Cell(21, 4), 2),
      (BuildTool.elbow, Cell(23, 4), 1),
      (BuildTool.clock, Cell(13, 4), 1),
      (BuildTool.clock, Cell(16, 7), 1),
      (BuildTool.invert, Cell(26, 4), 2),
    ],
    [
      (BuildTool.elbow, Cell(3, 4), 2),
      (BuildTool.elbow, Cell(5, 4), 1),
      (BuildTool.elbow, Cell(21, 4), 2),
      (BuildTool.elbow, Cell(23, 4), 1),
      (BuildTool.clock, Cell(13, 4), 1),
      (BuildTool.clock, Cell(16, 7), 1),
      (BuildTool.invert, Cell(26, 4), 2),
    ],
  ],
};

/// Initial quarter turns for each insert, in axle-letter order.
const rotorBuilds = <int, List<List<int>>>{
  2: [
    [0],
    [1],
  ],
  8: [
    [0, 0],
    [1, 1],
  ],
  13: [
    [1, 1],
    [1, 1],
  ],
  18: [
    [1, 1, 1],
    [1, 1, 1],
  ],
  19: [
    [1, 1, 1],
    [1, 1, 1],
    [0, 1, 1],
  ],
  20: [
    [1, 1, 0, 1],
    [1, 1, 0, 1],
    [1, 1, 0, 1],
    [1, 1, 0, 1],
  ],
};
