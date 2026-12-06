import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'group_builds.dart' show FitAction;

const branchBuilds = <List<List<FitAction>>>[
  [
    // Second Exit
    [(BuildTool.toggle, Cell(5, 3), 1), (BuildTool.straight, Cell(5, 5), 2)],
    [(BuildTool.toggle, Cell(5, 3), 1), (BuildTool.elbow, Cell(5, 5), 4)],
  ],
  [
    // Shift Change
    [
      (BuildTool.turn, Cell(5, 1), 2),
      (BuildTool.toggle, Cell(5, 4), 2),
      (BuildTool.straight, Cell(1, 5), 2),
    ],
    [
      (BuildTool.turn, Cell(5, 1), 2),
      (BuildTool.toggle, Cell(5, 4), 2),
      (BuildTool.elbow, Cell(1, 5), 4),
    ],
  ],
  [
    // Marked Exits
    [(BuildTool.sorter, Cell(4, 2), 1), (BuildTool.invert, Cell(2, 2), 1)],
    [(BuildTool.sorter, Cell(4, 2), 1)],
  ],
  [
    // Return Address
    [
      (BuildTool.sorter, Cell(6, 2), 1),
      (BuildTool.elbow, Cell(6, 4), 3),
      (BuildTool.invert, Cell(4, 4), 2),
    ],
    [
      (BuildTool.sorter, Cell(6, 2), 1),
      (BuildTool.straight, Cell(6, 4), 2),
      (BuildTool.invert, Cell(1, 5), 2),
    ],
  ],
  [
    // Second Switch
    [
      (BuildTool.toggle, Cell(4, 3), 1),
      (BuildTool.sorter, Cell(8, 3), 1),
      (BuildTool.straight, Cell(5, 3), 1),
    ],
    [
      (BuildTool.toggle, Cell(4, 3), 1),
      (BuildTool.sorter, Cell(8, 3), 1),
      (BuildTool.elbow, Cell(5, 3), 3),
    ],
  ],
  [
    // Arrival Order
    [
      (BuildTool.copy, Cell(2, 3), 2),
      (BuildTool.toggle, Cell(8, 3), 1),
      (BuildTool.invert, Cell(10, 6), 1),
    ],
    [
      (BuildTool.copy, Cell(2, 3), 4),
      (BuildTool.toggle, Cell(8, 3), 1),
      (BuildTool.invert, Cell(10, 6), 1),
    ],
  ],
  [
    // Signed Return
    [
      (BuildTool.sorter, Cell(6, 3), 1),
      (BuildTool.invert, Cell(1, 3), 1),
      (BuildTool.straight, Cell(8, 0), 1),
    ],
    [
      (BuildTool.sorter, Cell(6, 3), 1),
      (BuildTool.invert, Cell(1, 3), 1),
      (BuildTool.elbow, Cell(8, 0), 1),
    ],
  ],
  [
    // Quarter Shift
    [
      (BuildTool.toggle, Cell(5, 3), 1),
      (BuildTool.clock, Cell(4, 0), 2),
      (BuildTool.straight, Cell(5, 0), 1),
    ],
    [(BuildTool.toggle, Cell(5, 3), 1), (BuildTool.elbow, Cell(5, 0), 1)],
  ],
  [
    // Crossed Dispatch
    [
      (BuildTool.copy, Cell(3, 2), 1),
      (BuildTool.sorter, Cell(7, 3), 4),
      (BuildTool.invert, Cell(5, 3), 1),
      (BuildTool.junction, Cell(5, 4), 3),
    ],
    [
      (BuildTool.copy, Cell(3, 2), 3),
      (BuildTool.sorter, Cell(7, 3), 4),
      (BuildTool.invert, Cell(3, 3), 1),
      (BuildTool.junction, Cell(5, 4), 1),
    ],
  ],
  [
    // Home Signal
    [
      (BuildTool.sorter, Cell(4, 5), 1),
      (BuildTool.straight, Cell(8, 0), 1),
      (BuildTool.invert, Cell(6, 0), 2),
      (BuildTool.clock, Cell(6, 5), 1),
    ],
    [
      (BuildTool.sorter, Cell(4, 5), 1),
      (BuildTool.elbow, Cell(8, 0), 1),
      (BuildTool.clock, Cell(6, 5), 1),
    ],
  ],
];
