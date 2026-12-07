part of 'junction_maze.dart';

// Each axle supplies the nine cells of its disc, including the eight dots
// around its letter. The fixed fibers meet all eight contacts on each disc.
final doubleSpiral = _chart(
  slot: 1,
  fillPlayingArea: true,
  coverageStar: true,
  progressId: 'lab-double-spiral-clocked-archive',
  title: 'Double Spiral',
  objective: 'Register a 0 at B0 before a 1 carrying the T1 token reaches A1.',
  routeGoal: MazeRouteGoal.shortPassage,
  parBeats: 89,
  frames: const [(Cell(2, 4), 3, false), (Cell(8, 4), 3, false)],
  openingTurns: const [2, 0],
  insertPatterns: const [InsertPattern.highOutlet, InsertPattern.lowOutlet],
  rows: const [
    '┌──┐┌─┐┌┐┌──┐',
    '│┌┐│└─*┘└┘┌─┘',
    '└+✚+┐┌+─┬─*─╴',
    '╷│││└+┘┌┘┌+─┐',
    '││...+─+...┌┘',
    '└+.A.┘┌*.B.+┐',
    '┌*...┌*┘...┘│',
    '││┌+┘└┘┌*┘┌─┘',
    '││││┌┐┌**┐│┌╴',
    '│││││└┘└++++┐',
    '└┘└┘└───┘└┘└┘',
  ],
  source: const Cell(0, 3),
  heading: 1,
  stock: const {
    BuildTool.junction: 1,
    BuildTool.copy: 1,
    BuildTool.invert: 1,
    BuildTool.turn: 1,
    BuildTool.sorter: 1,
    BuildTool.clock: 1,
  },
  driveSites: {Cell(0, 4): 2, Cell(0, 7): 3, Cell(1, 8): 3, Cell(4, 9): 3},
  fixtures: const [
    FiberReceiver(Cell(0, 4), 1, FiberPart.clock),
    FiberReceiver(Cell(3, 8), 1, FiberPart.token),
    FiberReceiver(Cell(12, 2), 0, FiberPart.dock),
    FiberReceiver(Cell(12, 8), 0, FiberPart.archive),
  ],
);
