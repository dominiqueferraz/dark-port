import 'dart:convert';

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/memory_store.dart';
import 'support/wire_fixtures.dart';
import 'support/wire_walkthrough.dart';

void main() {
  for (final level in wireGroup) {
    test(
      '${level.title} starts unsolved and its reference circuit meets par',
      () {
        final start = GameSave(level.lesson);
        final win = wireWinningSave(level);
        final par = level.par!;
        expect(start.solved, isFalse);
        expect(win.solved, isTrue, reason: '${level.title}: ${win.deliveries}');
        expect(win.parValue(par.measure), par.target);

        for (final lead in win.links) {
          expect(
            win.signal!
                .copyWith(
                  links: win.links.where((link) => link != lead).toList(),
                )
                .solved,
            isFalse,
            reason: 'Every reference lead must contribute to a goal.',
          );
        }
        if (level.number <= 5) {
          final wins = wiredArrangements(
            win.wiredBoard!,
            freeGrid: true,
          ).where((state) => state.solved).toList();
          expect(wins, isNotEmpty);
          for (final state in wins) {
            expect(state.links, hasLength(par.target));
            expect(state.links, unorderedEquals(win.links));
            if (level == wireRightSocket) expect(state.flipped, isEmpty);
          }
          if (level == wireTwoLamps) {
            expect(wins.map((state) => state.positions['feedC']).toSet(), {
              const SignalPoint(4, 4),
              const SignalPoint(5, 4),
            });
          }
        }

        for (final save in [start, win]) {
          final restored = GameSave.fromJson(
            jsonDecode(jsonEncode(save.toJson())),
          );
          expect(restored.toJson(), save.toJson());
          expect(restored.solved, save.solved);
        }
      },
    );
  }

  test('Wire pickups require the matched bit and preserve it across edits and reload', () {
    final win = wireWinningSave(wireLitZero);
    final link = win.links.single;
    final wrong = GameSave(wireLitZero.lesson);
    expect(wrong.opticalTrace!.receivedPower(0), 1);
    expect(wrong.opticalTrace!.receivedBit(0), OpticalBit.one);
    expect(wrong.deliveries, isEmpty);
    expect(win.deliveries[link]?.strength, 100);
    final rewired = GameSave.fromSignal(
      win.lesson,
      win.signal!.copyWith(links: []),
      layout: win.layout,
      opticalData: win.opticalData,
    );
    expect(rewired.solved, isFalse);
    expect(rewired.opticalData.source, OpticalBit.zero);
    final restored = GameSave.fromJson(
      jsonDecode(jsonEncode(rewired.toJson())),
    );
    expect(restored.opticalData.source, OpticalBit.zero);
    expect(restored.signal!.sourceStrengths['pickupA'], 100);

    final bridge = wireWinningSave(wireAcrossTheGap);
    final plain = GameSave(bridge.lesson, links: bridge.links);
    expect(plain.opticalTrace!.receivedPower(0), 1);
    expect(plain.opticalTrace!.receivedBit(0), isNull);
    expect(plain.deliveries, isEmpty);
    expect(bridge.deliveries.values.single.strength, 100);

    final split = wireWinningSave(wireSplitDispatch);
    expect(split.deliveries.values.map((delivery) => delivery.strength), [
      50,
      50,
    ]);
    final uninverted = GameSave(
      split.lesson,
      layout: [
        for (final optic in split.layout)
          optic.id == 'I1' ? optic.at(optic.position, inTray: true) : optic,
      ],
      links: split.links,
      leadTypes: split.signal!.leadTypes,
    );
    expect(uninverted.opticalTrace!.receivedPower(1), .5);
    expect(uninverted.opticalTrace!.receivedBit(1), OpticalBit.zero);
    expect(uninverted.deliveries.keys, [lead('pickupA', 'lampC')]);
    expect(uninverted.solved, isFalse);
  });

  test('Wire places every lesson and practice board on one numbered path', () {
    var progress = readyForWire();
    for (final (index, level) in wireGroup.indexed) {
      expect(level.number, index + 1);
      expect(progress.nextEndlessLevel(EndlessGroup.wire), level);
      if (index + 1 < wireGroup.length) {
        expect(progress.isEndlessUnlocked(wireGroup[index + 1]), isFalse);
      }
      progress = progress.recordEndless(wireWinningSave(level));
    }
    expect(progress.nextEndlessLevel(EndlessGroup.wire), isNull);
  });

  test('unused wired outputs keep their share as other leads connect', () {
    final solution = wireWinningSave(wireUnusedShare).signal!;
    final oneLoad = solution.copyWith(links: solution.links.take(2).toList());
    final firstLoad = solution.links[1];
    expect(oneLoad.deliveries[firstLoad]?.strength, 100);
    expect(solution.deliveries[firstLoad]?.strength, 100);
    expect(
      GameSave(wireUnusedShare.lesson).deliveries.values.last.strength,
      150,
    );
  });

  test('Night Lights awards both route stars and only the balanced route meets par', () {
    final progress = wireGroup
        .takeWhile((level) => level != wireNightLights)
        .fold(
          readyForWire(),
          (progress, level) => progress.recordEndless(wireWinningSave(level)),
        );
    final cascade = wirePowerWin(wireNightLights, cascade: true);
    final balanced = wireWinningSave(wireNightLights);
    expect(cascade.solved, isTrue);
    expect(cascade.parValue(ParMeasure.leads), 5);
    expect(balanced.parValue(ParMeasure.leads), 4);
    final first = progress.recordEndless(cascade);
    expect(first.resultFor(wireNightLights)!.stars, {'cascade'});
    expect(first.starsFor(wireNightLights)[1].earned, isFalse);
    final both = TutorialProgress.fromJson(
      first.recordEndless(balanced).toJson(),
    );
    expect(both.resultFor(wireNightLights)!.stars, {'balanced', 'cascade'});
    expect(both.starsFor(wireNightLights).every((star) => star.earned), isTrue);
  });

  test('Bench Pad makes a quiet output observable at full loss', () {
    final start = GameSave(wireBenchPad.lesson).signal!;
    expect(start.deliveries.values.last.strength, 20);
    expect(start.copyWith(losses: {'pad': 10}).solved, isTrue);
    final quiet = start.copyWith(losses: {'pad': 20});
    expect(quiet.deliveries.keys.any((link) => link.to == 'meter'), isFalse);
    expect(quiet.solved, isFalse);
  });

  test('Either Feed checks all three states on the same arrangement', () {
    final solution = wireWinningSave(wireEitherFeed).signal!;
    final goal = solution.board.goals.single;
    Iterable<double> powers(SignalBoardState state) => state.feedChecks.map(
      (check) => state.board.joinedPower(goal, check.deliveries).strength,
    );
    expect(powers(solution), [35, 35, 70]);
    final weakAlone = solution.copyWith(losses: {'feedA': 20, 'feedB': 10});
    expect(powers(weakAlone), [25, 35, 60]);
    expect(weakAlone.board.solves(weakAlone.deliveries), isTrue);
    expect(weakAlone.solved, isFalse);
    expect(solution.copyWith(losses: {'feedA': 10}).solved, isFalse);
  });

  test(
    'Keepalive and Test Line require a safe handoff before restoring Pilot',
    () {
      for (final level in [wireKeepalive, wireTestLine]) {
        final win = wireWinningSave(level).signal!;
        final attached = win.copyWith(
          links: [
            ...win.links.where((link) => link.from != 'pilot'),
            alarmLead('pilot'),
          ],
          losses: const {'pad': 20},
        );
        double strength(SignalBoardState state) =>
            state.board.alarmPower(state.deliveries)!.strength;
        expect(strength(attached), 35);
        final outOfOrder = attached.copyWith(losses: {'pad': 10});
        expect(strength(outOfOrder), 45);
        expect(outOfOrder.alarmFailed, isTrue);
        final steps = [
          {'pilot': 10, 'pad': 20},
          {'pilot': 10, 'pad': 10},
          {'pilot': 20, 'pad': 10},
          {'pilot': 20, 'pad': 0},
        ].map((losses) => attached.copyWith(losses: losses));
        expect(steps.map(strength), [25, 35, 25, 35]);
        expect(steps.every((state) => !state.alarmFailed), isTrue);
        expect(strength(win), 25);
        expect(win.solved, isTrue);
      }
    },
  );

  test(
    'older saves keep opened sheets across the inserted main-path puzzles',
    () {
      final progress = TutorialProgress(
        legacyWireAccess: true,
        endlessBoards: {
          wireTwoRooms.lesson.id: wireWinningSave(wireTwoRooms),
          wireMixedLeads.lesson.id: wireWinningSave(wireMixedLeads),
        },
      );
      final restored = TutorialProgress.fromJson(progress.toJson());
      expect(restored.isEndlessComplete(wireMixedLeads), isTrue);
      expect(
        restored.nextEndlessLevel(EndlessGroup.wire, after: wireMixedLeads),
        wirePatchLead,
      );
      expect(restored.isEndlessUnlocked(wireBorrowedReach), isFalse);
    },
  );

  test('Cable Golf par is the shortest complete circuit on the free grid', () {
    final level = wireCableGolf;
    final win = wireWinningSave(level);
    var longerWin = false;
    for (final state in wiredArrangements(win.wiredBoard!, freeGrid: true)) {
      if (!state.solved) continue;
      final score = GameSave.fromSignal(
        level.lesson,
        state,
      ).parValue(ParMeasure.cable);
      expect(score, greaterThanOrEqualTo(level.par!.target));
      longerWin |= score > level.par!.target;
    }
    expect(longerWin, isTrue);
  });

  test(
    'opening detours and specialty leads use their own routes and reach',
    () {
      final detour = wireWinningSave(wireFeedthrough).signal!;
      expect(
        detour.board.distance(detour.links.single, detour.positions),
        closeTo(5.76, 1e-9),
      );
      final twoWalls = SignalBoard(
        devices: detour.board.devices,
        goals: detour.board.goals,
        size: detour.board.size,
        height: detour.board.height,
        placementNodes: const [],
        radioWalls: const [RadioWall(3, 0, 5), RadioWall(5, 0, 5)],
        feedthroughs: {
          const SignalPoint(3, 1.5): const {LeadType.patch},
          const SignalPoint(5, 3.5): const {LeadType.patch},
        },
      );
      final link = detour.links.single;
      final route = twoWalls.cableRoute(link, detour.positions)!;
      expect(route.length, closeTo(7.76, 1e-9));
      expect(
        route.points,
        containsAllInOrder([
          const SignalPoint(3, 1.5),
          const SignalPoint(5, 3.5),
        ]),
      );
      expect(twoWalls.cableIssue(link, detour.positions), LinkIssue.range);
      final close = wireWinningSave(wireCloseButWalled).signal!;
      expect(
        close.board.cableIssue(lead('feedA', 'lampC'), close.positions),
        LinkIssue.range,
      );
      final shield = wireWinningSave(wireShieldCap).signal!;
      final direct = lead('feedA', 'lampC');
      expect(
        shield.board.cableIssue(direct, shield.positions),
        LinkIssue.interference,
      );
      expect(
        shield.board.cableIssue(
          direct,
          shield.positions,
          type: LeadType.shielded,
        ),
        LinkIssue.range,
      );
      final trunk = GameSave(wireOutOfLine.lesson).signal!;
      expect(
        trunk.board.cableIssue(
          lead('feedA', 'relayB'),
          trunk.positions,
          type: LeadType.trunk,
        ),
        LinkIssue.trunk,
      );
      final mixed = wireWinningSave(wireMixedLeads).signal!;
      expect(mixed.copyWith(leadTypes: const {}).solved, isFalse);
    },
  );

  test('the notebook circuits depend on the Light components', () {
    for (final level in [wireBorrowedReach, wireTwoExits]) {
      final win = wireWinningSave(level).signal!;
      expect(
        win.copyWith(positions: win.board.initialPositions).solved,
        isFalse,
      );
    }
  });

  test('stowing a wired part returns its leads and survives save reload', () {
    final linkBoard = wireWinningSave(wireLongReach).signal!;
    final stowed = linkBoard.copyWith(stowed: {'relayB'});
    expect(stowed.links, isEmpty);
    expect(stowed.deliveries, isEmpty);
    expect(stowed.deployedPositions, isNot(contains('relayB')));
    expect(stowed.solved, isFalse);

    final json = GameSave.fromSignal(wireLongReach.lesson, stowed).toJson();
    final restored = GameSave.fromJson(json).signal!;
    expect(restored.stowed, {'relayB'});
    expect(restored.positions, stowed.positions);
    expect(restored.links, isEmpty);
    expect(
      () => GameSave.fromJson({
        ...json,
        'stowed': ['lampC'],
      }),
      throwsFormatException,
    );
    expect(
      () => GameSave.fromJson({
        ...json,
        'links': [
          {'from': 'feedA', 'to': 'relayB', 'input': 0, 'output': 0},
        ],
      }),
      throwsFormatException,
    );

    final mixed = wireWinningSave(wireBorrowedReach).signal!;
    final withoutMirror = mixed.copyWith(stowed: {'mirrorC'});
    expect(withoutMirror.links, mixed.links);
    expect(withoutMirror.solved, isFalse);
    expect(
      withoutMirror.light!.paths.segments.every(
        (beam) => beam.toOptic != 'mirrorC',
      ),
      isTrue,
    );
  });

  test('existing Wire access survives and saves Leads par', () {
    final fresh = TutorialProgress.empty;
    expect(fresh.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    expect(fresh.nextEndlessLevel(EndlessGroup.wire), isNull);
    expect(fresh.recordEndless(wireWinningSave(wirePatchLead)), same(fresh));

    var progress = readyForWire();
    expect(progress.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
    expect(progress.isEndlessComplete(lightLongWayRound), isTrue);
    expect(progress.isEndlessComplete(lightSealedBay), isTrue);
    final withoutTwist = TutorialProgress(
      endlessBoards: {...progress.endlessBoards}
        ..remove(lightOwnShadow.lesson.id),
    );
    expect(withoutTwist.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    expect(progress.isEndlessUnlocked(wirePatchLead), isTrue);
    expect(progress.isEndlessUnlocked(wireRightSocket), isFalse);
    progress = progress.recordEndless(wireWinningSave(wirePatchLead));
    expect(progress.isEndlessUnlocked(wireRightSocket), isTrue);
    expect(progress.isEndlessUnlocked(wireSwapTheFeed), isFalse);
    progress = progress.recordEndless(wireWinningSave(wireRightSocket));
    expect(progress.isEndlessUnlocked(wireSwapTheFeed), isTrue);
    expect(progress.isEndlessUnlocked(wireLongReach), isFalse);
    progress = progress.recordEndless(wireWinningSave(wireSwapTheFeed));
    expect(progress.isEndlessUnlocked(wireTwoLamps), isTrue);
    expect(progress.isEndlessUnlocked(wireLongReach), isFalse);
    progress = progress.recordEndless(wireWinningSave(wireTwoLamps));
    progress = progress.recordEndless(wireWinningSave(wireLongReach));

    final restored = TutorialProgress.fromJson(
      jsonDecode(jsonEncode(progress.toJson())),
    );
    expect(restored.isEndlessUnlocked(wireTwoLamps), isTrue);
    expect(restored.isEndlessComplete(wireLongReach), isTrue);
    expect(
      restored.nextEndlessLevel(EndlessGroup.wire, after: wireLongReach),
      same(wireDeadRelay),
    );
    for (final locked in [
      wireFeedthrough,
      wireCableGolf,
      wireMixedLeads,
      wireLongCorridor,
      wireBorrowedReach,
      wireTwoExits,
    ]) {
      expect(restored.isEndlessUnlocked(locked), isFalse, reason: locked.title);
    }
    expect(
      restored.starsFor(wireLongReach).every((star) => star.earned),
      isTrue,
    );
    expect(restored.resultFor(wireLongReach)?.bestPar, {ParMeasure.leads: 2});
  });

  test('replacement fixtures preserve progress for compatible sheets', () {
    final progress = wireGroup.fold(readyForWire(), (progress, level) {
      final opened = progress.open(level.lesson).revealHint(level, 2);
      return opened.recordEndless(wireWinningSave(level));
    });
    final oldIds = {
      wireRightSocket.lesson.id: 'wire.right-socket',
      wireSwapTheFeed.lesson.id: 'wire.swap-the-feed',
      wireTwoLamps.lesson.id: 'wire.two-lamps',
    };
    final old =
        jsonDecode(jsonEncode(progress.toJson())) as Map<String, dynamic>;
    final boards = old['endlessBoards'] as List;
    final results = old['endlessResults'] as Map;
    final hints = old['hintLevels'] as Map;
    final opened = old['opened'] as List;
    for (final MapEntry(key: current, value: retired) in oldIds.entries) {
      final row = boards.singleWhere((row) => row['board'] == current) as Map;
      row['board'] = retired;
      results[retired] = results.remove(current);
      hints[retired] = hints.remove(current);
      opened[opened.indexOf(current)] = retired;
    }

    final restored = TutorialProgress.fromJson(old);
    expect(restored.isEndlessComplete(lightOwnShadow), isTrue);
    expect(restored.isEndlessComplete(wirePatchLead), isTrue);
    expect(restored.isEndlessComplete(wireLongReach), isTrue);
    expect(restored.starsFor(wirePatchLead), progress.starsFor(wirePatchLead));
    expect(restored.starsFor(wireLongReach), progress.starsFor(wireLongReach));
    expect(restored.isEndlessUnlocked(wireRightSocket), isTrue);
    for (final level in [wireRightSocket, wireSwapTheFeed, wireTwoLamps]) {
      expect(restored.isEndlessComplete(level), isFalse);
      expect(restored.opened, isNot(contains(level.lesson.id)));
      expect(restored.hintLevels, isNot(contains(level.lesson.id)));
    }
  });

  test('Right Socket needs both jacks mirrored into reach', () {
    final start = GameSave(wireRightSocket.lesson).signal!;
    final cable = lead('feedA', 'lampB');
    for (final flipped in [
      start.flipped,
      {'feedA'},
      {'lampB'},
    ]) {
      expect(
        start.board.cableIssue(cable, start.positions, flipped: flipped),
        LinkIssue.range,
      );
    }
    expect(start.board.distance(cable, start.positions), closeTo(2.76, 1e-9));
  });

  test(
    'Swap the Feed has only one transmitter that can reach the far lamp',
    () {
      final start = GameSave(wireSwapTheFeed.lesson).signal!;
      final board = start.board;
      expect(
        board.cableIssue(lead('feedD', 'lampB'), start.positions),
        LinkIssue.range,
      );
      expect(
        board.linkIssue(
          start.links,
          lead('feedC', 'lampB'),
          positions: start.positions,
        ),
        LinkIssue.occupied,
      );
    },
  );

  test(
    'Long Reach needs two live legs and preserves the original delivery',
    () {
      final win = wireWinningSave(wireLongReach).signal!;
      final start = GameSave(wireLongReach.lesson).signal!;
      final board = win.board;
      final (first, second) = (win.links.first, win.links.last);
      expect(
        board.cableIssue(lead('feedA', 'lampC'), win.positions),
        LinkIssue.range,
      );
      expect(board.cableIssue(first, start.positions), isNull);
      expect(board.cableIssue(second, start.positions), LinkIssue.range);
      expect(win.copyWith(links: [second]).deliveries, isEmpty);
      expect(win.deliveries[first], (
        source: 'feedA',
        channel: 12,
        strength: 30.0,
        hop: 0,
      ));
      expect(win.deliveries[second], (
        source: 'feedA',
        channel: 12,
        strength: 30.0,
        hop: 1,
      ));
    },
  );

  testWidgets('play every Wire puzzle through the Endless register', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(568, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await playWirePath(tester, MemoryStore());
  });
}
