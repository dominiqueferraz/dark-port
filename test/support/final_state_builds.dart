import 'branch_builds.dart';
import 'expanded_final_state_builds.dart';
import 'group_builds.dart';
import 'maze_replay.dart';
import 'memory_builds.dart';
import 'radio_builds.dart';
import 'rail_builds.dart';

final finalStateBuilds = <String, ReplayRoute>{
  'relay-copies': (
    fits: routes[15]!.last.fits,
    junctions: routes[15]!.last.junctions,
    beats: 63,
    stars: 9,
  ),
  'branch-quarter-shift': (
    fits: branchBuilds[10][2],
    junctions: [],
    beats: 70,
    stars: 9,
  ),
  'radio-last-broadcast': radioBuilds[26][2],
  'memory-quiet-reference': memoryBuilds[8][2],
  'rail-berth-ledger': railBuilds[14][3],
  for (final entry in expandedFinalStateBuilds.entries)
    entry.key: entry.value.first,
};
