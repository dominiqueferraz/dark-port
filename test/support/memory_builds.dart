import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'radio_builds.dart';
import 'maze_replay.dart';
import 'plate_passages.dart';

final _memoryCampaignBuilds = <List<ReplayRoute>>[
  [
    (
      fits: [(BuildTool.read, Cell(3, 2), 1)],
      junctions: [(Cell(6, 2), 1)],
      beats: 13,
      stars: 5,
    ),
    (
      fits: [(BuildTool.read, Cell(2, 4), 1)],
      junctions: [(Cell(1, 2), 2), (Cell(6, 2), 1)],
      beats: 17,
      stars: 3,
    ),
  ],
  [
    (
      fits: [(BuildTool.write, Cell(1, 2), 1)],
      junctions: [(Cell(4, 2), 2)],
      beats: 24,
      stars: 5,
    ),
    (
      fits: [(BuildTool.write, Cell(1, 2), 1)],
      junctions: [(Cell(4, 2), 1)],
      beats: 20,
      stars: 3,
    ),
  ],
  [
    (
      fits: [(BuildTool.xor, Cell(6, 2), 1)],
      junctions: [(Cell(3, 1), 1)],
      beats: 14,
      stars: 5,
    ),
    (
      fits: [(BuildTool.xor, Cell(6, 2), 1)],
      junctions: [(Cell(3, 1), 2)],
      beats: 12,
      stars: 3,
    ),
  ],
  [
    (
      fits: [(BuildTool.and, Cell(2, 2), 3)],
      junctions: [(Cell(5, 0), 1)],
      beats: 12,
      stars: 3,
    ),
    (
      fits: [(BuildTool.and, Cell(2, 2), 3)],
      junctions: [(Cell(5, 0), 2)],
      beats: 16,
      stars: 5,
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
    (fits: _held, junctions: [], beats: 10, stars: 5),
    (
      fits: [..._held, (BuildTool.read, Cell(1, 2), 1), (BuildTool.junction, Cell(2, 0), 3)],
      junctions: [],
      beats: 8,
      stars: 3,
    ),
  ],
  [
    (
      fits: [..._dispatch, (BuildTool.junction, Cell(18, 4), 3)],
      junctions: [(Cell(3, 2), 1)],
      beats: 23,
      stars: 3,
    ),
    (
      fits: [..._dispatch, (BuildTool.read, Cell(18, 2), 1)],
      junctions: [(Cell(3, 2), 1)],
      beats: 37,
      stars: 5,
    ),
  ],
  [
    for (final route in radioBuilds[3])
      (
        fits: [
          for (final fit in route.fits)
            if (fit.$1 != BuildTool.omniAntenna) fit,
          if (route.beats == 30) (BuildTool.write, Cell(8, 4), 1),
          (BuildTool.read, Cell(8, 2), 1),
        ],
        junctions: route.junctions,
        beats: route.beats,
        stars: route.stars,
      ),
  ],
  [
    (
      fits: [
        ..._oneBehind,
        (BuildTool.toggle, Cell(2, 1), 2),
        (BuildTool.invert, Cell(1, 1), 2),
        (BuildTool.junction, Cell(6, 4), 3),
      ],
      junctions: [],
      beats: 87,
      stars: 3,
    ),
    (
      fits: [
        (BuildTool.copy, Cell(4, 2), 2),
        (BuildTool.toggle, Cell(2, 1), 2),
        (BuildTool.invert, Cell(1, 1), 2),
        (BuildTool.write, Cell(7, 0), 2),
      ],
      junctions: [],
      beats: 91,
      stars: 5,
    ),
  ],
  [
    for (final clearRegister in [false, true])
      for (final route in radioBuilds[24])
        (
          fits: [
            ...route.fits,
            if (clearRegister)
              (BuildTool.read, Cell(3, 6), 1)
            else ...[
              (BuildTool.write, Cell(1, 5), 1),
              (BuildTool.read, Cell(15, 8), 1),
            ],
          ],
          junctions: route.junctions,
          beats: route.beats,
          stars: route.stars | (clearRegister ? 8 : 0),
        ),
  ],
  _sampleReportBuilds(false),
  // Running Difference
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.invert, short ? Cell(12, 5) : Cell(10, 5), 1),
          (BuildTool.copy, Cell(5, 2), 1),
          (BuildTool.read, Cell(6, 2), 1),
          (BuildTool.write, Cell(8, 4), 1),
          (BuildTool.xor, Cell(10, 2), 1),
          (BuildTool.toggle, Cell(10, 4), 1),
          if (short)
            (BuildTool.straight, Cell(6, 7), 1)
          else
            (BuildTool.elbow, Cell(6, 7), 1),
        ],
        junctions: [],
        beats: short ? 114 : 130,
        stars: short ? 3 : 5,
      ),
  ],
  _sampleReportBuilds(true),
  // Pilot Loop
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.write, Cell(1, 5), 1),
          (BuildTool.read, Cell(6, 0), 2),
          if (short) (BuildTool.read, Cell(6, 11), 2),
          (BuildTool.clock, Cell(3, 2), 2),
          if (short)
            (BuildTool.straight, Cell(8, 8), 2)
          else
            (BuildTool.elbow, Cell(8, 8), 4),
        ],
        junctions: [],
        beats: short ? 39 : 47,
        stars: short ? 3 : 5,
      ),
  ],
  // Watch Change
  [
    for (final short in [true, false])
      (
        fits: [
          if (short) (BuildTool.write, Cell(1, 6), 1) else (BuildTool.read, Cell(9, 3), 2),
          (BuildTool.clock, Cell(7, 3), 2),
        (BuildTool.turn, Cell(3, 6), 1),
          if (!short) (BuildTool.write, Cell(11, 2), 1),
          if (short) (BuildTool.read, Cell(5, 6), 1) else (BuildTool.read, Cell(3, 4), 1),
          if (short) (BuildTool.junction, Cell(8, 3), 3),
        ],
        junctions: [],
        beats: short ? 29 : 39,
        stars: short ? 3 : 5,
      ),
  ],
  // Witness Pair
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.copy, Cell(2, 5), 4),
          if (!short) (BuildTool.write, Cell(1, 5), 1),
          (BuildTool.clock, Cell(2, 4), 1),
          (BuildTool.xor, Cell(12, 8), 2),
          if (short)
            (BuildTool.elbow, Cell(2, 2), 1)
          else
            (BuildTool.straight, Cell(2, 2), 2),
        ],
        junctions: [],
        beats: short ? 22 : 26,
        stars: short ? 3 : 5,
      ),
  ],
  // Twin Aerials
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.elbow, Cell(1, 2), short ? 3 : 2),
          (BuildTool.elbow, Cell(3, 2), short ? 4 : 1),
          (BuildTool.elbow, Cell(13, 5), short ? 4 : 3),
          (BuildTool.directionalAntenna, Cell(4, 2), 2),
          (BuildTool.elbow, Cell(9, 5), short ? 3 : 2),
        ],
        junctions: [],
        beats: short ? 23 : 36,
        stars: short ? 3 : 13,
      ),
  ],
  [
    (fits: [..._reports, (BuildTool.read, Cell(7, 0), 1)], junctions: [], beats: 23, stars: 5),
    (
      fits: [..._reports, (BuildTool.read, Cell(6, 1), 2), (BuildTool.junction, Cell(9, 0), 3)],
      junctions: [],
      beats: 19,
      stars: 3,
    ),
  ],
  // Relief Watch
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.clock, Cell(5, 2), 1),
          (BuildTool.write, short ? Cell(3, 1) : Cell(6, 0), short ? 2 : 1),
          (BuildTool.read, Cell(1, 8), 1),
          (BuildTool.copy, Cell(1, 7), 1),
          (BuildTool.and, Cell(1, 10), 2),
          (BuildTool.junction, Cell(5, 1), short ? 3 : 1),
        ],
        junctions: [],
        beats: short ? 34 : 42,
        stars: short ? 3 : 5,
      ),
  ],
  // Counterweight
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.write, Cell(6, 2), 1),
          (BuildTool.read, Cell(6, 0), 2),
          (BuildTool.clock, Cell(5, 0), 1),
          (BuildTool.clock, Cell(3, 0), short ? 1 : 2),
          if (short)
            (BuildTool.straight, Cell(5, 8), 1)
          else
            (BuildTool.elbow, Cell(5, 8), 2),
        ],
        junctions: [],
        beats: short ? 62 : 66,
        stars: short ? 3 : 5,
      ),
  ],
  // Split Verdict
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.clock, Cell(7, 6), 1),
          (BuildTool.clock, Cell(7, 5), 1),
          (BuildTool.toggle, Cell(7, 3), 4),
          (BuildTool.xor, Cell(7, 1), 4),
          if (short) ...[
            (BuildTool.junction, Cell(11, 13), 3),
            (BuildTool.copy, Cell(2, 11), 2),
            (BuildTool.read, Cell(10, 15), 1),
          ] else ...[
            (BuildTool.junction, Cell(11, 13), 2),
            (BuildTool.copy, Cell(2, 11), 4),
            (BuildTool.read, Cell(10, 7), 1),
          ],
        ],
        junctions: [],
        beats: short ? 44 : 50,
        stars: short ? 3 : 5,
      ),
  ],
  // Proof of Carry
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.copy, Cell(7, 5), 4),
          (BuildTool.read, Cell(4, 5), 1),
          (BuildTool.xor, Cell(7, 1), 1),
          (BuildTool.and, Cell(9, 5), 1),
          if (!short) (BuildTool.write, Cell(10, 5), 1),
          (BuildTool.clock, Cell(9, 1), 1),
          if (short)
            (BuildTool.straight, Cell(5, 2), 2)
          else
            (BuildTool.elbow, Cell(5, 2), 3),
        ],
        junctions: [],
        beats: short ? 33 : 37,
        stars: short ? 3 : 5,
      ),
  ],
  // Receipt Carrier
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.copy, Cell(1, 8), 4),
          (BuildTool.write, Cell(1, 4), 2),
          (BuildTool.read, Cell(2, 4), 1),
          (BuildTool.clock, Cell(2, 7), 1),
          if (short) ...[
            (BuildTool.clock, Cell(12, 6), 3),
            (BuildTool.invert, Cell(10, 1), 2),
          ] else
            (BuildTool.clock, Cell(7, 11), 3),
          (BuildTool.and, Cell(8, 4), 1),
          if (short)
            (BuildTool.elbow, Cell(6, 9), 4)
          else
            (BuildTool.straight, Cell(6, 9), 2),
        ],
        junctions: [],
        beats: short ? 51 : 55,
        stars: short ? 3 : 5,
      ),
  ],
  // Exchange Register
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.or, Cell(1, 2), 3),
          (BuildTool.write, Cell(1, 12), 1),
          (BuildTool.copy, Cell(11, 2), 3),
          (BuildTool.read, Cell(8, 1), 2),
          (BuildTool.xor, Cell(10, 1), 2),
          (BuildTool.sorter, Cell(4, 2), 3),
          (BuildTool.clock, Cell(6, 2), 3),
          (BuildTool.clock, Cell(12, 4), 5),
          if (short) (BuildTool.straight, Cell(4, 4), 1),
        ],
        junctions: short ? [(Cell(5, 4), 2)] : [],
        beats: short ? 95 : 101,
        stars: short ? 3 : 5,
      ),
  ],
  [
    for (final route in radioBuilds[radioLinks.finale.slot - 1].take(2))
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
        stars: route.stars & 7,
      ),
  ],
];

List<ReplayRoute> _sampleReportBuilds(bool halfAdder) => [
  for (final short in [true, false])
    (
      fits: [
        (BuildTool.toggle, Cell(5, 2), 1),
        if (short || halfAdder)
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
];

const _oneBehind = [
  (BuildTool.copy, Cell(4, 2), 2),
  (BuildTool.write, Cell(5, 2), 1),
  (BuildTool.read, Cell(4, 3), 1),
];

const _dispatch = [
  (BuildTool.write, Cell(1, 2), 1),
  (BuildTool.read, Cell(6, 2), 1),
];

const _held = [
  (BuildTool.copy, Cell(1, 0), 2),
  (BuildTool.xor, Cell(2, 2), 1),
];
const _reports = [
  (BuildTool.write, Cell(1, 0), 1),
  (BuildTool.and, Cell(8, 1), 3),
  (BuildTool.or, Cell(5, 1), 3),
];

final memoryBuilds = [
  ..._memoryCampaignBuilds,
  // Dispatch Matrix
  [
    for (final early in [true, false])
      (
        fits: [
          (BuildTool.write, Cell(1, 2), 1),
          (BuildTool.sorter, Cell(9, 2), 1),
          if (early) ...[
            (BuildTool.read, Cell(6, 2), 1),
            ...passage([(9, 2), (9, 3), (11, 3), (11, 4), (12, 4)]),
          ] else ...[
            (BuildTool.read, Cell(18, 1), 1),
            ...passage([(9, 2), (12, 2)]),
          ],
        ],
        junctions: [(Cell(3, 2), 1)],
        beats: early ? 23 : 26,
        stars: early ? 3 : 5,
      ),
  ],
  // Operand Weave
  [
    withPassages(_memoryCampaignBuilds[16].first, [
      (BuildTool.xor, Cell(12, 3), 1),
      ...passage([(9, 0), (12, 0), (12, 3)]),
      ...passage([(10, 3), (12, 3)]),
    ]),
    withPassages(_memoryCampaignBuilds[16].last, [
      (BuildTool.xor, Cell(12, 3), 1),
      ...passage([
        (9, 0),
        (10, 0),
        (10, 1),
        (11, 1),
        (11, 2),
        (12, 2),
        (12, 3),
      ]),
      ...passage([(10, 3), (12, 3)]),
    ], stars: 5),
  ],
  // Feedback Grid
  [
    withPassages(_memoryCampaignBuilds[11].first, [
      ...passage([(7, 0), (7, 1), (8, 1)]),
      ...passage([(8, 1), (9, 1), (9, 2), (10, 2)]),
      ...passage([(6, 2), (8, 2), (8, 1)]),
      ...passage([(8, 1), (8, 0), (10, 0)]),
    ]),
    withPassages(_memoryCampaignBuilds[11].last, [
      ...passage([(7, 0), (7, 1), (8, 1)]),
      ...passage([(8, 1), (9, 1), (9, 0), (10, 0)]),
      ...passage([(6, 2), (10, 2)]),
    ], extraBeats: 2),
  ],
  // Hex Readout
  [
    for (final (taps, beats, stars) in [(2, 15, 3), (1, 17, 5)])
      (
        fits: const [(BuildTool.invert, Cell(6, 3), 2)],
        junctions: [(const Cell(3, 5), taps)],
        beats: beats,
        stars: stars,
      ),
  ],
  // Stored Pattern
  [
    for (final (taps, beats, stars) in [(2, 21, 3), (1, 23, 5)])
      (
        fits: [
          if (taps == 2) (BuildTool.straight, const Cell(6, 5), 1),
          (BuildTool.copy, const Cell(7, 1), 1),
          (BuildTool.write, const Cell(6, 3), 1),
          (BuildTool.read, const Cell(9, 1), 1),
          (BuildTool.sorter, const Cell(11, 1), 1),
          (BuildTool.invert, const Cell(7, 4), 2),
        ],
        junctions: [(const Cell(4, 5), taps)],
        beats: beats,
        stars: stars,
      ),
  ],
  // Twin Totals
  [
    for (final (taps, beats, stars) in [(0, 28, 3), (1, 33, 5)])
      (
        fits: [
          if (taps == 0) (BuildTool.turn, const Cell(11, 3), 2),
          (BuildTool.copy, const Cell(5, 3), 1),
          (BuildTool.copy, const Cell(3, 6), 1),
          (BuildTool.and, const Cell(5, 6), 4),
          (BuildTool.xor, const Cell(11, 5), 1),
          (BuildTool.invert, const Cell(19, 5), 2),
        ],
        junctions: [if (taps != 0) (const Cell(10, 3), taps)],
        beats: beats,
        stars: stars,
      ),
  ],
  // Radio Readouts
  [
    for (final (tx, taps, beats, stars) in [
      (const Cell(8, 7), 0, 37, 3),
      (const Cell(8, 5), 1, 39, 5),
    ])
      (
        fits: [
          (BuildTool.directionalAntenna, tx, 4),
          (BuildTool.invert, const Cell(8, 3), 2),
          (BuildTool.invert, const Cell(5, 3), 1),
          (BuildTool.write, const Cell(7, 3), 2),
          (BuildTool.read, const Cell(12, 3), 1),
          (BuildTool.sorter, const Cell(13, 3), 1),
          (BuildTool.copy, const Cell(15, 3), 4),
        ],
        junctions: [if (taps != 0) (const Cell(4, 7), taps)],
        beats: beats,
        stars: stars,
      ),
  ],
];
