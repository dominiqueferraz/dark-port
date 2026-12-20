import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'group_builds.dart';
import 'maze_replay.dart';
import 'plate_passages.dart';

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
const _radioCampaignBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.transceiver, Cell(8, 2), 1)],
      junctions: [(Cell(1, 2), 1)],
      beats: 9,
      stars: 3,
    ),
    (
      fits: [(BuildTool.transceiver, Cell(8, 0), 1)],
      junctions: [(Cell(1, 2), 2), (Cell(10, 2), 2)],
      beats: 13,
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
      junctions: [(Cell(1, 3), 1)],
      beats: 9,
      stars: 3,
    ),
    (
      fits: [(BuildTool.directionalAntenna, Cell(4, 3), 2)],
      junctions: [(Cell(1, 3), 2), (Cell(12, 3), 2)],
      beats: 22,
      stars: 5,
    ),
  ],
  [
    (
      fits: _channelPair,
      junctions: [(Cell(11, 4), 2)],
      beats: 26,
      stars: 3,
    ),
    (
      fits: _channelPair,
      junctions: [(Cell(9, 4), 2)],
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
        (BuildTool.clock, Cell(12, 3), 1),
      ],
      junctions: [],
      beats: 12,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.directionalAntenna, Cell(3, 3), 1),
        (BuildTool.turn, Cell(11, 3), 1),
        (BuildTool.clock, Cell(12, 3), 1),
        (BuildTool.elbow, Cell(11, 0), 2),
      ],
      junctions: [(Cell(1, 3), 2)],
      beats: 25,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(3, 0), 1),
        (BuildTool.transceiver, Cell(8, 4), 1),
        (BuildTool.turn, Cell(9, 4), 1),
      ],
      junctions: [(Cell(1, 3), 1)],
      beats: 16,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(3, 0), 1),
        (BuildTool.turn, Cell(9, 4), 1),
        (BuildTool.transceiver, Cell(4, 6), 1),
      ],
      junctions: [],
      beats: 19,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(1, 6), 1),
        (BuildTool.copy, Cell(2, 6), 4),
        (BuildTool.directionalAntenna, Cell(2, 3), 2),
      ],
      junctions: [(Cell(4, 6), 1), (Cell(6, 6), 2)],
      beats: 14,
      stars: 3,
    ),
    (
      fits: [..._remoteClock, (BuildTool.straight, Cell(5, 7), 1)],
      junctions: [(Cell(4, 7), 2), (Cell(6, 7), 1)],
      beats: 16,
      stars: 1,
    ),
    (fits: _remoteClock, junctions: [], beats: 20, stars: 5),
  ],
  [
    (
      fits: [
        ..._crossedChannels,
        (BuildTool.junction, Cell(13, 11), 1),
        (BuildTool.straight, Cell(4, 5), 1),
        (BuildTool.copy, Cell(1, 3), 2),
      ],
      junctions: [(Cell(1, 5), 2), (Cell(5, 5), 2)],
      beats: 34,
      stars: 3,
    ),
    (
      fits: [
        ..._crossedChannels,
        (BuildTool.straight, Cell(13, 11), 2),
        (BuildTool.copy, Cell(1, 3), 2),
      ],
      junctions: [],
      beats: 38,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.straight, Cell(9, 3), 1),
        (BuildTool.transceiver, Cell(5, 6), 1),
        (BuildTool.clock, Cell(6, 6), 2),
      ],
      junctions: [],
      beats: 37,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.elbow, Cell(9, 3), 4),
        (BuildTool.transceiver, Cell(5, 6), 1),
        (BuildTool.clock, Cell(6, 6), 2),
        (BuildTool.invert, Cell(10, 8), 1),
      ],
      junctions: [],
      beats: 41,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.invert, Cell(7, 0), 2),
        (BuildTool.sorter, Cell(9, 1), 3),
        (BuildTool.turn, Cell(9, 4), 1),
        (BuildTool.turn, Cell(6, 1), 3),
        (BuildTool.straight, Cell(10, 7), 1),
        (BuildTool.invert, Cell(7, 7), 2),
      ],
      junctions: [(Cell(11, 7), 2)],
      beats: 83,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(8, 0), 2),
        (BuildTool.sorter, Cell(9, 1), 3),
        (BuildTool.turn, Cell(9, 4), 1),
        (BuildTool.turn, Cell(6, 1), 3),
        (BuildTool.invert, Cell(9, 8), 2),
      ],
      junctions: [],
      beats: 85,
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
      junctions: [(Cell(6, 3), 1), (Cell(6, 5), 1), (Cell(10, 5), 2)],
      beats: 25,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.transceiver, Cell(10, 0), 1),
        (BuildTool.elbow, Cell(16, 3), 3),
        (BuildTool.copy, Cell(3, 5), 4),
      ],
      junctions: [(Cell(6, 3), 2), (Cell(6, 5), 1), (Cell(10, 5), 2)],
      beats: 29,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        ..._twoPlates,
        (BuildTool.invert, Cell(17, 1), 1),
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
        (BuildTool.clock, Cell(10, 4), 2),
        (BuildTool.straight, Cell(2, 6), 1),
      ],
      junctions: [(Cell(3, 4), 1)],
      beats: 57,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.toggle, Cell(14, 1), 1),
        (BuildTool.clock, Cell(10, 4), 2),
        (BuildTool.elbow, Cell(2, 6), 2),
      ],
      junctions: [(Cell(3, 4), 1)],
      beats: 55,
      stars: 3,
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
        (BuildTool.straight, Cell(5, 1), 1),
        (BuildTool.clock, Cell(6, 1), 1),
        (BuildTool.turn, Cell(3, 1), 3),
        (BuildTool.directionalAntenna, Cell(6, 4), 4),
        (BuildTool.invert, Cell(1, 1), 2),
      ],
      junctions: [],
      beats: 25,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.elbow, Cell(5, 1), 1),
        (BuildTool.clock, Cell(6, 1), 1),
        (BuildTool.turn, Cell(3, 1), 3),
        (BuildTool.directionalAntenna, Cell(6, 4), 4),
      ],
      junctions: [],
      beats: 29,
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
        (BuildTool.clock, Cell(11, 5), 3),
        (BuildTool.invert, Cell(9, 0), 2),
      ],
      junctions: [],
      beats: 39,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(2, 4), 1),
        (BuildTool.turn, Cell(2, 5), 1),
        (BuildTool.straight, Cell(6, 8), 2),
        (BuildTool.clock, Cell(7, 10), 3),
      ],
      junctions: [],
      beats: 44,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.copy, Cell(8, 1), 2),
        (BuildTool.invert, Cell(3, 1), 1),
        (BuildTool.toggle, Cell(2, 3), 3),
        (BuildTool.invert, Cell(2, 6), 1),
        (BuildTool.straight, Cell(3, 2), 1),
      ],
      junctions: [],
      beats: 104,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(8, 1), 2),
        (BuildTool.invert, Cell(3, 1), 1),
        (BuildTool.toggle, Cell(2, 3), 3),
        (BuildTool.invert, Cell(8, 2), 1),
        (BuildTool.elbow, Cell(3, 2), 2),
      ],
      junctions: [],
      beats: 116,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.clock, Cell(9, 1), 1),
        (BuildTool.clock, Cell(9, 2), 1),
        (BuildTool.directionalAntenna, Cell(5, 4), 3),
        (BuildTool.junction, Cell(13, 9), 3),
        (BuildTool.invert, Cell(12, 11), 1),
      ],
      junctions: [],
      beats: 35,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(9, 1), 1),
        (BuildTool.clock, Cell(9, 2), 1),
        (BuildTool.invert, Cell(12, 3), 1),
        (BuildTool.directionalAntenna, Cell(5, 4), 4),
        (BuildTool.junction, Cell(13, 9), 2),
      ],
      junctions: [],
      beats: 40,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.omniAntenna, Cell(4, 4), 1),
        (BuildTool.turn, Cell(2, 0), 2),
        (BuildTool.clock, Cell(3, 0), 1),
      ],
      junctions: [],
      beats: 37,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.omniAntenna, Cell(4, 4), 1),
        (BuildTool.invert, Cell(4, 1), 1),
        (BuildTool.turn, Cell(2, 0), 2),
        (BuildTool.clock, Cell(3, 0), 1),
        (BuildTool.junction, Cell(5, 1), 3),
      ],
      junctions: [],
      beats: 33,
      stars: 3,
    ),
  ],
  [
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 2), 1),
        (BuildTool.copy, Cell(1, 2), 2),
        (BuildTool.toggle, Cell(7, 0), 1),
        (BuildTool.invert, Cell(2, 4), 1),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.transceiver, Cell(7, 2), 1),
        (BuildTool.copy, Cell(1, 2), 2),
        (BuildTool.toggle, Cell(7, 0), 1),
        (BuildTool.invert, Cell(3, 0), 1),
        (BuildTool.junction, Cell(2, 2), 2),
      ],
      junctions: [],
      beats: 28,
      stars: 3,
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
        (BuildTool.sorter, Cell(4, 1), 3),
        (BuildTool.clock, Cell(6, 1), 3),
        (BuildTool.clock, Cell(12, 2), 5),
        (BuildTool.straight, Cell(4, 3), 1),
      ],
      junctions: [(Cell(5, 3), 2)],
      beats: 83,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.sorter, Cell(4, 1), 3),
        (BuildTool.clock, Cell(6, 1), 3),
        (BuildTool.clock, Cell(12, 2), 5),
      ],
      junctions: [],
      beats: 92,
      stars: 5,
    ),
  ],
  [
    (
      fits: [
        ..._lastBroadcast,
        (BuildTool.clock, Cell(0, 5), 1),
        (BuildTool.straight, Cell(5, 1), 2),
        (BuildTool.elbow, Cell(6, 1), 4),
      ],
      junctions: [],
      beats: 100,
      stars: 13,
    ),
    (
      fits: [
        ..._lastBroadcast,
        (BuildTool.clock, Cell(3, 0), 1),
        ..._broadcastCut,
        (BuildTool.junction, Cell(9, 1), 3),
      ],
      junctions: [(Cell(2, 2), 1), (Cell(1, 3), 2)],
      beats: 74,
      stars: 3,
    ),
    (
      fits: [..._lastBroadcast, (BuildTool.clock, Cell(0, 5), 1), ..._broadcastCut],
      junctions: [(Cell(14, 1), 1)],
      beats: 94,
      stars: 9,
    ),
  ],
];

const _broadcastCut = <FitAction>[
  (BuildTool.elbow, Cell(5, 1), 1),
  (BuildTool.straight, Cell(6, 1), 1),
];

const _lastBroadcast = <FitAction>[
  (BuildTool.copy, Cell(3, 3), 2),
  (BuildTool.invert, Cell(1, 6), 1),
  (BuildTool.turn, Cell(4, 3), 1),
  (BuildTool.sorter, Cell(5, 3), 1),
  (BuildTool.turn, Cell(9, 5), 1),
  (BuildTool.toggle, Cell(10, 5), 1),
  (BuildTool.junction, Cell(8, 1), 1),
  (BuildTool.transceiver, Cell(12, 4), 1),
  (BuildTool.directionalAntenna, Cell(15, 3), 2),
  (BuildTool.omniAntenna, Cell(13, 0), 1),
];

final radioBuilds = [
  ..._radioCampaignBuilds,
  // Relay Yard
  [
    for (final beats in [16, 26, 29])
      (
        fits: [
          (BuildTool.transceiver, Cell(6, 1), 1),
          (BuildTool.transceiver, Cell(9, 1), 1),
          (BuildTool.sorter, Cell(13, 1), 1),
          if (beats == 16) ...[
            (BuildTool.invert, Cell(5, 1), 1),
            ...passage([(10, 1), (13, 1)]),
          ] else ...[
            ...passage([(10, 1), (11, 1), (11, 2), (10, 2), (10, 3), (11, 3)]),
            for (final fitting in passage([(11, 3), (12, 3), (12, 1), (13, 1)]))
              if (beats == 26 && fitting.$2 == const Cell(12, 2))
                (BuildTool.invert, Cell(12, 2), 4)
              else
                fitting,
          ],
        ],
        junctions: [(Cell(2, 1), beats == 16 ? 2 : 1), (Cell(4, 1), beats == 16 ? 1 : 2)],
        beats: beats,
        stars: beats == 16 ? 3 : 5,
      ),
  ],
  // Air Bridge
  [
    withPassages(
      _radioCampaignBuilds[9].first,
      [
        ...passage([(16, 7), (18, 7), (18, 8)]),
        ...passage([(18, 8), (18, 10)]),
      ],
      extraBeats: 1,
    ),
    withPassages(
      _radioCampaignBuilds[9].last,
      [
        ...passage([(16, 7), (17, 7), (17, 8)]),
        ...passage([(17, 8), (17, 9), (18, 9), (18, 10)]),
      ],
      extraBeats: 1,
    ),
  ],
  // Staggered Calls
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.copy, Cell(2, 3), 2),
          (BuildTool.directionalAntenna, Cell(4, 0), 2),
          (BuildTool.directionalAntenna, Cell(3, 9), short ? 2 : 1),
          (BuildTool.transceiver, short ? Cell(6, 7) : Cell(5, 6), 1),
          ...passage(
            short
                ? [(2, 3), (4, 3), (4, 1)]
                : [(2, 3), (3, 3), (3, 2), (4, 2), (4, 1)],
          ),
        ],
        junctions: <(Cell, int)>[],
        beats: short ? 18 : 24,
        stars: short ? 3 : 5,
      ),
  ],
];
