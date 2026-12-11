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
      beats: 12,
      stars: 5,
    ),
    (
      fits: [(BuildTool.xor, Cell(6, 2), 1)],
      junctions: [(Cell(3, 1), 2)],
      beats: 10,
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
          for (final fit in route.fits)
            if (fit.$1 != BuildTool.omniAntenna) fit,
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
      beats: 87,
      stars: 3,
    ),
    (fits: _oneBehind, junctions: [], beats: 91, stars: 5),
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
          (BuildTool.copy, Cell(5, 4), 4),
          (BuildTool.copy, Cell(5, 2), 1),
          (BuildTool.read, Cell(6, 2), 1),
          (BuildTool.write, Cell(9, 4), 1),
          (BuildTool.xor, Cell(10, 2), 1),
          (BuildTool.toggle, Cell(10, 4), 1),
          if (short)
            (BuildTool.straight, Cell(6, 6), 1)
          else
            (BuildTool.elbow, Cell(6, 6), 1),
        ],
        junctions: [],
        beats: short ? 106 : 122,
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
          (BuildTool.write, Cell(1, 6), 1),
          (BuildTool.clock, Cell(7, 3), 2),
          (BuildTool.read, Cell(5, 6), 1),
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
    (fits: [..._reports, (BuildTool.read, Cell(5, 0), 1)], junctions: [], beats: 19, stars: 5),
    (
      fits: [..._reports, (BuildTool.read, Cell(4, 1), 2), (BuildTool.junction, Cell(7, 0), 3)],
      junctions: [],
      beats: 15,
      stars: 3,
    ),
  ],
  // Relief Watch
  [
    for (final short in [true, false])
      (
        fits: [
          (BuildTool.clock, Cell(5, 2), 1),
          (BuildTool.write, Cell(3, 1), 2),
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
          (BuildTool.clock, Cell(3, 0), 2),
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
          (BuildTool.clock, Cell(7, 5), 1),
          (BuildTool.clock, Cell(7, 4), 1),
          (BuildTool.toggle, Cell(7, 3), 4),
          (BuildTool.xor, Cell(7, 1), 4),
          if (short) ...[
            (BuildTool.junction, Cell(11, 12), 3),
            (BuildTool.copy, Cell(2, 10), 2),
            (BuildTool.read, Cell(10, 14), 1),
          ] else ...[
            (BuildTool.junction, Cell(11, 12), 2),
            (BuildTool.copy, Cell(2, 10), 4),
            (BuildTool.read, Cell(10, 6), 1),
          ],
        ],
        junctions: [],
        beats: short ? 43 : 49,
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
            (BuildTool.clock, Cell(9, 11), 3),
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
  (BuildTool.and, Cell(6, 1), 3),
  (BuildTool.or, Cell(3, 1), 3),
];

final memoryBuilds = [
  ..._memoryCampaignBuilds,
  // Dispatch Matrix
  [
    withPassages(
      _memoryCampaignBuilds[6].first,
      [(BuildTool.sorter, Cell(7, 2), 1), ...passage([(7, 2), (7, 4), (10, 4)])],
    ),
    withPassages(
      _memoryCampaignBuilds[6].last,
      [(BuildTool.sorter, Cell(7, 2), 1), ...passage([(7, 2), (7, 3), (9, 3), (9, 4), (10, 4)])],
    ),
  ],
  // Operand Weave
  [
    withPassages(_memoryCampaignBuilds[16].first, [
      (BuildTool.xor, Cell(12, 3), 1),
      (BuildTool.read, Cell(9, 0), 1),
      ...passage([(9, 0), (12, 0), (12, 3)]),
      ...passage([(9, 3), (12, 3)]),
    ]),
    withPassages(_memoryCampaignBuilds[16].last, [
      (BuildTool.xor, Cell(12, 3), 1),
      (BuildTool.read, Cell(9, 0), 1),
      ...passage([
        (9, 0),
        (10, 0),
        (10, 1),
        (11, 1),
        (11, 2),
        (12, 2),
        (12, 3),
      ]),
      ...passage([(9, 3), (12, 3)]),
    ], stars: 5),
  ],
  // Feedback Grid
  [
    withPassages(_memoryCampaignBuilds[11].first, [
      ...passage([(6, 0), (10, 0)]),
      ...passage([(6, 2), (10, 2)]),
    ]),
    withPassages(_memoryCampaignBuilds[11].last, [
      ...passage([(6, 0), (7, 0), (7, 1), (9, 1), (9, 0), (10, 0)]),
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
    for (final (taps, beats, stars) in [(2, 19, 3), (1, 23, 5)])
      (
        fits: [
          if (taps == 2) (BuildTool.straight, const Cell(6, 5), 1),
          (BuildTool.copy, const Cell(7, 1), 1),
          (BuildTool.write, const Cell(6, 3), 1),
          (BuildTool.read, const Cell(9, 1), 1),
          (BuildTool.sorter, const Cell(10, 1), 1),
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
      (const Cell(7, 7), 0, 35, 3),
      (const Cell(7, 5), 1, 37, 5),
    ])
      (
        fits: [
          (BuildTool.directionalAntenna, tx, 4),
          (BuildTool.invert, const Cell(7, 3), 2),
          (BuildTool.invert, const Cell(4, 3), 1),
          (BuildTool.write, const Cell(6, 3), 2),
          (BuildTool.read, const Cell(12, 3), 1),
          (BuildTool.sorter, const Cell(13, 3), 1),
          (BuildTool.copy, const Cell(14, 3), 4),
        ],
        junctions: [if (taps != 0) (const Cell(3, 7), taps)],
        beats: beats,
        stars: stars,
      ),
  ],
];
