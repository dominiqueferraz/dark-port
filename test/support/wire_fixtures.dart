import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'bits_fixtures.dart';

SignalLink lead(String from, String to, {int output = 0}) =>
    (from: from, to: to, output: output, input: 0);

GameSave wireWinningSave(EndlessLevel level) {
  if (level.group != EndlessGroup.wire) {
    throw ArgumentError.value(level, 'level', 'Expected a Wire puzzle');
  }
  if (level.lesson case final OpticalLesson lesson) {
    final optics = lesson.board.initial;
    final first = lead(
      'pickupA',
      level == wireSplitDispatch ? 'lampC' : 'lampB',
    );
    final second = lead('pickupB', 'lampD');
    return GameSave(
      lesson,
      layout: [for (final optic in optics) optic.at(optic.position)],
      opticalData: level == wireLitZero
          ? const OpticalData(source: OpticalBit.zero)
          : null,
      links: level == wireSplitDispatch ? [first, second] : [first],
      leadTypes: level == wireSplitDispatch
          ? {first: LeadType.trunk}
          : const {},
    );
  }
  final lesson = level.lesson as WiredLesson;
  final links = switch (level.number) {
    1 => [lead('feed', 'lampTwo')],
    2 => [lead('feedA', 'lampB')],
    3 => [lead('feedD', 'lampA'), lead('feedC', 'lampB')],
    4 => [lead('feedC', 'lampA', output: 1), lead('feedC', 'lampB')],
    5 => [lead('feedA', 'relayB'), lead('relayB', 'lampC')],
    6 => [...lesson.board.initialLinks, lead('feedC', 'relayD')],
    7 => [
      lead('feedA', 'relayB'),
      lead('relayB', 'relayC'),
      lead('relayC', 'lampD'),
    ],
    8 => [lead('feedA', 'lampB')],
    9 => [lead('feedB', 'lampC')],
    10 => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'relayD'),
      lead('relayD', 'lampB'),
    ],
    11 => [lead('feedC', 'lampA', output: 1), lead('feedC', 'lampB')],
    12 || 13 || 15 => [lead('feedA', 'relayB'), lead('relayB', 'lampC')],
    14 => [lead('feedA', 'lampB')],
    16 => [
      lead('feedA', 'relayB'),
      lead('relayB', 'relayC'),
      lead('relayC', 'lampD'),
    ],
    20 => [
      lead('feedE', 'lampA', output: 1),
      lead('feedE', 'lampB'),
      lead('feedF', 'lampC', output: 1),
      lead('feedF', 'lampD'),
    ],
    21 => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'relayD'),
      lead('relayD', 'relayE'),
      lead('relayE', 'lampB'),
    ],
    22 => [lead('feedA', 'emitterB'), lead('pickupD', 'lampE')],
    23 => [
      lead('feedC', 'emitterD'),
      lead('pickupF', 'lampA'),
      lead('pickupG', 'lampB'),
    ],
    _ => throw ArgumentError.value(
      level,
      'level',
      'Expected an authored Wire puzzle',
    ),
  };
  final moved = switch (level.number) {
    1 => const {'feed': SignalPoint(3.5, 2.5)},
    4 => const {'feedC': SignalPoint(4, 4)},
    5 => const {'relayB': SignalPoint(5.5, 2.5)},
    7 => const {
      'relayB': SignalPoint(4.5, 1.5),
      'relayC': SignalPoint(7.5, 1.5),
    },
    10 => const {'relayD': SignalPoint(5.5, 3.5)},
    11 => const {'feedC': SignalPoint(4.5, 3.5)},
    12 => const {'relayB': SignalPoint(4.5, 2.5)},
    13 => const {'relayB': SignalPoint(5.5, 3.5)},
    15 => const {'relayB': SignalPoint(7.5, 2.5)},
    16 => const {
      'relayB': SignalPoint(4.5, 2.5),
      'relayC': SignalPoint(7.5, 3.5),
    },
    20 => const {'feedF': SignalPoint(6.5, 2.5)},
    21 => const {
      'relayD': SignalPoint(4.5, 1.5),
      'relayE': SignalPoint(9.5, 1.5),
    },
    22 => const {'mirrorC': SignalPoint(7.5, 4.5)},
    23 => const {'splitterE': SignalPoint(7.5, 3.5)},
    _ => const <String, SignalPoint>{},
  };
  final types = switch (level.number) {
    11 => {links[1]: LeadType.shielded},
    12 => {links[1]: LeadType.shielded},
    13 => {for (final link in links) link: LeadType.shielded},
    14 || 15 => {links[0]: LeadType.trunk},
    16 => {links[1]: LeadType.shielded, links[2]: LeadType.trunk},
    21 => {links[1]: LeadType.shielded, links[2]: LeadType.trunk},
    _ => const <SignalLink, LeadType>{},
  };
  return GameSave(
    lesson,
    links: links,
    leadTypes: types,
    positions: {...lesson.board.initialPositions, ...moved},
    flipped: switch (level.number) {
      2 => const {},
      20 => const {'feedE', 'lampA', 'lampB', 'lampC'},
      _ => null,
    },
  );
}

TutorialProgress readyForWire() => TutorialProgress.fromJson(
  readyForBits().toJson()
    ..remove('legacyWireAccess')
    ..remove('wireAccessEarned'),
);
