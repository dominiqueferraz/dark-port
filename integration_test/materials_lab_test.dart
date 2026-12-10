import 'package:dark_port/junction_maze.dart';

import '../test/support/material_builds.dart';
import 'support/group_replays.dart';

void main() => replayGroup(
  group: materialsLab,
  previous: timedPassages,
  routes: materialBuilds,
  capturePrefix: 'materials',
  captureBoards: const bool.fromEnvironment('CAPTURE_MATERIALS'),
);
