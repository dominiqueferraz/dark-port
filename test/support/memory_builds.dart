import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'radio_builds.dart';
import 'maze_replay.dart';

final memoryBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.read, Cell(4, 2), 1)],
      junctions: [],
      beats: 12,
      stars: 7,
    ),
    (
      fits: [(BuildTool.read, Cell(1, 2), 1)],
      junctions: [],
      beats: 12,
      stars: 3,
    ),
  ],
  [
    (
      fits: [(BuildTool.write, Cell(1, 0), 1)],
      junctions: [],
      beats: 14,
      stars: 7,
    ),
  ],
  [
    (
      fits: [(BuildTool.xor, Cell(6, 2), 1)],
      junctions: [],
      beats: 12,
      stars: 7,
    ),
  ],
  [
    (
      fits: [(BuildTool.and, Cell(2, 2), 3)],
      junctions: [],
      beats: 12,
      stars: 7,
    ),
  ],
  [
    (fits: [(BuildTool.or, Cell(5, 1), 1)], junctions: [], beats: 11, stars: 5),
    (
      fits: [(BuildTool.or, Cell(5, 1), 1)],
      junctions: [(Cell(2, 2), 2)],
      beats: 9,
      stars: 3,
    ),
  ],
  [
    (
      fits: [..._dispatch, (BuildTool.junction, Cell(14, 3), 3)],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
    (fits: _dispatch, junctions: [], beats: 27, stars: 5),
  ],
  [
    (fits: _held, junctions: [], beats: 15, stars: 5),
    (
      fits: [..._held, (BuildTool.junction, Cell(4, 0), 3)],
      junctions: [],
      beats: 9,
      stars: 3,
    ),
  ],
  [
    (fits: _reports, junctions: [], beats: 19, stars: 5),
    (
      fits: [..._reports, (BuildTool.junction, Cell(7, 0), 3)],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
  ],
  [
    for (final route in radioBuilds.last.take(2))
      (
        fits: [
          (BuildTool.write, Cell(2, 1), 2),
          (BuildTool.read, Cell(8, 0), 1),
          (BuildTool.xor, Cell(14, 1), 3),
          (BuildTool.and, Cell(10, 1), 3),
          (BuildTool.or, Cell(6, 1), 3),
          for (final (tool, cell, taps) in route.fits)
            (tool, cell + const Cell(0, 2), taps),
        ],
        junctions: [
          for (final (cell, taps) in route.junctions)
            (cell + const Cell(0, 2), taps),
        ],
        beats: route.beats + 34,
        stars: route.stars,
      ),
  ],
];

const _dispatch = [
  (BuildTool.write, Cell(1, 1), 1),
  (BuildTool.read, Cell(4, 1), 1),
  (BuildTool.sorter, Cell(5, 1), 1),
];

const _held = [
  (BuildTool.copy, Cell(2, 0), 2),
  (BuildTool.read, Cell(3, 0), 1),
  (BuildTool.xor, Cell(2, 1), 3),
];
const _reports = [
  (BuildTool.write, Cell(1, 0), 1),
  (BuildTool.read, Cell(5, 0), 1),
  (BuildTool.and, Cell(6, 1), 3),
  (BuildTool.or, Cell(3, 1), 3),
];
