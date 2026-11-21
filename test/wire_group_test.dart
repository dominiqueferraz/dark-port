import 'dart:convert';

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/light_fixtures.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/signal_cable.dart';
import 'support/wire_fixtures.dart';

TutorialProgress _readyForWire() => lightGroup
    .where(
      (level) =>
          level.parent == null &&
          level != lightLongWayRound &&
          level.role != EndlessRole.capstone,
    )
    .fold(TutorialProgress.empty, (progress, level) {
      return progress.recordEndless(lightWinningSave(level));
    });

void main() {
  for (final level in wireGroup) {
    test(
      '${level.title} starts unsolved and all winning circuits meet par',
      () {
        final start = GameSave(level.lesson);
        final win = wireWinningSave(level);
        final par = level.par!;
        expect(start.solved, isFalse);
        expect(win.solved, isTrue);
        expect(win.parValue(par.measure), par.target);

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

  test('Wire follows Light teaching gates and saves Leads par', () {
    final fresh = TutorialProgress.empty;
    expect(fresh.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    expect(fresh.nextEndlessLevel(EndlessGroup.wire), isNull);
    expect(fresh.recordEndless(wireWinningSave(wirePatchLead)), same(fresh));

    var progress = _readyForWire();
    expect(progress.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
    expect(progress.isEndlessComplete(lightLongWayRound), isFalse);
    expect(progress.isEndlessComplete(lightSealedBay), isFalse);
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
    expect(progress.isEndlessUnlocked(wireLongReach), isTrue);
    progress = progress.recordEndless(wireWinningSave(wireLongReach));

    final restored = TutorialProgress.fromJson(
      jsonDecode(jsonEncode(progress.toJson())),
    );
    expect(restored.isEndlessUnlocked(wireTwoLamps), isTrue);
    expect(restored.isEndlessComplete(wireLongReach), isTrue);
    expect(
      restored.starsFor(wireLongReach).every((star) => star.earned),
      isTrue,
    );
    expect(restored.resultFor(wireLongReach)?.bestPar, {ParMeasure.leads: 2});
  });

  test('replacement fixtures preserve progress for compatible sheets', () {
    final progress = wireGroup.fold(_readyForWire(), (progress, level) {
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

  testWidgets('play the five Wire puzzles through the Endless register', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(568, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    final wire = find.byKey(const ValueKey('endless-group-wire'));
    final guide = find.byKey(const ValueKey('lesson-guide'));
    final field = find.byKey(const ValueKey('signal-playfield'));

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));

    SignalBoardGeometry geometry() =>
        SignalBoardGeometry(playfield().state.board, tester.getSize(field));

    Future<void> tapSocket(
      String id, {
      required bool output,
      int index = 0,
    }) async {
      final state = playfield().state;
      final offset = geometry().socketOffset((
        id: id,
        output: output,
        index: index,
      ), flipped: state.flipped.contains(id));
      await tester.tapAt(
        tester.getTopLeft(field) +
            geometry().project(state.positions[id]!) +
            offset,
      );
      await tester.pumpAndSettle();
    }

    Future<void> wireLead(SignalLink link, {bool confirm = false}) async {
      await tapSocket(link.from, output: true, index: link.output);
      await tapSocket(link.to, output: false);
      if (confirm) {
        expect(playfield().preview, link);
        expect(playfield().state.links, isNot(contains(link)));
        await tapSocket(link.to, output: false);
      }
    }

    Future<void> move(String id, SignalPoint to) async {
      final start = tester.getCenter(find.byKey(ValueKey('signal-device-$id')));
      final end = tester.getTopLeft(field) + geometry().project(to);
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(Offset.lerp(start, end, .5)!);
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(playfield().state.positions[id], to);
    }

    Future<void> flip(String id) async {
      final part = find.byKey(ValueKey('signal-device-$id'));
      await tester.tap(part);
      await tester.pump(kDoubleTapMinTime);
      await tester.tap(part);
      await tester.pumpAndSettle();
    }

    await pumpSilentGame(tester, store);
    await tester.pumpAndSettle();
    await tap(find.text('Play'));
    expect(find.byTooltip('Wire · Locked'), findsOneWidget);
    await tap(wire);
    expect(find.byKey(const ValueKey('endless-2.1')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await store.write(_readyForWire());
    await pumpSilentGame(tester, store);
    await tester.pumpAndSettle();
    await tap(find.text('Play'));
    await tap(wire);
    await tap(find.byKey(const ValueKey('endless-2.1')));
    for (final level in wireGroup) {
      if (level.role == EndlessRole.intro) {
        expect(guide, findsOneWidget);
        await tap(find.text('Start lesson'));
      }
      expect(guide, findsNothing);
      final win = wireWinningSave(level).signal!;
      final start = playfield().state;
      expect(start.board, same(win.board));
      if (level == wirePatchLead) {
        final demo = start.links.single;
        expect(playfield().beyondReach, contains(demo));
        await move('feed', const SignalPoint(2.5, 1.5));
        expect(playfield().beyondReach, isNot(contains(demo)));
        expect(playfield().state.deliveries[demo]?.strength, 100);
        await doubleTapSignalCable(tester, demo);
        expect(playfield().state.links, isEmpty);
        await tap(find.byTooltip('Hint'));
        expect(find.text('Leads · Best — · Par 1'), findsOneWidget);
        await tap(find.byTooltip('Close hint'));
      }
      for (final entry in win.positions.entries) {
        if (entry.value != start.positions[entry.key]) {
          await move(entry.key, entry.value);
        }
      }
      if (level == wireRightSocket) {
        await wireLead(win.links.single);
        expect(playfield().state.links, isEmpty);
        await flip('feedA');
        expect(playfield().state.flipped, {'lampB'});
        await wireLead(win.links.single);
        expect(playfield().state.links, isEmpty);
        await flip('lampB');
        expect(playfield().state.flipped, isEmpty);
      }
      if (level == wireSwapTheFeed) {
        await wireLead(win.links.last);
        expect(playfield().state.links, start.links);
        await wireLead(win.links.first);
        expect(playfield().state.links, [win.links.first]);
        await tap(find.byTooltip('Undo'));
        expect(playfield().state.links, start.links);
        expect(playfield().state.solved, isFalse);
      }
      if (level == wireTwoLamps) {
        await wireLead(lead('feedC', 'lampA'));
        expect(playfield().state.links, isEmpty);
      }
      for (final link in win.links) {
        await wireLead(link, confirm: level == wirePatchLead);
      }
      expect(playfield().state.solved, isTrue);
      expect(playfield().state.links, unorderedEquals(win.links));
      await dismissPuzzleAnnouncement(tester);
      final last = level == wireLongReach;
      await tap(find.byTooltip(last ? 'Finish puzzle' : 'Next'));
    }
    final progress = (await store.load())!;
    for (final level in wireGroup) {
      expect(progress.isEndlessComplete(level), isTrue);
      expect(progress.starsFor(level).every((star) => star.earned), isTrue);
    }
    await tap(find.byKey(const ValueKey('endless-2.5')));
    expect(guide, findsNothing);
    expect(playfield().state.solved, isFalse);
  });
}
