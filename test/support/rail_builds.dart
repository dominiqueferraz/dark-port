import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';
import 'plate_passages.dart';
import 'memory_builds.dart';

final _railCampaignBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.tripSwitch, Cell(7, 3), 1)],
      junctions: [(Cell(8, 3), 2)],
      beats: 19,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 0), 1)],
      junctions: [(Cell(2, 3), 1)],
      beats: 25,
      stars: 5,
    ),
  ],
  [
    (
      fits: [(BuildTool.tripSwitch, Cell(7, 3), 1)],
      junctions: [(Cell(8, 3), 2)],
      beats: 39,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(4, 0), 1)],
      junctions: [(Cell(2, 3), 1)],
      beats: 51,
      stars: 5,
    ),
  ],
  // Side Slip
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(7, 1), 1),
        (BuildTool.junction, Cell(11, 4), 2),
      ],
      junctions: [],
      beats: 11,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(7, 1), 1)],
      junctions: [],
      beats: 21,
      stars: 5,
    ),
  ],
  // Call Ahead
  [
    (
      fits: [
        (BuildTool.clock, Cell(6, 3), 1),
        (BuildTool.tripSwitch, Cell(3, 4), 1),
        (BuildTool.junction, Cell(3, 6), 2),
      ],
      junctions: [],
      beats: 16,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.clock, Cell(6, 3), 1),
        (BuildTool.tripSwitch, Cell(1, 6), 1),
      ],
      junctions: [],
      beats: 28,
      stars: 5,
    ),
  ],
  // Middle Landing
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 2), 1),
        (BuildTool.tripSwitch, Cell(6, 3), 1),
        (BuildTool.junction, Cell(13, 1), 2),
      ],
      junctions: [],
      beats: 22,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 2), 1),
        (BuildTool.tripSwitch, Cell(6, 3), 1),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
  ],
  // Receipt Transfer
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 1), 1),
        (BuildTool.elbow, Cell(12, 4), 3),
        (BuildTool.invert, Cell(11, 1), 2),
      ],
      junctions: [],
      beats: 22,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 1), 1),
        (BuildTool.straight, Cell(12, 4), 1),
        (BuildTool.invert, Cell(11, 1), 2),
      ],
      junctions: [],
      beats: 30,
      stars: 5,
    ),
  ],
  // Switch Timing
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 4),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
        (BuildTool.junction, Cell(5, 3), 3),
      ],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 4),
        (BuildTool.tripSwitch, Cell(9, 0), 1),
      ],
      junctions: [],
      beats: 21,
      stars: 5,
    ),
  ],
  // Stored Transfer
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(5, 1), 1),
        (BuildTool.tripSwitch, Cell(11, 2), 1),
        (BuildTool.read, Cell(1, 4), 2),
        (BuildTool.sorter, Cell(6, 4), 3),
        (BuildTool.write, Cell(1, 1), 1),
        (BuildTool.junction, Cell(11, 1), 3),
      ],
      junctions: [],
      beats: 25,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(5, 1), 1),
        (BuildTool.tripSwitch, Cell(11, 2), 1),
        (BuildTool.read, Cell(1, 4), 2),
        (BuildTool.sorter, Cell(6, 4), 3),
        (BuildTool.write, Cell(13, 1), 1),
      ],
      junctions: [],
      beats: 33,
      stars: 5,
    ),
  ],
  // Radio Trigger
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 4),
        (BuildTool.directionalAntenna, Cell(6, 0), 3),
        (BuildTool.tripSwitch, Cell(9, 0), 1),
        (BuildTool.junction, Cell(9, 3), 3),
      ],
      junctions: [],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 4),
        (BuildTool.directionalAntenna, Cell(6, 0), 3),
        (BuildTool.tripSwitch, Cell(11, 1), 1),
      ],
      junctions: [],
      beats: 29,
      stars: 5,
    ),
  ],
  // Alternate Return
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(4, 3), 1),
        (BuildTool.toggle, Cell(3, 2), 1),
        (BuildTool.invert, Cell(6, 8), 2),
        (BuildTool.junction, Cell(10, 5), 3),
      ],
      junctions: [],
      beats: 35,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(4, 3), 1),
        (BuildTool.toggle, Cell(3, 2), 1),
        (BuildTool.invert, Cell(6, 8), 2),
      ],
      junctions: [],
      beats: 45,
      stars: 5,
    ),
  ],
  // Waiting Input
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.tripSwitch, Cell(7, 5), 1),
        (BuildTool.xor, Cell(8, 4), 2),
        (BuildTool.read, Cell(5, 0), 1),
        (BuildTool.junction, Cell(8, 2), 3),
      ],
      junctions: [],
      beats: 23,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.tripSwitch, Cell(7, 5), 1),
        (BuildTool.xor, Cell(8, 4), 2),
        (BuildTool.read, Cell(10, 0), 2),
      ],
      junctions: [],
      beats: 29,
      stars: 5,
    ),
  ],
  // Opposing Traffic
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 4), 1),
        (BuildTool.tripSwitch, Cell(6, 5), 1),
        (BuildTool.invert, Cell(7, 6), 2),
        (BuildTool.junction, Cell(13, 3), 2),
      ],
      junctions: [],
      beats: 54,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 4), 1),
        (BuildTool.tripSwitch, Cell(6, 5), 1),
        (BuildTool.invert, Cell(7, 6), 2),
      ],
      junctions: [],
      beats: 74,
      stars: 5,
    ),
  ],
  // Shared Plate
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.transceiver, Cell(4, 0), 1),
        (BuildTool.and, Cell(10, 6), 4),
        (BuildTool.tripSwitch, Cell(8, 0), 1),
        (BuildTool.junction, Cell(4, 2), 3),
      ],
      junctions: [],
      beats: 24,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.transceiver, Cell(4, 0), 1),
        (BuildTool.and, Cell(10, 6), 4),
        (BuildTool.tripSwitch, Cell(4, 5), 1),
      ],
      junctions: [],
      beats: 30,
      stars: 5,
    ),
  ],
  // Closing Time
  [
    (
      fits: [
        (BuildTool.invert, Cell(1, 0), 1),
      ],
      junctions: [],
      beats: 17,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(1, 0), 1),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
        (BuildTool.junction, Cell(6, 0), 3),
      ],
      junctions: [],
      beats: 13,
      stars: 3,
    ),
  ],
  // Middle Track
  [
    for (final (short, upperBerth) in [
      (false, true), (true, false), (false, false), (true, true),
    ])
      (
        fits: [
          (BuildTool.write, Cell(1, 0), 1),
          (BuildTool.tripSwitch, switch ((short, upperBerth)) {
            (false, false) => const Cell(4, 0),
            (true, false) => const Cell(5, 0),
            _ => const Cell(6, 1),
          }, 1),
          (BuildTool.tripSwitch, Cell(2, 1), 1),
          (BuildTool.read, Cell(5, 2), 1),
          if (short) (BuildTool.junction, Cell(8, 0), 3),
        ],
        junctions: <(Cell, int)>[],
        beats: short ? 28 : 32,
        stars: (short ? 3 : 5) | (upperBerth ? 8 : 0),
      ),
  ],
  [
    for (final route in memoryBuilds[routeMemory.finale.slot - 1])
      (
        fits: [
          ...route.fits,
          (
            BuildTool.tripSwitch,
            route.stars & 4 != 0 ? const Cell(15, 8) : const Cell(16, 5),
            1,
          ),
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
      ),
  ],
];

final railBuilds = <List<ReplayRoute>>[
  ..._railCampaignBuilds,
  // Traveling Bend
  [
    withPassages(
      _railCampaignBuilds[2].first,
      passage([(2, 1), (2, 4), (4, 4)]),
    ),
    withPassages(
      _railCampaignBuilds[2].last,
      passage([(2, 1), (2, 2), (3, 2), (3, 4), (4, 4)]),
    ),
  ],
  // Double Transfer
  [
    withPassages(_railCampaignBuilds[7].first, [
      ...passage([(1, 1), (5, 1)]),
      ...passage([(7, 1), (11, 1)]),
    ]),
    withPassages(_railCampaignBuilds[7].last, [
      ...passage([(1, 1), (2, 1), (2, 2), (3, 2)]),
      ...passage([(3, 2), (4, 2), (4, 1), (5, 1)]),
      ...passage([(7, 1), (8, 1), (8, 0), (10, 0), (10, 1), (11, 1)]),
    ], extraBeats: 8),
  ],
  // Waiting Ferry
  [
    withPassages(_railCampaignBuilds[10].first, passage([(3, 2), (7, 2)])),
    withPassages(_railCampaignBuilds[10].last, [
      ...passage([(3, 2), (4, 2), (4, 3), (5, 3)]),
      ...passage([(5, 3), (6, 3), (6, 2), (7, 2)]),
    ], extraBeats: 4),
  ],
  // Stop Check
  [
    (
      fits: const [
        (BuildTool.tripSwitch, Cell(1, 5), 1),
        (BuildTool.straight, Cell(3, 5), 1),
        (BuildTool.tripSwitch, Cell(4, 6), 1),
        (BuildTool.copy, Cell(6, 7), 2),
      ],
      junctions: const [(Cell(4, 5), 2)],
      beats: 32,
      stars: 3,
    ),
    (
      fits: const [
        (BuildTool.tripSwitch, Cell(2, 3), 1),
        (BuildTool.tripSwitch, Cell(4, 2), 1),
        (BuildTool.copy, Cell(6, 7), 2),
      ],
      junctions: const [(Cell(2, 5), 1)],
      beats: 42,
      stars: 5,
    ),
  ],
];
