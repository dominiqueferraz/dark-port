import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'radio_builds.dart';
import 'maze_replay.dart';

final memoryBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.read, Cell(3, 0), 2)],
      junctions: [(Cell(6, 2), 1)],
      beats: 16,
      stars: 7,
    ),
    (
      fits: [(BuildTool.read, Cell(6, 1), 2)],
      junctions: [(Cell(6, 2), 1)],
      beats: 16,
      stars: 3,
    ),
  ],
  [
    (
      fits: [(BuildTool.write, Cell(1, 2), 1)],
      junctions: [(Cell(4, 2), 1)],
      beats: 24,
      stars: 7,
    ),
  ],
  [
    (
      fits: [(BuildTool.xor, Cell(6, 2), 1)],
      junctions: [(Cell(3, 1), 2)],
      beats: 12,
      stars: 7,
    ),
  ],
  [
    (
      fits: [(BuildTool.and, Cell(2, 2), 3)],
      junctions: [(Cell(5, 0), 2)],
      beats: 12,
      stars: 7,
    ),
  ],
  [
    (
      fits: [(BuildTool.or, Cell(5, 1), 1)],
      junctions: [(Cell(2, 2), 2)],
      beats: 11,
      stars: 5,
    ),
    (
      fits: [(BuildTool.or, Cell(5, 1), 1)],
      junctions: [(Cell(2, 2), 1)],
      beats: 9,
      stars: 3,
    ),
  ],
  [
    (
      fits: [..._dispatch, (BuildTool.junction, Cell(16, 4), 3)],
      junctions: [(Cell(3, 2), 1)],
      beats: 21,
      stars: 3,
    ),
    (fits: _dispatch, junctions: [(Cell(3, 2), 1)], beats: 35, stars: 5),
  ],
  [
    for (final route in radioBuilds[3])
      (
        fits: [
          ...route.fits,
          (BuildTool.write, Cell(8, 4), 1),
          (BuildTool.read, Cell(8, 2), 1),
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
      ),
  ],
  [
    (
      fits: [..._oneBehind, (BuildTool.junction, Cell(6, 4), 3)],
      junctions: [],
      beats: 64,
      stars: 3,
    ),
    (fits: _oneBehind, junctions: [], beats: 68, stars: 5),
  ],
  [
    for (final route in radioBuilds[23])
      (
        fits: [
          ...route.fits,
          (BuildTool.write, Cell(1, 5), 1),
          (BuildTool.read, Cell(15, 8), 1),
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
      ),
  ],
  for (final halfAdder in [false, true])
    [
      for (final short in [true, false])
        (
          fits: [
            (BuildTool.toggle, Cell(5, 2), 1),
            (BuildTool.invert, Cell(3, 4), 2),
            if (short)
              (BuildTool.elbow, Cell(6, 2), 2)
            else
              (BuildTool.straight, Cell(6, 2), 1),
            if (halfAdder) ...[
              (BuildTool.and, Cell(14, 4), 1),
              (BuildTool.xor, Cell(16, 0), 1),
            ] else
              (BuildTool.or, Cell(14, 0), 1),
          ],
          junctions: [(Cell(10, 0), 2)],
          beats: (halfAdder ? 87 : 80) + (short ? 0 : 4),
          stars: short ? 3 : 5,
        ),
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

const _oneBehind = [
  (BuildTool.copy, Cell(4, 2), 2),
  (BuildTool.write, Cell(5, 2), 1),
  (BuildTool.read, Cell(4, 3), 1),
];

const _dispatch = [
  (BuildTool.write, Cell(1, 2), 1),
  (BuildTool.read, Cell(6, 2), 1),
  (BuildTool.sorter, Cell(7, 2), 1),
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
