import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'wire_fixtures.dart';

final radioCoverageLead = lead('feed', 'mast');

SignalPoint radioWinningPosition(EndlessLevel level) =>
    level == radioAntennaTest
    ? const SignalPoint(3.5, 2.5)
    : const SignalPoint(4.5, 2.5);

GameSave radioWinningSave(EndlessLevel level) {
  final lesson = level.lesson as WiredLesson;
  return GameSave(
    lesson,
    links: [radioCoverageLead],
    positions: {
      ...lesson.board.initialPositions,
      'mast': radioWinningPosition(level),
    },
  );
}

TutorialProgress readyForRadio() => EndlessGroup.wire.levels.fold(
  readyForWire(),
  (progress, level) => progress.recordEndless(wireWinningSave(level)),
);
