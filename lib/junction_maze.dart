import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'maze_grid.dart' show Cell, headings;

part 'puzzle_set.dart';
part 'material_optics.dart';
part 'materials_lab.dart';
part 'material_applications.dart';
part 'material_workshops.dart';
part 'material_finales.dart';
part 'branching_passages.dart';
part 'dense_maze.dart';
part 'campaign_finales.dart';
part 'maze_radio.dart';
part 'radio_links.dart';
part 'radio_finales.dart';
part 'route_memory.dart';
part 'sliding_plates.dart';
part 'timed_passages.dart';
part 'construction_plates.dart';
part 'final_state_goals.dart';

typedef Dispatch = ({Cell source, int heading, int digit, Cell sink});
typedef Rotor = ({int plate, Cell center, InsertPattern pattern, int openingTurns});

enum InsertPattern {
  highOutlet([
    [Cell(-2, 0), Cell(0, 0), Cell(0, -2)],
    [Cell(2, -1), Cell(1, -1), Cell(1, 0), Cell(0, 0), Cell(0, 2)],
    [Cell(1, 2), Cell(1, 0), Cell(2, 0)],
    [Cell(-2, 1), Cell(-1, 1), Cell(-1, -2)],
  ]),
  lowOutlet([
    [Cell(-2, 0), Cell(0, 0), Cell(0, -2)],
    [Cell(2, 1), Cell(0, 1), Cell(0, 2)],
    [Cell(2, 0), Cell(1, 0), Cell(1, -2)],
    [Cell(-1, 2), Cell(-1, -1), Cell(-2, -1)],
  ]);

  const InsertPattern(this.passages);
  final List<List<Cell>> passages;
  FiberMap get fibers => _maps[index];
  static final _maps = [
    for (final pattern in values)
      MazeSheet._lay(pattern.passages, (p) => p.x.abs() <= 1 && p.y.abs() <= 1),
  ];
}

Cell _quarterTurn(Cell p, int turns) {
  for (var i = 0; i < turns % 4; i++) {
    p = Cell(-p.y, p.x);
  }
  return p;
}

typedef FiberLane = ({int a, int b});
typedef FiberMap = Map<Cell, List<FiberLane>>;
typedef PlateSocket = ({int plate, Cell local});

enum FiberPart {
  turn('Turn'),
  toggle('Toggle'),
  sorter('Sorter'),
  copy('Copy'),
  clock('CLK'),
  tripSwitch('Trip switch'),
  shutter('Shutter'),
  delayCoil('Delay coil'),
  coincidence('Coincidence gate'),
  write('Write'),
  read('Read'),
  xor('XOR'),
  and('AND'),
  or('OR'),
  invert('NOT'),
  dock('B0'),
  token('T1'),
  archive('A1'),
  output('OUT'),
  hexDisplay('Display'),
  receiver('R1'),
  zeroReceiver('R0');

  const FiberPart(this.label);
  final String label;

  BuildTool? get clipTool => switch (this) {
    turn => BuildTool.turn,
    toggle => BuildTool.toggle,
    sorter => BuildTool.sorter,
    copy => BuildTool.copy,
    clock => BuildTool.clock,
    tripSwitch => BuildTool.tripSwitch,
    shutter => BuildTool.shutter,
    delayCoil => BuildTool.delayCoil,
    coincidence => BuildTool.coincidence,
    write => BuildTool.write,
    read => BuildTool.read,
    xor => BuildTool.xor,
    and => BuildTool.and,
    or => BuildTool.or,
    invert => BuildTool.invert,
    _ => null,
  };
}

/// A directional, inline optical receiver. Heading is the direction of travel.
class FiberReceiver {
  const FiberReceiver(
    this.at,
    this.heading,
    this.part, {
    this.clockTarget,
    this.clockwise = true,
    this.switchTarget,
    this.opensOnOdd = true,
  }) : inlets = const [], finalInlet = null;
  const FiberReceiver.collector(
    this.at,
    this.inlets, {
    this.part = FiberPart.output,
    this.finalInlet,
  }) : opensOnOdd = true,
      clockTarget = null,
      clockwise = true,
      switchTarget = null,
      heading = 0;
  const FiberReceiver.hexDisplay(this.at)
    : opensOnOdd = true,
      part = FiberPart.hexDisplay,
      // Inlet order follows the bit weights 8, 4, 2, 1.
      inlets = const [1, 2, 3, 0],
      heading = 0,
      finalInlet = null,
      clockTarget = null,
      clockwise = true,
      switchTarget = null;
  // Each inlet is a travel heading that terminates at this station.
  final List<int> inlets;

  // The travel heading required for the last digit, when the objective names one.
  final int? finalInlet;
  bool reads(int travel) {
    if (part == FiberPart.tripSwitch ||
        part == FiberPart.shutter ||
        part == FiberPart.delayCoil) {
      return true;
    }
    if (part == FiberPart.clock) return travel % 2 == heading % 2;
    if (part == FiberPart.turn || part.clipTool?.gate == true) {
      return (travel + 2) % 4 != heading;
    }
    return inlets.isEmpty ? heading == travel : inlets.contains(travel);
  }
  final Cell at;
  final int heading;
  final FiberPart part;
  final int? clockTarget, switchTarget;
  final bool opensOnOdd, clockwise;

  int hexWeight(int travel) => 8 >> inlets.indexOf(travel);

  List<FiberLane> get socketLanes {
    final rear = (heading + 2) % 4;
    if (part.clipTool!.gate) {
      return [
        (a: rear, b: -1),
        (a: (heading + 3) % 4, b: -1),
        (a: heading, b: -1),
      ];
    }
    return [(a: rear, b: heading)];
  }

  bool accepts(int travel, int bit) =>
      reads(travel) &&
      switch (part) {
        FiberPart.token || FiberPart.receiver => bit == 1,
        FiberPart.dock || FiberPart.zeroReceiver => bit == 0,
        _ => true,
      };
}

enum BuildTool {
  straight('Straight'),
  elbow('Elbow'),
  junction('Crossing'),
  turn('Turn'),
  toggle('Toggle'),
  sorter('Sorter'),
  copy('Copy'),
  clock('CLK'),
  tripSwitch('Trip switch'),
  shutter('Shutter'),
  delayCoil('Delay coil'),
  coincidence('Coincidence gate'),
  write('Write'),
  read('Read'),
  xor('XOR'),
  and('AND'),
  or('OR'),
  invert('NOT'),
  laser('Pulsed laser'),
  detector('Beam detector'),
  mirror('Mirror'),
  glassBlock('Glass block'),
  glassWedge('Glass wedge'),
  copperScreen('Copper screen'),
  transceiver('Transceiver'),
  omniAntenna('Omnidirectional antenna'),
  directionalAntenna('Directional antenna');

  const BuildTool(this.label);
  final String label;
  bool get material => switch (this) {
    laser || detector || mirror || glassBlock || glassWedge || copperScreen => true,
    _ => false,
  };
  bool get tilts => this == mirror || this == glassBlock || this == glassWedge;
  bool get routing => this == turn || this == toggle || this == sorter;
  bool get radio =>
      this == transceiver || this == omniAntenna || this == directionalAntenna;
  bool get gate => this == xor || this == and || this == or || this == coincidence;
  bool get directionalClip => this == invert || memoryClip;
  bool get twoWayClip =>
      this == clock || this == shutter || this == delayCoil || this == tripSwitch;
  bool get memoryClip => this == write || this == read;
  bool get fitsPlateSocket => this == invert || memoryClip || gate;
  bool get fourHeadings => routing || gate || this == copy;
  String get rule => switch (this) {
    laser => 'Fit the ribbed laser barrel at a launch mount. A fiber bit entering its back sends the same digit along the sight line.',
    detector => 'Fit the detector with the round lens at a catch mount. The first detector on the beam launches the recovered digit onto its fiber on the next beat.',
    mirror => 'Fit the mirror on a marked mount. Tap it to turn its diagonal face. The beam reflects at the same angle that it arrives.',
    glassBlock => 'Tap the fitted block to reverse its tilt. The block fits in one cell. Its two parallel faces shift the beam sideways so it can reach an offset detector.',
    glassWedge => 'Tap the fitted wedge to flip its thick edge. The wedge fits in one cell and bends the beam toward that edge. A distant detector makes the change in angle easier to see.',
    copperScreen => 'Fit the mesh between radio stations to block their line of sight. A bit on fiber can pass through the mesh. Two calls arriving together at one RX collide.',
    straight => 'Joins opposite fiber ends. The bit crosses the join at fiber speed. Tap the fitted piece to turn it.',
    elbow => 'Joins adjacent fiber ends with the same quarter turn as the printed fiber. Tap the fitted elbow to turn it.',
    junction => 'Fit a crossing where four fiber ends meet. It starts with two straight passages. On the board, tap the fitted crossing to switch between the three pairings.',
    turn => 'Aim the arrow to join passages. A bit entering from behind or either side leaves along the arrow. The front blocks.',
    toggle => 'Feed the back. The first bit goes straight, the next turns right, then the exits alternate. The solid arrow shows the next exit. Rewind resets it.',
    sorter => 'Feed the back of the numbered fitting. Each bit takes one exit, straight for 0 or right for 1. Tap the fitted Sorter to rotate its ports.',
    copy => 'The straight line on Copy carries the original bit. Its branch arrow shows where the duplicate goes. Fit it where two free straight fibers cross and aim its arrow along the branch. Every bit crossing the arrow from either side sends a duplicate along it. The original continues with its tokens. A bit moving along the arrow’s axis passes through in either direction. Both bits move one cell per beat.',
    shutter => 'Fit the shutter in a gap or on a straight fiber. Tap it to select odd (1·3) or even (2·4) beats. Count the first step from the source as beat 1. A bit passes from either side if its arrival beat matches. A printed shutter keeps its setting.',
    delayCoil => 'Fit the coil on a straight fiber. Each bit stays in the coil for one extra beat, then continues with its digit and tokens. A printed coil gives the same delay. If the plate turns during the hold, the coil carries the bit and turns its exit with it. The two straight arrows show that bits can enter from either end.',
    tripSwitch => 'Fit the switch on any free straight fiber. Either digit crossing from either direction sends the empty plate to its other stop. If a bit is still on the plate, the run stops. On a two-rail sheet, tap the fitted switch to choose the plate shown by its letter. A printed switch always moves the same plate.',
    clock => 'Fit CLK on any free straight fiber. A 1 from either end turns the target 90° in the direction shown. A 0 passes through. Tap to cycle through both turns for each available target. A wired site keeps its assigned target. A bit follows the fiber as it turns, all the way to the contact dot. It can exit onto the fixed lead once the turn finishes and the fibers meet. The two straight arrows show that bits can enter from either end.',
    transceiver => 'Fit a transceiver on a marked mount. Follow the fiber into TX, then look across the gap for RX on the same channel. The bubble expands from TX. When its edge reaches RX on the next beat, RX captures the digit. Its fiber can lead to another TX to relay the call. Token pickups still count, and every new pulse starts empty.',
    omniAntenna => 'An omnidirectional antenna covers four cells in every direction. Both antennas must reach each other on the same channel.',
    directionalAntenna => 'Tap the fitted antenna to aim it. It reaches seven cells within its sector. Its partner must also reach back on the same channel. At RX, aim the sector to select which transmitters it can hear.',
    write => 'Write saves the passing bit in M and lets it continue. The inner arrow points down into the tray. Aim the outer arrow along the fiber. M starts at 0. A write becomes visible to readers on the next beat. M keeps its value between sources. In a plate socket, it supplies its own straight fiber. Tap to change its orientation. Entering against the arrow stops the run.',
    read => 'Read replaces the passing bit with the value in M when the pulse follows the outer arrow. The inner arrow points up out of the tray. Read uses the value at the start of the beat. Rewind resets M to 0. In a plate socket, it supplies its own straight fiber. Tap to change its orientation. Entering against the arrow stops the run.',
    xor => 'XOR sends 1 if exactly one input is 1, otherwise 0. Look for the extra curve behind the OR symbol. Feed one bit from behind the arrow and one from the side. Each waits for its partner. The result carries their tokens and clears both inputs. In a plate socket, the side inlet is on the left as you face along the arrow. Tap to turn all three ports together.',
    coincidence => 'SYNC releases one 1 when exactly one 1 enters from behind the arrow and one from the side on the same beat. Look for the equals sign inside the D. The output carries their tokens. Each beat starts with empty inlets.',
    and => 'AND sends 1 if both inputs are 1, otherwise 0. Look for the D shape. Feed one bit from behind the arrow and one from the side. Each waits for its partner. The result carries their tokens and clears both inputs. In a plate socket, the side inlet is on the left as you face along the arrow. Tap to turn all three ports together.',
    or => 'OR sends 1 if at least one input is 1, otherwise 0. Look for the pointed symbol with a curved back. Feed one bit from behind the arrow and one from the side. Each waits for its partner. The result carries their tokens and clears both inputs. In a plate socket, the side inlet is on the left as you face along the arrow. Tap to turn all three ports together.',
    invert => 'NOT flips a bit that follows the arrow. Look for the triangle with a small circle. When fitted on a straight fiber, tap it to reverse the arrow. When fitted in a plate socket, it supplies its own straight fiber and changes orientation when tapped. It moves with the plate. Entering against the arrow stops the run.',
  };

  List<String> get fiberOrientationNames => switch (this) {
    straight => const ['East–west', 'North–south'],
    elbow => const ['East–south', 'South–west', 'West–north', 'North–east'],
    _ => const [],
  };

  FiberLane laneAt(int direction) => switch (this) {
    straight => (a: direction, b: (direction + 2) % 4),
    elbow => (a: direction, b: (direction + 1) % 4),
    _ => throw StateError('$label does not have a single fiber passage'),
  };

  FiberPart? get part => switch (this) {
    turn => FiberPart.turn,
    toggle => FiberPart.toggle,
    sorter => FiberPart.sorter,
    copy => FiberPart.copy,
    clock => FiberPart.clock,
    tripSwitch => FiberPart.tripSwitch,
    shutter => FiberPart.shutter,
    delayCoil => FiberPart.delayCoil,
    coincidence => FiberPart.coincidence,
    write => FiberPart.write,
    read => FiberPart.read,
    xor => FiberPart.xor,
    and => FiberPart.and,
    or => FiberPart.or,
    invert => FiberPart.invert,
    _ => null,
  };
}

// A junction always carries two isolated strands. Its setting pairs all four
// contacts, so the pulse can also approach either passage from the other end.
const junctionPassages = <List<FiberLane>>[
  [(a: 0, b: 2), (a: 1, b: 3)],
  [(a: 0, b: 1), (a: 2, b: 3)],
  [(a: 0, b: 3), (a: 1, b: 2)],
];

class MazeBuild {
  final tiles = <PlateSocket, List<FiberLane>>{};
  final readers = <Cell, FiberReceiver>{};
  final materialSettings = <Cell, int>{};
  final radioFittings = <Cell, int>{};
  final junctionSettings = <Cell, int>{};
  BuildTool? toolAt(PlateSocket? cell) {
    final lanes = tiles[cell];
    if (lanes == null) return null;
    if (lanes.length == 2) return BuildTool.junction;
    final lane = lanes.single;
    return (lane.a + 2) % 4 == lane.b ? BuildTool.straight : BuildTool.elbow;
  }

  final MazeSheet sheet;
  MazeBuild(this.sheet);

  bool get hasEdits =>
      materialSettings.isNotEmpty ||
      tiles.isNotEmpty ||
      readers.isNotEmpty ||
      radioFittings.isNotEmpty ||
      junctionSettings.entries.any((e) => e.value != sheet.junctions[e.key]);

  int remaining(BuildTool tool) {
    final stock = sheet.stock[tool] ?? 0;
    if (tool.material) {
      return stock - materialSettings.keys.where((p) => sheet.materialMounts[p]!.tool == tool).length;
    }
    if (tool.radio) {
      return stock -
          radioFittings.keys
              .where((cell) => sheet.radioMounts[cell]!.tool == tool)
              .length;
    }
    if (tool.part case final part?) {
      return stock - readers.values.where((r) => r.part == part).length;
    }
    return stock - tiles.keys.where((p) => toolAt(p) == tool).length;
  }

  FiberMap installedFibers(int plate) => {
    for (final entry in tiles.entries)
      if (entry.key.plate == plate) entry.key.local: entry.value,
    for (final fitting in readers.values)
      if (sheet.isComponentSocket(fitting.at) && sheet.plateIndex(fitting.at) == plate)
        fitting.at - sheet.plates[plate].origin: fitting.socketLanes,
  };

  MazeBuild copy() => MazeBuild(sheet)
    ..junctionSettings.addAll(junctionSettings)
    ..tiles.addAll(tiles)
    ..readers.addAll(readers)
    ..materialSettings.addAll(materialSettings)
    ..radioFittings.addAll(radioFittings);
}

class MazeGroup {
  MazeGroup(
    this.number,
    this.title,
    this.illustrationId,
    this.musicFile,
    List<MazeSheet> campaign, [
    List<MazeSheet> construction = const [],
    List<MazeSheet> practice = const [],
  ]) : finale = campaign.last,
       construction = List.unmodifiable(construction),
       sheets = List.unmodifiable([...campaign, ...construction, ...practice]);

  final int number;
  final String title, illustrationId, musicFile;
  final MazeSheet finale;
  final List<MazeSheet> construction, sheets;
}

final puzzleSet = MazeGroup(
  1,
  'Fiber Foundations',
  'puzzle-set',
  'five_steps.m4a',
  _sheets,
);
final branchingPassages = MazeGroup(
  2,
  'Branching Passages',
  'branching-passages',
  'forked_bough.m4a',
  _branchingSheets,
  _branchConstruction,
  [doubleSpiral],
);
final radioLinks = MazeGroup(
  3,
  'Radio Links',
  'radio-links',
  'carrier_dust_chorus.m4a',
  _radioSheets,
  _radioConstruction,
);
final routeMemory = MazeGroup(
  4,
  'Route Memory',
  'route-memory',
  'return_echo.m4a',
  _memorySheets,
  _memoryConstruction,
  [hexReadout, storedPattern, twinTotals, radioReadouts],
);
final slidingPlates = MazeGroup(
  5,
  'Sliding Plates',
  'sliding-plates',
  'long_arc.m4a',
  [
    _railSheet(returnTrip: false),
    _railSheet(returnTrip: true),
    ..._railApplications,
  ],
  const [],
  [stopCheck],
);
final timedPassages = MazeGroup(
  6,
  'Timed Passages',
  'timed-passages',
  'borrowed_beat.m4a',
  _timedSheets,
);
final mazeGroups = [
  puzzleSet, branchingPassages, radioLinks, routeMemory, slidingPlates,
  timedPassages, materialsLab,
];
final allMazeSheets = [for (final group in mazeGroups) ...group.sheets];

class MazePlate {
  const MazePlate({
    required this.origin,
    required this.side,
    required this.fixedPlate,
    required this.sockets,
    this.rotates = false,
    this.railOffset,
    this.minimumContactReach = 0,
  }) : assert(side > 0), assert(railOffset == null || !rotates);
  const MazePlate.field()
    : origin = const Cell(0, 0),
      side = 0,
      rotates = false,
      railOffset = null,
      minimumContactReach = 0,
      fixedPlate = const {},
      sockets = const {};
  final Cell origin;
  final int side;
  final bool rotates;
  final Cell? railOffset;
  final double minimumContactReach;
  final FiberMap fixedPlate;
  final Set<Cell> sockets;
  bool contains(Cell p) => MazeSheet._inside(p - origin, side);
  Cell rotate(Cell p) => Cell(side - 1 - p.y, p.x);

  bool get _hasRimSockets => sockets.any((p) =>
      p.x == 0 || p.y == 0 || p.x == side - 1 || p.y == side - 1);

  double get rimInset => rotates && side > 3 && !_hasRimSockets ? 1 : 0;
  double get rimPadding => side == 1 && railOffset != null ? .455 : .55;
  static const rimRadius = .23;
  static const contactClearance = .20;

  double get sweepRadius {
    final halfWidth = (side - 1) / 2 - rimInset + rimPadding;
    return math.sqrt2 * (halfWidth - rimRadius) + rimRadius;
  }

  /// Length of the fiber from an edge cell to its external contact, in cells.
  double contactReach(double across) {
    final clear = sweepRadius + contactClearance;
    final half = (side - 1) / 2;
    final reach = math.max(
      minimumContactReach, math.sqrt(clear * clear - across * across) - half,
    );
    for (final entry in fixedPlate.entries) {
      final lanes = entry.value;
      if (lanes.length == 1 && lanes.single.b == (lanes.single.a + 2) % 4) {
        continue;
      }
      for (final lane in lanes) {
        for (final direction in [lane.a, lane.b]) {
          if (direction < 0 || contains(origin + entry.key + headings[direction])) continue;
          final row = direction.isEven ? entry.key.y : entry.key.x;
          if ((2 * (row - half).abs()).round() == (2 * across.abs()).round()) {
            return math.max(.50, reach);
          }
        }
      }
    }
    return math.max(0, reach);
  }

}

enum MazeRouteGoal {
  lowerRead(
    'Lower Read',
    'Take the lower fiber and fill OUT.',
    passage: (Cell(2, 4), 0),
  ),
  separateReturn(
    'Separate Return',
    'Use the elbow detour through the middle panel and deliver to A1.',
    passage: (Cell(10, 6), 0),
  ),
  inverterLoop(
    'Inverter Loop',
    'Take the outer inverter lead on the way to A1.',
    passage: (Cell(14, 7), 1),
  ),
  fixedClockReturn(
    'Fixed Clock Return',
    'Use the printed clock on the long approach to East and deliver to A1.',
    passage: (Cell(11, 4), 1),
  ),
  shortPassage(
    'Short Passage',
    'Complete the delivery in {beats} beats or fewer.',
  ),
  shortRoute(
    'Short Route',
    'Deliver 1 in 42 beats or fewer.',
    beatLimit: 42,
  ),
  lowerReturn(
    'Lower Return',
    'Bring 1 home on the lower track.',
    passage: (Cell(9, 6), 2),
  ),
  twinDelivery(
    'Twin Delivery',
    'Fill OUT in 18 beats or fewer.',
    beatLimit: 18,
  ),
  relayDelivery(
    'Relay Delivery',
    'Fill OUT in 29 beats or fewer. Bring the final 1 into OUT from the east.',
    beatLimit: 29,
  ),
  shortCircuit(
    'Short Circuit',
    'Fill OUT in 73 beats or fewer.',
    beatLimit: 73,
  ),
  lowerPassage(
    'Lower Passage',
    'Register 0 before collecting T1, then take the lower passage.',
    passage: (Cell(6, 5), 1),
  ),
  upperPassage(
    'Upper Passage',
    'Carry T1 to the dock, then take the upper passage.',
    passage: (Cell(5, 3), 2),
  ),
  tokenEscort('Token Escort', 'Collect T1 before registering 0 at B0.'),
  shortOrbit('Short Orbit', 'Deliver in 36 beats or fewer.', beatLimit: 36),
  earlyShift(
    'Early Shift',
    'Complete both deliveries in 22 beats or fewer.',
    beatLimit: 22,
  ),
  quickPair('Quick Pair', 'Fill OUT in 17 beats or fewer.', beatLimit: 17),
  outboundDock('Outbound Dock', 'Register at B0 before collecting T1.'),
  shortRelay('Short Relay', 'Fill OUT in 36 beats or fewer.', beatLimit: 36),
  homeRun('Home Run', 'Deliver in 74 beats or fewer.', beatLimit: 74),
  lowerLoop(
    'Lower Loop',
    'Travel west along the lower-left loop and deliver 1.',
    passage: (Cell(4, 9), 2),
  );

  const MazeRouteGoal(this.title, this.description, {this.beatLimit, this.passage});
  final String title, description;
  final int? beatLimit;
  final (Cell, int)? passage;
}

const orderedOutputObjective = 'Fill OUT with {pattern}.';
const hexDisplayObjective = 'Make the display show {digit}.';
const pairedDisplayObjective = 'Match the goal on each display.';
const linkedDisplayObjective = 'Match both goals. Display A unlocks B.';

String hexDigit(int value) => value.toRadixString(16).toUpperCase();

class FinalStateGoal {
  const FinalStateGoal(
    this.title,
    this.description, {
    this.bearings = const {},
    this.shiftedStops = const {},
    this.toggleNextRight = const [],
    this.registerBit,
  });

  final String title, description;
  final Map<int, int> bearings;
  final Map<int, bool> shiftedStops;
  final List<(Cell, bool)> toggleNextRight;
  final int? registerBit;

  bool matches(JunctionMaze run) =>
      (registerBit == null || run.registerBit == registerBit) &&
      bearings.entries.every((entry) => run.rotations[entry.key] % 4 == entry.value) &&
      shiftedStops.entries.every(
        (entry) => run.shiftedPlates.contains(entry.key) == entry.value,
      ) &&
      toggleNextRight.every((entry) {
        final (cell, nextRight) = entry;
        return run.readerAt(cell)?.part == FiberPart.toggle &&
            run.turnedToggles.contains(cell) == nextRight;
      });
}

class MazeSheet {
  MazeSheet({
    required this.slot,
    this.group = 1,
    this.parBeats,
    this.referenceBeats,
    this.fillPlayingArea = false,
    this.coverageStar = false,
    this.coverageVoids = const {},
    this.crossingMounts = const {},
    this.shutterSockets = const {},
    this.routingSites = const {},
    this.bonusGoal,
    this.finalStateGoal,
    required this.routeGoal,
    required this.progressId,
    required this.title,
    required this.objective,
    required this.initialTool,
    required this.width,
    required this.height,
    required this.source,
    this.launchJoin,
    this.sourceHeading = 0,
    this.opticalPosts = const {},
    this.materialMounts = const {},
    this.radioMounts = const {},
    required this.outside,
    required this.fixtures,
    required this.stock,
    required this.west,
    this.east,
    this.clockSites,
    this.usesWiredClockMounts = false,
    this.switchSites = const {},
    this.third,
    this.rotors = const [],
    this.junctions = const {},
    this.outsideSockets = const {},
    this.dispatches = const [],
    this.outputTarget = const [],
    this.hexTargets = const {},
    this.displayPrerequisites = const {},
    this.clipMountRule,
  });
  final Set<Cell> opticalPosts;
  final Map<Cell, MaterialMount> materialMounts;
  final int group, slot;
  final int? parBeats;

  /// Shortest reference delivery for sheets with a route goal and no par.
  final int? referenceBeats;
  final bool fillPlayingArea, coverageStar;
  final Set<Cell> coverageVoids;
  late final coverageField = cells.where((c) => !coverageVoids.contains(c)).toSet();
  final Set<Cell> crossingMounts;
  final Map<Cell, int> shutterSockets;
  late final usesShutters = has(FiberPart.shutter) || stock.containsKey(BuildTool.shutter);
  // Draw each live mount separately so a fitted crossing replaces both strands.
  late final outerField = crossingMounts.isEmpty
      ? outside
      : (Map.of(outside)..removeWhere((p, _) => crossingMounts.contains(p)));
  late final mountFibers = {
    for (final p in crossingMounts) p: {p: outside[p]!},
  };
  final Set<Cell> routingSites;
  final MazeRouteGoal routeGoal;
  final MazeRouteGoal? bonusGoal;
  final FinalStateGoal? finalStateGoal;
  int? get finalStateStar => finalStateGoal == null ? null : 8;

  List<int> get starBits => finalStateStar == 8
      ? const [1, 2, 4, 8]
      : const [1, 2, 4];
  int get allStars => finalStateStar == 8 ? 15 : 7;
  int earnedStars(int marks) => starBits.where((bit) => marks & bit != 0).length;
  String get number => '$group.$slot';
  // Completion follows this layout when its displayed slot changes.
  final String progressId;
  final String title, objective;
  final MazePlate? third;
  final List<Rotor> rotors;
  // World coordinates at launch. Junctions on a moving plate turn with it.
  final Map<Cell, int> junctions;
  final List<Dispatch> dispatches;
  final List<int> outputTarget;
  final Map<Cell, int> hexTargets;
  // The key accepts input only while the other display matches its goal.
  final Map<Cell, Cell> displayPrerequisites;
  final String? clipMountRule;
  int initialClockTargetAt(Cell cell) => clockSites?[cell] ?? clockTargets.first;

  int? _wiredClockTargetAt(Cell cell) =>
      usesWiredClockMounts ? (clockSites?[cell]) : null;

  List<int> clockTargetsAt(Cell cell) {
    final wiredTarget = _wiredClockTargetAt(cell);
    return wiredTarget == null ? clockTargets : [wiredTarget];
  }

  late final clockTargets = [
    for (final (index, plate) in plates.indexed)
      if (plate.rotates) index,
    for (var i = 0; i < rotors.length; i++) plates.length + i,
  ];

  late final railTargets = [
    for (final (index, plate) in plates.indexed)
      if (plate.railOffset != null) index,
  ];
  bool get hasSeveralRails => railTargets.length > 1;
  int initialSwitchTargetAt(Cell cell) =>
      fixedReaders[cell]?.switchTarget ?? switchSites[cell] ?? railTargets.first;

  String targetMark(int index) {
    if (index >= plates.length) {
      return String.fromCharCode(65 + index - plates.length);
    }
    final order = _westToEast.indexOf(plates[index]);
    return plates.length == 3 ? ['W', 'M', 'E'][order] : ['W', 'E'][order];
  }

  late final rotorCells = {
    for (final (i, rotor) in rotors.indexed)
      for (var y = -1; y <= 1; y++)
        for (var x = -1; x <= 1; x++)
          (plate: rotor.plate, local: rotor.center + Cell(x, y)): i,
  };
  final BuildTool initialTool;
  final int width, height, sourceHeading;
  late final cells = [
    for (var y = 0; y < height; y++)
      for (var x = 0; x < width; x++) Cell(x, y),
  ];
  final Map<Cell, RadioMount> radioMounts;
  final Cell source;
  // A short one-way lead can feed a loop at launch. Only the loop has
  // incoming lanes. The source itself is never a destination.
  final Cell? launchJoin;
  Cell get launchCell => launchJoin ?? source;
  late final sourceCells = {source, for (final d in dispatches) d.source};
  int get leadHeading {
    final delta = launchCell - source;
    return delta.x > 0 ? 0 : delta.x < 0 ? 2 : delta.y > 0 ? 1 : 3;
  }
  final FiberMap outside;
  final Set<Cell> outsideSockets;
  final MazePlate west;
  Cell get origin => west.origin;
  int get side => west.side;
  bool get rotates => west.rotates;
  FiberMap get fixedPlate => west.fixedPlate;
  Set<Cell> get sockets => west.sockets;
  final List<FiberReceiver> fixtures;
  final Map<BuildTool, int> stock;
  late final outputStation = fixtures
      .where((r) => r.part == FiberPart.output)
      .singleOrNull;
  late final _displayMarks = {
    if (hexTargets.length > 1)
      for (final (index, cell) in hexTargets.keys.indexed)
        cell: String.fromCharCode(65 + index),
  };

  String? displayMark(Cell at) => _displayMarks[at];
  late final tokenStations = fixtures
      .where((r) => r.part == FiberPart.token)
      .length;
  String get tokenGoal {
    if (hexTargets.length > 1) return 'Collect T1 and match the display goals.';
    if (hexTargets.isNotEmpty) return 'Collect T1 and complete the display reading.';
    if (outputTarget.isNotEmpty) {
      return tokenStations > 1
          ? 'Collect every T1 token and fill OUT.'
          : 'Collect T1 before filling OUT.';
    }
    if (has(FiberPart.archive)) {
      return tokenStations > 1
          ? 'Collect every T1 token and deliver a token-bearing 1 to A1.'
          : 'Carry the T1 token to A1.';
    }
    if (dispatches.isNotEmpty) {
      return 'Collect T1 and complete the numbered deliveries.';
    }
    if (has(FiberPart.zeroReceiver)) return 'Collect T1 and deliver 0 to R0.';
    if (radioMounts.isNotEmpty) return 'Collect T1 and light R1.';
    return 'Collect T1 and deliver the token to R1.';
  }

  late final fixedReaders = {for (final part in fixtures) part.at: part};
  final MazePlate? east;
  // Optional target defaults at launch. Only listed sites can be hardwired.
  final Map<Cell, int>? clockSites;
  final bool usesWiredClockMounts;
  // Printed rail assignments override the first rail as a switch's initial target.
  final Map<Cell, int> switchSites;
  late final plates = [if (west.side > 0) west, ?east, ?third];
  late final _westToEast = [...plates]
    ..sort((a, b) => a.origin.x.compareTo(b.origin.x));
  int plateIndex(Cell p) => plates.indexWhere((plate) => plate.contains(p));
  PlateSocket? socketAt(Cell p) {
    final i = plateIndex(p);
    if (i < 0) {
      return outsideSockets.contains(p) || crossingMounts.contains(p)
          ? (plate: -1, local: p)
          : null;
    }
    final local = p - plates[i].origin;
    return plates[i].sockets.contains(local) ? (plate: i, local: local) : null;
  }

  late final _componentSockets = {
    for (final (index, plate) in plates.indexed)
      for (final local in plate.sockets)
        if (!rotorCells.containsKey((plate: index, local: local)))
          plate.origin + local,
  }..removeAll({
    ...junctions.keys, ...routingSites, ...crossingMounts, ...fixedReaders.keys,
    ...radioMounts.keys, source, for (final dispatch in dispatches) dispatch.source,
  });

  bool isComponentSocket(Cell p) => _componentSockets.contains(p);

  bool onPlate(Cell p) => plateIndex(p) >= 0;
  bool has(FiberPart part) => fixtures.any((r) => r.part == part);
  late final simpleReceiver =
      has(FiberPart.receiver) ||
      has(FiberPart.zeroReceiver) ||
      outputTarget.isNotEmpty ||
      hexTargets.isNotEmpty;

  static MazeSheet atSlot(int slot) =>
      puzzleSet.sheets.firstWhere((sheet) => sheet.slot == slot);

  static bool _inside(Cell p, int side) =>
      p.x >= 0 && p.x < side && p.y >= 0 && p.y < side;

  static FiberMap _lay(List<List<Cell>> strands, bool Function(Cell) include) {
    final result = <Cell, List<FiberLane>>{};
    for (final corners in strands) {
      final path = [corners.first];
      for (final corner in corners.skip(1)) {
        final delta = corner - path.last;
        assert((delta.x == 0) != (delta.y == 0));
        final step = Cell(delta.x.sign, delta.y.sign);
        while (path.last != corner) {
          path.add(path.last + step);
        }
      }
      for (final (i, p) in path.indexed) {
        if (!include(p)) continue;
        final a = i == 0 ? -1 : headings.indexOf(path[i - 1] - p);
        final b = i == path.length - 1 ? -1 : headings.indexOf(path[i + 1] - p);
        (result[p] ??= []).add((a: a, b: b));
      }
    }
    return result;
  }
}

class MazePulse {
  MazePulse(this.position, this.heading, this.digit);
  Cell position;
  int heading, digit;
  int tokens = 0;
  int? incoming;
  bool heldInCoil = false;
  bool emitting = false;
}

enum FittingContactKind { source, fiber, radio, beam }

/// [at] identifies the fitting on the launch drawing. [position] and [heading]
/// capture where the bit met it before any carrier moves or turns.
typedef FittingContact = ({
  Cell at,
  FittingContactKind kind,
  MazePulse? pulse,
  Cell position,
  int? heading,
});

// The launch cell identifies the fitting even when a plate carries it.
typedef ClockRead = ({
  Cell at,
  int target,
  int input,
  int turn,
  MazePulse pulse,
});

// World time is measured in bit steps. One quarter-turn takes one bit step.
typedef ClockTurn = ({int target, int from, int to, double starts, double ends});

enum ClockEdit { cycleSettings, changeTarget, reverseTurn }

class JunctionMaze {
  JunctionMaze({MazeSheet? sheet})
    : build = MazeBuild(sheet ?? puzzleSet.sheets.first);
  JunctionMaze.fromBuild(MazeBuild launch) : build = launch.copy();
  final MazeBuild build;
  MazeSheet get sheet => build.sheet;
  late final rotations = [
    ...List.filled(sheet.plates.length, 0),
    for (final rotor in sheet.rotors) rotor.openingTurns,
  ];
  int get turns => rotations.firstOrNull ?? 0;
  int clockTargetAt(Cell cell) {
    final reader = readerAt(cell);
    return reader?.clockTarget ?? sheet.initialClockTargetAt(reader?.at ?? cell);
  }
  int switchTargetAt(Cell cell) =>
      build.readers[cell]?.switchTarget ?? sheet.initialSwitchTargetAt(cell);
  String? clockMarkAt(Cell cell) => sheet.clockTargets.length > 1
      ? sheet.targetMark(clockTargetAt(cell))
      : null;
  FiberMap get plate => {
    ...sheet.fixedPlate,
    ...build.installedFibers(0),
  };
  final shiftedPlates = <int>{};
  final trippedPlates = <int>{};

  // Switches on a plate share its launch coordinates with the build editor.
  Cell plateOffset(int index) => shiftedPlates.contains(index)
      ? sheet.plates[index].railOffset!
      : const Cell(0, 0);
  int plateAt(Cell cell) {
    if (shiftedPlates.isEmpty) return sheet.plateIndex(cell);
    for (final (index, plate) in sheet.plates.indexed) {
      if (plate.contains(cell - plateOffset(index))) return index;
    }
    return -1;
  }

  // Builds use the cells and arrows visible at launch, including each
  // insert's opening bearing. Look up a moving reader in that same frame.
  int _insertTravel(int index) =>
      rotations[sheet.plates.length + index] - sheet.rotors[index].openingTurns;

  Cell fittingPosition(Cell launch) {
    final index = sheet.plateIndex(launch);
    if (index < 0) return launch;
    var local = launch - sheet.plates[index].origin;
    final rotor = sheet.rotorCells[(plate: index, local: local)];
    if (rotor != null) {
      final axle = sheet.rotors[rotor].center;
      local = axle + _quarterTurn(local - axle, _insertTravel(rotor));
    }
    return worldCell(local, index);
  }

  // Unrotate the live lane for the painter, which already rides the plate.
  FiberLane clipPassage(FiberReceiver reader) {
    final lane = lanesAt(fittingPosition(reader.at))!.single;
    final turns = fiberTurns(reader.at);
    return (a: (lane.a - turns) % 4, b: (lane.b - turns) % 4);
  }

  int fittingHeading(FiberReceiver reader) =>
      (reader.heading + fiberTurns(reader.at)) % 4;

  int fiberTurns(Cell launch) {
    final index = sheet.plateIndex(launch);
    if (index < 0) return 0;
    final local = launch - sheet.plates[index].origin;
    final rotor = sheet.rotorCells[(plate: index, local: local)];
    return rotations[index] + (rotor == null ? 0 : _insertTravel(rotor));
  }

  FiberReceiver? readerAt(Cell p) {
    final index = plateAt(p);
    if (index < 0) {
      if (shiftedPlates.isNotEmpty && sheet.onPlate(p)) return null;
      return sheet.fixedReaders[p] ?? build.readers[p];
    }
    final launch = launchCellAt(p, index);
    final reader = sheet.fixedReaders[launch] ?? build.readers[launch];
    if (reader == null) return null;
    final heading = fittingHeading(reader);
    if (reader.heading == heading) return reader;
    if (reader.inlets.isNotEmpty) {
      final turn = heading - reader.heading;
      return FiberReceiver.collector(
        launch,
        [for (final inlet in reader.inlets) (inlet + turn) % 4],
        part: reader.part,
        finalInlet: reader.finalInlet == null ? null : (reader.finalInlet! + turn) % 4,
      );
    }
    return FiberReceiver(
      launch,
      heading,
      reader.part,
      clockTarget: reader.clockTarget,
      clockwise: reader.clockwise,
      switchTarget: reader.switchTarget,
      opensOnOdd: reader.opensOnOdd,
    );
  }

  Cell launchCellAt(Cell world, int index) {
    var local = localCell(world, index);
    final rotor = sheet.rotorCells[(plate: index, local: local)];
    if (rotor != null) {
      final axle = sheet.rotors[rotor].center;
      local = axle + _quarterTurn(local - axle, -_insertTravel(rotor));
    }
    return sheet.plates[index].origin + local;
  }

  Cell worldCell(Cell p, [int index = 0]) {
    final plate = sheet.plates[index];
    for (var i = 0; i < rotations[index] % 4; i++) {
      p = plate.rotate(p);
    }
    return plate.origin + plateOffset(index) + p;
  }

  Cell localCell(Cell p, [int index = 0]) {
    final plate = sheet.plates[index];
    p -= plate.origin + plateOffset(index);
    for (var i = 0; i < (4 - rotations[index] % 4) % 4; i++) {
      p = plate.rotate(p);
    }
    return p;
  }

  BuildTool? fittedToolAt(Cell p) => build.materialSettings.containsKey(p)
      ? sheet.materialMounts[p]!.tool
      : build.radioFittings.containsKey(p)
      ? sheet.radioMounts[p]!.tool
      : build.readers[p]?.part.clipTool ?? build.toolAt(sheet.socketAt(p));

  int junctionSetting(Cell launchCell) =>
      build.junctionSettings[launchCell] ??
      sheet.junctions[launchCell] ??
      junctionPassages.indexWhere(
        (pair) => pair.first == build.tiles[sheet.socketAt(launchCell)]!.first,
      );

  bool turnJunction(Cell launchCell) {
    if (!canBuild) return false;
    if (fittedToolAt(launchCell) == BuildTool.junction) {
      return fit(launchCell, BuildTool.junction);
    }
    if (!sheet.junctions.containsKey(launchCell)) return false;
    build.junctionSettings[launchCell] =
        (junctionSetting(launchCell) + 1) % junctionPassages.length;
    return true;
  }

  List<FiberLane>? lanesAt(Cell p) {
    final index = plateAt(p);
    if (index < 0) {
      if (sheet.junctions.containsKey(p) && !sheet.onPlate(p)) {
        return junctionPassages[junctionSetting(p)];
      }
      return build.tiles[(plate: -1, local: p)] ?? sheet.outside[p];
    }
    final plate = sheet.plates[index];
    final local = localCell(p, index);
    final key = (plate: index, local: local);
    var turns = rotations[index];
    final rotor = sheet.rotorCells[key];
    final List<FiberLane>? lanes;
    if (rotor != null) {
      final insert = sheet.rotors[rotor];
      final spin = rotations[sheet.plates.length + rotor];
      lanes =
          insert.pattern.fibers[_quarterTurn(local - insert.center, -spin)];
      turns += spin;
    } else if (sheet.junctions.containsKey(plate.origin + local)) {
      lanes = junctionPassages[junctionSetting(plate.origin + local)];
    } else {
      final cell = plate.origin + local;
      final component = sheet.isComponentSocket(cell) ? build.readers[cell] : null;
      lanes = component?.socketLanes ?? build.tiles[key] ?? plate.fixedPlate[local];
    }
    if (lanes == null || turns % 4 == 0) return lanes;
    int direction(int side) => side < 0 ? side : (side + turns) % 4;
    return [for (final l in lanes) (a: direction(l.a), b: direction(l.b))];
  }

  bool get canBuild => beat == 0 && ending == null;
  bool canFit(Cell p, BuildTool tool, {Cell? movingFrom}) {
    if (!canBuild) return false;
    if (movingFrom != null && p != movingFrom && fittedToolAt(p) != null) {
      return false;
    }
    bool available() =>
        (movingFrom != null && fittedToolAt(movingFrom) == tool) ||
        build.remaining(tool) > 0;
    final mount = sheet.materialMounts[p];
    if (mount != null || tool.material) {
      return mount != null && !mount.fixed && mount.tool == tool &&
          (build.materialSettings.containsKey(p) || available());
    }
    final radio = sheet.radioMounts[p];
    if (radio != null || tool.radio) {
      return radio?.tool == tool &&
          (build.radioFittings.containsKey(p) || available());
    }
    if (tool.part == null) {
      if (sheet.crossingMounts.contains(p) && tool != BuildTool.junction) {
        return false;
      }
      final socket = sheet.socketAt(p);
      return socket != null &&
          (!build.readers.containsKey(p) || sheet.isComponentSocket(p)) &&
          (build.toolAt(socket) == tool || available());
    }
    final old = build.readers[p];
    if (tool == BuildTool.shutter && sheet.shutterSockets.containsKey(p)) {
      return old?.part == FiberPart.shutter || available();
    }
    if (tool.fitsPlateSocket && sheet.isComponentSocket(p)) {
      return old?.part == tool.part || available();
    }
    if (p == sheet.launchJoin ||
        sheet.sourceCells.contains(p) ||
        sheet.fixedReaders.containsKey(p) ||
        (old == null ? !available() : old.part != tool.part)) {
      return false;
    }
    if (tool.routing || tool.gate) return sheet.routingSites.contains(p);
    // Sockets and adjustable junctions have their own hardware. A live
    // crossing exposes its two strands until a crossing piece is fitted.
    if (sheet.junctions.containsKey(p)) return false;
    final socket = sheet.socketAt(p);
    if (socket != null) {
      final bareCrossing =
          sheet.crossingMounts.contains(p) && build.toolAt(socket) == null;
      if (tool != BuildTool.copy || !bareCrossing) return false;
    }
    final lanes = lanesAt(p);
    bool straight(FiberLane lane) => lane.a >= 0 && lane.b == (lane.a + 2) % 4;
    if (tool == BuildTool.copy) {
      return lanes != null &&
          lanes.length == 2 &&
          lanes.every(straight) &&
          lanes.first.a.isEven != lanes.last.a.isEven;
    }
    if (tool == BuildTool.clock && sheet.clockTargets.isEmpty) return false;
    if (tool == BuildTool.tripSwitch && sheet.railTargets.isEmpty) return false;
    return lanes != null && lanes.length == 1 && straight(lanes.single);
  }

  bool fit(
    Cell p,
    BuildTool tool, {
    ClockEdit clockEdit = ClockEdit.cycleSettings,
    bool preferConnected = false,
  }) {
    if (!canFit(p, tool)) return false;
    if (tool.material) {
      final old = build.materialSettings[p];
      if (old != null && !tool.tilts) return false;
      build.materialSettings[p] = old == null ? 0 : 1 - old;
      return true;
    }
    if (tool.radio) {
      final old = build.radioFittings[p];
      build.radioFittings[p] =
          old != null && tool == BuildTool.directionalAntenna
          ? (old + 1) % 4
          : old ?? sheet.radioMounts[p]!.aim;
      return true;
    }
    final socket = sheet.socketAt(p);
    final socketComponent = sheet.isComponentSocket(p);
    if (tool.part == null && socketComponent) build.readers.remove(p);
    if (tool == BuildTool.junction) {
      final next = build.toolAt(socket) == tool
          ? (junctionSetting(p) + 1) % junctionPassages.length
          : 0;
      build.tiles[socket!] = junctionPassages[next];
    } else if (tool.part == null) {
      final old = build.tiles[socket]?.singleOrNull;
      final current = build.toolAt(socket) == tool ? old!.a : null;
      final direction = preferConnected
          ? _nextConnectedHeading(
              p,
              tool.fiberOrientationNames.length,
              current,
              (heading) => [tool.laneAt(heading)],
            )
          : current == null ? 0 : (current + 1) % 4;
      build.tiles[socket!] = [tool.laneAt(direction)];
    } else {
      final part = tool.part!, old = build.readers[p];
      if (tool == BuildTool.shutter) {
        build.tiles.remove(socket);
        build.readers[p] = FiberReceiver(
          p,
          sheet.shutterSockets[p] ?? lanesAt(p)!.single.a % 2,
          part,
          opensOnOdd: old?.part != FiberPart.shutter || !old!.opensOnOdd,
        );
        return true;
      }
      if (tool == BuildTool.delayCoil && old != null) return false;
      if (tool == BuildTool.tripSwitch && old != null) {
        if (!sheet.hasSeveralRails) return false;
        final rails = sheet.railTargets;
        final next = (rails.indexOf(switchTargetAt(p)) + 1) % rails.length;
        build.readers[p] = FiberReceiver(
          p,
          old.heading,
          part,
          switchTarget: rails[next],
        );
        return true;
      }
      if (tool == BuildTool.clock) {
        final targets = sheet.clockTargetsAt(p);
        if (old != null &&
            clockEdit == ClockEdit.changeTarget &&
            targets.length == 1) {
          return false;
        }
        var target = clockTargetAt(p);
        var clockwise = old?.clockwise ?? true;
        if (old != null && clockEdit != ClockEdit.changeTarget) {
          clockwise = !clockwise;
        }
        if (old != null &&
            (clockEdit == ClockEdit.changeTarget ||
                (clockEdit == ClockEdit.cycleSettings && clockwise))) {
          target = targets[(targets.indexOf(target) + 1) % targets.length];
        }
        build.readers[p] = FiberReceiver(
          p,
          lanesAt(p)!.single.a % 2,
          part,
          clockTarget: target,
          clockwise: clockwise,
        );
        return true;
      }
      if (socketComponent) build.tiles.remove(socket);
      final turnsFreely = tool.fourHeadings || socketComponent;
      final current = old?.part == part ? old!.heading : null;
      final heading = preferConnected && socketComponent
          ? _nextConnectedHeading(
              p,
              4,
              current,
              (heading) => FiberReceiver(p, heading, part).socketLanes,
            )
          : current == null
          ? (turnsFreely ? 0 : lanesAt(p)!.single.a % 2)
          : (current + (turnsFreely ? 1 : 2)) % 4;
      build.readers[p] = FiberReceiver(p, heading, part);
    }
    return true;
  }

  // Order bearings by the number of open ports in the launch drawing.
  // Keep the ordinary clockwise order for ties and every bearing reachable.
  int _nextConnectedHeading(
    Cell cell,
    int count,
    int? current,
    List<FiberLane> Function(int heading) passages,
  ) {
    final connected = {
      for (final (side, delta) in headings.indexed)
        if (lanesAt(cell + delta)?.any((lane) {
          final opposite = (side + 2) % 4;
          return lane.a == opposite || lane.b == opposite;
        }) ?? false)
          side,
    };
    final bearings = List.generate(count, (index) => index);
    final openPorts = [
      for (final heading in bearings)
        passages(heading)
            .expand((lane) => [lane.a, lane.b])
            .where((side) => side >= 0 && !connected.contains(side))
            .length,
    ];
    bearings.sort((a, b) {
      final byFit = openPorts[a].compareTo(openPorts[b]);
      return byFit == 0 ? a.compareTo(b) : byFit;
    });
    final previous = current == null ? -1 : bearings.indexOf(current % count);
    return bearings[(previous + 1) % count];
  }

  /// A valid drop moves the installed fitting. Any other destination returns it
  /// to inventory. Dropping on its original cell preserves its orientation.
  bool dropFitting(Cell from, Cell? to) {
    final tool = fittedToolAt(from);
    if (!canBuild || tool == null || from == to) return false;
    if (tool.material) {
      final setting = build.materialSettings.remove(from)!;
      if (to != null && canFit(to, tool)) build.materialSettings[to] = setting;
      return true;
    }
    if (tool.radio) {
      final aim = build.radioFittings.remove(from)!;
      if (to != null &&
          !build.radioFittings.containsKey(to) &&
          canFit(to, tool)) {
        build.radioFittings[to] = aim;
      }
      return true;
    }
    final clip = build.readers.remove(from);
    final tile = clip == null ? build.tiles.remove(sheet.socketAt(from)) : null;
    if (to == null || fittedToolAt(to) != null || !canFit(to, tool)) {
      return true;
    }
    if (clip != null) {
      final heading = tool.fourHeadings || sheet.isComponentSocket(to)
          ? clip.heading
          : lanesAt(to)!.single.a % 2 + (clip.heading >= 2 ? 2 : 0);
      final target = tool != BuildTool.clock
          ? null
          : sheet._wiredClockTargetAt(to) ??
                clip.clockTarget ??
                sheet.initialClockTargetAt(from);
      build.readers[to] = FiberReceiver(
        to,
        clip.part == FiberPart.shutter ? sheet.shutterSockets[to] ?? heading : heading,
        clip.part,
        opensOnOdd: clip.opensOnOdd,
        switchTarget: clip.part == FiberPart.tripSwitch
            ? clip.switchTarget ?? sheet.initialSwitchTargetAt(from)
            : null,
        clockTarget: target,
        clockwise: clip.clockwise,
      );
    } else {
      build.tiles[sheet.socketAt(to)!] = tile!;
    }
    return true;
  }

  int beat = 0, sourceIndex = 0;
  late MazePulse _focus = MazePulse(
    sheet.launchCell,
    sheet.sourceHeading,
    sheet.dispatches.firstOrNull?.digit ?? 1,
  );
  late List<MazePulse> pulses = [_focus];
  Iterable<MazePulse> get visiblePulses => ending == null ? pulses : [_focus];
  Cell get position => _focus.position;
  set position(Cell value) => _focus.position = value;
  int get heading => _focus.heading;
  set heading(int value) => _focus.heading = value;
  int get digit => _focus.digit;
  set digit(int value) => _focus.digit = value;
  bool get token => _focus.tokens > 0;
  final _fittingContacts = <FittingContact>[];
  Iterable<FittingContact> get fittingContacts => _fittingContacts;

  // Launch coordinates of fittings that acted during the latest step.
  Set<Cell> get activatedFittings => {for (final contact in fittingContacts) contact.at};

  void _activate(
    Cell at,
    MazePulse? pulse, {
    FittingContactKind kind = FittingContactKind.fiber,
  }) {
    _fittingContacts.add((
      at: at,
      kind: kind,
      pulse: pulse,
      position: pulse?.position ?? at,
      heading: pulse?.incoming,
    ));
  }
  final collectedTokens = <Cell>{};
  int outputFilled = 0;
  int? lastWriteBeat;
  int? _lastWriteHeading;
  final litSinks = <Cell>{};
  bool _nextSource = false;
  bool justLaunched = false;
  final clockReads = <ClockRead>[];
  final _clockTurns = <ClockTurn>[];
  Iterable<ClockTurn> get clockTurns => _clockTurns;
  double _worldTime = 0;
  double get worldTime => _worldTime;
  double _worldBeatStart = 0;
  double get worldBeatDuration => _worldTime - _worldBeatStart;
  final _crossingTimes = <MazePulse, double>{};
  double travelTimeFor(MazePulse pulse) =>
      (_crossingTimes[pulse] ?? (_worldBeatStart + 1)) - _worldBeatStart;
  int? get clockInput => clockReads.lastOrNull?.input;
  int get clockTarget => clockReads.lastOrNull?.target ?? 0;
  MazeEnding? ending;
  Cell? openJoint;
  ({int beat, bool token})? dockReceipt;
  final _seen = <String>{};
  var _onAir = <RadioWave>[], _arrivingRadio = <RadioWave>[];
  Iterable<RadioWave> get outgoingRadio => _onAir;
  Iterable<RadioWave> get arrivingRadio => _arrivingRadio;
  bool get radioInFlight => _onAir.isNotEmpty;
  final radioHops = <RadioHop>[];
  final radioCollisions = <Cell>{};
  final radioMisses = <Cell>{};
  (MazeEnding, Cell)? _radioFailure;
  final turnedToggles = <Cell>{};
  int registerBit = 0;
  // Key by launch cell so held inputs travel with their gate.
  // Slot 0 is the rear inlet, slot 1 is the side inlet.
  final _gateInputs = <Cell, List<({int bit, int tokens})?>>{};
  // Keep this beat’s arrivals visible until the next step, including misses.
  final _syncArrivals = <Cell, List<({int inlet, int bit, int tokens})>>{};
  String gateReading(Cell at) {
    final arrivals = _syncArrivals[at];
    if (arrivals != null) {
      String reading(int inlet) {
        final hits = arrivals.where((a) => a.inlet == inlet);
        return switch (hits.length) {
          0 => '·',
          1 => '${hits.first.bit}',
          _ => '×',
        };
      }
      return "${reading(0)} ${reading(1)}";
    }
    final pair = _gateInputs[at];
    return "${pair?[0]?.bit ?? '·'} ${pair?[1]?.bit ?? '·'}";
  }
  final _hexInputs = <Cell, List<int?>>{};

  int? hexInput(Cell at, int index) => _hexInputs[at]?[index];

  int? hexValue(Cell at) {
    final inputs = _hexInputs[at];
    if (inputs == null || inputs.contains(null)) return null;
    return inputs.fold<int>(0, (value, bit) => (value << 1) | bit!);
  }

  bool displayLocked(Cell at) {
    final prerequisite = sheet.displayPrerequisites[at];
    return prerequisite != null &&
        hexValue(prerequisite) != sheet.hexTargets[prerequisite]!;
  }

  final _traveledGoals = <MazeRouteGoal>{};
  final _coveredCells = <Cell>{};

  bool _earnedGoal(MazeRouteGoal goal) => switch (goal) {
    MazeRouteGoal.lowerPassage =>
      _traveledGoals.contains(goal) && dockReceipt?.token == false && collectedTokens.isNotEmpty,
    MazeRouteGoal.upperPassage => _traveledGoals.contains(goal) && dockReceipt?.token == true,
    MazeRouteGoal.tokenEscort => dockReceipt?.token == true,
    MazeRouteGoal.outboundDock => dockReceipt?.token == false,
    MazeRouteGoal.relayDelivery =>
      _lastWriteHeading == 2 && beat <= goal.beatLimit!,
    MazeRouteGoal.shortPassage => beat <= sheet.parBeats!,
    _ when goal.beatLimit != null => beat <= goal.beatLimit!,
    _ => _traveledGoals.contains(goal),
  };

  int get solutionStars {
    if (ending?.won != true) return 0;
    final earnedBonus = switch (sheet.bonusGoal) {
      final goal? => _earnedGoal(goal),
      null when sheet.coverageStar =>
        _coveredCells.containsAll(sheet.coverageField),
      null => collectedTokens.isNotEmpty &&
          collectedTokens.length == sheet.tokenStations,
    };
    final stateStar = sheet.finalStateGoal?.matches(this) == true
        ? sheet.finalStateStar!
        : 0;
    return 1 | (_earnedGoal(sheet.routeGoal) ? 2 : 0) |
        (earnedBonus ? 4 : 0) | stateStar;
  }

  final beamFlights = <({BeamTrace trace, MazePulse pulse})>[];

  double? _exitLead(Cell from, Cell to, int target) {
    final owner = plateAt(from);
    if (owner < 0) return null;
    if (target >= sheet.plates.length) {
      final rotor = sheet.rotors[target - sheet.plates.length];
      if (rotor.plate != owner) return null;
      bool inside(Cell cell) {
        final delta = localCell(cell, owner) - rotor.center;
        return delta.x.abs() <= 1 && delta.y.abs() <= 1;
      }
      return inside(from) && !inside(to) ? .5 : null;
    }
    if (owner != target || plateAt(to) == owner) return null;
    final plate = sheet.plates[owner];
    final edge = from - plate.origin;
    final row = from.x == to.x ? edge.x : edge.y;
    return math.max(.5, plate.contactReach(row - (plate.side - 1) / 2));
  }

  bool _leavesTurningCarrier(MazePulse pulse, Cell to) {
    final time = _crossingTimes[pulse] ?? (_worldBeatStart + (pulse.incoming == null ? .5 : 0));
    return _clockTurns.any((turn) =>
        turn.starts <= time + 1e-9 && turn.ends > time + 1e-9 &&
        _exitLead(pulse.position, to, turn.target) != null);
  }

  void _advanceWorld() {
    _crossingTimes.clear();
    _worldTime = _worldBeatStart + 1;
    for (final pulse in pulses) {
      if (pulse.incoming == null || pulse.heldInCoil || pulse.emitting) continue;
      final next = pulse.position + headings[pulse.heading];
      var reach = .5;
      for (final turn in _clockTurns) {
        if (turn.ends <= _worldBeatStart + .5) continue;
        reach = math.max(reach, _exitLead(pulse.position, next, turn.target) ?? 0);
      }
      final time = _worldBeatStart + .5 + reach;
      _crossingTimes[pulse] = time;
      _worldTime = math.max(_worldTime, time);
    }
  }

  void step() {
    if (ending != null) return;
    beamFlights.clear();
    _fittingContacts.clear();
    _syncArrivals.clear();
    if (beat == 0) _activate(sheet.source, null, kind: FittingContactKind.source);
    clockReads.clear();
    _worldBeatStart = _worldTime;
    final earliestCrossing = _crossingTimes.values.fold<double>(_worldTime, math.min);
    _clockTurns.removeWhere((turn) => turn.ends <= earliestCrossing);
    trippedPlates.clear();
    justLaunched = _nextSource;
    if (_nextSource) {
      final launch = sheet.dispatches[++sourceIndex];
      _activate(launch.source, null, kind: FittingContactKind.source);
      _focus = MazePulse(launch.source, launch.heading, launch.digit);
      pulses = [_focus];
      dockReceipt = null;
      _nextSource = false;
      _seen.clear();
      _onAir.clear();
      _receiveRadio();
      _radioFailure = null;
      beat++;
      _advanceWorld();
      return;
    }
    // These bits already reached their outlet during the previous beat.
    // Resolve a broken connection before any pulse uses a new cell.
    for (final pulse in pulses) {
      if (!_crossingTimes.containsKey(pulse)) continue;
      final next = pulse.position + headings[pulse.heading];
      if (!_leavesTurningCarrier(pulse, next)) continue;
      _focus = pulse;
      pulse.incoming = null;
      openJoint = next;
      ending = MazeEnding.openEnd;
      _advanceWorld();
      return;
    }
    // OUT has a single write slot per beat, including the final digit.
    // Check for contention before accepting either arrival.
    final output = sheet.outputStation;
    final collision =
        output != null &&
        pulses.length > 1 &&
        pulses
            .where(
              (p) =>
                  !p.heldInCoil &&
                  p.position + headings[p.heading] == output.at &&
                  output.reads(p.heading),
            )
            .skip(1)
            .isNotEmpty;
    final survivors = <MazePulse>[];
    final copies = <MazePulse>[];
    // Existing pulses arrive in launch order. New copies start moving next beat.
    // Every strand on this beat uses the same starting plate orientations.
    beat++;
    final radioAdvanced = _onAir.isNotEmpty;
    final received = _receiveRadio();
    int? writtenBit;
    final readyGates = <FiberReceiver>[];
    // Apply all input writes together so a collision leaves the prior reading.
    final hexArrivals = <(Cell, int), MazePulse>{};
    var advanced = radioAdvanced;
    for (final pulse in pulses) {
      _focus = pulse;
      if (pulse.emitting) {
        pulse.incoming = null;
        final trace = traceBeam(pulse.position);
        beamFlights.add((trace: trace, pulse: pulse));
        pulse.emitting = false;
        advanced = true;
        final detector = trace.detector;
        if (detector == null) {
          ending = MazeEnding.beamMiss;
          break;
        }
        if (sheet.coverageStar) {
          _coveredCells.addAll(beamCells(trace));
          _coveredCells.add(detector);
        }
        pulse.position = detector;
        pulse.heading = sheet.materialMounts[detector]!.heading;
        pulse.tokens = 0;
        _activate(detector, pulse, kind: FittingContactKind.beam);
        survivors.add(pulse);
        continue;
      }
      if (pulse.heldInCoil) {
        pulse.incoming = null;
        pulse.heldInCoil = false;
        survivors.add(pulse);
        advanced = true;
        continue;
      }
      final heading = pulse.heading;
      final next = pulse.position + headings[heading];
      final entry = (heading + 2) % 4;
      final lane = lanesAt(next)
          ?.where((l) => l.a == entry || l.b == entry)
          .firstOrNull;
      // The fixed lead reaches the socket even before its fitting is installed.
      final tooEarly = _leavesTurningCarrier(pulse, next);
      pulse.incoming = null;
      if (lane == null ||
          sheet.sourceCells.contains(next) ||
          tooEarly ||
          (sheet.outsideSockets.contains(next) &&
              build.toolAt((plate: -1, local: next)) == null)) {
        openJoint = next;
        ending = MazeEnding.openEnd;
        break;
      }
      advanced = true;
      pulse.incoming = heading;
      if (sheet.routeGoal.passage == (next, heading)) {
        _traveledGoals.add(sheet.routeGoal);
      }
      final bonus = sheet.bonusGoal;
      if (bonus != null && bonus.passage == (next, heading)) {
        _traveledGoals.add(bonus);
      }
      if (sheet.coverageStar) {
        _coveredCells.add(pulse.position);
        _coveredCells.add(next);
      }
      pulse.position = next;
      var exit = lane.a == entry ? lane.b : lane.a;
      final material = sheet.materialMounts[next];
      if (material?.tool == BuildTool.laser) {
        if (!materialInstalled(next) || material!.heading != heading) {
          pulse.position = next - headings[heading];
          openJoint = next;
          ending = MazeEnding.openEnd;
          break;
        }
        _activate(next, pulse);
        pulse.emitting = true;
        survivors.add(pulse);
        continue;
      }
      final radio = sheet.radioMounts[next];
      if (radio != null) {
        if (!radio.transmits || radio.heading != heading) {
          ending = MazeEnding.blockedPort;
          break;
        }
        if (radio.tool == BuildTool.transceiver && antennaAt(next) == null) {
          openJoint = next;
          ending = MazeEnding.openEnd;
          break;
        }
        _activate(next, pulse);
        _transmit(next, pulse.digit);
        continue;
      }
      final device = readerAt(next);
      if (device?.part == FiberPart.tripSwitch) {
        _activate(device!.at, pulse);
        trippedPlates.add(switchTargetAt(device.at));
      }
      if (device != null &&
          (device.part == FiberPart.clock ||
              device.part.clipTool?.directionalClip == true) &&
          !device.reads(heading)) {
        ending = MazeEnding.blockedPort;
        break;
      }
      if (sheet.routingSites.contains(next) || device?.part.clipTool?.gate == true) {
        if (device == null) {
          openJoint = next;
          ending = MazeEnding.openEnd;
          break;
        }
        final forward = device.heading;
        if (!device.reads(heading)) {
          ending = MazeEnding.blockedPort;
          break;
        }
        if (device.part.clipTool?.gate == true) {
          final inlet = heading == forward ? 0 : 1;
          if (device.part == FiberPart.coincidence) {
            _activate(device.at, pulse);
            (_syncArrivals[device.at] ??= []).add((
              inlet: inlet,
              bit: pulse.digit,
              tokens: pulse.tokens,
            ));
            continue;
          }
          final inputs = _gateInputs.putIfAbsent(device.at, () => [null, null]);
          if (inputs[inlet] != null) {
            ending = MazeEnding.gateBusy;
            break;
          }
          _activate(device.at, pulse);
          inputs[inlet] = (bit: pulse.digit, tokens: pulse.tokens);
          if (inputs.every((input) => input != null)) readyGates.add(device);
          continue;
        }
        var right = device.part == FiberPart.sorter && pulse.digit == 1;
        if (device.part == FiberPart.toggle) {
          right = turnedToggles.remove(next);
          if (!right) turnedToggles.add(next);
        }
        exit = right ? (forward + 1) % 4 : forward;
        if (!lanesAt(next)!.any((lead) => lead.a == exit)) {
          ending = MazeEnding.openEnd;
          break;
        }
        _activate(device.at, pulse);
      }
      if (device?.part == FiberPart.copy &&
          device!.heading % 2 != heading % 2) {
        _activate(device.at, pulse);
        copies.add(
          MazePulse(next, device.heading, pulse.digit)..incoming = heading,
        );
      }
      if (collision && device == output && device!.reads(heading)) {
        ending = MazeEnding.outputBusy;
        break;
      }
      if (device?.part == FiberPart.hexDisplay && device!.reads(heading)) {
        // Arrivals are applied at the end of the beat, so readiness is the
        // same for every pulse that reaches the linked display on this beat.
        if (displayLocked(device.at)) {
          ending = MazeEnding.hexLocked;
          break;
        }
        final key = (device.at, device.inlets.indexOf(heading));
        if (hexArrivals.containsKey(key)) {
          ending = MazeEnding.hexBusy;
          break;
        }
        hexArrivals[key] = pulse;
        continue;
      }
      if (device?.part == FiberPart.write && device!.reads(heading)) {
        _activate(device.at, pulse);
        writtenBit = pulse.digit;
      }
      _read(pulse, device);
      if (exit >= 0) {
        pulse.heading = exit;
        survivors.add(pulse);
      } else if (device?.part == FiberPart.dock) {
        if (!device!.accepts(heading, pulse.digit)) {
          ending = MazeEnding.wrongDock;
        } else {
          _activate(device.at, pulse);
        }
      } else if (device?.part != FiberPart.output ||
          device?.reads(heading) != true) {
        if (!_nextSource) ending ??= MazeEnding.openEnd;
      }
      if (ending != null) break;
    }
    if (writtenBit != null) registerBit = writtenBit;
    if (ending == null) _releaseGates(readyGates, survivors);
    if (ending == null) _releaseCoincidences(survivors);
    if (ending == null) {
      for (final MapEntry(key: (cell, inlet), value: pulse) in hexArrivals.entries) {
        _hexInputs.putIfAbsent(cell, () => List.filled(4, null))[inlet] = pulse.digit;
        _activate(cell, pulse);
      }
    }
    if (!advanced) beat--;
    final netTurns = <int, int>{};
    for (final read in clockReads) {
      if (read.turn != 0 &&
          (read.target >= sheet.plates.length ||
              sheet.plates[read.target].rotates)) {
        netTurns.update(read.target, (turns) => turns + read.turn,
            ifAbsent: () => read.turn);
      }
    }
    pulses = [...survivors, ...copies, ...received];
    // Keep each bit on the same piece of fiber as the board changes bearing.
    final carried = <(MazePulse, Cell, int)>[
      if (netTurns.values.any((turn) => turn != 0))
        for (final pulse in pulses)
          if (plateAt(pulse.position) case final owner when owner >= 0)
            if (launchCellAt(pulse.position, owner) case final launch)
              (pulse, launch, fiberTurns(launch)),
    ];
    for (final entry in netTurns.entries) {
      final target = entry.key;
      final delta = entry.value;
      if (delta == 0) continue;
      final from = rotations[target];
      final prior = _clockTurns.where((turn) => turn.target == target).lastOrNull;
      final arrival = _worldBeatStart + .5;
      final starts = prior != null && prior.ends > arrival ? prior.ends : arrival;
      final to = from + delta;
      rotations[target] = to;
      _clockTurns.add((
        target: target, from: from, to: to, starts: starts, ends: starts + delta.abs(),
      ));
    }
    for (final (pulse, launch, before) in carried) {
      final turn = fiberTurns(launch) - before;
      pulse.position = fittingPosition(launch);
      pulse.heading = (pulse.heading + turn) % 4;
      if (pulse.incoming case final incoming?) {
        pulse.incoming = (incoming + turn) % 4;
      }
    }
    if (ending != null) trippedPlates.clear();
    if (trippedPlates.isNotEmpty) _moveTrippedPlates();
    _advanceWorld();
    if (ending != null || _nextSource) return;
    if (pulses.isEmpty && _onAir.isEmpty) {
      if (_radioFailure case (final failure, final cell)) {
        ending = failure;
        _focus = MazePulse(cell, 0, 0);
        return;
      }
      if (_syncArrivals.isNotEmpty) {
        ending = MazeEnding.missedCoincidence;
        _focus = MazePulse(fittingPosition(_syncArrivals.keys.first), 0, 0);
        return;
      }
      if (_gateInputs.isNotEmpty) {
        ending = MazeEnding.gateWaiting;
        _focus = MazePulse(fittingPosition(_gateInputs.keys.first), 0, 0);
        return;
      }
      if (sheet.hexTargets.isNotEmpty) {
        final missing = sheet.hexTargets.keys
            .where((at) => hexValue(at) == null)
            .firstOrNull;
        final wrong = sheet.hexTargets.entries
            .where((goal) => hexValue(goal.key) != goal.value)
            .firstOrNull;
        ending = missing != null
            ? MazeEnding.hexShort
            : wrong != null
            ? MazeEnding.wrongHex
            : MazeEnding.hexMatched;
        final at = missing ?? wrong?.key ?? sheet.hexTargets.keys.first;
        _focus = MazePulse(fittingPosition(at), 0, 0);
        return;
      }
      ending = sheet.has(FiberPart.archive)
          ? MazeEnding.archiveShort
          : MazeEnding.outputShort;
      return;
    }
    if (pulses.isNotEmpty) _focus = pulses.first;
    // Token pickups are permanent within a run. Their count distinguishes
    // each change to the shared inventory when checking for a loop.
    final state = StringBuffer()
      ..writeAll(rotations.map((r) => r % 4), ',')
      ..write(
        '/$outputFilled/${collectedTokens.length}/${dockReceipt != null}',
      );
    if (shiftedPlates.isNotEmpty) {
      state.write('/S${(shiftedPlates.toList()..sort()).join(",")}');
    }
    if (sheet.usesShutters) state.write('/beat${beat % 2}');
    for (final turn in _clockTurns) {
      final remaining = ((turn.ends - _worldTime) * 1000000).round();
      if (remaining > 0) state.write('/CLK${turn.target}:$remaining');
    }
    state.write('/M$registerBit');
    for (final cell in sheet.routingSites) {
      state.write(turnedToggles.contains(cell) ? 'R' : 'S');
    }
    for (final entry in _gateInputs.entries) {
      final cell = entry.key, inputs = entry.value;
      state.write('/G${cell.x},${cell.y}:${inputs[0]}:${inputs[1]}');
    }
    for (final entry in _hexInputs.entries) {
      state.write('/H${entry.key}:${entry.value}');
    }
    for (final p in pulses) {
      if (_crossingTimes.containsKey(p) && _leavesTurningCarrier(p, p.position + headings[p.heading])) {
        state.write('/open-turning-joint');
      }
      if (p.emitting) state.write('/laser');
      if (p.heldInCoil) state.write('/held');
      state.write(
        '/${p.position.x},${p.position.y},${p.heading},${p.digit},${p.tokens}',
      );
    }
    for (final message in _onAir) {
      state.write('/TX:${message.from.x},${message.from.y},${message.digit}');
    }
    if (!_seen.add(state.toString())) ending = MazeEnding.orbit;
  }

  // Resolve every request against the same post-step occupancy. A switch
  // cannot move an occupied plate, even if a different pulse tripped it.
  void _moveTrippedPlates() {
    bool onRequestedPlate(Cell position) =>
        trippedPlates.contains(plateAt(position));
    final occupant = pulses.where((p) => onRequestedPlate(p.position)).firstOrNull;
    final waitingGate = _gateInputs.keys
        .map(fittingPosition)
        .where(onRequestedPlate)
        .firstOrNull;
    if (occupant != null || waitingGate != null) {
      _focus = occupant ?? MazePulse(waitingGate!, 0, 0);
      ending = MazeEnding.occupiedPlate;
      trippedPlates.clear();
      return;
    }
    for (final index in trippedPlates) {
      if (!shiftedPlates.remove(index)) shiftedPlates.add(index);
    }
  }

  void _releaseCoincidences(List<MazePulse> survivors) {
    for (final entry in _syncArrivals.entries) {
      final hits = entry.value;
      if (hits.length != 2 ||
          hits.first.inlet == hits.last.inlet ||
          hits.any((a) => a.bit != 1)) {
        continue;
      }
      final gate = readerAt(fittingPosition(entry.key))!;
      _emitGate(gate, 1, hits.first.tokens + hits.last.tokens, survivors);
      if (ending != null) return;
    }
  }

  // Release after all arrivals so a full inlet cannot be reused on this beat.
  void _releaseGates(List<FiberReceiver> readyGates, List<MazePulse> survivors) {
    for (final gate in readyGates) {
      final inputs = _gateInputs[gate.at]!;
      final a = inputs[0]!, b = inputs[1]!;
      final bit = switch (gate.part) {
        FiberPart.and => a.bit & b.bit,
        FiberPart.or => a.bit | b.bit,
        FiberPart.xor => a.bit ^ b.bit,
        _ => throw StateError('Expected logic gate'),
      };
      _emitGate(gate, bit, a.tokens + b.tokens, survivors);
      if (ending != null) return;
      _gateInputs.remove(gate.at);
    }
  }

  void _emitGate(
    FiberReceiver gate,
    int bit,
    int tokens,
    List<MazePulse> survivors,
  ) {
    final cell = fittingPosition(gate.at);
    if (!lanesAt(cell)!.any((lane) => lane.a == gate.heading)) {
      openJoint = cell;
      ending = MazeEnding.openEnd;
      return;
    }
    survivors.add(MazePulse(cell, gate.heading, bit)..tokens = tokens);
  }

  void _read(MazePulse pulse, FiberReceiver? device) {
    final next = pulse.position, heading = pulse.heading, digit = pulse.digit;
    if (device != null && device.reads(heading)) {
      switch (device.part) {
        case FiberPart.turn:
        case FiberPart.toggle:
        case FiberPart.sorter:
        case FiberPart.tripSwitch:
        case FiberPart.copy:
        case FiberPart.write:
        case FiberPart.coincidence:
        case FiberPart.and:
        case FiberPart.or:
        case FiberPart.xor:
        case FiberPart.hexDisplay:
          break;
        case FiberPart.shutter:
          _activate(device.at, pulse);
          if (beat.isOdd != device.opensOnOdd) ending = MazeEnding.closedShutter;
        case FiberPart.delayCoil:
          _activate(device.at, pulse);
          pulse.heldInCoil = true;
        case FiberPart.read:
          _activate(device.at, pulse);
          pulse.digit = registerBit;
        case FiberPart.clock:
          if (digit == 1) _activate(device.at, pulse);
          clockReads.add((
            at: device.at,
            target: clockTargetAt(next),
            input: digit,
            turn: device.clockwise ? digit : -digit,
            pulse: pulse,
          ));
        case FiberPart.invert:
          _activate(device.at, pulse);
          pulse.digit = 1 - digit;
        case FiberPart.token:
          if (device.accepts(heading, digit) && collectedTokens.add(device.at)) {
            _activate(device.at, pulse);
            pulse.tokens++;
          }
        case FiberPart.dock:
          if (device.accepts(heading, digit)) {
            if (dockReceipt == null) _activate(device.at, pulse);
            dockReceipt ??= (beat: beat, token: pulse.tokens > 0);
          }
        case FiberPart.output:
          if (digit != sheet.outputTarget[outputFilled]) {
            ending = MazeEnding.wrongOutput;
          } else if (outputFilled + 1 == sheet.outputTarget.length &&
              device.finalInlet != null && heading != device.finalInlet) {
            ending = MazeEnding.wrongOutputInlet;
          } else {
            _activate(device.at, pulse);
            lastWriteBeat = beat;
            _lastWriteHeading = heading;
            outputFilled++;
            if (outputFilled == sheet.outputTarget.length) {
              ending = MazeEnding.outputFull;
            }
          }
        case FiberPart.receiver:
        case FiberPart.zeroReceiver:
          if (sheet.dispatches.isNotEmpty &&
              sheet.dispatches[sourceIndex].sink != next) {
            ending = MazeEnding.wrongSink;
          } else if (!device.accepts(heading, digit)) {
            ending = MazeEnding.wrongReceiver;
          } else if (sheet.has(FiberPart.dock) && dockReceipt == null) {
            ending = MazeEnding.missingReceipt;
          } else {
            _activate(device.at, pulse);
            litSinks.add(next);
            _nextSource = sourceIndex + 1 < sheet.dispatches.length;
            if (!_nextSource) {
              ending = sheet.dispatches.isEmpty
                  ? MazeEnding.lit
                  : MazeEnding.allLit;
            }
          }
        case FiberPart.archive:
          ending = dockReceipt == null || dockReceipt!.beat == beat
              ? MazeEnding.locked
              : pulse.tokens == 0
              ? MazeEnding.missingToken
              : digit == 0
              ? MazeEnding.wrongArchive
              : dockReceipt!.token
              ? MazeEnding.escorted
              : MazeEnding.recovered;
          if (ending!.won) _activate(device.at, pulse);
      }
    }
  }
}

enum MazeEnding {
  beamMiss('The beam missed every detector.'),
  closedShutter('The bit reached the shutter on a closed beat.'),
  occupiedPlate('A bit is still on the sliding plate. Trip the switch after it clears the rim.'),
  missedCoincidence('SYNC needs one 1 at each inlet on the same beat.'),
  gateBusy('A second bit reached an occupied gate input.'),
  gateWaiting('The gate still needs its other input.'),
  blockedPort('The bit reached a closed port.'),
  radioUnheard('No matching antenna received the bit.'),
  radioCollision('Two radio bits reached the same receiver on the same beat.'),
  outputBusy('Two bits reached OUT on the same beat.'),
  outputShort('All pulses arrived before OUT was full.'),
  outputFull('OUT recorded the complete sequence.'),
  hexBusy('Two bits reached the same display input on one beat.'),
  hexLocked('The linked display is waiting for the other display to match its goal.'),
  hexShort('A display is missing an input bit.'),
  hexMatched('The display goals are met.'),
  wrongHex('A display shows a different digit from its goal.'),
  wrongOutput('The bit at OUT differs from the next digit.'),
  lit('The receiver lit up.'),
  allLit('All assigned receivers lit up.'),
  wrongSink('This pulse reached another source’s receiver.'),
  escorted('Archived. The token travelled through Dock B with the bit.'),
  recovered('Archived. B0 received a 0 and the token arrived at A1 with a 1.'),
  wrongReceiver('The bit reached the receiver with the wrong digit.'),
  missingReceipt('Dock B needs a 0 before delivery.'),
  locked('A1 is locked. B0 needs a 0 on an earlier beat.'),
  missingToken('The bit reached A without the token.'),
  wrongOutputInlet('The last digit entered OUT from the wrong side.'),
  wrongDock('The terminal dock needs a 0 in the marked direction.'),
  archiveShort('The last bit stopped at B0. A1 still needs its delivery.'),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  openEnd('The pulse reached the end of the fiber.'),
  orbit('The pulse is circulating in a closed loop.');

  const MazeEnding(this.message);
  final String message;
  bool get won =>
      this == outputFull ||
      this == hexMatched ||
      this == lit ||
      this == allLit ||
      this == escorted ||
      this == recovered;
}
