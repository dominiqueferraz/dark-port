import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

typedef FitAction = (BuildTool, Cell, int);
typedef MazeRoute = ({
  List<FitAction> fits,
  List<(Cell, int)> junctions,
  List<int> inserts,
  int beats,
  int bends,
  MazeEnding ending,
});

const routes = <int, List<MazeRoute>>{
  1: [
    (
      fits: [
        (BuildTool.elbow, Cell(9, 3), 2),
        (BuildTool.straight, Cell(7, 8), 1),
        (BuildTool.clock, Cell(7, 3), 1),
      ],
      junctions: [],
      inserts: [],
      beats: 50,
      bends: 9,
      ending: MazeEnding.lit,
    ),
    (
      fits: [
        (BuildTool.straight, Cell(9, 3), 1),
        (BuildTool.elbow, Cell(7, 8), 2),
        (BuildTool.clock, Cell(7, 3), 1),
      ],
      junctions: [],
      inserts: [],
      beats: 74,
      bends: 13,
      ending: MazeEnding.lit,
    ),
  ],
  2: [
    (
      fits: [
        (BuildTool.clock, Cell(6, 2), 2),
        (BuildTool.clock, Cell(18, 2), 2),
        (BuildTool.clock, Cell(14, 9), 2),
        (BuildTool.junction, Cell(8, 6), 1),
        (BuildTool.junction, Cell(12, 6), 3),
      ],
      junctions: [],
      inserts: [],
      beats: 74,
      bends: 16,
      ending: MazeEnding.lit,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(6, 1), 2),
        (BuildTool.clock, Cell(17, 2), 2),
        (BuildTool.clock, Cell(13, 9), 2),
        (BuildTool.junction, Cell(8, 6), 2),
        (BuildTool.junction, Cell(12, 6), 1),
      ],
      junctions: [],
      inserts: [],
      beats: 74,
      bends: 16,
      ending: MazeEnding.lit,
    ),
  ],
};
