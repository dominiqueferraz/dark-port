import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'wire_fixtures.dart';

final radioCoverageLead = lead('feed', 'mast');

GameSave radioWinningSave(EndlessLevel level) {
  final lesson = level.lesson as WiredLesson;
  final positions = {...lesson.board.initialPositions};
  final links = [...lesson.board.initialLinks];
  switch (level.number) {
    case 1:
      positions['mast'] = const SignalPoint(3.5, 2.5);
      links.add(radioCoverageLead);
    case 2 || 3 || 4:
      positions['mast'] = const SignalPoint(4.5, 2.5);
      links.add(radioCoverageLead);
    case 5:
      links
        ..clear()
        ..add(lead('feed12', 'mast'));
    case 6:
      links.add(lead('splitter', 'mastEast', output: 1));
    case 7:
      positions['mastEast'] = const SignalPoint(6.5, 3.5);
      links.add(lead('feedEast', 'mastEast'));
    case 8:
      links
        ..add(lead('feed12', 'mastA'))
        ..add(lead('feed9', 'mastB'));
    default:
      throw ArgumentError.value(level, 'level', 'No Radio reference solve');
  }
  return GameSave(lesson, links: links, positions: positions);
}

TutorialProgress readyForRadio() => EndlessGroup.wire.levels.fold(
  readyForWire(),
  (progress, level) => progress.recordEndless(wireWinningSave(level)),
);
