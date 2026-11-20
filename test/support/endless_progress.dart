import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'light_fixtures.dart';
import 'routing_replays.dart';

/// Supply real winning saves before a fixture exercised by a walkthrough.
TutorialProgress completeEndless(
  Iterable<EndlessLevel> levels, {
  TutorialProgress? progress,
}) {
  var updated = progress ?? TutorialProgress.empty;
  for (final level in levels) {
    final save = level.group == EndlessGroup.light
        ? lightWinningSave(level)
        : routingReplays(level).first;
    expect(save.solved, isTrue, reason: level.title);
    updated = updated.recordEndless(save);
  }
  return updated;
}

Future<void> unlockEndless(
  GameStore store,
  EndlessLevel level, {
  TutorialProgress? progress,
}) async {
  await store.write(
    completeEndless(
      level.group.levels.takeWhile((candidate) => candidate != level),
      progress: progress ?? await store.load(),
    ),
  );
}
