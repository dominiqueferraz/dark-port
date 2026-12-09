import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/final_state_builds.dart';
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';

void main() {
  final awarded = allMazeSheets.where((sheet) => sheet.finalStateGoal != null);

  test('five existing sheets offer a fourth star', () {
    expect(allMazeSheets, hasLength(125));
    expect(awarded.map((sheet) => sheet.progressId), finalStateBuilds.keys);
    expect(awarded.map((sheet) => sheet.group), [1, 2, 3, 4, 5]);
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
