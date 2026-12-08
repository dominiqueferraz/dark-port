import 'package:dark_port/junction_maze.dart';

import '../test/support/memory_builds.dart';
import 'support/group_replays.dart';

void main() => replayGroup(
  group: routeMemory,
  previous: radioLinks,
  routes: memoryBuilds,
  capturePrefix: 'memory',
  captureBoards: const bool.fromEnvironment('CAPTURE_MEMORY_MAZES'),
);
