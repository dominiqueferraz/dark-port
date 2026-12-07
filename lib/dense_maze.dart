part of 'junction_maze.dart';

// Each axle supplies the nine cells of its disc, including the eight dots
// around its letter. The fixed fibers meet all eight contacts on each disc.
final doubleSpiral = _chart(
  slot: 1,
  fillPlayingArea: true,
  coverageStar: true,
  progressId: 'lab-double-spiral-six-pairs',
  title: 'Double Spiral',
  objective: 'Connect S1–S6 to R1–R6. Set both discs and place up to three crossings before launch.',
  routeGoal: MazeRouteGoal.shortPassage,
  parBeats: 163,
  frames: const [(Cell(2, 4), 3, false), (Cell(8, 4), 3, false)],
  insertPatterns: const [InsertPattern.highOutlet, InsertPattern.lowOutlet],
  rows: const [
    '┌┐╷┌─┐╷┌─┐╷┌┐',
    '└*┘│┌++┘┌┘└+┘',
    '╶+┐└++┘┌+┐┌*╴',
    '┌++┐└┘┌┘└**+┐',
    '└┘...─+─...└┘',
    '╶─.A.─+─.B.─╴',
    '┌─...┌*┐...─┐',
    '└──┘└*┘│││┌─┘',
    '╶┐┌┐┌┘┌┘│││┌╴',
    '┌+**┘┌*┐└*++┐',
    '└┘╵└─┘╵└─┘╵└┘',
  ],
  source: const Cell(2, 0),
  heading: 1,
  stock: const {BuildTool.junction: 3},
  fixtures: const [
    FiberReceiver(Cell(6, 10), 1, FiberPart.receiver),
    FiberReceiver(Cell(12, 2), 0, FiberPart.receiver),
    FiberReceiver(Cell(12, 5), 0, FiberPart.receiver),
    FiberReceiver(Cell(12, 8), 0, FiberPart.receiver),
    FiberReceiver(Cell(0, 8), 2, FiberPart.receiver),
    FiberReceiver(Cell(2, 10), 1, FiberPart.receiver),
  ],
  dispatches: const [
    (source: Cell(2, 0), heading: 1, digit: 1, sink: Cell(6, 10)),
    (source: Cell(6, 0), heading: 1, digit: 1, sink: Cell(12, 2)),
    (source: Cell(10, 0), heading: 1, digit: 1, sink: Cell(12, 5)),
    (source: Cell(10, 10), heading: 3, digit: 1, sink: Cell(12, 8)),
    (source: Cell(0, 2), heading: 0, digit: 1, sink: Cell(0, 8)),
    (source: Cell(0, 5), heading: 0, digit: 1, sink: Cell(2, 10)),
  ],
);
