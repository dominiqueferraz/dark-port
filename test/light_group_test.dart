import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/free_grid_search.dart';
import 'support/light_walkthrough.dart';
import 'support/memory_store.dart';

void main() {
  test('Light 1.1 requires its only mirror and meets Parts par', () {
    final ids = [
      for (final group in EndlessGroup.values)
        for (final slot in group.levels) slot.lesson!.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));

    final lesson = lightFirstReflection.lesson!;
    final board = firstReflectionBoard;
    expect(traceOptics(board, const []).solves(board), isFalse);
    expect(GameSave(lesson).parValue(ParMeasure.parts), 0);

    final wins = freeOpticalLayouts(board).toList();
    expect(wins, hasLength(1));
    for (final (layout, trace) in wins) {
      final turn = layout.single;
      expect(turn.turned, isFalse);
      expect(trace.segments.any((beam) => beam.fromOptic == turn.id), isTrue);
      expect(GameSave(lesson, layout: layout).parValue(ParMeasure.parts), 1);
      expect(traceOptics(board, [turn.rotate()]).solves(board), isFalse);
    }

    // The ray touches the body outside the shorter reflective face.
    final screen = board.initial.single.at(const FloorPoint(-1.05, -2.07));
    final trace = traceOptics(board, [screen]);
    expect(trace.segments.single.blockingOptic, screen.id);
    expect(GameSave(lesson, layout: [screen]).parValue(ParMeasure.parts), 1);
  });

  for (final size in [const Size(667, 375), const Size(568, 320)]) {
    testWidgets('Light 1.1 solves, saves and replays at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await playFirstReflection(tester, MemoryStore());
    });
  }
}
