import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/bits_group.dart';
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
  if ([
    wireSplitRatings,
    wireFanOut,
    wireUnusedShare,
    wireNightLights,
    wireBenchPad,
    wireEitherFeed,
    wireKeepalive,
    wireTestLine,
  ].contains(level)) {
    return wirePowerWin(level);
  }
  final links = switch (level.lesson.id) {
    'wire.patch-lead' => [lead('feed', 'lampTwo')],
    'wire.facing-sockets' => [lead('feedA', 'lampB')],
    'wire.free-the-long-feed' => [
      lead('feedD', 'lampA'),
      lead('feedC', 'lampB'),
    ],
    'wire.overlapping-reach' => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'lampB'),
    ],
    'wire.long-reach' => [lead('feedA', 'relayB'), lead('relayB', 'lampC')],
    'wire.dead-relay' => [
      ...lesson.board.initialLinks,
      lead('feedC', 'relayD'),
    ],
    'wire.relay-chain' => [
      lead('feedA', 'relayB'),
      lead('relayB', 'relayC'),
      lead('relayC', 'lampD'),
    ],
    'wire.feedthrough' => [lead('feedA', 'lampB')],
    'wire.close-but-walled' => [lead('feedB', 'lampC')],
    'wire.two-rooms' => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'relayD'),
      lead('relayD', 'lampB'),
    ],
    'wire.shielded-lead' => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'lampB'),
    ],
    'wire.shield-cap' ||
    'wire.noisy-corridor' ||
    'wire.out-of-line' => [lead('feedA', 'relayB'), lead('relayB', 'lampC')],
    'wire.trunk-line' => [lead('feedA', 'lampB')],
    'wire.mixed-leads' => [
      lead('feedA', 'relayB'),
      lead('relayB', 'relayC'),
      lead('relayC', 'lampD'),
    ],
    'wire.cable-golf' => [
      lead('feedE', 'lampA', output: 1),
      lead('feedE', 'lampB'),
      lead('feedF', 'lampC', output: 1),
      lead('feedF', 'lampD'),
    ],
    'wire.long-corridor' => [
      lead('feedC', 'lampA', output: 1),
      lead('feedC', 'relayD'),
      lead('relayD', 'relayE'),
      lead('relayE', 'lampB'),
    ],
    'wire.borrowed-reach' => [
      lead('feedA', 'emitterB'),
      lead('pickupD', 'lampE'),
    ],
    'wire.two-exits' => [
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
  final moved = switch (level.lesson.id) {
    'wire.patch-lead' => const {'feed': SignalPoint(3.5, 2.5)},
    'wire.overlapping-reach' => const {'feedC': SignalPoint(4, 4)},
    'wire.long-reach' => const {'relayB': SignalPoint(5.5, 2.5)},
    'wire.relay-chain' => const {
      'relayB': SignalPoint(4.5, 1.5),
      'relayC': SignalPoint(7.5, 1.5),
    },
    'wire.two-rooms' => const {'relayD': SignalPoint(5.5, 3.5)},
    'wire.shielded-lead' => const {'feedC': SignalPoint(4.5, 3.5)},
    'wire.shield-cap' => const {'relayB': SignalPoint(4.5, 2.5)},
    'wire.noisy-corridor' => const {'relayB': SignalPoint(5.5, 3.5)},
    'wire.out-of-line' => const {'relayB': SignalPoint(7.5, 2.5)},
    'wire.mixed-leads' => const {
      'relayB': SignalPoint(4.5, 2.5),
      'relayC': SignalPoint(7.5, 3.5),
    },
    'wire.cable-golf' => const {'feedF': SignalPoint(6.5, 2.5)},
    'wire.long-corridor' => const {
      'relayD': SignalPoint(4.5, 1.5),
      'relayE': SignalPoint(9.5, 1.5),
    },
    'wire.borrowed-reach' => const {'mirrorC': SignalPoint(7.5, 4.5)},
    'wire.two-exits' => const {'splitterE': SignalPoint(7.5, 3.5)},
    _ => const <String, SignalPoint>{},
  };
  final types = switch (level.lesson.id) {
    'wire.shielded-lead' => {links[1]: LeadType.shielded},
    'wire.shield-cap' => {links[1]: LeadType.shielded},
    'wire.noisy-corridor' => {
      for (final link in links) link: LeadType.shielded,
    },
    'wire.trunk-line' || 'wire.out-of-line' => {links[0]: LeadType.trunk},
    'wire.mixed-leads' => {
      links[1]: LeadType.shielded,
      links[2]: LeadType.trunk,
    },
    'wire.long-corridor' => {
      links[1]: LeadType.shielded,
      links[2]: LeadType.trunk,
    },
    _ => const <SignalLink, LeadType>{},
  };
  return GameSave(
    lesson,
    links: links,
    leadTypes: types,
    positions: {...lesson.board.initialPositions, ...moved},
    flipped: switch (level.lesson.id) {
      'wire.facing-sockets' => const {},
      'wire.cable-golf' => const {'feedE', 'lampA', 'lampB', 'lampC'},
      _ => null,
    },
  );
}

TutorialProgress readyForWire() => bitsGroup.fold(
  readyForBits(),
  (progress, level) => progress.recordEndless(bitsWinningSave(level)),
);

SignalLink alarmLead(String from, {int input = 0}) =>
    (from: from, to: 'alarmBlocker', output: 0, input: input);

GameSave wirePowerWin(EndlessLevel level, {bool cascade = false}) {
  final lesson = level.lesson as WiredLesson;
  final board = lesson.board;
  final links = switch (lesson.id) {
    'wire.split-ratings' => [...board.initialLinks, lead('two', 'loadB')],
    'wire.four-way-fan-out' => [
      ...board.initialLinks,
      lead('four', 'south', output: 2),
      lead('four', 'west', output: 3),
    ],
    'wire.unused-share' => [
      lead('beacon', 'three'),
      lead('three', 'loadA', output: 1),
      lead('three', 'loadB'),
    ],
    'wire.night-lights' when cascade => [
      lead('beacon', 'first'),
      lead('first', 'loadA', output: 1),
      lead('first', 'second'),
      lead('second', 'loadB'),
      lead('second', 'loadC', output: 1),
    ],
    'wire.night-lights' => [
      lead('beacon', 'three'),
      lead('three', 'loadA', output: 1),
      lead('three', 'loadB'),
      lead('three', 'loadC', output: 2),
    ],
    'wire.keepalive' => [
      ...board.initialLinks.where((link) => link.from != 'pilot'),
      lead('pilot', 'service'),
    ],
    'wire.test-line' => [
      lead('beacon', 'three'),
      lead('three', 'recorder', output: 1),
      lead('three', 'two'),
      lead('two', 'terminal'),
      lead('three', 'four', output: 2),
      lead('four', 'pad'),
      alarmLead('pad', input: 1),
      lead('pilot', 'service'),
    ],
    _ => board.initialLinks,
  };
  final losses = switch (lesson.id) {
    'wire.bench-pad' => const {'pad': 10},
    'wire.either-feed' => const {'feedA': 10, 'feedB': 10},
    'wire.keepalive' || 'wire.test-line' => const {'pad': 0},
    _ => const <String, int>{},
  };
  return GameSave(
    lesson,
    links: links,
    losses: losses,
    positions: level == wireTestLine
        ? {...board.initialPositions, 'two': const SignalPoint(7.5, 2.5)}
        : null,
  );
}
