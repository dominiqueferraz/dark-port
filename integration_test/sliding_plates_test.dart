import 'package:dark_port/junction_maze.dart';

import '../test/support/rail_builds.dart';
import 'support/group_replays.dart';

void main() => replayGroup(
  group: slidingPlates,
  previous: routeMemory,
  routes: railBuilds,
  capturePrefix: 'rail',
  captureBoards: const bool.fromEnvironment('CAPTURE_RAIL_MAZES'),
);
