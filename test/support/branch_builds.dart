import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';

import 'double_spiral_builds.dart';
import 'plate_passages.dart';
import 'group_builds.dart' show FitAction;

const _branchCampaignBuilds = <List<List<FitAction>>>[
  // One Arrow
  [
    [(BuildTool.turn, Cell(0, 1), 2)],
    [(BuildTool.turn, Cell(0, 1), 4)],
  ],
  // Next Exit
  [
    [(BuildTool.toggle, Cell(2, 2), 1), (BuildTool.junction, Cell(3, 1), 1)],
    [
      (BuildTool.toggle, Cell(2, 2), 1),
      (BuildTool.junction, Cell(3, 1), 1),
      (BuildTool.junction, Cell(6, 1), 2),
    ],
  ],
  // Read the Bit
  [
    [(BuildTool.sorter, Cell(2, 1), 1), (BuildTool.junction, Cell(3, 1), 1)],
    [
      (BuildTool.sorter, Cell(2, 1), 1),
      (BuildTool.junction, Cell(3, 1), 1),
      (BuildTool.junction, Cell(3, 3), 2),
    ],
  ],
  [
    // Second Exit
    [
      (BuildTool.toggle, Cell(5, 3), 1),
      (BuildTool.turn, Cell(2, 3), 1),
      (BuildTool.elbow, Cell(6, 3), 3),
      (BuildTool.elbow, Cell(6, 0), 2),
    ],
    [
      (BuildTool.toggle, Cell(5, 3), 1),
      (BuildTool.turn, Cell(2, 3), 1),
      (BuildTool.straight, Cell(6, 3), 1),
      (BuildTool.straight, Cell(6, 0), 1),
    ],
  ],
  [
    // Shift Change
    [
      (BuildTool.turn, Cell(4, 2), 1),
      (BuildTool.toggle, Cell(6, 2), 1),
      (BuildTool.elbow, Cell(9, 4), 3),
      (BuildTool.junction, Cell(6, 5), 1),
      (BuildTool.junction, Cell(3, 7), 2),
    ],
    [
      (BuildTool.turn, Cell(4, 2), 1),
      (BuildTool.toggle, Cell(6, 2), 1),
      (BuildTool.straight, Cell(9, 4), 2),
      (BuildTool.junction, Cell(6, 5), 2),
      (BuildTool.junction, Cell(3, 7), 1),
    ],
  ],
  [
    // Marked Exits
    [
      (BuildTool.sorter, Cell(7, 3), 1),
      (BuildTool.invert, Cell(3, 3), 1),
      (BuildTool.junction, Cell(10, 3), 1),
    ],
    [
      (BuildTool.sorter, Cell(7, 3), 1),
      (BuildTool.elbow, Cell(3, 3), 3),
      (BuildTool.junction, Cell(10, 3), 1),
    ],
  ],
  [
    // Return Address
    [
      (BuildTool.sorter, Cell(8, 2), 1),
      (BuildTool.sorter, Cell(5, 6), 3),
      (BuildTool.invert, Cell(8, 5), 2),
    ],
    [
      (BuildTool.sorter, Cell(8, 2), 1),
      (BuildTool.sorter, Cell(5, 6), 4),
      (BuildTool.invert, Cell(5, 7), 2),
      (BuildTool.elbow, Cell(8, 5), 4),
    ],
  ],
  [
    // Second Switch
    [
      (BuildTool.toggle, Cell(4, 4), 1),
      (BuildTool.sorter, Cell(7, 4), 1),
      (BuildTool.invert, Cell(6, 4), 1),
    ],
    [
      (BuildTool.toggle, Cell(4, 4), 1),
      (BuildTool.sorter, Cell(7, 4), 1),
      (BuildTool.invert, Cell(7, 2), 2),
      (BuildTool.invert, Cell(5, 8), 2),
    ],
  ],
  [
    // Arrival Order
    [
      (BuildTool.copy, Cell(2, 4), 2),
      (BuildTool.copy, Cell(4, 4), 4),
      (BuildTool.toggle, Cell(10, 4), 1),
      (BuildTool.invert, Cell(5, 3), 1),
    ],
    [
      (BuildTool.copy, Cell(2, 4), 4),
      (BuildTool.copy, Cell(4, 4), 2),
      (BuildTool.toggle, Cell(10, 4), 1),
    ],
  ],
  [
    // Signed Return
    [
      (BuildTool.sorter, Cell(6, 4), 1),
      (BuildTool.toggle, Cell(11, 4), 1),
      (BuildTool.invert, Cell(1, 4), 1),
      (BuildTool.straight, Cell(11, 6), 2),
    ],
    [
      (BuildTool.sorter, Cell(6, 4), 1),
      (BuildTool.toggle, Cell(11, 4), 1),
      (BuildTool.elbow, Cell(11, 6), 4),
    ],
  ],
  // Latch Loop
  [
    [
      (BuildTool.turn, Cell(3, 1), 2),
      (BuildTool.toggle, Cell(1, 3), 3),
      (BuildTool.invert, Cell(4, 2), 2),
    ],
    [
      (BuildTool.turn, Cell(3, 1), 2),
      (BuildTool.toggle, Cell(1, 3), 3),
      (BuildTool.invert, Cell(4, 2), 2),
      (BuildTool.junction, Cell(1, 1), 2),
      (BuildTool.invert, Cell(3, 0), 1),
    ],
  ],
  // Polarity Loop
  [
    [
      (BuildTool.turn, Cell(3, 0), 2),
      (BuildTool.sorter, Cell(3, 1), 2),
    ],
    [
      (BuildTool.turn, Cell(3, 0), 2),
      (BuildTool.sorter, Cell(3, 1), 2),
      (BuildTool.invert, Cell(4, 1), 2),
      (BuildTool.junction, Cell(1, 2), 2),
    ],
    [
      (BuildTool.turn, Cell(3, 0), 2),
      (BuildTool.sorter, Cell(3, 1), 2),
      (BuildTool.junction, Cell(1, 1), 2),
    ],
    [
      (BuildTool.sorter, Cell(3, 0), 3),
      (BuildTool.turn, Cell(3, 1), 2),
      (BuildTool.junction, Cell(1, 1), 2),
    ],
  ],
  [
    // Quarter Shift
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(8, 5), 2),
      (BuildTool.invert, Cell(4, 0), 2),
      (BuildTool.straight, Cell(5, 0), 1),
    ],
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(7, 6), 2),
      (BuildTool.elbow, Cell(5, 0), 1),
    ],
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(8, 5), 2),
      (BuildTool.straight, Cell(5, 0), 1),
    ],
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(7, 0), 2),
      (BuildTool.elbow, Cell(5, 0), 1),
    ],
  ],
  [
    // Crossed Dispatch
    [
      (BuildTool.copy, Cell(3, 2), 1),
      (BuildTool.sorter, Cell(7, 3), 4),
      (BuildTool.invert, Cell(5, 3), 1),
      (BuildTool.junction, Cell(5, 4), 3),
    ],
    [
      (BuildTool.copy, Cell(3, 2), 3),
      (BuildTool.sorter, Cell(7, 3), 4),
      (BuildTool.invert, Cell(3, 3), 1),
      (BuildTool.straight, Cell(5, 4), 1),
    ],
  ],
  [
    // Return Drill
    [
      (BuildTool.toggle, Cell(2, 4), 1),
      (BuildTool.clock, Cell(9, 4), 1),
      (BuildTool.invert, Cell(8, 9), 2),
      (BuildTool.clock, Cell(17, 3), 1),
      (BuildTool.junction, Cell(17, 4), 2),
    ],
    [
      (BuildTool.toggle, Cell(2, 4), 1),
      (BuildTool.clock, Cell(9, 4), 1),
      (BuildTool.invert, Cell(8, 9), 2),
      (BuildTool.clock, Cell(19, 3), 1),
    ],
  ],
  [
    // Home Signal
    [
      (BuildTool.toggle, Cell(4, 2), 4),
      (BuildTool.sorter, Cell(9, 3), 1),
      (BuildTool.clock, Cell(5, 1), 1),
      (BuildTool.invert, Cell(10, 0), 2),
      (BuildTool.elbow, Cell(10, 3), 2),
      (BuildTool.invert, Cell(10, 4), 1),
      (BuildTool.clock, Cell(10, 5), 1),
      (BuildTool.junction, Cell(4, 6), 2),
      (BuildTool.junction, Cell(14, 6), 2),
    ],
    [
      (BuildTool.toggle, Cell(4, 2), 4),
      (BuildTool.sorter, Cell(9, 3), 1),
      (BuildTool.clock, Cell(5, 1), 1),
      (BuildTool.invert, Cell(10, 0), 2),
      (BuildTool.elbow, Cell(10, 3), 3),
      (BuildTool.junction, Cell(4, 6), 2),
      (BuildTool.junction, Cell(14, 6), 2),
    ],
  ],
  // Spiral Relay
  [
    [
      ..._spiralRelay,
      (BuildTool.straight, Cell(3, 0), 1),
      (BuildTool.elbow, Cell(3, 1), 2),
    ],
    [..._spiralRelay, ..._relayCut, (BuildTool.junction, Cell(9, 1), 3)],
    [..._spiralRelay, ..._relayCut],
  ],
];

const _relayCut = <FitAction>[
  (BuildTool.elbow, Cell(3, 0), 1),
  (BuildTool.straight, Cell(3, 1), 2),
];

const _spiralRelay = <FitAction>[
  (BuildTool.copy, Cell(3, 2), 3),
  (BuildTool.clock, Cell(2, 5), 1),
  (BuildTool.invert, Cell(3, 6), 1),
  (BuildTool.turn, Cell(4, 3), 1),
  (BuildTool.sorter, Cell(5, 3), 1),
  (BuildTool.turn, Cell(9, 5), 1),
  (BuildTool.toggle, Cell(10, 5), 1),
  (BuildTool.junction, Cell(8, 1), 1),
];

final branchBuilds = [
  ..._branchCampaignBuilds,
  // Open Return
  [
    [
      (BuildTool.toggle, Cell(5, 3), 1),
      (BuildTool.elbow, Cell(6, 3), 3),
      (BuildTool.elbow, Cell(6, 0), 2),
      (BuildTool.invert, Cell(5, 4), 1),
      ...passage([(2, 0), (6, 0)]),
    ],
    [
      (BuildTool.toggle, Cell(5, 3), 1),
      (BuildTool.straight, Cell(6, 3), 1),
      (BuildTool.straight, Cell(6, 0), 1),
      ...passage([(2, 0), (3, 0), (3, 2), (4, 2)]),
      ...passage([(4, 2), (5, 2), (5, 0), (6, 0)]),
    ],
  ],
  // Customs Yard
  [
    [
      ..._branchCampaignBuilds[9][0],
      (BuildTool.invert, Cell(11, 2), 2),
      ...passage([(6, 4), (6, 7)]),
      ...passage([(7, 7), (9, 7)]),
      ...passage([(9, 7), (9, 4)]),
      ...passage([(3, 2), (6, 2)]),
    ],
    [
      ..._branchCampaignBuilds[9][1],
      (BuildTool.invert, Cell(6, 2), 2),
      ...passage([(6, 4), (6, 5), (7, 5), (7, 6), (6, 6), (6, 7)]),
      ...passage([(7, 7), (9, 7)]),
      ...passage([(9, 7), (9, 4)]),
      ...passage([(3, 2), (4, 2), (4, 1), (5, 1), (5, 2), (6, 2)]),
    ],
  ],
  // Turning Loom
  [
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(7, 5), 2),
      (BuildTool.invert, Cell(4, 0), 2),
      (BuildTool.straight, Cell(5, 0), 1),
      (BuildTool.junction, Cell(10, 5), 2),
      ...passage([(10, 3), (10, 5)]),
      ...passage([(8, 5), (10, 5)]),
    ],
    [
      (BuildTool.toggle, Cell(4, 5), 1),
      (BuildTool.clock, Cell(6, 6), 2),
      (BuildTool.elbow, Cell(5, 0), 1),
      ...passage([(8, 5), (9, 5), (9, 4), (10, 4), (10, 3)]),
    ],
  ],
  // Double Spiral
  [
    doubleSpiralDelivery,
    doubleSpiralShortcut,
    [
      for (final fit in doubleSpiralDelivery)
        if (fit.$1 == BuildTool.clock)
          (BuildTool.clock, const Cell(6, 4), 4)
        else
          fit,
      (BuildTool.junction, const Cell(8, 5), 3),
    ],
  ],
];
