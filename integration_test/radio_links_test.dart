import 'package:dark_port/junction_maze.dart';

import '../test/support/radio_builds.dart';
import 'support/group_replays.dart';

void main() => replayGroup(
  group: radioLinks,
  previous: branchingPassages,
  routes: radioBuilds,
  capturePrefix: 'radio',
  captureBoards: const bool.fromEnvironment('CAPTURE_RADIO_MAZES'),
);
