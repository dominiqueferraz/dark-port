import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'group_builds.dart';

const doubleSpiralDelivery = <FitAction>[
  (BuildTool.copy, Cell(4, 3), 3),
  (BuildTool.clock, Cell(1, 1), 1),
  (BuildTool.invert, Cell(0, 1), 1),
  (BuildTool.turn, Cell(5, 3), 1),
  (BuildTool.sorter, Cell(6, 3), 1),
  (BuildTool.turn, Cell(10, 5), 1),
  (BuildTool.toggle, Cell(11, 5), 1),
];

const doubleSpiralShortcut = <FitAction>[
  ...doubleSpiralDelivery,
  (BuildTool.junction, Cell(10, 1), 3),
];
