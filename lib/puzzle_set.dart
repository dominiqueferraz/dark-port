part of 'junction_maze.dart';

// Each row is one sheet row, including the fixed field around the plates.
// o is an empty fiber socket. x, a and b are the three initial pairings of
// a four-port junction. q and z are fixed versions of the two elbow pairings.
// <, > and v are sockets with a west, east or south lead.
// Tees and ✚ mark seats for a directional routing part.
// Letters A–D mark insert axles. O is a terminal OUT. Half-lines are ends.
MazeSheet _chart({
  required int slot,
  int group = 1,
  int? parBeats,
  bool fillPlayingArea = false,
  bool coverageStar = false,
  required MazeRouteGoal routeGoal,
  required String progressId,
  required String title,
  required String objective,
  required List<String> rows,
  required List<(Cell, int, bool)> frames,
  required Cell source,
  required int heading,
  Map<Cell, RadioMount> radioMounts = const {},
  required Map<BuildTool, int> stock,
  required List<FiberReceiver> fixtures,
  Map<Cell, int>? driveSites,
  bool usesWiredClockMounts = false,
  Map<int, Cell> rails = const {},
  Map<Cell, int> switchSites = const {},
  String? clipMountRule,
  int Function(Cell)? outerClockTarget,
  List<int> outputTarget = const [],
  List<Dispatch> dispatches = const [],
  List<InsertPattern> insertPatterns = const [],
  List<int> openingTurns = const [],
}) {
  assert(openingTurns.isEmpty || openingTurns.length == insertPatterns.length);
  const marks = <String, List<FiberLane>>{
    '─': [(a: 0, b: 2)],
    '│': [(a: 1, b: 3)],
    '┌': [(a: 0, b: 1)],
    '┐': [(a: 1, b: 2)],
    '┘': [(a: 2, b: 3)],
    '└': [(a: 0, b: 3)],
    '+': [(a: 0, b: 2), (a: 1, b: 3)],
    'q': [(a: 0, b: 1), (a: 2, b: 3)],
    'z': [(a: 0, b: 3), (a: 1, b: 2)],
    '╶': [(a: 0, b: -1)],
    '╷': [(a: 1, b: -1)],
    '╴': [(a: 2, b: -1)],
    '╵': [(a: 3, b: -1)],
  };
  final plates = [
    for (final (index, (origin, side, rotates)) in frames.indexed)
      MazePlate(
        origin: origin,
        side: side,
        rotates: rotates,
        railOffset: rails[index],
        fixedPlate: {},
        sockets: {},
      ),
  ];
  final outside = <Cell, List<FiberLane>>{};
  final outsideSockets = <Cell>{};
  final crossingMounts = <Cell>{};
  final axles = <int, Rotor>{};
  final routingSites = <Cell>{};
  final fixedTurns = {
    for (final fixture in fixtures)
      if (fixture.part == FiberPart.turn) fixture.at,
  };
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
      } else if (const {'┬', '┤', '┴', '├', '✚'}.contains(mark)) {
        // Each lead ends at the fitting. Its rule selects the outgoing port.
        final missing = ['┤', '┴', '├', '┬'].indexOf(mark);
        routingSites.add(cell);
        assert(owner < 0 || !plates[owner].rotates);
        (owner < 0 ? outside : plates[owner].fixedPlate)[local] = [
          for (int d = 0; d < 4; d++)
            if (d != missing) (a: d, b: -1),
        ];
      } else if (mark == 'O') {
        final station = fixtures.singleWhere(
          (r) => r.at == cell && r.inlets.isNotEmpty,
        );
        (owner < 0 ? outside : plates[owner].fixedPlate)[local] = [
          for (final d in station.inlets) (a: (d + 2) % 4, b: -1),
        ];
      } else if (const {'<', '>', 'v'}.contains(mark)) {
        assert(owner < 0);
        outsideSockets.add(cell);
        outside[cell] = [(a: switch (mark) { '<' => 2, 'v' => 1, _ => 0 }, b: -1)];
      } else if (mark == '*') {
        // A live crossing mount conducts straight through until patched.
        assert(owner < 0);
        crossingMounts.add(cell);
        outside[cell] = junctionPassages.first;
      } else if (mark == 'o') {
        (owner < 0 ? outsideSockets : plates[owner].sockets).add(local);
      } else if ('ABCD'.contains(mark)) {
        final index = 'ABCD'.indexOf(mark);
        axles[index] = (
          plate: owner,
          center: local,
          pattern: insertPatterns[index],
          openingTurns: openingTurns.elementAtOrNull(index) ?? 0,
        );
      } else {
        final lanes = marks[mark]!;
        final field = owner < 0 ? outside : plates[owner].fixedPlate;
        if (fixedTurns.contains(cell)) {
          // An inline Turn on a bend joins its two existing leads at the arrow.
          final lane = lanes.single;
          assert(lane.a >= 0 && lane.b >= 0);
          routingSites.add(cell);
          field[local] = [(a: lane.a, b: -1), (a: lane.b, b: -1)];
        } else {
          field[local] = lanes;
        }
      }
    }
  }
  return MazeSheet(
    slot: slot,
    group: group,
    parBeats: parBeats,
    fillPlayingArea: fillPlayingArea,
    coverageStar: coverageStar,
    crossingMounts: crossingMounts,
    routingSites: routingSites,
    routeGoal: routeGoal,
    progressId: progressId,
    title: title,
    objective: objective,
    width: rows.first.length,
    height: rows.length,
    initialTool: stock.keys.first,
    west: plates.firstOrNull ?? const MazePlate.field(),
    east: plates.elementAtOrNull(1),
    third: plates.elementAtOrNull(2),
    source: source,
    sourceHeading: heading,
    radioMounts: radioMounts,
    switchSites: switchSites,
    outside: outside,
    outsideSockets: outsideSockets,
    junctions: junctions,
    rotors: [for (var i = 0; i < axles.length; i++) axles[i]!],
    fixtures: fixtures,
    stock: stock,
    clipMountRule: clipMountRule,
    outputTarget: outputTarget,
    dispatches: dispatches,
    clockSites: driveSites ?? (outerClockTarget == null
        ? null
        : {
            for (final entry in outside.entries)
              if (entry.value.length == 1 &&
                  entry.value.single.b == (entry.value.single.a + 2) % 4)
                entry.key: outerClockTarget(entry.key),
          }),
    usesWiredClockMounts: usesWiredClockMounts,
  );
}

final _sheets = [
  _chart(
    slot: 1,
    progressId: 'first-fiber',
    title: 'First Fiber',
    objective: 'Deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 8,
    frames: const [],
    rows: const [
      '..┌─┐.',
      '┌─o─x╴',
      '└─┘.╵.',
    ],
    source: const Cell(5, 1),
    heading: 2,
    stock: const {BuildTool.straight: 1},
    fixtures: const [
      FiberReceiver(Cell(3, 0), 2, FiberPart.token),
      FiberReceiver(Cell(0, 2), 2, FiberPart.receiver),
    ],
  ),
  _chart(
    slot: 2,
    progressId: 'token-bend',
    title: 'Token Bend',
    objective: 'Deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 6,
    frames: const [(Cell(2, 0), 2, false)],
    rows: const [
      '┌──┐',
      'o╴.│',
      '└──┘',
    ],
    source: const Cell(1, 1),
    heading: 2,
    stock: const {BuildTool.elbow: 1},
    fixtures: const [
      FiberReceiver(Cell(1, 0), 0, FiberPart.token),
      FiberReceiver(Cell(3, 1), 1, FiberPart.receiver),
    ],
  ),
  _chart(
    slot: 3,
    progressId: 'quarter-turn',
    title: 'Quarter Turn',
    objective: 'Deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 10,
    frames: const [(Cell(2, 2), 3, true)],
    rows: const [
      '╷..┌╴..',
      '│..│...',
      '│..╵╷..',
      '└──┐└─┐',
      '...│..│',
      '...└──┘',
    ],
    source: const Cell(0, 0),
    heading: 1,
    stock: const {BuildTool.clock: 1},
    fixtures: const [
      FiberReceiver(Cell(3, 1), 3, FiberPart.token),
      FiberReceiver(Cell(4, 0), 0, FiberPart.receiver),
    ],
  ),
  _chart(
    slot: 4,
    progressId: 'four-ends',
    title: 'Four Ends',
    objective: 'Deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 13,
    frames: const [(Cell(2, 2), 2, false)],
    rows: const [
      '..┌─┐..',
      '╶─*─+─┐',
      '..│.└─┘',
      '..╵....',
    ],
    source: const Cell(0, 1),
    heading: 0,
    stock: const {BuildTool.junction: 1},
    fixtures: const [
      FiberReceiver(Cell(4, 2), 1, FiberPart.token),
      FiberReceiver(Cell(3, 1), 2, FiberPart.receiver),
    ],
  ),
  _chart(
    slot: 5,
    routeGoal: MazeRouteGoal.shortRoute,
    progressId: 'second-pass',
    title: 'Second Pass',
    objective: 'Deliver the 1 to R1.',
    frames: const [(Cell(1, 1), 5, true)],
    rows: const [
      '...╷.......',
      '...│.......',
      '..╷│..╶o┐..',
      '╶─┘└────o─┐',
      '...╷....│.│',
      '...│....│.│',
      '...│╶o─┐│.│',
      '...└───o┘.│',
      '.......└──┘',
    ],
    source: const Cell(3, 0),
    heading: 1,
    stock: const {BuildTool.straight: 1, BuildTool.elbow: 1, BuildTool.clock: 1},
    fixtures: const [
      FiberReceiver(Cell(0, 3), 2, FiberPart.receiver),
      FiberReceiver(Cell(9, 8), 2, FiberPart.token),
    ],
  ),
  _chart(
    slot: 6,
    routeGoal: MazeRouteGoal.lowerReturn,
    progressId: 'return-crossing',
    title: 'Return Crossing',
    objective: 'Deliver the 1 to R1.',
    frames: const [(Cell(1, 2), 5, true), (Cell(11, 4), 5, true)],
    rows: const [
      '....┌─┐..........',
      '..╷.│.│..........',
      '..└─┘.│..........',
      '╶─────┘......┌──┐',
      '.............│..│',
      '╶╴╶┐┌─┐.┌─┐..└╴.│',
      '..┌┘│.└─o─>─────┘',
      '..╵.│...│.│..╷...',
      '....└───┘.│..│...',
      '..........└──┘...',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {BuildTool.junction: 2, BuildTool.clock: 3},
    fixtures: const [
      FiberReceiver(Cell(11, 6), 2, FiberPart.invert),
      FiberReceiver(Cell(9, 5), 2, FiberPart.token),
      FiberReceiver(Cell(0, 5), 2, FiberPart.receiver),
    ],
    // The departure loop and the lower return turn West. The transfer
    // tracks and the loop beyond East turn East.
    outerClockTarget: (p) =>
        (p.x <= 6 && p.y <= 3) || (p.x >= 10 && p.y >= 7) ? 0 : 1,
  ),
  _chart(
    slot: 7,
    progressId: 'change-bit',
    title: 'Change Bit',
    objective: 'Deliver the 0 to R0.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 7,
    frames: const [(Cell(1, 1), 1, false)],
    rows: const [
      '.┌──┐',
      '╶a──┘',
      '.╵...',
    ],
    source: const Cell(0, 1),
    heading: 0,
    stock: const {BuildTool.invert: 1},
    fixtures: const [
      FiberReceiver(Cell(3, 1), 0, FiberPart.token),
      FiberReceiver(Cell(2, 0), 2, FiberPart.zeroReceiver),
    ],
  ),
  _chart(
    slot: 8,
    progressId: 'dock-receipt',
    title: 'Dock Receipt',
    objective: 'Register a 0 at B0 and deliver it to R0.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 7,
    coverageStar: true,
    frames: const [(Cell(2, 0), 2, false)],
    rows: const [
      '╶──┐',
      '╶──┘',
    ],
    source: const Cell(0, 0),
    heading: 0,
    stock: const {BuildTool.invert: 1},
    fixtures: const [
      FiberReceiver(Cell(2, 1), 2, FiberPart.dock),
      FiberReceiver(Cell(0, 1), 2, FiberPart.zeroReceiver),
    ],
  ),
  _chart(
    slot: 9,
    routeGoal: MazeRouteGoal.lowerLoop,
    // Keep delivery credit from the original Switchback save.
    progressId: '1.8',
    title: 'Switchback',
    objective: 'Register a 0 at B0 before delivering a 1 to R1.',
    frames: const [(Cell(3, 2), 7, true)],
    rows: const [
      '.....┌─┐......',
      '.....│.│......',
      '.....│.│......',
      '....ooooo.....',
      '╶───o+o+o─┐...',
      '....oo┐oo.│...',
      '..┌╴╷╵ooo─+──╴',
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
    slot: 10,
    progressId: 'first-write',
    title: 'First Write',
    objective: 'Fill OUT with the digits shown in order.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 4,
    frames: const [(Cell(0, 0), 2, false)],
    rows: const [
      '.┌──┐',
      '╶o──┘',
      '.╵...',
    ],
    source: const Cell(0, 1),
    heading: 0,
    stock: const {BuildTool.junction: 1},
    fixtures: const [
      FiberReceiver(Cell(2, 0), 0, FiberPart.token),
      FiberReceiver(Cell(3, 0), 0, FiberPart.output),
    ],
    outputTarget: const [1],
  ),
  _chart(
    slot: 11,
    routeGoal: MazeRouteGoal.shortCircuit,
    progressId: 'bit-wheel',
    title: 'Bit Wheel',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(3, 1), 9, true)],
    rows: const [
      '.┌───┐.......',
      '.│...│.......',
      '.│...│.......',
      '.│...│oooo──┐',
      '.│...oo+─o..│',
      '┌a╴..o╷o╶o..│',
      '││...oo+oo..│',
      '└x───ooooo..│',
      '.╵.......│..│',
      '.........│..│',
      '.........└──┘',
    ],
    source: const Cell(3, 0),
    heading: 0,
    stock: const {
      BuildTool.elbow: 8,
      BuildTool.straight: 8,
      BuildTool.clock: 1,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(9, 4), 1, FiberPart.invert),
      FiberReceiver(Cell(1, 2), 3, FiberPart.output),
      FiberReceiver(Cell(1, 6), 3, FiberPart.token),
    ],
    driveSites: {Cell(1, 1): 0},
    usesWiredClockMounts: true,
    clipMountRule: 'Fit CLK on the return immediately after OUT.',
    outputTarget: const [0, 1, 1],
  ),
  _chart(
    slot: 12,
    routeGoal: MazeRouteGoal.shortExchange,
    progressId: 'coupled-return',
    title: 'Coupled Return',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(1, 1), 8, true), (Cell(13, 1), 5, true)],
    rows: const [
      '...┌──────────┐╷....',
      '...│╷.........││....',
      '...o+o....╷...│╵┌─┐.',
      '...ooo.┌──x──┐oox─x╴',
      '...┌─o─┘..└──+o┘│.│.',
      '...│.│.......└─┐│.│.',
      '┌──┘.└┐..┌─────+┘.│.',
      '│.....│..│.....╵..│.',
      '│.....│..│........│.',
      '│.....└──┘........│.',
      '└─────────────────┘.',
    ],
    source: const Cell(3, 0),
    heading: 1,
    stock: const {
      BuildTool.junction: 1,
      BuildTool.elbow: 4,
      BuildTool.straight: 3,
      BuildTool.clock: 2,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(14, 1), 1, FiberPart.invert),
      FiberReceiver(Cell(3, 1), 3, FiberPart.invert),
      FiberReceiver(Cell(9, 6), 2, FiberPart.invert),
      FiberReceiver(Cell(9, 3), 0, FiberPart.output),
      FiberReceiver(Cell(2, 10), 0, FiberPart.token),
    ],
    // The short transfer drives East. The stepped return drives West.
    driveSites: {
      Cell(11, 4): 1, Cell(12, 4): 1,
      Cell(10, 6): 0, Cell(11, 6): 0, Cell(12, 6): 0,
    },
    outputTarget: const [1, 1, 0],
  ),
  _chart(
    slot: 13,
    progressId: 'two-arrivals',
    title: 'Two Arrivals',
    objective: 'Fill OUT with the digits shown in order.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 5,
    frames: const [(Cell(2, 0), 2, false)],
    rows: const [
      '.┌─┐',
      '╶+─O',
      '.└─┘',
    ],
    source: const Cell(0, 1),
    heading: 0,
    stock: const {BuildTool.copy: 1},
    fixtures: const [
      FiberReceiver(Cell(2, 1), 0, FiberPart.token),
      FiberReceiver(Cell(2, 2), 0, FiberPart.invert),
      FiberReceiver.collector(Cell(3, 1), [0, 1, 3]),
    ],
    outputTarget: const [1, 0],
  ),
  _chart(
    slot: 14,
    routeGoal: MazeRouteGoal.twinDelivery,
    progressId: 'carbon-copy',
    title: 'Carbon Copy',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(4, 3), 6, false)],
    rows: const [
      '...o──────o....',
      '...│......│....',
      '..╷│......│....',
      '╶─+x┐.╶oo─+──┐.',
      '..││oooo╵.│..│.',
      '..││ooooo.o──O┐',
      '..│╵oo─oo────┘│',
      '..└─oo╷╵o.....│',
      '....ooooo─────┘',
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
      FiberReceiver.collector(Cell(13, 5), [0, 1, 2, 3]),
      FiberReceiver(Cell(11, 3), 0, FiberPart.token),
      FiberReceiver(Cell(11, 8), 0, FiberPart.token),
    ],
    outputTarget: const [1, 0],
  ),
  _chart(
    slot: 15,
    routeGoal: MazeRouteGoal.relayDelivery,
    progressId: 'relay-copies',
    title: 'Relay Copies',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(10, 1), 7, true)],
    rows: const [
      '.....┌┐.....┌─┐...',
      '..┌──++─┐.┌─+─┘...',
      '..│..││.│.│┌o┌╴...',
      '┌─+──x+─x─┘o╴oo──┐',
      '│.│..││.│..│ooo┐.│',
      '│╷│..││.│┌┐└+oo+─┘',
      '│ox──++─┘││.ooo╵..',
      '│││┌─+┘..│└─+─┐...',
      '││││.│...└──┘.│...',
      '└┘└+─O────────┘...',
      '...└─┘............',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {
      BuildTool.elbow: 6,
      BuildTool.straight: 5,
      BuildTool.copy: 2,
      BuildTool.invert: 1,
      BuildTool.clock: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(13, 0), 2, FiberPart.invert),
      FiberReceiver.collector(Cell(5, 9), [0, 1, 3, 2]),
      FiberReceiver(Cell(1, 7), 1, FiberPart.invert),
      FiberReceiver(Cell(2, 7), 1, FiberPart.token),
      FiberReceiver(Cell(6, 5), 1, FiberPart.token),
      FiberReceiver(Cell(7, 3), 0, FiberPart.token),
    ],
    driveSites: {
      Cell(2, 4): 0, Cell(2, 5): 0,
      Cell(5, 4): 0, Cell(5, 5): 0,
      Cell(8, 4): 0, Cell(8, 5): 0,
    },
    outputTarget: const [1, 0, 1],
  ),
  _chart(
    slot: 16,
    routeGoal: MazeRouteGoal.upperPassage,
    progressId: 'hold-position',
    title: 'Hold Position',
    objective: 'Register a 0 at B0 before delivering a 1 to R1.',
    frames: const [(Cell(2, 2), 7, true)],
    rows: const [
      '....┌─┐.....',
      '....│.│.....',
      '....│.│.....',
      '...╷│.│.....',
      '.╶─o+┐└────┐',
      '...└+o┐....│',
      '╶──┐└─x────┘',
      '...│..│.....',
      '...└┐.│.....',
      '....└─┘.....',
    ],
    source: const Cell(9, 4),
    heading: 0,
    stock: const {
      BuildTool.straight: 1,
      BuildTool.elbow: 1,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(0, 6), 2, FiberPart.receiver),
      FiberReceiver(Cell(5, 0), 0, FiberPart.clock),
      FiberReceiver(Cell(4, 1), 3, FiberPart.dock),
      FiberReceiver(Cell(9, 6), 2, FiberPart.token),
    ],
    driveSites: {Cell(5, 0): 0},
  ),
  _chart(
    slot: 17,
    progressId: 'needle-eye',
    title: 'Needle Eye',
    objective: 'Deliver the 1 to R1.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 13,
    frames: const [(Cell(3, 2), 3, false)],
    rows: const [
      '...┌┐..',
      '...││..',
      '......╴',
      '╶──.A.┐',
      '..╶...│',
      '....╵└┘',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {BuildTool.clock: 1},
    fixtures: const [
      FiberReceiver(Cell(6, 2), 0, FiberPart.receiver),
      FiberReceiver(Cell(1, 3), 0, FiberPart.token),
    ],
    driveSites: {Cell(2, 3): 1, Cell(3, 1): 1},
    insertPatterns: const [InsertPattern.highOutlet],
  ),
  _chart(
    slot: 18,
    progressId: 'archive-receipt',
    title: 'Archive Receipt',
    objective: 'Carry a token-bearing 1 to A1 after registering a 0 at B0.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 9,
    frames: const [(Cell(2, 0), 2, false)],
    rows: const [
      '╶───┐',
      '╶───┘',
    ],
    source: const Cell(0, 0),
    heading: 0,
    stock: const {BuildTool.invert: 2},
    fixtures: const [
      FiberReceiver(Cell(2, 0), 0, FiberPart.token),
      FiberReceiver(Cell(3, 1), 2, FiberPart.dock),
      FiberReceiver(Cell(0, 1), 2, FiberPart.archive),
    ],
  ),
  _chart(
    slot: 19,
    routeGoal: MazeRouteGoal.tokenEscort,
    progressId: 'twin-needles',
    title: 'Twin Needles',
    objective: 'Register a 0 at B0 and deliver a 1 with the token to A1.',
    frames: const [(Cell(1, 1), 5, false), (Cell(8, 1), 5, false)],
    insertPatterns: const [InsertPattern.highOutlet, InsertPattern.lowOutlet],
    rows: const [
      '...┌──────┐...',
      '..╷│..┌╴..│┌┐.',
      '.....┐│.┌...│.',
      '╶─.A.xo─+.B.x╴',
      '.┌...└+─┘...┘.',
      '.└─x┘.└╴.└x─╴.',
      '...└──────┘...',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {
      BuildTool.junction: 1,
      BuildTool.invert: 2,
      BuildTool.clock: 2,
    },
    fixtures: const [
      FiberReceiver(Cell(9, 3), 1, FiberPart.invert),
      FiberReceiver(Cell(11, 3), 2, FiberPart.invert),
      FiberReceiver(Cell(7, 0), 0, FiberPart.dock),
      FiberReceiver(Cell(7, 6), 0, FiberPart.token),
      FiberReceiver(Cell(13, 3), 0, FiberPart.archive),
    ],
    driveSites: {Cell(1, 3): 2, Cell(6, 6): 3},
    usesWiredClockMounts: true,
    clipMountRule: 'The left mount drives insert A. The lower mount drives insert B. Tap either CLK to reverse its arrow.',
  ),
  _chart(
    slot: 20,
    routeGoal: MazeRouteGoal.shortOrbit,
    progressId: 'halfway-round',
    title: 'Halfway Round',
    objective: 'Deliver the 1 to R1.',
    frames: const [(Cell(2, 1), 7, true)],
    rows: const [
      '....┌─┐....',
      '....│.│....',
      '...╷└─+┐...',
      '╶──o┐┌+o──┐',
      '...││││╵..│',
      '╶──++┘└───┘',
      '...└+─┐....',
      '....│.│....',
      '....└─┘....',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {
      BuildTool.straight: 1,
      BuildTool.elbow: 1,
      BuildTool.clock: 2,
    },
    fixtures: const [
      FiberReceiver(Cell(5, 3), 2, FiberPart.invert),
      FiberReceiver(Cell(0, 5), 2, FiberPart.receiver),
      FiberReceiver(Cell(9, 3), 0, FiberPart.token),
    ],
    driveSites: {Cell(10, 4): 0, Cell(5, 8): 0},
    usesWiredClockMounts: true,
    clipMountRule: 'Fit CLK on the right return or the bottom loop.',
  ),
  _chart(
    slot: 21,
    progressId: 'two-sources',
    title: 'Two Sources',
    objective: 'Deliver a 1 from S1 and a 0 from S2.',
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: 8,
    frames: const [(Cell(1, 1), 2, false)],
    rows: const [
      '..╷..',
      '╶─o─╴',
      '..│..',
      '..╵..',
    ],
    source: const Cell(0, 1),
    heading: 0,
    stock: const {BuildTool.junction: 1},
    fixtures: const [
      FiberReceiver(Cell(2, 3), 1, FiberPart.receiver),
      FiberReceiver(Cell(1, 1), 0, FiberPart.token),
      FiberReceiver(Cell(4, 1), 0, FiberPart.zeroReceiver),
    ],
    dispatches: const [
      (source: Cell(0, 1), heading: 0, digit: 1, sink: Cell(2, 3)),
      (source: Cell(2, 0), heading: 1, digit: 0, sink: Cell(4, 1)),
    ],
  ),
  _chart(
    slot: 22,
    routeGoal: MazeRouteGoal.earlyShift,
    progressId: 'change-of-shift',
    title: 'Change of Shift',
    objective: 'Deliver S1 and S2 to their assigned receivers.',
    frames: const [(Cell(3, 3), 5, false)],
    insertPatterns: const [InsertPattern.highOutlet],
    rows: const [
      '.....┌──┐',
      '.╶───o──┘',
      '.....│...',
      '...┌┐│...',
      '...│...┐.',
      '.┌─+.A.┘.',
      '.╵.└.....',
      '.....╵│..',
      '......│..',
      '......╵..',
    ],
    source: const Cell(2, 5),
    heading: 0,
    stock: const {BuildTool.junction: 1, BuildTool.clock: 1},
    fixtures: const [
      FiberReceiver(Cell(1, 1), 2, FiberPart.receiver),
      FiberReceiver(Cell(1, 6), 1, FiberPart.zeroReceiver),
      FiberReceiver(Cell(7, 0), 0, FiberPart.token),
    ],
    driveSites: {Cell(5, 2): 1},
    dispatches: const [
      (source: Cell(2, 5), heading: 0, digit: 1, sink: Cell(1, 1)),
      (source: Cell(6, 9), heading: 3, digit: 0, sink: Cell(1, 6)),
    ],
  ),
  _chart(
    slot: 23,
    routeGoal: MazeRouteGoal.quickPair,
    progressId: 'negative-space',
    title: 'Negative Space',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(4, 2), 5, false)],
    rows: const [
      '.....╷......',
      '...┌─+─────┐',
      '...│.│.....│',
      '╶──+─o─┐.┌─O',
      '...│.│.╵.│.│',
      '...│.│...│.│',
      '...│.└───┘.│',
      '...└───────┘',
    ],
    source: const Cell(0, 3),
    heading: 0,
    stock: const {BuildTool.elbow: 1, BuildTool.copy: 1, BuildTool.invert: 1},
    fixtures: const [
      FiberReceiver(Cell(1, 3), 0, FiberPart.invert),
      FiberReceiver(Cell(10, 3), 0, FiberPart.token),
      FiberReceiver.collector(Cell(11, 3), [0, 1, 3]),
    ],
    outputTarget: const [0, 1],
  ),
  _chart(
    slot: 24,
    routeGoal: MazeRouteGoal.outboundDock,
    progressId: 'counterflow',
    title: 'Counterflow',
    objective: 'Register a 0 at B0 and deliver a 1 with the token to A1.',
    frames: const [(Cell(2, 2), 7, true), (Cell(11, 2), 5, true)],
    rows: const [
      '............┌─┐..',
      '....┌─┐┌─┐..│.│..',
      '....│.││.│..└─+┐.',
      '.╶─┐│.││.│┌──o┘└┐',
      '╶──ooox+─+┘..╵..│',
      '...│┌+┘│.│┌─┐.┌─┘',
      '╶──++┘┌+─┘│.│.│..',
      '...└x─o└──┘.└─┘..',
      '..╶┐│.│..........',
      '...╵│.│..........',
      '....└─┘..........',
    ],
    source: const Cell(0, 4),
    heading: 0,
    stock: const {
      BuildTool.straight: 3,
      BuildTool.elbow: 4,
      BuildTool.invert: 2,
      BuildTool.clock: 2,
    },
    fixtures: const [
      FiberReceiver(Cell(4, 2), 3, FiberPart.invert),
      FiberReceiver(Cell(0, 6), 2, FiberPart.archive),
      FiberReceiver(Cell(5, 10), 2, FiberPart.dock),
      FiberReceiver(Cell(12, 1), 1, FiberPart.token),
    ],
    driveSites: {Cell(14, 1): 0, Cell(13, 0): 1},
  ),
  _chart(
    slot: 25,
    routeGoal: MazeRouteGoal.shortRelay,
    progressId: 'borrowed-turn',
    title: 'Borrowed Turn',
    objective: 'Fill OUT with the digits shown in order.',
    frames: const [(Cell(4, 4), 7, true)],
    insertPatterns: const [InsertPattern.highOutlet],
    rows: const [
      '.......O......',
      '.......│......',
      '.......│.┌─┐..',
      '..┌────+─+─+┐.',
      '..│....│.│.││.',
      '..│╶╴╷┌┘.│.││.',
      '..│.....┐│.││.',
      '╶─+──.A.┘│╶┘│.',
      '..│.┌....│╷.│.',
      '..│.└─┘└─┘└─o╴',
      '..│..┌─┐....│.',
      '..└──+─+────┘.',
      '.....└─┘......',
    ],
    source: const Cell(0, 7),
    heading: 0,
    stock: const {
      BuildTool.junction: 1,
      BuildTool.copy: 1,
      BuildTool.clock: 2,
      BuildTool.invert: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(5, 6), 3, FiberPart.invert),
      FiberReceiver(Cell(5, 3), 0, FiberPart.token),
      FiberReceiver.collector(Cell(7, 0), [3]),
    ],
    driveSites: {Cell(7, 2): 1, Cell(7, 1): 0},
    outputTarget: const [1, 0],
    clipMountRule: 'Either fitted CLK can turn disc A or the whole plate. When the plate turns, it carries A and its current setting with it.',
  ),
  _chart(
    slot: 26,
    routeGoal: MazeRouteGoal.homeRun,
    progressId: 'return-passage',
    title: 'Return Passage',
    objective: 'Register a 0 at B0 and deliver a 1 with the token to A1.',
    frames: const [
      (Cell(2, 3), 7, true),
      (Cell(14, 3), 7, true),
      (Cell(10, 4), 3, false),
    ],
    rows: const [
      '................┌─┐...',
      '................│.│...',
      '....┌─┐.........│.│...',
      '....│.│.........│.│...',
      '....│.│....┌─┐..│.│...',
      '╶───┘┌+──<─oo+──+─┘┌─┐',
      '....┌┘│..└─+┘│..│┌─┘.│',
      '╶───x─┘.╶──┘.└──+oo──┘',
      '....│...╷.......│╵│...',
      '....│.┌─┘.......│.│...',
      '....└─┘.........└─┘...',
    ],
    source: const Cell(0, 5),
    heading: 0,
    stock: const {
      BuildTool.straight: 3,
      BuildTool.elbow: 4,
      BuildTool.invert: 2,
      BuildTool.clock: 2,
      BuildTool.junction: 1,
    },
    fixtures: const [
      FiberReceiver(Cell(0, 7), 2, FiberPart.archive),
      FiberReceiver(Cell(16, 2), 1, FiberPart.dock),
      FiberReceiver(Cell(18, 2), 3, FiberPart.token),
    ],
    driveSites: {Cell(5, 2): 0, Cell(17, 0): 1},
  ),
  ..._group1Finales,
];
