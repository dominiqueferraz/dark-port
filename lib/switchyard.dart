part of 'junction_maze.dart';

// Strands on a fixed frame use sheet coordinates. At each axle a pair of
// rotating passages replaces the middle three cells of its four approach tracks.
MazeSheet _yard({
  required int slot,
  required String id,
  required String title,
  required String objective,
  required List<(Cell, int)> frames,
  required List<Cell> axles,
  required List<List<Cell>> paths,
  required Set<Cell> gaps,
  required Cell source,
  List<Dispatch> dispatches = const [],
  required List<FiberReceiver> fixtures,
  required Map<BuildTool, int> stock,
  Set<Cell>? inverterSites,
  Map<Cell, int> clockAxles = const {},
}) {
  final tracks = MazeSheet._lay(paths, (_) => true);
  final plates = <MazePlate>[];
  final rotors = <Rotor>[];
  for (final (index, frame) in frames.indexed) {
    final (origin, side) = frame;
    bool inside(Cell p) => MazeSheet._inside(p - origin, side);
    final axleCells = <Cell>{};
    for (final axle in axles.where(inside)) {
      rotors.add((plate: index, center: axle - origin));
      for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
          axleCells.add(axle + Cell(x, y));
        }
      }
    }
    plates.add(
      MazePlate(
        origin: origin,
        side: side,
        fixedPlate: {
          for (final e in tracks.entries)
            if (inside(e.key) &&
                !axleCells.contains(e.key) &&
                !gaps.contains(e.key))
              e.key - origin: e.value,
        },
        sockets: {for (final p in gaps.where(inside)) p - origin},
      ),
    );
  }
  final first = tracks[source]!.single;
  int extent(Iterable<int> coords) =>
      coords.reduce((a, b) => a > b ? a : b) + 1;
  return MazeSheet(
    slot: slot,
    progressId: id,
    title: title,
    objective: objective,
    width: extent([
      ...tracks.keys.map((p) => p.x),
      for (final p in plates) p.origin.x + p.side - 1,
    ]),
    height: extent([
      ...tracks.keys.map((p) => p.y),
      for (final p in plates) p.origin.y + p.side - 1,
    ]),
    outside: {
      for (final e in tracks.entries)
        if (!plates.any((p) => p.contains(e.key))) e.key: e.value,
    },
    source: source,
    sourceHeading: first.a < 0 ? first.b : first.a,
    initialTool: stock.keys.first,
    stock: stock,
    fixtures: fixtures,
    west: plates.first,
    east: plates.elementAtOrNull(1),
    third: plates.elementAtOrNull(2),
    rotors: rotors,
    dispatches: dispatches,
    inverterSites: inverterSites,
    clockSites: {
      for (final e in clockAxles.entries) e.key: plates.length + e.value,
    },
  );
}

final _switchyards = [
  _yard(
    slot: 2,
    id: 'insert',
    title: 'Turn the insert',
    objective:
        'Tap A to turn its two passages. Connect either exit to the receiver.',
    frames: const [(Cell(2, 1), 7)],
    axles: const [Cell(5, 4)],
    paths: const [
      [Cell(0, 4), Cell(5, 4)],
      [Cell(5, 4), Cell(5, 0), Cell(8, 0), Cell(8, 4)],
      [Cell(5, 4), Cell(5, 7), Cell(8, 7), Cell(8, 4)],
      [Cell(8, 4), Cell(11, 4)],
    ],
    gaps: {Cell(8, 4)},
    source: const Cell(0, 4),
    fixtures: const [FiberReceiver(Cell(11, 4), 0, FiberPart.receiver)],
    stock: const {BuildTool.elbow: 1},
  ),
  _yard(
    slot: 8,
    id: 'twins',
    title: 'Twin switches',
    objective: 'Visit B0 and T1 before reaching the archive. Set both inserts before launch.',
    frames: const [(Cell(2, 2), 9)],
    axles: const [Cell(4, 5), Cell(8, 5)],
    paths: const [
      [Cell(0, 5), Cell(4, 5)],
      [Cell(4, 5), Cell(8, 5)],
      [Cell(4, 5), Cell(4, 0), Cell(8, 0), Cell(8, 5)],
      [Cell(4, 5), Cell(4, 12), Cell(8, 12), Cell(8, 5)],
      [Cell(8, 5), Cell(13, 5)],
    ],
    gaps: {Cell(6, 5)},
    source: const Cell(0, 5),
    fixtures: const [
      FiberReceiver(Cell(6, 0), 0, FiberPart.dock),
      FiberReceiver(Cell(6, 12), 0, FiberPart.token),
      FiberReceiver(Cell(13, 5), 0, FiberPart.archive),
    ],
    stock: const {BuildTool.straight: 1, BuildTool.invert: 2},
  ),
  _yard(
    slot: 13,
    id: 'orders',
    title: 'Crossed orders',
    objective: 'Light the two assigned receivers in order. The first delivery sets up the second.',
    frames: const [(Cell(2, 2), 7), (Cell(12, 3), 5)],
    axles: const [Cell(5, 5), Cell(14, 5)],
    paths: const [
      [Cell(0, 5), Cell(5, 5)],
      [Cell(5, 0), Cell(5, 5)],
      [Cell(5, 5), Cell(14, 5)],
      [Cell(5, 5), Cell(5, 10), Cell(14, 10), Cell(14, 5)],
      [Cell(14, 5), Cell(14, 0)],
      [Cell(14, 5), Cell(20, 5)],
      [Cell(7, 5), Cell(7, 3), Cell(12, 3), Cell(12, 5)],
    ],
    gaps: {Cell(7, 5), Cell(12, 5)},
    source: const Cell(0, 5),
    fixtures: const [
      FiberReceiver(Cell(20, 5), 0, FiberPart.receiver),
      FiberReceiver(Cell(14, 0), 3, FiberPart.receiver),
    ],
    stock: const {
      BuildTool.straight: 2,
      BuildTool.elbow: 2,
      BuildTool.clock: 1,
    },
    clockAxles: {Cell(9, 10): 1},
    dispatches: const [
      (source: Cell(0, 5), heading: 0, digit: 1, sink: Cell(20, 5)),
      (source: Cell(5, 0), heading: 1, digit: 1, sink: Cell(14, 0)),
    ],
  ),
  _yard(
    slot: 18,
    id: 'exchange',
    title: 'Loop exchange',
    objective: 'Deliver S1, then restore C’s connections on the loop from S2.',
    frames: const [(Cell(2, 2), 9), (Cell(12, 8), 5)],
    axles: const [Cell(4, 5), Cell(8, 5), Cell(14, 10)],
    paths: const [
      [Cell(4, 5), Cell(8, 5)],
      [Cell(8, 5), Cell(8, 7), Cell(14, 7), Cell(14, 10)],
      [Cell(14, 10), Cell(4, 10), Cell(4, 5)],
      [Cell(4, 5), Cell(4, 0), Cell(8, 0), Cell(8, 5)],
      [Cell(0, 5), Cell(4, 5)],
      [Cell(12, 5), Cell(8, 5)],
      [Cell(14, 10), Cell(19, 10)],
      [Cell(14, 10), Cell(14, 16)],
      [Cell(6, 10), Cell(6, 8), Cell(9, 8), Cell(9, 10)],
    ],
    gaps: {Cell(6, 10), Cell(9, 10)},
    source: const Cell(0, 5),
    fixtures: const [
      FiberReceiver(Cell(19, 10), 0, FiberPart.receiver),
      FiberReceiver(Cell(14, 14), 1, FiberPart.clock),
      FiberReceiver(Cell(14, 16), 1, FiberPart.receiver),
    ],
    stock: const {
      BuildTool.straight: 2,
      BuildTool.elbow: 2,
      BuildTool.clock: 1,
    },
    clockAxles: {Cell(6, 5): 2, Cell(14, 14): 2},
    dispatches: const [
      (source: Cell(0, 5), heading: 0, digit: 1, sink: Cell(14, 16)),
      (source: Cell(12, 5), heading: 2, digit: 1, sink: Cell(19, 10)),
    ],
  ),
  _yard(
    slot: 19,
    id: 'post',
    title: 'Three-way post',
    objective: 'Route three dispatches across three frames. The transfer clocks change the connections for the next source.',
    frames: const [(Cell(2, 3), 5), (Cell(10, 2), 7), (Cell(19, 9), 6)],
    axles: const [Cell(4, 5), Cell(13, 5), Cell(21, 11)],
    paths: const [
      [Cell(4, 5), Cell(13, 5)],
      [Cell(13, 5), Cell(13, 8), Cell(21, 8), Cell(21, 11)],
      [Cell(4, 0), Cell(4, 5)],
      [Cell(4, 10), Cell(4, 5)],
      [Cell(13, 5), Cell(13, 0)],
      [Cell(18, 5), Cell(13, 5)],
      [Cell(21, 11), Cell(27, 11)],
      [Cell(21, 11), Cell(16, 11)],
      [Cell(4, 5), Cell(0, 5), Cell(0, 17), Cell(21, 17), Cell(21, 11)],
      [Cell(6, 5), Cell(6, 3), Cell(10, 3), Cell(10, 5)],
    ],
    gaps: {Cell(6, 5), Cell(10, 5)},
    source: const Cell(4, 0),
    fixtures: const [
      FiberReceiver(Cell(16, 11), 2, FiberPart.receiver),
      FiberReceiver(Cell(27, 11), 0, FiberPart.zeroReceiver),
      FiberReceiver(Cell(13, 0), 3, FiberPart.zeroReceiver),
    ],
    stock: const {
      BuildTool.straight: 2,
      BuildTool.elbow: 2,
      BuildTool.clock: 2,
      BuildTool.invert: 1,
    },
    inverterSites: {Cell(8, 5), Cell(26, 11), Cell(4, 9), Cell(7, 17)},
    clockAxles: {Cell(11, 5): 2, Cell(17, 8): 0},
    dispatches: const [
      (source: Cell(4, 0), heading: 1, digit: 1, sink: Cell(16, 11)),
      (source: Cell(4, 10), heading: 3, digit: 1, sink: Cell(27, 11)),
      (source: Cell(18, 5), heading: 2, digit: 0, sink: Cell(13, 0)),
    ],
  ),
  _yard(
    slot: 20,
    id: 'night',
    title: 'Night shift',
    objective: 'Set the four inserts. Light R1 through R4 in order.',
    frames: const [(Cell(2, 4), 5), (Cell(8, 2), 11), (Cell(20, 4), 6)],
    axles: const [Cell(10, 4), Cell(16, 4), Cell(16, 10), Cell(10, 10)],
    paths: const [
      [Cell(10, 4), Cell(16, 4)],
      [Cell(16, 4), Cell(16, 10)],
      [Cell(16, 10), Cell(10, 10)],
      [Cell(10, 10), Cell(10, 4)],
      [Cell(0, 4), Cell(10, 4)],
      [Cell(10, 0), Cell(10, 4)],
      [Cell(16, 0), Cell(16, 4)],
      [Cell(28, 4), Cell(16, 4)],
      [Cell(16, 10), Cell(19, 10), Cell(19, 9), Cell(28, 9)],
      [Cell(16, 15), Cell(16, 10)],
      [Cell(10, 15), Cell(10, 10)],
      [Cell(0, 8), Cell(7, 8), Cell(7, 10), Cell(10, 10)],
      [Cell(3, 4), Cell(3, 6), Cell(5, 6), Cell(5, 4)],
      [Cell(21, 4), Cell(21, 7), Cell(23, 7), Cell(23, 4)],
    ],
    gaps: {Cell(3, 4), Cell(5, 4), Cell(21, 4), Cell(23, 4)},
    source: const Cell(10, 0),
    fixtures: const [
      FiberReceiver(Cell(16, 0), 3, FiberPart.zeroReceiver),
      FiberReceiver(Cell(28, 9), 0, FiberPart.receiver),
      FiberReceiver(Cell(10, 15), 1, FiberPart.receiver),
      FiberReceiver(Cell(0, 4), 2, FiberPart.zeroReceiver),
      FiberReceiver(Cell(10, 7), 3, FiberPart.invert),
    ],
    stock: const {
      BuildTool.straight: 4,
      BuildTool.elbow: 4,
      BuildTool.clock: 2,
      BuildTool.invert: 1,
    },
    inverterSites: {Cell(26, 4), Cell(16, 14), Cell(10, 14), Cell(26, 9)},
    clockAxles: {Cell(13, 4): 0, Cell(16, 7): 1},
    dispatches: const [
      (source: Cell(10, 0), heading: 1, digit: 1, sink: Cell(16, 0)),
      (source: Cell(16, 15), heading: 3, digit: 1, sink: Cell(28, 9)),
      (source: Cell(0, 8), heading: 0, digit: 1, sink: Cell(10, 15)),
      (source: Cell(28, 4), heading: 2, digit: 0, sink: Cell(0, 4)),
    ],
  ),
];
