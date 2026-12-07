part of 'junction_maze.dart';

// Each axle supplies the nine cells of its disc, including the eight dots
// around its letter. The fixed fibers meet all eight contacts on each disc.
final doubleSpiral = _chart(
  slot: 1,
  fillPlayingArea: true,
  progressId: 'lab-double-spiral-exchange',
  title: 'Double Spiral',
  objective: 'Register a 0 at B0 and deliver a 1 with the token to A1.',
  routeGoal: MazeRouteGoal.shortPassage,
  parBeats: 166,
  frames: const [(Cell(2, 4), 3, false), (Cell(8, 4), 3, false)],
  insertPatterns: const [InsertPattern.highOutlet, InsertPattern.lowOutlet],
  rows: const [
    '┌─┐┌┐┌─┐┌─┐┌┐',
    '└─++┘│┌b+─++┘',
    '┌─┘│┌┘└++─++┐',
    '│┌┐│└┐┌+┘┌+┘│',
    '└┘...┘│└...┌┘',
    '╶─.A.─┘┌.B.✚╴',
    '┌─...┌─┘...+┐',
    '│┌┐└++─┐│└┐││',
    '│││┌++─┘└┐│││',
    '│││└b+─┐┌┘│││',
    '└┘└─┘└─┘└─┘└┘',
  ],
  source: const Cell(0, 5),
  heading: 0,
  stock: const {BuildTool.clock: 2, BuildTool.invert: 1},
  fixtures: const [
    FiberReceiver(Cell(1, 2), 0, FiberPart.invert),
    FiberReceiver(Cell(1, 0), 2, FiberPart.dock),
    FiberReceiver(Cell(3, 10), 0, FiberPart.token),
    FiberReceiver(Cell(3, 9), 0, FiberPart.turn),
    FiberReceiver(Cell(11, 5), 3, FiberPart.toggle),
    FiberReceiver(Cell(12, 5), 0, FiberPart.archive),
  ],
  driveSites: {Cell(2, 9): 2, Cell(6, 0): 3},
  inverterSites: {Cell(3, 3), Cell(6, 4), Cell(5, 1)},
  clipMountRule: 'The lower CLK drives disc A. The upper CLK drives disc B. The Turn beside the lower crossing only passes bits east.',
);
