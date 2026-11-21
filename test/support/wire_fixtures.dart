import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';

SignalLink lead(String from, String to, {int output = 0}) =>
    (from: from, to: to, output: output, input: 0);

GameSave wireWinningSave(EndlessLevel level) {
  final lesson = level.lesson as WiredLesson;
  final (links, moved) = switch (level) {
    wirePatchLead => (
      [lead('feed', 'lampTwo')],
      {'feed': const SignalPoint(3.5, 2.5)},
    ),
    wireRightSocket => (
      [lead('feedA', 'lampB')],
      const <String, SignalPoint>{},
    ),
    wireSwapTheFeed => (
      [lead('feedD', 'lampA'), lead('feedC', 'lampB')],
      const <String, SignalPoint>{},
    ),
    wireTwoLamps => (
      [lead('feedC', 'lampA', output: 1), lead('feedC', 'lampB')],
      {'feedC': const SignalPoint(4, 4)},
    ),
    wireLongReach => (
      [lead('feedA', 'relayB'), lead('relayB', 'lampC')],
      {'relayB': const SignalPoint(5.5, 2.5)},
    ),
    _ => throw ArgumentError.value(level, 'level', 'Expected a Wire puzzle'),
  };
  return GameSave(
    lesson,
    links: links,
    positions: {...lesson.board.initialPositions, ...moved},
    flipped: level == wireRightSocket ? const {} : null,
  );
}
