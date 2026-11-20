import 'dart:math' as math;

import 'package:dark_port/achievements.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

const _patch = (from: 'feed', to: 'broadcaster', input: 0, output: 0);
const _sparePatch = (from: 'spareFeed', to: 'broadcaster', input: 0, output: 0);
const _edgeWinningMount = SignalPoint(2.5, 1.5);
const _edgeCloserMount = SignalPoint(3.5, 1.5);

SignalLink _lead(String from, String to, [int output = 0]) =>
    (from: from, to: to, output: output, input: 0);

final _balanced = [
  _lead('feed', 'threeWay'),
  _lead('threeWay', 'light2'),
  _lead('threeWay', 'light1', 1),
  _lead('threeWay', 'light3', 2),
];

final _cascade = [
  _lead('feed', 'twoWayA'),
  _lead('twoWayA', 'twoWayB'),
  _lead('twoWayA', 'light1', 1),
  _lead('twoWayB', 'light3'),
  _lead('twoWayB', 'light2', 1),
];

SignalDelivery? _delivery(SignalBoardState state, String target) => state
    .deliveries
    .entries
    .where((entry) => entry.key.to == target)
    .firstOrNull
    ?.value;

Iterable<List<SignalLink>> _wiringArrangements(SignalBoard board) sync* {
  final positions = board.initialPositions;
  final sockets = [
    for (final device in board.devices)
      for (var output = 0; output < device.outputs; output++)
        (from: device.id, output: output),
  ];
  final inputs = board.devices.where((device) => device.hasInput);
  Iterable<List<SignalLink>> search(int index, List<SignalLink> links) sync* {
    if (index == sockets.length) {
      yield links;
      return;
    }
    yield* search(index + 1, links);
    final socket = sockets[index];
    for (final target in inputs) {
      if (links.any((link) => link.to == target.id)) continue;
      final lead = _lead(socket.from, target.id, socket.output);
      if (board.linkIssue(links, lead, positions: positions) == null) {
        yield* search(index + 1, [...links, lead]);
      }
    }
  }

  yield* search(0, []);
}

void main() {
  test('Antenna Test has one winning reference mount', () {
    final board = antennaTestLesson.board;
    const patch = (from: 'feed', to: 'broadcaster', input: 0, output: 0);
    final wins = [
      for (final node in board.placementNodes)
        for (final links in <List<SignalLink>>[
          [],
          [patch],
        ])
          if (SignalBoardState(
            board,
            positions: {
              ...board.initialPositions,
              'broadcaster': node.position,
            },
            links: links,
          ).solved)
            (mount: node.position, links: links),
    ];
    expect(wins.single.mount, const SignalPoint(2.5, 1.5));
    expect(wins.single.links, [patch]);
    expect(board.device('testAntenna')!.inputs, 0);
    expect(
      board.canMove(
        'broadcaster',
        const SignalPoint(3.5, 1.5),
        board.initialPositions,
      ),
      isTrue,
    );
  });

  test('Blind Corner and Fading Signal each have one winning arrangement', () {
    for (final (level, mount, units) in [
      (
        EndlessLevel.blindCorner,
        const SignalPoint(2.5, 2.5),
        60 - 5 * math.sqrt(17),
      ),
      (EndlessLevel.fadingSignal, const SignalPoint(2.5, 1.5), 40),
    ]) {
      final board = (level.lesson! as WiredLesson).board;
      final wins = <SignalBoardState>[];
      for (final node in board.placementNodes) {
        final positions = {
          ...board.initialPositions,
          'broadcaster': node.position,
        };
        expect(board.linkIssue([], _patch, positions: positions), isNull);
        for (final links in [
          <SignalLink>[],
          [_patch],
        ]) {
          final state = SignalBoardState(
            board,
            positions: positions,
            links: links,
          );
          if (state.solved) wins.add(state);
        }
      }
      expect(wins.single.positions['broadcaster'], mount);
      expect(
        _delivery(wins.single, board.goals.single.id)?.strength,
        closeTo(units, .00001),
      );
      expect(level.solutionFor(wins.single), level.solutionIds.single);
    }
  });

  test('Edge of Coverage requires both a reachable feed and its channel', () {
    final level = EndlessLevel.edgeOfCoverage;
    final board = edgeOfCoverageLesson.board;
    final target = board.goals.single;
    final wins = <SignalBoardState>[];
    var legalPatches = 0;
    expect(board.placementNodes, hasLength(6));
    for (final node in board.placementNodes) {
      expect(
        board.canMove('broadcaster', node.position, board.initialPositions),
        isTrue,
      );
      final positions = {
        ...board.initialPositions,
        'broadcaster': node.position,
      };
      final blank = SignalBoardState(board, positions: positions);
      expect(blank.solved, isFalse);
      for (final link in [_patch, _sparePatch]) {
        if (board.linkIssue([], link, positions: positions) == null) {
          legalPatches++;
        }
        // A previously installed cable can stay attached beyond its reach.
        final patched = blank.copyWith(links: [link]);
        if (patched.solved) wins.add(patched);
      }
    }
    expect(legalPatches, 8);
    final winner = wins.single;
    expect(winner.positions['broadcaster'], _edgeWinningMount);
    expect(winner.links, [_patch]);
    expect(_delivery(winner, target.id)?.strength, 40);
    expect(level.solutionFor(winner), level.solutionIds.single);

    final wrongChannel = _delivery(
      winner.copyWith(links: [_sparePatch]),
      target.id,
    );
    expect(wrongChannel?.strength, 40);
    expect(target.read(wrongChannel), SignalReading.wrongChannel);

    final closer = winner.copyWith(
      positions: {...winner.positions, 'broadcaster': _edgeCloserMount},
    );
    expect(board.cableIssue(_patch, closer.positions), LinkIssue.range);
    expect(_delivery(closer, target.id), isNull);
    expect(
      _delivery(closer.copyWith(links: [_sparePatch]), target.id)?.strength,
      45,
    );
    expect(
      _delivery(SignalBoardState(board, links: [_patch]), target.id),
      isNull,
    );
  });

  test('radio distinguishes concrete and attenuation', () {
    final corner = blindCornerLesson.board;
    final target = corner.goals.single;
    final cornerState = SignalBoardState(corner, links: [_patch]);
    final blocked = corner.radioPath(
      corner.device('broadcaster')!,
      target,
      cornerState.positions,
    );
    expect(blocked.distance, math.sqrt(17));
    expect(blocked.inRange, isTrue);
    expect(blocked.blockedAt, const SignalPoint(4.5, 1));
    expect(_delivery(cornerState, target.id), isNull);
    final withoutWall = SignalBoard(
      devices: corner.devices,
      goals: corner.goals,
      size: corner.size,
      height: corner.height,
      placementNodes: corner.placementNodes,
      patchLeadStock: corner.patchLeadStock,
    );
    for (final mount in withoutWall.placementNodes) {
      expect(
        SignalBoardState(
          withoutWall,
          links: [_patch],
          positions: {
            ...withoutWall.initialPositions,
            'broadcaster': mount.position,
          },
        ).solved,
        isTrue,
      );
    }

    final fading = fadingSignalLesson.board;
    final weak = _delivery(
      SignalBoardState(fading, links: [_patch]),
      fading.goals.single.id,
    );
    expect(weak?.strength, 35);
    expect(fading.goals.single.read(weak), SignalReading.weak);
  });

  test('Night Lights keeps both routes with open wiring', () {
    final board = corridorLightsLesson.board;
    final wins = <String, Set<Set<SignalLink>>>{};
    var arrangements = 0;
    var rawWins = 0;
    for (final links in _wiringArrangements(board)) {
      arrangements++;
      final state = SignalBoardState(board, links: links);
      if (!state.solved) continue;
      rawWins++;
      final id = EndlessLevel.corridorLights.solutionFor(state)!;
      final powered = state.deliveries.keys.toSet();
      final causal = wins.putIfAbsent(id, () => {});
      if (!causal.any((links) => setEquals(links, powered))) {
        causal.add(powered);
      }
      expect(
        board.goals.map((goal) => _delivery(state, goal.id)?.strength),
        id == 'balanced' ? [100, 100, 100] : [150, 75, 75],
      );
    }
    expect(arrangements, 2233);
    expect(rawWins, 3);
    expect(wins.keys, unorderedEquals(['balanced', 'cascade']));
    expect(wins['balanced']!.single, unorderedEquals(_balanced));
    expect(wins['cascade']!.single, unorderedEquals(_cascade));
    expect({
      for (final link in [..._balanced, ..._cascade]) ...[link.from, link.to],
    }, board.devices.map((device) => device.id).toSet());
    expect(board.patchLeadStock, _cascade.length);

    final overStock = [
      _lead('feed', 'twoWayA'),
      _lead('twoWayA', 'threeWay'),
      _lead('threeWay', 'twoWayB'),
      _lead('threeWay', 'light1', 1),
      _lead('twoWayB', 'light3'),
    ];
    expect(
      board.linkIssue(
        overStock,
        _lead('twoWayB', 'light2', 1),
        positions: board.initialPositions,
      ),
      LinkIssue.stock,
    );
    final weakBranch = SignalBoardState(
      board,
      links: [
        _lead('feed', 'threeWay'),
        _lead('threeWay', 'twoWayA', 1),
        _lead('twoWayA', 'light1', 1),
      ],
    );
    expect(_delivery(weakBranch, 'light1')?.strength, 50);
    expect(weakBranch.solved, isFalse);
  });

  test(
    'Night Lights stars and its cable record accumulate independently',
    () async {
      final level = EndlessLevel.corridorLights;
      final first = GameSave(corridorLightsLesson, links: _cascade);
      final extra = GameSave(
        corridorLightsLesson,
        links: [..._balanced, _lead('twoWayA', 'twoWayB')],
      );
      final record = GameSave(
        corridorLightsLesson,
        links: _balanced.reversed.toList(),
      );
      final start = TutorialProgress(tutorialStarted: false)
          .recordEndless(first);
      expect(Achievement.firstSignal.isEarned(start), isTrue);
      expect(Achievement.bothRoutes.isEarned(start), isFalse);
      expect(start.resultFor(level)!.stars, {'cascade'});
      expect(start.starsFor(level).map((star) => star.earned), [
        true,
        false,
        true,
      ]);
      expect(start.recordEndless(first), same(start));
      final both = start.recordEndless(extra);
      expect(both.resultFor(level)!.stars, {'cascade', 'balanced'});
      expect(both.resultFor(level)!.fourCableRecord, isFalse);
      expect(Achievement.bothRoutes.isEarned(both), isTrue);
      expect(Achievement.fourCableRecord.isEarned(both), isFalse);
      final earned = both.recordEndless(record);
      expect(earned.resultFor(level)!.fourCableRecord, isTrue);
      expect(
        earned.recordEndless(GameSave(corridorLightsLesson)),
        same(earned),
      );
      final store = MemoryStore();
      await store.write(earned);
      final loaded = (await store.load())!;
      expect(loaded.resultFor(level)!.stars, {'cascade', 'balanced'});
      expect(loaded.starsFor(level).map((star) => star.earned), [
        true,
        true,
        true,
      ]);
      expect(loaded.resultFor(level)!.fourCableRecord, isTrue);
      expect(Achievement.fourCableRecord.isEarned(loaded), isTrue);
      expect(loaded.endlessBoards[corridorLightsLesson.id]!.links, _cascade);
      expect(loaded.recordEndless(record), same(loaded));
    },
  );
}
