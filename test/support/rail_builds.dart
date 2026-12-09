import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'maze_replay.dart';
import 'memory_builds.dart';

final railBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.tripSwitch, Cell(7, 3), 1)],
      junctions: [(Cell(8, 3), 2)],
      beats: 19,
      stars: 3,
    ),
    (
      fits: [(BuildTool.tripSwitch, Cell(8, 5), 1)],
      junctions: [],
      beats: 31,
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
      fits: [(BuildTool.tripSwitch, Cell(8, 5), 1)],
      junctions: [],
      beats: 63,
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
  // Customs Ferry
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
  // Deck Crew
  [
    (
      fits: [
        (BuildTool.copy, Cell(3, 4), 4),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
        (BuildTool.junction, Cell(14, 7), 2),
      ],
      junctions: [],
      beats: 19,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(3, 4), 4),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
      ],
      junctions: [],
      beats: 29,
      stars: 5,
    ),
  ],
  // Bonded Transfer
  [
    (
      fits: [
        (BuildTool.tripSwitch, Cell(1, 2), 1),
        (BuildTool.tripSwitch, Cell(6, 3), 1),
        (BuildTool.write, Cell(5, 1), 1),
        (BuildTool.read, Cell(7, 4), 1),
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
        (BuildTool.write, Cell(5, 1), 1),
        (BuildTool.read, Cell(7, 4), 1),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
  ],
  // Pilot Radio
  [
    (
      fits: [
        (BuildTool.copy, Cell(3, 4), 4),
        (BuildTool.directionalAntenna, Cell(8, 0), 3),
        (BuildTool.tripSwitch, Cell(9, 0), 1),
        (BuildTool.junction, Cell(14, 7), 2),
      ],
      junctions: [],
      beats: 19,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(3, 4), 4),
        (BuildTool.directionalAntenna, Cell(8, 0), 3),
        (BuildTool.tripSwitch, Cell(9, 0), 1),
      ],
      junctions: [],
      beats: 29,
      stars: 5,
    ),
  ],
  // Second Sailing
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
  // Held at Dock
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 2),
        (BuildTool.tripSwitch, Cell(3, 5), 1),
        (BuildTool.read, Cell(11, 6), 1),
        (BuildTool.xor, Cell(12, 2), 1),
        (BuildTool.junction, Cell(9, 8), 2),
      ],
      junctions: [],
      beats: 26,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 2),
        (BuildTool.tripSwitch, Cell(3, 5), 1),
        (BuildTool.read, Cell(11, 6), 1),
        (BuildTool.xor, Cell(12, 2), 1),
      ],
      junctions: [],
      beats: 36,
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
  // Cargo Manifest
  [
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.tripSwitch, Cell(3, 2), 1),
        (BuildTool.transceiver, Cell(4, 0), 1),
        (BuildTool.and, Cell(14, 2), 1),
        (BuildTool.junction, Cell(9, 8), 2),
      ],
      junctions: [],
      beats: 28,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(2, 2), 4),
        (BuildTool.tripSwitch, Cell(3, 2), 1),
        (BuildTool.transceiver, Cell(4, 0), 1),
        (BuildTool.and, Cell(14, 2), 1),
      ],
      junctions: [],
      beats: 38,
      stars: 5,
    ),
  ],
  // Closing Time
  [
    (
      fits: [
        (BuildTool.invert, Cell(1, 0), 1),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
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
  // Berth Ledger
  [
    (
      fits: [
        (BuildTool.write, Cell(1, 0), 1),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
        (BuildTool.tripSwitch, Cell(2, 1), 1),
        (BuildTool.read, Cell(5, 2), 1),
      ],
      junctions: [],
      beats: 32,
      stars: 5,
    ),
    (
      fits: [
        (BuildTool.write, Cell(1, 0), 1),
        (BuildTool.tripSwitch, Cell(5, 0), 1),
        (BuildTool.tripSwitch, Cell(2, 1), 1),
        (BuildTool.read, Cell(5, 2), 1),
        (BuildTool.junction, Cell(8, 0), 3),
      ],
      junctions: [],
      beats: 28,
      stars: 3,
    ),
  ],
  [
    for (final route in memoryBuilds.last)
      (
        fits: [...route.fits, (BuildTool.tripSwitch, const Cell(13, 0), 1)],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
      ),
  ],
];
