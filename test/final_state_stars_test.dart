import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/expanded_final_state_builds.dart';
import 'support/final_state_builds.dart';
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';

void main() {
  final awarded = allMazeSheets.where((sheet) => sheet.finalStateGoal != null);

  test('one in five existing sheets offers a fourth star', () {
    expect(allMazeSheets, hasLength(125));
    expect(
      awarded.map((sheet) => sheet.progressId).toSet(),
      finalStateBuilds.keys.toSet(),
    );
    expect(awarded, hasLength(25));
    expect(awarded.map((sheet) => sheet.group).toSet(), {1, 2, 3, 4, 5});
  });

  for (final sheet in awarded) {
    test('${sheet.title} preserves its delivery and previous bonus routes', () {
      final route = finalStateBuilds[sheet.progressId]!;
      final run = assembleRoute(sheet, route);
      expect(run.solutionStars, 0);
      play(run);
      expect(run.ending?.won, isTrue);
      expect((run.beat, run.solutionStars), (route.beats, route.stars));
      expect(run.solutionStars & sheet.finalStateStar!, sheet.finalStateStar);

      for (final alternate
          in expandedFinalStateBuilds[sheet.progressId] ??
              const <ReplayRoute>[]) {
        final replay = assembleRoute(sheet, alternate);
        play(replay);
        expect(replay.ending?.won, isTrue);
        expect(
          (replay.beat, replay.solutionStars),
          (alternate.beats, alternate.stars),
        );
      }
      var saved = 0;
      var deliveryWithoutState = false;
      for (final reference in referenceBuilds(sheet)) {
        play(reference);
        expect(reference.ending?.won, isTrue);
        saved |= reference.solutionStars;
        deliveryWithoutState |=
            reference.solutionStars & sheet.finalStateStar! == 0;
      }
      expect(deliveryWithoutState, isTrue);
      expect(saved, sheet.allStars);
    });
  }
}
