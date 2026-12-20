part of 'junction_maze.dart';

// Each axle supplies the nine cells of its disc, including the eight dots
// around its letter. The fixed fibers meet all eight contacts on each disc.
final doubleSpiral = _chart(
  group: 2,
  slot: 21,
  fillPlayingArea: true,
  coverageStar: true,
  progressId: 'lab-double-spiral-clocked-archive',
  title: 'Double Spiral',
  objective: 'Register 0 at B0, then deliver 1 with the T1 token to A1.',
  routeGoal: MazeRouteGoal.shortPassage,
  parBeats: 57,
  frames: const [(Cell(1, 2), 3, false), (Cell(7, 2), 3, false)],
  openingTurns: const [3, 0],
  insertPatterns: const [InsertPattern.highOutlet, InsertPattern.lowOutlet],
  rows: const [
    '┌┐┌┐┌┐┌┐┌┐┌─┐',
    '│││└┘││└*+*─┘',
    '│...┐│└...│┌┐',
    '└.A.+✚┬.B.+┘│',
    '┌...└┘│...*─┘',
    '│┌+┘┌┐│└*┐├┬╴',
    '└┘└─┘╵└─┘└┘└╴',
  ],
  source: const Cell(5, 6),
  heading: 3,
  stock: const {
    BuildTool.junction: 1,
    BuildTool.copy: 1,
    BuildTool.invert: 1,
    BuildTool.turn: 1,
    BuildTool.toggle: 1,
    BuildTool.sorter: 1,
    BuildTool.clock: 1,
  },
  driveSites: {
    Cell(3, 6): 2,
    Cell(1, 1): 3,
    Cell(0, 1): 3,
    Cell(0, 5): 3,
    Cell(6, 1): 3,
    Cell(12, 3): 3,
  },
  fixtures: const [
    FiberReceiver(Cell(5, 3), 0, FiberPart.turn),
    FiberReceiver(Cell(3, 6), 2, FiberPart.clock),
    FiberReceiver(Cell(10, 2), 1, FiberPart.token),
    FiberReceiver(Cell(12, 5), 0, FiberPart.dock),
    FiberReceiver(Cell(12, 6), 0, FiberPart.archive),
  ],
);
