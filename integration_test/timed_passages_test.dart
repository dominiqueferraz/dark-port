import 'package:dark_port/junction_maze.dart';

import '../test/support/timed_builds.dart';
import 'support/group_replays.dart';

void main() => replayGroup(
  group: timedPassages,
  previous: slidingPlates,
  routes: timedBuilds,
  capturePrefix: 'timed',
  captureBoards: const bool.fromEnvironment('CAPTURE_TIMED_MAZES'),
);
