import 'dart:math' as math;

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/endless_progress.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';

SignalLink _link(String from, String to, [int output = 0]) =>
    (from: from, to: to, output: output, input: 0);

double? _power(SignalBoardState state, String target) => state
    .deliveries
    .entries
    .where((entry) => entry.key.to == target)
    .firstOrNull
    ?.value
    .strength;

void main() {
  test(
    'exhausts all authored mounts, sockets, stock and diagonals on 1.6–1.10',
    () {
      for (final (level, readings) in [
        (EndlessLevel.relayShelf, [40]),
        (
          EndlessLevel.twoMasts,
          [60 - 5 * math.sqrt(10), 60 - 5 * math.sqrt(17)],
        ),
        (EndlessLevel.quietSector, [60 - 5 * math.sqrt(17), 50, null]),
      ]) {
        final lesson = level.lesson! as WiredLesson;
        final wins = wiredArrangements(lesson.board)
            .where((state) => state.solved);
        expect(wins, isNotEmpty, reason: level.title);
        for (final win in wins) {
          expect(
            lesson.board.goals.map((goal) => _power(win, goal.id)),
            readings,
          );
          expect(level.solutionFor(win), level.solutionIds.single);
        }
      }
      for (final (level, count, readings) in [
        (EndlessLevel.cornerMirror, 4, [100]),
        (EndlessLevel.splitAroundTheBaffle, 8, [50, 50]),
      ]) {
        final lesson = level.lesson! as OpticalLesson;
        final states = opticalArrangements(lesson.board).toList();
        expect(states, hasLength(count));
        final win = states
            .map((layout) => GameSave(lesson, layout: layout))
            .where((board) => board.solved)
            .single;
        final trace = traceOptics(lesson.board, win.layout);
        expect(
          lesson.board.goal.map((i) => trace.receivedPower(i) * 100),
          readings,
        );
      }
    },
  );

  test('Relay Shelf separates reach, stock, interference and relay power', () {
    final board = relayShelfLesson.board;
    final direct = _link('feed', 'broadcaster');
    final first = _link('feed', 'relay');
    final second = _link('relay', 'broadcaster');
    final positions = {
      ...board.initialPositions,
      'relay': const SignalPoint(3, 2.12),
      'broadcaster': const SignalPoint(6.37, .75),
    };
    expect(board.distance(direct, positions), 5);
    expect(board.distance(first, positions), closeTo(3, 1e-9));
    expect(board.distance(second, positions), closeTo(4, 1e-9));
    expect(board.cableIssue(direct, positions), LinkIssue.range);
    expect(board.cableIssue(second, positions), LinkIssue.interference);
    expect(
      board.cableIssue(second, positions, type: LeadType.shielded),
      isNull,
    );
    expect(board.leadReach('feed', LeadType.shielded), 4);
    expect(
      board.linkIssue(
        [first],
        second,
        positions: positions,
        type: LeadType.shielded,
        leadTypes: {first: LeadType.shielded},
      ),
      LinkIssue.stock,
    );
    final state = SignalBoardState(
      board,
      links: [first, second],
      positions: positions,
      leadTypes: {second: LeadType.shielded},
    );
    expect(_power(state, 'relay'), 60);
    expect(_power(state, 'broadcaster'), 60);
    expect(state.deliveries[second]?.source, 'feed');
    expect(state.deliveries[second]?.channel, 12);
    expect(_power(state.copyWith(links: [second]), 'broadcaster'), isNull);
    final alternate = {...positions, 'relay': const SignalPoint(2, 2.12)};
    expect(board.distance(second, alternate), closeTo(5, 1e-9));
    expect(
      board.cableIssue(second, alternate, type: LeadType.shielded),
      LinkIssue.range,
    );
    final dropped = state.copyWith(positions: alternate);
    expect(dropped.solved, isFalse);
    expect(dropped.leadType(second), LeadType.shielded);
    expect(dropped.links, contains(second));
    final far = state.copyWith(
      positions: {...positions, 'broadcaster': const SignalPoint(5.37, .75)},
    );
    expect(_power(far, 'serviceAntenna'), 35);
    expect(far.solved, isFalse);
  });

  test('Two Masts isolates trunk geometry and the wall feedthrough', () {
    final board = twoMastsLesson.board;
    final feed = _link('feed', 'splitter');
    final remote = _link('splitter', 'remoteMast');
    final local = _link('splitter', 'localMast', 1);
    final positions = {
      ...board.initialPositions,
      'localMast': const SignalPoint(3.5, 1.5),
    };
    expect(board.distance(remote, positions), closeTo(6, 1e-9));
    expect(board.cableIssue(remote, positions, type: LeadType.trunk), isNull);
    expect(board.cableIssue(remote, positions), LinkIssue.feedthrough);
    expect(
      board.cableIssue(local, positions, type: LeadType.trunk),
      LinkIssue.trunk,
    );
    final closed = SignalBoard(
      devices: board.devices,
      goals: board.goals,
      size: board.size,
      height: board.height,
      placementNodes: board.placementNodes,
      radioWalls: board.radioWalls,
      patchLeadStock: 2,
      trunkLeadStock: 1,
    );
    expect(
      closed.cableIssue(remote, positions, type: LeadType.trunk),
      LinkIssue.feedthrough,
    );
    SignalBoardState feedMasts(
      SignalBoard board,
      List<SignalLink> links,
      Map<String, SignalPoint> positions,
    ) => SignalBoardState(
      board,
      links: links,
      positions: positions,
      leadTypes: {remote: LeadType.trunk},
    );
    final noFeedthrough = feedMasts(closed, [feed, local, remote], positions);
    expect(_power(noFeedthrough, 'localAntenna'), 60 - 5 * math.sqrt(10));
    expect(_power(noFeedthrough, 'remoteAntenna'), isNull);
    expect(
      _power(
        feedMasts(board, [feed, local, remote], board.initialPositions),
        'localAntenna',
      ),
      60 - 5 * math.sqrt(20),
    );
    expect(feedMasts(board, [feed, local], positions).solved, isFalse);
    expect(feedMasts(board, [feed, remote], positions).solved, isFalse);
  });

  test('Quiet Sector distinguishes a screened antenna from a live protected channel', () {
    final board = quietSectorLesson.board;
    final link = _link('feed', 'broadcaster');
    SignalBoardState at(SignalPoint point) => SignalBoardState(
      board,
      links: [link],
      positions: {...board.initialPositions, 'broadcaster': point},
    );
    final close = at(const SignalPoint(1.5, .5));
    expect(board.goals.map((goal) => _power(close, goal.id)), [
      40,
      60 - 5 * math.sqrt(5),
      60 - 5 * math.sqrt(17),
    ]);
    expect(close.solved, isFalse);
    final screened = at(const SignalPoint(1.5, 1.5));
    final mast = board.device('broadcaster')!;
    final guard = board.device('protected')!;
    expect(
      board.radioPath(mast, guard, screened.positions).blockedAt,
      isNotNull,
    );
    expect(board.radioPath(mast, guard, screened.positions).inRange, isTrue);
    expect(screened.solved, isTrue);
    final third = at(const SignalPoint(4.5, 2.5));
    expect(
      board.radioPath(mast, board.goals.first, third.positions).blockedAt,
      isNotNull,
    );
    expect(_power(third, 'westAntenna'), 60 - 5 * math.sqrt(2));
    expect(_power(third, 'northAntenna'), isNull);
    expect(third.solved, isFalse);

    final withLeak = {...screened.deliveries};
    const guardHop = (
      from: 'broadcaster',
      to: 'protected',
      input: 0,
      output: SignalBoard.radioOutput,
    );
    withLeak[guardHop] = (source: 'feed', channel: 12, strength: 1, hop: 1);
    expect(board.solves(withLeak), isFalse);
    withLeak[guardHop] = (source: 'feed', channel: 12, strength: 0, hop: 1);
    expect(board.solves(withLeak), isTrue);
    withLeak[guardHop] = (source: 'feed', channel: 9, strength: 35, hop: 1);
    expect(board.solves(withLeak), isTrue);
  });

  test('optical layouts isolate the baffle and directed sensor inputs', () {
    OpticalLevel copy(
      OpticalLevel board, {
      List<math.Rectangle<double>>? blocks,
      List<OpticalReceiver>? receivers,
    }) => OpticalLevel(
      title: board.title,
      laser: board.laser,
      laserFoot: board.laserFoot,
      direction: board.direction,
      receivers: receivers ?? board.receivers,
      goal: board.goal,
      initial: board.initial,
      floor: board.floor,
      mounts: board.mounts,
      blocks: blocks ?? board.blocks,
    );

    final corner = cornerMirrorLesson.board;
    expect(
      traceOptics(corner, corner.initial).segments.last.to.y,
      closeTo(-.48, 1e-9),
    );
    expect(
      traceOptics(corner, [corner.initial.single.rotate()]).solves(corner),
      isFalse,
    );
    final open = copy(corner, blocks: []);
    expect(
      opticalArrangements(open)
          .where((layout) => traceOptics(open, layout).solves(open)),
      hasLength(1),
    );

    final split = splitAroundBaffleLesson.board;
    final winning = opticalArrangements(split)
        .singleWhere((layout) => traceOptics(split, layout).solves(split));
    expect(traceOptics(split, [winning.last]).receivedPower(0), 1);
    expect(traceOptics(split, [winning.last]).solves(split), isFalse);
    expect(traceOptics(split, [winning.first]).receivedPower(0), .5);
    expect(traceOptics(split, [winning.first]).receivedPower(1), 0);
    for (final (i, sensor) in split.receivers.indexed) {
      final reversed = copy(
        split,
        receivers: [
          for (final (j, receiver) in split.receivers.indexed)
            if (i != j)
              receiver
            else
              OpticalReceiver(
                sensor.label,
                sensor.position,
                BeamDirection.west,
                requiredPower: 50,
              ),
        ],
      );
      expect(traceOptics(reversed, winning).receivedPower(i), 0);
      expect(traceOptics(reversed, winning).receivedPower(1 - i), .5);
      expect(traceOptics(reversed, winning).solves(reversed), isFalse);
    }
  });

  testWidgets(
    'the Parts guide remembers opened boards without exposing unvisited parts',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(667, 375);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = MemoryStore();
      final lessonGuide = find.byKey(const ValueKey('lesson-guide'));

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> open(int number) async {
        await tap(find.text('Play'));
        await tap(find.byKey(const ValueKey('endless-group-signalRouting')));
        await tap(find.byKey(ValueKey('endless-1.$number')));
        expect(lessonGuide, findsNothing);
        await tap(find.byTooltip('Parts guide'));
      }

      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();
      await open(1);
      expect(find.text('This puzzle'), findsOneWidget);
      expect(find.text('Cabled light emitter'), findsOneWidget);
      expect(find.text('Optical'), findsOneWidget);
      expect(find.text('Radio'), findsNothing);
      await tap(find.text('Cables'));
      expect(find.text('Patch lead'), findsOneWidget);
      expect(find.text('Shielded lead'), findsNothing);
      final visited = (await store.load())!;
      expect(visited.opened, {cornerMirrorBridgeLesson.id});
      expect(visited.endlessBoards, isEmpty);
      expect(visited.tutorialStarted, isFalse);

      await unlockEndless(store, EndlessLevel.blindCornerBridge);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();
      await open(3);
      await tap(find.text('Radio'));
      final concrete = find.text('Concrete wall');
      await tester.scrollUntilVisible(
        concrete,
        80,
        scrollable: find.descendant(
          of: find.byKey(const PageStorageKey('radio')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(concrete, findsOneWidget);
      expect(find.text('Relay'), findsNothing);
      expect(find.text('2-way splitter'), findsNothing);
      expect(find.text('Trunk lead'), findsNothing);
      expect(find.text('Broadcaster'), findsOneWidget);
      expect(find.text('Concrete wall'), findsOneWidget);
      await tap(find.text('Cables'));
      expect(find.text('Patch lead'), findsOneWidget);
      expect(find.text('Shielded lead'), findsNothing);
      await tap(find.text('Controls'));
      expect(find.text('Placement'), findsOneWidget);
      expect(find.text('Wiring'), findsOneWidget);

      await tap(find.text('Close'));
      await tap(find.byTooltip('Back to puzzles'));
      await tap(find.byTooltip('Back to Endless groups'));
      await tap(find.byTooltip('Return to title'));
      await tap(find.text('Tutorial'));
      await tap(find.byKey(ValueKey('lesson-${firstReflection.id}')));
      expect(lessonGuide, findsOneWidget);
      await tap(find.text('Start lesson'));
      await tap(find.byTooltip('Parts guide'));
      expect(find.text('Mirror'), findsOneWidget);
      expect(find.text('Relay'), findsNothing);
      await tap(find.text('Radio'));
      expect(find.text('Broadcaster'), findsOneWidget);
    },
  );
}
