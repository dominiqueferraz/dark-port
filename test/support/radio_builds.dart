import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart' show expect, isTrue;

import 'double_spiral_builds.dart';
import 'group_builds.dart';
import 'maze_replay.dart';

typedef RadioRoute = ({
  List<FitAction> fits,
  List<(Cell, int)> junctions,
  int beats,
  int stars,
});

JunctionMaze assembleRadio(MazeSheet sheet, RadioRoute route) {
  final run = fitPieces(sheet, route.fits);
  for (final (cell, taps) in route.junctions) {
    for (var n = 0; n < taps; n++) {
      expect(run.turnJunction(cell), isTrue);
    }
  }
  return run;
}

const _crossedChannels = [
  (BuildTool.sorter, Cell(8, 3), 1),
  (BuildTool.directionalAntenna, Cell(11, 3), 2),
];

const _gapRadios = [
  (BuildTool.transceiver, Cell(6, 1), 1),
  (BuildTool.transceiver, Cell(10, 1), 1),
];
const _channelPair = [
  (BuildTool.turn, Cell(1, 3), 1),
  (BuildTool.omniAntenna, Cell(4, 5), 1),
  (BuildTool.omniAntenna, Cell(4, 1), 1),
];
const _remoteClock = [
  (BuildTool.copy, Cell(2, 6), 4),
  (BuildTool.directionalAntenna, Cell(2, 3), 2),
  (BuildTool.clock, Cell(9, 3), 1),
];
const _twoPlates = [
  (BuildTool.toggle, Cell(2, 3), 1),
  (BuildTool.invert, Cell(11, 3), 1),
  (BuildTool.clock, Cell(19, 7), 3),
];
const radioBuilds = <List<RadioRoute>>[
  [
    (
      fits: [(BuildTool.transceiver, Cell(8, 2), 1)],
      junctions: [],
      beats: 9,
      stars: 3,
    ),
    (
      fits: [(BuildTool.transceiver, Cell(7, 0), 1)],
      junctions: [(Cell(10, 2), 2)],
      beats: 12,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.omniAntenna, Cell(6, 3), 1)],
      junctions: [(Cell(2, 3), 2)],
      beats: 13,
      stars: 3,
    ),
    (
      fits: [(BuildTool.omniAntenna, Cell(7, 1), 1)],
      junctions: [(Cell(2, 1), 1)],
      beats: 16,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.directionalAntenna, Cell(4, 3), 3)],
      junctions: [],
      beats: 9,
      stars: 3,
    ),
    (
      fits: [(BuildTool.directionalAntenna, Cell(4, 3), 2)],
      junctions: [(Cell(12, 3), 2)],
      beats: 18,
      stars: 5,
    ),
  ],
  [
    (
      fits: _channelPair,
      junctions: [(Cell(9, 4), 2), (Cell(11, 4), 1)],
      beats: 26,
      stars: 3,
    ),
    (
      fits: _channelPair,
      junctions: [(Cell(9, 4), 1), (Cell(11, 4), 2)],
      beats: 30,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.transceiver, Cell(4, 6), 1)],
      junctions: [(Cell(2, 4), 2), (Cell(4, 4), 1)],
      beats: 18,
      stars: 3,
    ),
    (
      fits: [(BuildTool.transceiver, Cell(6, 6), 1)],
      junctions: [(Cell(2, 4), 2), (Cell(4, 4), 2)],
      beats: 20,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        ..._gapRadios,
        (BuildTool.sorter, Cell(13, 1), 1),
        (BuildTool.invert, Cell(5, 1), 1),
      ],
      junctions: [(Cell(2, 1), 2), (Cell(4, 1), 1)],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [
        ..._gapRadios,
        (BuildTool.sorter, Cell(13, 1), 1),
        (BuildTool.invert, Cell(5, 1), 1),
      ],
      junctions: [(Cell(2, 1), 1), (Cell(4, 1), 2)],
      beats: 19,
      stars: 5,
    ),
    (
      fits: [..._gapRadios, (BuildTool.sorter, Cell(13, 1), 1)],
      junctions: [(Cell(2, 1), 1), (Cell(4, 1), 2)],
      beats: 22,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(3, 3), 2),
        (BuildTool.turn, Cell(11, 3), 1),
      ],
      junctions: [],
      beats: 12,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(3, 3), 1),
        (BuildTool.turn, Cell(11, 3), 1),
        (BuildTool.invert, Cell(11, 1), 1),
        (BuildTool.elbow, Cell(11, 0), 2),
      ],
      junctions: [],
      beats: 21,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(7, 0), 1),
        (BuildTool.transceiver, Cell(7, 4), 1),
        (BuildTool.turn, Cell(9, 4), 1),
      ],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(7, 0), 1),
        (BuildTool.turn, Cell(9, 4), 1),
        (BuildTool.transceiver, Cell(4, 6), 1),
      ],
      junctions: [],
      beats: 20,
      stars: 5,
    ),
  ],
  [
    (
      fits: [..._remoteClock, (BuildTool.straight, Cell(5, 7), 1)],
      junctions: [(Cell(4, 7), 2), (Cell(6, 7), 1)],
      beats: 16,
      stars: 3,
    ),
    (fits: _remoteClock, junctions: [], beats: 20, stars: 5),
  ],
  [
    (
      fits: [
        ..._crossedChannels,
        (BuildTool.junction, Cell(13, 11), 1),
        (BuildTool.straight, Cell(4, 5), 1),
        (BuildTool.copy, Cell(3, 3), 2),
      ],
      junctions: [(Cell(3, 5), 2), (Cell(5, 5), 2)],
      beats: 33,
      stars: 3,
    ),
    (
      fits: [
        ..._crossedChannels,
        (BuildTool.straight, Cell(13, 11), 2),
        (BuildTool.copy, Cell(3, 3), 2),
      ],
      junctions: [],
      beats: 37,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.straight, Cell(9, 1), 1),
        (BuildTool.transceiver, Cell(5, 4), 1),
        (BuildTool.clock, Cell(6, 4), 1),
      ],
      junctions: [],
      beats: 30,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.elbow, Cell(9, 1), 4),
        (BuildTool.transceiver, Cell(5, 4), 1),
        (BuildTool.clock, Cell(6, 4), 1),
      ],
      junctions: [],
      beats: 34,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.invert, Cell(7, 0), 2),
        (BuildTool.sorter, Cell(9, 1), 3),
        (BuildTool.straight, Cell(9, 7), 1),
      ],
      junctions: [(Cell(10, 7), 2)],
      beats: 50,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(7, 0), 2),
        (BuildTool.sorter, Cell(9, 1), 3),
      ],
      junctions: [],
      beats: 55,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(10, 0), 1),
        (BuildTool.straight, Cell(16, 3), 1),
        (BuildTool.copy, Cell(3, 5), 2),
      ],
      junctions: [(Cell(6, 5), 1), (Cell(10, 5), 2)],
      beats: 25,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.transceiver, Cell(10, 0), 1),
        (BuildTool.elbow, Cell(16, 3), 3),
        (BuildTool.copy, Cell(3, 5), 2),
      ],
      junctions: [(Cell(6, 5), 1), (Cell(10, 5), 2)],
      beats: 29,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        ..._twoPlates,
        (BuildTool.straight, Cell(15, 1), 1),
        (BuildTool.invert, Cell(18, 7), 1),
      ],
      junctions: [(Cell(14, 1), 1), (Cell(16, 1), 1)],
      beats: 39,
      stars: 3,
    ),
    (
      fits: [..._twoPlates, (BuildTool.invert, Cell(18, 7), 1)],
      junctions: [],
      beats: 41,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.toggle, Cell(14, 1), 1),
        (BuildTool.clock, Cell(9, 4), 1),
        (BuildTool.straight, Cell(3, 6), 1),
      ],
      junctions: [],
      beats: 50,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.toggle, Cell(14, 1), 1),
        (BuildTool.clock, Cell(9, 4), 1),
        (BuildTool.elbow, Cell(3, 6), 2),
      ],
      junctions: [],
      beats: 52,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 2),
        (BuildTool.straight, Cell(5, 5), 1),
        (BuildTool.transceiver, Cell(7, 5), 1),
        (BuildTool.toggle, Cell(8, 8), 1),
      ],
      junctions: [(Cell(2, 5), 2)],
      beats: 32,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 2),
        (BuildTool.elbow, Cell(5, 5), 2),
        (BuildTool.toggle, Cell(8, 8), 1),
        (BuildTool.transceiver, Cell(7, 7), 1),
      ],
      junctions: [(Cell(2, 5), 2)],
      beats: 34,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.straight, Cell(4, 1), 1),
        (BuildTool.clock, Cell(5, 1), 2),
        (BuildTool.directionalAntenna, Cell(5, 4), 4),
      ],
      junctions: [],
      beats: 24,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.elbow, Cell(4, 1), 1),
        (BuildTool.clock, Cell(5, 1), 2),
        (BuildTool.directionalAntenna, Cell(5, 4), 4),
      ],
      junctions: [],
      beats: 28,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 2),
        (BuildTool.directionalAntenna, Cell(4, 1), 2),
        (BuildTool.directionalAntenna, Cell(2, 7), 2),
        (BuildTool.transceiver, Cell(6, 7), 1),
      ],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 2),
        (BuildTool.directionalAntenna, Cell(4, 1), 2),
        (BuildTool.transceiver, Cell(5, 6), 1),
        (BuildTool.directionalAntenna, Cell(2, 7), 2),
      ],
      junctions: [],
      beats: 21,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(2, 4), 1),
        (BuildTool.turn, Cell(2, 5), 1),
        (BuildTool.elbow, Cell(6, 8), 4),
        (BuildTool.clock, Cell(12, 6), 3),
      ],
      junctions: [],
      beats: 47,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(2, 4), 1),
        (BuildTool.turn, Cell(2, 5), 1),
        (BuildTool.straight, Cell(6, 8), 2),
        (BuildTool.clock, Cell(12, 6), 3),
      ],
      junctions: [],
      beats: 52,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.toggle, Cell(10, 4), 1),
        (BuildTool.straight, Cell(10, 6), 2),
        (BuildTool.invert, Cell(8, 10), 2),
      ],
      junctions: [],
      beats: 80,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.toggle, Cell(10, 4), 1),
        (BuildTool.elbow, Cell(10, 6), 3),
        (BuildTool.invert, Cell(8, 10), 2),
      ],
      junctions: [],
      beats: 84,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(9, 1), 2),
        (BuildTool.clock, Cell(9, 2), 2),
        (BuildTool.directionalAntenna, Cell(5, 4), 3),
        (BuildTool.junction, Cell(14, 9), 3),
        (BuildTool.invert, Cell(12, 11), 1),
      ],
      junctions: [],
      beats: 37,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(9, 1), 2),
        (BuildTool.clock, Cell(9, 2), 2),
        (BuildTool.invert, Cell(12, 3), 1),
        (BuildTool.directionalAntenna, Cell(5, 4), 4),
        (BuildTool.junction, Cell(14, 9), 2),
      ],
      junctions: [],
      beats: 40,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.sorter, Cell(4, 1), 3),
        (BuildTool.clock, Cell(6, 1), 4),
        (BuildTool.clock, Cell(12, 3), 6),
        (BuildTool.straight, Cell(4, 3), 1),
      ],
      junctions: [(Cell(5, 3), 2)],
      beats: 71,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.sorter, Cell(4, 1), 3),
        (BuildTool.clock, Cell(6, 1), 4),
        (BuildTool.clock, Cell(12, 3), 6),
      ],
      junctions: [],
      beats: 77,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(8, 2), 4),
        (BuildTool.directionalAntenna, Cell(8, 6), 2),
        (BuildTool.straight, Cell(10, 6), 1),
        (BuildTool.invert, Cell(3, 6), 1),
      ],
      junctions: [],
      beats: 19,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(8, 2), 4),
        (BuildTool.directionalAntenna, Cell(8, 6), 2),
        (BuildTool.elbow, Cell(10, 6), 2),
        (BuildTool.invert, Cell(3, 6), 1),
      ],
      junctions: [],
      beats: 25,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(8, 2), 4),
        (BuildTool.directionalAntenna, Cell(8, 6), 2),
        (BuildTool.straight, Cell(10, 6), 1),
        (BuildTool.invert, Cell(9, 2), 1),
      ],
      junctions: [],
      beats: 19,
      stars: 3,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.straight, Cell(6, 2), 1),
        (BuildTool.clock, Cell(15, 2), 1),
        (BuildTool.copy, Cell(2, 5), 2),
      ],
      junctions: [(Cell(6, 8), 2)],
      beats: 28,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.elbow, Cell(6, 2), 3),
        (BuildTool.clock, Cell(15, 2), 1),
        (BuildTool.copy, Cell(2, 5), 2),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.omniAntenna, Cell(8, 0), 1),
        (BuildTool.turn, Cell(2, 3), 1),
        (BuildTool.invert, Cell(7, 2), 2),
        (BuildTool.clock, Cell(7, 4), 2),
      ],
      junctions: [(Cell(2, 4), 1)],
      beats: 40,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.omniAntenna, Cell(8, 0), 1),
        (BuildTool.turn, Cell(2, 3), 1),
        (BuildTool.invert, Cell(7, 2), 2),
        (BuildTool.clock, Cell(7, 4), 2),
      ],
      junctions: [(Cell(2, 4), 2)],
      beats: 44,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 2), 1),
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.toggle, Cell(8, 2), 1),
        (BuildTool.invert, Cell(1, 0), 1),
      ],
      junctions: [],
      beats: 28,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 2), 1),
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.toggle, Cell(8, 2), 1),
        (BuildTool.invert, Cell(3, 4), 1),
      ],
      junctions: [(Cell(2, 3), 1), (Cell(2, 4), 2)],
      beats: 26,
      stars: 3,
    ),
  ],
  [
    (
      fits: [
        ...doubleSpiralDelivery,
        (BuildTool.straight, Cell(6, 4), 2),
        (BuildTool.elbow, Cell(5, 4), 3),
        (BuildTool.junction, Cell(9, 1), 1),
        (BuildTool.transceiver, Cell(19, 5), 1),
        (BuildTool.directionalAntenna, Cell(16, 3), 2),
        (BuildTool.omniAntenna, Cell(13, 3), 1),
      ],
      junctions: [],
      beats: 107,
      stars: 5,
    ),
    (
      fits: [
        ...doubleSpiralShortcut,
        (BuildTool.straight, Cell(6, 4), 2),
        (BuildTool.elbow, Cell(5, 4), 3),
        (BuildTool.junction, Cell(9, 1), 1),
        (BuildTool.transceiver, Cell(19, 5), 1),
        (BuildTool.directionalAntenna, Cell(16, 3), 2),
        (BuildTool.omniAntenna, Cell(13, 3), 1),
      ],
      junctions: [],
      beats: 101,
      stars: 3,
    ),
    (
      fits: [
        ...doubleSpiralDelivery,
        (BuildTool.elbow, Cell(6, 4), 2),
        (BuildTool.straight, Cell(5, 4), 1),
        (BuildTool.junction, Cell(9, 1), 1),
        (BuildTool.transceiver, Cell(19, 5), 1),
        (BuildTool.directionalAntenna, Cell(16, 3), 2),
        (BuildTool.omniAntenna, Cell(13, 3), 1),
      ],
      junctions: [],
      beats: 105,
      stars: 5,
    ),
  ],
];
