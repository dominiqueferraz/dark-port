import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';
import 'timed_builds.dart';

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
  [
    for (final (i, old) in timedBuilds.last.indexed)
      (
        fits: [
          (BuildTool.laser, const Cell(1, 2), 1),
          (BuildTool.glassBlock, const Cell(3, 2), 1),
          (BuildTool.glassWedge, const Cell(5, 2), i == 0 ? 2 : 1),
          (BuildTool.mirror, const Cell(7, 2), 2),
          (BuildTool.detector, i == 0 ? const Cell(6, 4) : const Cell(7, 3), 1),
          if (i == 1) (BuildTool.copperScreen, const Cell(1, 4), 1),
          if (i == 1) (BuildTool.or, const Cell(10, 3), 1),
          if (i == 1) (BuildTool.write, const Cell(13, 3), 1),
          if (i == 0) (BuildTool.invert, const Cell(3, 4), 2),
          if (i == 1) (BuildTool.invert, const Cell(5, 5), 1),
          if (i == 1) (BuildTool.and, const Cell(5, 0), 3),
          for (final (tool, at, taps) in old.fits)
            if (i == 0 || tool != BuildTool.write)
              (
                tool == BuildTool.or ? BuildTool.xor : tool,
                Cell(at.x, at.y + 6),
                taps,
              ),
        ],
        junctions: [
          if (i == 0) (const Cell(1, 1), 1),
          for (final (at, taps) in old.junctions) (Cell(at.x, at.y + 6), taps),
        ],
        beats: i == 0 ? 165 : 273,
        stars: i == 0 ? 3 : 5,
      ),
  ],
];
