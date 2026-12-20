import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';
import 'plate_passages.dart';
import 'memory_builds.dart';
import 'radio_builds.dart';

final _sideSlipBuilds = <ReplayRoute>[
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
];

final _storedTransferBuilds = <ReplayRoute>[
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
];

List<ReplayRoute> _gateBuilds({required bool ferry}) => [
  for (final short in [true, false])
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.tripSwitch, Cell(7, 5), 1),
        (ferry ? BuildTool.and : BuildTool.xor, Cell(8, 4), 2),
        if (ferry) (BuildTool.write, Cell(3, 0), 1)
        else if (short) (BuildTool.read, Cell(5, 0), 1),
        if (short) (BuildTool.junction, Cell(8, 2), 3),
      ],
      junctions: [],
      beats: short ? 23 : 29,
      stars: short ? 3 : 5,
    ),
];

final _ferryBuilds = _gateBuilds(ferry: true);

final railBuilds = <List<ReplayRoute>>[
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
  [
    _sideSlipBuilds.first,
    withPassages(_sideSlipBuilds.last, [(BuildTool.invert, Cell(11, 3), 4)]),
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
        (BuildTool.tripSwitch, Cell(5, 1), 1),
        (BuildTool.junction, Cell(6, 2), 3),
      ],
      junctions: [],
      beats: 22,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 2), 1),
      ],
      junctions: [],
      beats: 30,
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
        (BuildTool.invert, Cell(8, 6), 1),
        (BuildTool.tripSwitch, Cell(7, 0), 1),
        (BuildTool.tripSwitch, Cell(6, 3), 1),
        (BuildTool.junction, Cell(7, 3), 3),
      ],
      junctions: [],
      beats: 21,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 3), 4),
        (BuildTool.tripSwitch, Cell(11, 1), 1),
        (BuildTool.tripSwitch, Cell(3, 0), 1),
        (BuildTool.write, Cell(0, 2), 1),
        (BuildTool.invert, Cell(6, 3), 1),
      ],
      junctions: [],
      beats: 33,
      stars: 5,
    ),
  ],
  [
    for (final route in _storedTransferBuilds)
      (
        fits: [
          if (route.stars == 3) (BuildTool.invert, Cell(11, 3), 1),
          for (final fit in route.fits)
            if (fit.$1 != BuildTool.read && fit.$1 != BuildTool.sorter) fit,
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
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
        (BuildTool.tripSwitch, Cell(8, 1), 1),
        (BuildTool.write, Cell(3, 3), 1),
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
        (BuildTool.tripSwitch, Cell(6, 3), 1),
        (BuildTool.toggle, Cell(5, 2), 1),
        (BuildTool.turn, Cell(1, 2), 1),
        (BuildTool.invert, Cell(8, 7), 2),
        (BuildTool.junction, Cell(10, 5), 3),
      ],
      junctions: [],
      beats: 35,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.tripSwitch, Cell(6, 3), 1),
        (BuildTool.toggle, Cell(5, 2), 1),
        (BuildTool.turn, Cell(1, 2), 1),
        (BuildTool.write, Cell(6, 4), 1),
      ],
      junctions: [],
      beats: 45,
      stars: 5,
    ),
  ],
  // Traveling Bend
  [
    withPassages(
      _sideSlipBuilds.first,
      [
        ...passage([(2, 1), (2, 3)]),
        ...passage([(2, 3), (2, 4), (4, 4)]),
        (BuildTool.invert, Cell(11, 3), 2),
      ],
    ),
    withPassages(
      _sideSlipBuilds.last,
      [
        ...passage([(2, 1), (2, 2), (3, 2), (3, 4), (4, 4)]),
        (BuildTool.invert, Cell(11, 3), 2),
      ],
    ),
  ],
  _gateBuilds(ferry: false),
  // Opposing Traffic
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 4), 1),
        (BuildTool.write, Cell(5, 3), 1),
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
        (BuildTool.write, Cell(5, 3), 1),
        (BuildTool.tripSwitch, Cell(6, 5), 1),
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
        (BuildTool.write, Cell(5, 0), 1),
        (BuildTool.tripSwitch, Cell(7, 0), 1),
      ],
      junctions: [],
      beats: 21,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.invert, Cell(1, 0), 1),
        (BuildTool.write, Cell(5, 0), 1),
        (BuildTool.tripSwitch, Cell(7, 0), 1),
        (BuildTool.tripSwitch, Cell(4, 1), 1),
        (BuildTool.junction, Cell(8, 0), 3),
      ],
      junctions: [],
      beats: 17,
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
          if (short) (BuildTool.junction, Cell(8, 0), 3)
          else (BuildTool.invert, Cell(6, 0), 1),
        ],
        junctions: <(Cell, int)>[],
        beats: short ? 26 : 30,
        stars: (short ? 3 : 5) | (upperBerth ? 8 : 0),
      ),
  ],
  // Waiting Ferry
  [
    withPassages(_ferryBuilds.first, passage([(3, 2), (7, 2)])),
    withPassages(_ferryBuilds.last, [
      ...passage([(3, 2), (4, 2), (4, 3), (5, 3)]),
      ...passage([(5, 3), (6, 3), (6, 2), (7, 2)]),
    ], extraBeats: 4),
  ],
  // Double Transfer
  [
    withPassages((
      fits: _storedTransferBuilds.first.fits.where((f) => f.$1 != BuildTool.write).toList(),
      junctions: [],
      beats: 25,
      stars: 3,
    ), [
      ...passage([(1, 1), (3, 1)]),
      ...passage([(3, 1), (5, 1)]),
      ...passage([(7, 1), (11, 1)]),
    ]),
    withPassages(_storedTransferBuilds.last, [
      ...passage([(1, 1), (2, 1), (2, 2), (3, 2)]),
      ...passage([(3, 2), (4, 2), (4, 1), (5, 1)]),
      ...passage([(7, 1), (8, 1), (8, 0), (10, 0), (10, 1), (11, 1)]),
    ], extraBeats: 8),
  ],
  [
    for (final route in radioBuilds[radioLinks.finale.slot - 1].take(2))
      (
        fits: [
          ...route.fits,
          (BuildTool.tripSwitch, route.stars & 4 != 0 ? const Cell(15, 6) : const Cell(16, 3), 1),
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars & 7,
      ),
  ],
  [
    for (final route in memoryBuilds[routeMemory.finale.slot - 1])
      (
        fits: [
          for (final fit in route.fits)
            if (fit.$2 != const Cell(9, 7)) fit,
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
