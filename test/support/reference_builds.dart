import 'package:dark_port/junction_maze.dart';

import 'branch_builds.dart';
import 'expanded_final_state_builds.dart';
import 'group_builds.dart';
import 'maze_replay.dart';
import 'memory_builds.dart';
import 'radio_builds.dart';
import 'rail_builds.dart';
import 'timed_builds.dart';
import 'material_builds.dart';

Iterable<JunctionMaze> referenceBuilds(MazeSheet sheet) sync* {
  yield* standardReferenceBuilds(sheet);
  for (final route in expandedFinalStateBuilds[sheet.progressId] ?? const []) {
    yield assembleRoute(sheet, route);
  }
}

Iterable<JunctionMaze> standardReferenceBuilds(MazeSheet sheet) =>
    standardReferenceFits(sheet).map((fits) => fitPieces(sheet, fits));

Iterable<List<FitAction>> standardReferenceFits(MazeSheet sheet) sync* {
  if (sheet.group == 2) {
    yield* branchBuilds[sheet.slot - 1];
    return;
  }

  final builds = switch (sheet.group) {
    1 => [
      for (final route in routes[sheet.slot]!)
        (
          fits: route.fits,
          junctions: route.junctions,
          beats: route.beats,
          stars: route.stars,
        ),
    ],
    3 => radioBuilds[sheet.slot - 1],
    4 => memoryBuilds[sheet.slot - 1],
    5 => railBuilds[sheet.slot - 1],
    6 => timedBuilds[sheet.slot - 1],
    7 => materialBuilds[sheet.slot - 1],
    _ => throw StateError('Missing reference builds for ${sheet.title}'),
  };
  for (final route in builds) {
    yield [
      ...route.fits,
      for (final (cell, taps) in route.junctions)
        (BuildTool.junction, cell, taps),
    ];
  }
}
