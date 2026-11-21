import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'light_fixtures.dart';

TutorialProgress readyForBits() => lightGroup
    .where(
      (level) =>
          level.parent == null &&
          level != lightLongWayRound &&
          level.role != EndlessRole.capstone,
    )
    .fold(TutorialProgress.empty, (progress, level) {
      return progress.recordEndless(lightWinningSave(level));
    });

GameSave bitsWinningSave(EndlessLevel level) {
  final lesson = level.lesson as OpticalLesson;
  final layout = lesson.board.initial;
  return switch (level.number) {
    1 => GameSave(
      lesson,
      opticalData: (sourceBit: OpticalBit.zero, storedBit: null, sent: false),
    ),
    2 => GameSave(lesson, layout: [layout.single.at(const FloorPoint(7, 6))]),
    3 => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.rotate()],
      opticalData: (sourceBit: null, storedBit: OpticalBit.zero, sent: true),
    ),
    4 => GameSave(
      lesson,
      layout: [
        layout[0].at(const FloorPoint(3, 2)),
        layout[1].at(const FloorPoint(3, 5)),
      ],
    ),
    5 => GameSave(lesson, layout: [layout.single.rotate()]),
    _ => throw ArgumentError.value(level.number),
  };
}
