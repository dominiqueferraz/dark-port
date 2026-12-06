import 'package:dark_port/junction_maze.dart';

// Plate cells are local to the unturned plate. Clip cells are on the outer sheet.
typedef LaunchSolution = ({
  List<(int, int, int, int)> tiles,
  List<(BuildTool, int, int, int)> clips,
});

const LaunchSolution dockFirst = (
  tiles: [
    (2, 1, 1, 3),
    (2, 3, 0, 3),
    (3, 3, 1, 2),
    (3, 4, 0, 3),
    (4, 4, 1, 2),
    (4, 5, 1, 3),
    (4, 1, 1, 3),
    (4, 3, 0, 3),
    (5, 3, 1, 2),
    (5, 4, 0, 3),
    (5, 2, 0, 2),
    (3, 2, 0, 2),
    (1, 2, 0, 2),
  ],
  clips: [(BuildTool.invert, 8, 2, 3), (BuildTool.invert, 6, 2, 1)],
);

const LaunchSolution tokenFirst = (
  tiles: [
    (2, 1, 0, 3),
    (3, 1, 1, 2),
    (3, 2, 0, 3),
    (5, 2, 0, 2),
    (4, 1, 1, 3),
    (4, 3, 2, 3),
    (3, 3, 0, 2),
    (2, 3, 0, 2),
    (1, 3, 0, 3),
    (1, 2, 1, 2),
    (5, 4, 0, 2),
    (4, 4, 0, 1),
    (4, 5, 1, 3),
  ],
  clips: [(BuildTool.invert, 3, 5, 0), (BuildTool.invert, 6, 2, 1)],
);

const LaunchSolution clockLoop = (
  tiles: [
    (2, 1, 2, 3),
    (1, 1, 0, 1),
    (1, 2, 2, 3),
    (4, 1, 1, 3),
    (4, 3, 1, 3),
    (4, 4, 0, 3),
    (5, 4, 0, 2),
    (5, 2, 0, 2),
    (3, 2, 0, 1),
    (3, 3, 1, 3),
    (3, 4, 1, 3),
    (3, 5, 0, 3),
    (4, 5, 1, 2),
  ],
  clips: [
    (BuildTool.clock, 7, 10, 0),
    (BuildTool.invert, 8, 2, 3),
    (BuildTool.invert, 6, 2, 1),
  ],
);

// Build through the same tray-and-cell actions available to the player.
Iterable<({BuildTool tool, int x, int y, int taps})> placements(
  LaunchSolution solution,
) sync* {
  for (final (x, y, a, b) in solution.tiles) {
    final straight = (a - b) % 4 == 2;
    final turns = straight ? a % 2 : ((a + 1) % 4 == b ? a : b);
    yield (
      tool: straight ? BuildTool.straight : BuildTool.elbow,
      x: x + MazeSheet.switchback.origin.x,
      y: y + MazeSheet.switchback.origin.y,
      taps: turns + 1,
    );
  }
  for (final (tool, x, y, heading) in solution.clips) {
    yield (tool: tool, x: x, y: y, taps: heading < 2 ? 1 : 2);
  }
}
