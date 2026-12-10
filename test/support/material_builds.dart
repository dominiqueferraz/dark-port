import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';
import 'material_application_builds.dart';
import 'material_workshop_builds.dart';
import 'material_finale_builds.dart';

final materialBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.laser, Cell(3, 1), 1)],
      junctions: [],
      beats: 7,
      stars: 3,
    ),
    (
      fits: [(BuildTool.laser, Cell(3, 3), 1)],
      junctions: [(Cell(1, 2), 1)],
      beats: 13,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.detector, Cell(5, 3), 1)],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [(BuildTool.detector, Cell(9, 3), 1)],
      junctions: [(Cell(1, 1), 1)],
      beats: 19,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.mirror, Cell(6, 1), 2)],
      junctions: [],
      beats: 8,
      stars: 3,
    ),
    (
      fits: [(BuildTool.mirror, Cell(9, 5), 1)],
      junctions: [(Cell(1, 3), 1)],
      beats: 14,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.glassBlock, Cell(5, 3), 2)],
      junctions: [],
      beats: 16,
      stars: 3,
    ),
    (
      fits: [(BuildTool.glassBlock, Cell(5, 3), 1)],
      junctions: [(Cell(1, 3), 1)],
      beats: 18,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.glassWedge, Cell(6, 3), 2)],
      junctions: [],
      beats: 7,
      stars: 3,
    ),
    (
      fits: [(BuildTool.glassWedge, Cell(6, 3), 1)],
      junctions: [(Cell(3, 5), 2)],
      beats: 21,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.copperScreen, Cell(5, 4), 1)],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [(BuildTool.copperScreen, Cell(5, 2), 1)],
      junctions: [(Cell(8, 3), 1)],
      beats: 23,
      stars: 5,
    ),
  ],
  ...materialApplicationBuilds,
  ...materialWorkshopBuilds,
  ...materialFinaleBuilds,
];
