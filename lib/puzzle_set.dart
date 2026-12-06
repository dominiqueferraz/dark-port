part of 'junction_maze.dart';

// Each row is one sheet row, including the fixed field around the plates.
// o is an empty fiber socket. x, a and b are the three initial pairings of
// a four-port junction. Letters A–D mark insert axles. O is a terminal OUT. Half-lines are ends.
MazeSheet _chart({
  required int slot,
  required MazeRouteGoal routeGoal,
  required String progressId,
  required String title,
  required String objective,
  required List<String> rows,
  required List<(Cell, int, bool)> frames,
  required Cell source,
  required int heading,
  required Map<BuildTool, int> stock,
  required List<FiberReceiver> fixtures,
  Map<Cell, int>? driveSites,
  Set<Cell>? inverterSites,
  String? clipMountRule,
  int Function(Cell)? outerClockTarget,
  List<int> outputTarget = const [],
}) {
  const marks = <String, List<FiberLane>>{
    '─': [(a: 0, b: 2)],
    '│': [(a: 1, b: 3)],
    '┌': [(a: 0, b: 1)],
    '┐': [(a: 1, b: 2)],
    '┘': [(a: 2, b: 3)],
    '└': [(a: 0, b: 3)],
    '+': [(a: 0, b: 2), (a: 1, b: 3)],
    '╶': [(a: 0, b: -1)],
    '╷': [(a: 1, b: -1)],
    '╴': [(a: 2, b: -1)],
    '╵': [(a: 3, b: -1)],
  };
  final plates = [
    for (final (origin, side, rotates) in frames)
      MazePlate(
        origin: origin,
        side: side,
        rotates: rotates,
        fixedPlate: {},
        sockets: {},
      ),
  ];
  final outside = <Cell, List<FiberLane>>{};
  final outsideSockets = <Cell>{};
  final axles = <int, Rotor>{};
  final junctions = <Cell, int>{};
  for (final (y, row) in rows.indexed) {
    assert(row.length == rows.first.length);
    for (var x = 0; x < row.length; x++) {
      final mark = row[x];
      if (mark == '.') continue;
      final cell = Cell(x, y);
      final owner = plates.indexWhere((p) => p.contains(cell));
      final local = owner < 0 ? cell : cell - plates[owner].origin;
      final pairing = 'xab'.indexOf(mark);
      if (pairing >= 0) {
        junctions[cell] = pairing;
      } else if (mark == 'O') {
        final station = fixtures.singleWhere(
          (r) => r.at == cell && r.inlets.isNotEmpty,
        );
        outside[cell] = [
          for (final d in station.inlets) (a: (d + 2) % 4, b: -1),
        ];
      } else if (mark == 'o') {
        (owner < 0 ? outsideSockets : plates[owner].sockets).add(local);
      } else if ('ABCD'.contains(mark)) {
        axles['ABCD'.indexOf(mark)] = (plate: owner, center: local);
      } else {
        (owner < 0 ? outside : plates[owner].fixedPlate)[local] = marks[mark]!;
      }
    }
  }
  return MazeSheet(
    slot: slot,
    routeGoal: routeGoal,
    progressId: progressId,
    title: title,
    objective: objective,
    width: rows.first.length,
    height: rows.length,
    initialTool: stock.keys.first,
    west: plates.first,
    east: plates.elementAtOrNull(1),
    third: plates.elementAtOrNull(2),
    source: source,
    sourceHeading: heading,
    outside: outside,
    outsideSockets: outsideSockets,
    junctions: junctions,
    rotors: [for (var i = 0; i < axles.length; i++) axles[i]!],
    fixtures: fixtures,
    stock: stock,
    inverterSites: inverterSites,
    clipMountRule: clipMountRule,
    outputTarget: outputTarget,
    clockSites: driveSites ?? (outerClockTarget == null
        ? null
        : {
            for (final entry in outside.entries)
              if (entry.value.length == 1 &&
                  entry.value.single.b == (entry.value.single.a + 2) % 4)
                entry.key: outerClockTarget(entry.key),
          }),
  );
}

final _sheets = [
  _chart(
    slot: 1,
    routeGoal: MazeRouteGoal.shortRoute,
    progressId: 'second-pass',
    title: 'Second Pass',
    objective:
        'Deliver the 1 to R1. Watch which dotted ends meet as the plate turns.',
    frames: const [(Cell(1, 1), 5, true)],
    rows: const [
      '...╷..╶o─┐....',
      '...│.....│....',
      '..╷│.....│....',
      '╶─┘└─────o───┐',
      '.........│...│',
      '.........│...│',
      '...│╶o─┐.│...│',
      '...│...│.│...│',
      '...└───o─┘...│',
      '.......│.....│',
      '.......└─────┘',
    ],
    source: const Cell(3, 0),
    heading: 1,
    stock: const {BuildTool.straight: 1, BuildTool.elbow: 1, BuildTool.clock: 1},
    fixtures: const [
      FiberReceiver(Cell(0, 3), 2, FiberPart.receiver),
      FiberReceiver(Cell(10, 10), 2, FiberPart.token),
    ],
  ),
  _chart(
    slot: 2,
    routeGoal: MazeRouteGoal.lowerReturn,
    progressId: 'return-crossing',
    title: 'Return Crossing',
    objective: 'Fit both crossings and all three clocks. Cross to East and bring the 1 back to R1 on West.',
    frames: const [(Cell(1, 2), 5, true), (Cell(14, 4), 5, true)],
    rows: const [
      '....┌─┐.............',
      '....│.│.............',
      '......│.........┌──┐',
      '╶─────┘.........│..│',
      '........┌───┐......│',
      '╶──┐..┐.│...│......│',
      '...╵..└─o───o──────┘',
      '....│...│...│...╷...',
      '....└───┘...│...│...',
      '............└───┘...',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {BuildTool.junction: 2, BuildTool.clock: 3},
    fixtures: const [
      FiberReceiver(Cell(10, 4), 2, FiberPart.token),
      FiberReceiver(Cell(0, 5), 2, FiberPart.receiver),
    ],
    // The departure loop and the lower return turn West. The transfer
    // tracks and the loop beyond East turn East.
    outerClockTarget: (p) =>
        (p.x <= 6 && p.y <= 3) || (p.x >= 12 && p.y >= 7) ? 0 : 1,
  ),
  _chart(
    slot: 3,
    routeGoal: MazeRouteGoal.lowerLoop,
    // Keep delivery credit from the original Switchback save.
    progressId: '1.8',
    title: 'Switchback',
    objective: 'Wire the plate. Register a 0 at B0, then deliver a 1 to R1.',
    frames: const [(Cell(3, 2), 7, true)],
    rows: const [
      '.....┌─┐......',
      '.....│.│......',
      '.....│.│......',
      '....ooooo.....',
      '╶───o+o+o─┐...',
      '....oo┐oo.│...',
      '..┌─┐╵ooo─+──╴',
      '..│.└┐╵oo.│...',
      '..│..│.│╵.│...',
      '..└──┘.└──┘...',
    ],
    source: const Cell(0, 4),
    heading: 0,
    stock: const {
      BuildTool.elbow: 7,
      BuildTool.straight: 6,
      BuildTool.invert: 2,
      BuildTool.clock: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(7, 1), 1, FiberPart.dock),
      FiberReceiver(Cell(10, 8), 1, FiberPart.token),
      FiberReceiver(Cell(13, 6), 0, FiberPart.receiver),
    ],
  ),
  _chart(
    slot: 4,
    routeGoal: MazeRouteGoal.shortCircuit,
    progressId: 'bit-wheel',
    title: 'Bit Wheel',
    objective: 'Build two passages through the open plate. Feed OUT three times.',
    frames: const [(Cell(4, 3), 9, true)],
    rows: const [
      '..╷............',
      '┌─x───┐........',
      '│.│...│........',
      '│.│...│........',
      '│.│...│........',
      '│.│...│oooo───┐',
      '│.│...oo+─o...│',
      '│.│...o╷o╶o...│',
      '│.│...oo+oo..┌┘',
      '└─x───ooooo..│.',
      '..│.......│..│.',
      '..│.......│..│.',
      '..╵.......│..│.',
      '..........└──┘.',
    ],
    source: const Cell(5, 1),
    heading: 0,
    stock: const {
      BuildTool.elbow: 9,
      BuildTool.straight: 9,
      BuildTool.clock: 1,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(3, 1), 0, FiberPart.output),
      FiberReceiver(Cell(2, 4), 3, FiberPart.token),
    ],
    outputTarget: const [0, 1, 1],
  ),
  _chart(
    slot: 5,
    routeGoal: MazeRouteGoal.shortExchange,
    progressId: 'coupled-return',
    title: 'Coupled Return',
    objective: 'Wire both plates to bring the bit back to OUT three times.',
    frames: const [(Cell(3, 3), 8, true), (Cell(16, 1), 5, true)],
    rows: const [
      '.....┌───────────┐.....',
      '.....│...........│.....',
      '.....│...........│.┌──┐',
      '.....│╷..........oo│..│',
      '.....o+o....┌────o┘│..│',
      '.....ooo.┌──x──╴...│..│',
      '.....┌─o─┘..│......│..│',
      '.....│.│....│......│..│',
      '.┌───┘.└┐...╵......│..│',
      '.│......│..........│..│',
      '.│......│.......┌──┘..│',
      '.│......│.......│.....│',
      '.│......└───────┘.....│',
      '.│....................│',
      '.└────────────────────┘',
    ],
    source: const Cell(5, 1),
    heading: 1,
    stock: const {
      BuildTool.junction: 1,
      BuildTool.elbow: 5,
      BuildTool.straight: 4,
      BuildTool.clock: 2,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(11, 5), 0, FiberPart.output),
      FiberReceiver(Cell(4, 14), 0, FiberPart.token),
    ],
    // The short transfer drives East. The stepped return drives West.
    driveSites: {
      Cell(13, 4): 1, Cell(14, 4): 1, Cell(15, 4): 1,
      Cell(12, 12): 0, Cell(13, 12): 0, Cell(14, 12): 0,
    },
    inverterSites: {
      Cell(2, 14),
      Cell(3, 14),
      Cell(5, 14),
      Cell(10, 12),
      Cell(11, 12),
    },
    clipMountRule: 'Select a clip to see its mounts. The short transfer clocks East. The stepped return clocks West. NOT fits on either lower lead.',
    outputTarget: const [1, 1, 0],
  ),
  _chart(
    slot: 6,
    routeGoal: MazeRouteGoal.twinDelivery,
    progressId: 'carbon-copy',
    title: 'Carbon Copy',
    objective: 'Route the two bits around the fixed ends. Deliver 1, then 0 to OUT.',
    frames: const [(Cell(8, 3), 6, false)],
    rows: const [
      '.....o────────o.....',
      '.....│........│.....',
      '...╷.│........│.....',
      '╶──+─x──┐.╶oo─+──┐..',
      '...│.│..oooo╵.│..│..',
      '...│.│..ooooo.o──O─┐',
      '...│.╵..oo─oo────┘.│',
      '...└────oo╷╵o......│',
      '........ooooo──────┘',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {
      BuildTool.elbow: 7,
      BuildTool.straight: 9,
      BuildTool.copy: 1,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver.collector(Cell(17, 5), [0, 1, 2, 3]),
      FiberReceiver(Cell(15, 3), 0, FiberPart.token),
      FiberReceiver(Cell(15, 8), 0, FiberPart.token),
    ],
    outputTarget: const [1, 0],
  ),
  _chart(
    slot: 7,
    routeGoal: MazeRouteGoal.relayDelivery,
    progressId: 'relay-copies',
    title: 'Relay Copies',
    objective: 'Fill OUT with 1, 0, 1. Split at two crossings or return to the same Copy.',
    frames: const [(Cell(12, 2), 7, true)],
    rows: const [
      '.......┌┐..........',
      '...┌───++─┐........',
      '...│...││.│...│....',
      '...│...││.│..┌o┌╴..',
      '┌──+───x+─x─.o╴oo──',
      '│..│...││.│..│ooo┐.',
      '│╷.│...││.│..└+oo+─',
      '│o─x───++─┘...ooo╵.',
      '││.│.┌─+┘.....│....',
      '││.│.│.│........│..',
      '││.└─+─O────────┘..',
      '││...└─┘...........',
      '└┘.................',
    ],
    source: const Cell(0, 4),
    heading: 0,
    stock: const {
      BuildTool.elbow: 6,
      BuildTool.straight: 5,
      BuildTool.copy: 2,
      BuildTool.invert: 1,
      BuildTool.clock: 1,
    },
    fixtures: const [
      FiberReceiver.collector(Cell(7, 10), [0, 1, 3, 2]),
      FiberReceiver(Cell(1, 9), 1, FiberPart.invert),
      FiberReceiver(Cell(3, 8), 1, FiberPart.token),
      FiberReceiver(Cell(8, 6), 1, FiberPart.token),
      FiberReceiver(Cell(9, 4), 0, FiberPart.token),
    ],
    driveSites: {
      Cell(3, 5): 0, Cell(3, 6): 0,
      Cell(7, 5): 0, Cell(7, 6): 0,
      Cell(10, 5): 0, Cell(10, 6): 0,
    },
    outputTarget: const [1, 0, 1],
  ),
];
