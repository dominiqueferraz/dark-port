import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/light_bridge_boards.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/routing_challenge_boards.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/endless_progress.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/routing_replays.dart';
import 'support/puzzle_panel.dart';

void main() {
  test('parts can snap to free grid positions outside their fixture marks', () {
    final wired = relayShelfBridgeBoard;
    final alternate = wired.gridNodes.firstWhere(
      (node) =>
          !wired.mountsFor('relay').contains(node) &&
          wired.canMove('relay', node.position, wired.initialPositions),
    );
    expect(wired.snapAt(alternate.position), alternate);

    final level = EndlessLevel.routingDiagonal.lesson! as OpticalLesson;
    final optical = level.board;
    final optic = optical.initial.single;
    final offMark = optical.freeSpots.firstWhere(
      (node) =>
          !optical.mounts[optic.id]!.contains(node) &&
          optical.canPlace(optic.at(node.position), optical.initial),
    );
    expect(optical.snapAt(offMark.position), offMark);
    expect(optical.canMove(optic), isTrue);
  });

  testWidgets(
    'lifts, rotates, previews, patches and unlocks the revised openers',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(667, 375);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await playCurrentOpening(tester, MemoryStore());
    },
  );

  testWidgets(
    'Dimmed Release fits a saved assembly through the board controls',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(667, 375);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final level = EndlessLevel.routedDimmedRelease;
      final solved = routingReplays(level).first;
      final store = MemoryStore();
      final progress = completeEndless(level.group.levels.take(27))
          .saveAssembly(solved.assembly!);
      final draft = GameSave(
        solved.lesson,
        positions: solved.positions,
        links: solved.links,
        flipped: solved.flipped,
      );
      await store.write(progress.recordEndless(draft));
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Play'));
      await tap(find.byKey(const ValueKey('endless-group-signalRouting')));
      await tap(find.byTooltip('Dimmed Release · Resume'));
      await showPuzzleInfo(tester);
      final finish = find.byKey(const ValueKey('lesson-advance'));
      expect(find.byTooltip('Finish group'), findsOneWidget);
      expect(tester.widget<IconButton>(finish).onPressed, isNull);
      await tap(find.text('Workbench'));
      await tap(find.byTooltip('Return to puzzle'));
      expect(find.text('Fabrication required'), findsOneWidget);
      await tap(find.text('Insert part'));
      await tap(find.byKey(ValueKey(solved.assembly!)));
      await tap(find.text('Fit to puzzle'));
      expect(find.text('Puzzle solved'), findsOneWidget);
      await dismissPuzzleAnnouncement(tester);
      final saved = (await store.load())!.endlessBoards[solved.lesson.id]!;
      expect(saved.assembly, solved.assembly);
      expect(saved.solved, isTrue);
      expect(tester.widget<IconButton>(finish).onPressed, isNotNull);
      await tap(finish);
      await tap(find.byTooltip('Dimmed Release · Replay'));
      await showPuzzleInfo(tester);
      expect(tester.widget<IconButton>(finish).onPressed, isNull);
      await tap(find.text('Insert part'));
      await tap(find.byKey(ValueKey(solved.assembly!)));
      await tap(find.text('Fit to puzzle'));
      expect(puzzleAnnouncement, findsNothing);
      expect(puzzleResultStamp, findsNothing);
      expect(tester.widget<IconButton>(finish).onPressed, isNull);
    },
  );

  testWidgets(
    'Diagonal Latch offers a starter case on a fresh workshop library',
    (tester) async {
      final store = MemoryStore();
      await unlockEndless(store, EndlessLevel.routingDiagonal);
      await pumpSilentGame(tester, store);
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Play'));
      await tap(find.byKey(const ValueKey('endless-group-signalRouting')));
      await tap(find.byTooltip('Diagonal Latch · Start'));
      await showPuzzleInfo(tester);
      await tap(find.text('Insert part'));
      await tap(find.text('Fit to puzzle'));
      final loaded = (await store.load())!;
      final board =
          loaded.endlessBoards[EndlessLevel.routingDiagonal.lesson!.id]!;
      expect(board.layout.single.blueprint, isNotNull);
      expect(loaded.assemblies, isEmpty);
      expect(board.solved, isFalse);
    },
  );

  test('Endless registers exactly 28 current sheets in solve order', () {
    expect(
      EndlessGroup.signalRouting.levels.map((level) => level.number),
      List.generate(28, (index) => index + 1),
    );
    expect(
      EndlessGroup.signalRouting.levels.first,
      EndlessLevel.cornerMirrorBridge,
    );
  });

  for (final level in EndlessGroup.signalRouting.levels) {
    test(
      'revised ${level.number} ${level.title} has a winning replay and registered stars',
      () {
        final lesson = level.lesson!;
        final startingBoard = GameSave(lesson);
        expect(GameSave.fromJson(startingBoard.toJson()).solved, isFalse);
        final stars = <String>{};
        final progress = TutorialProgress.empty;
        var tested = 0;
        for (final replay in routingReplays(level)) {
          expect(replay.solved, isTrue, reason: '${replay.toJson()}');
          expect(GameSave.fromJson(replay.toJson()).solved, isTrue);
          final earned = progress.recordEndless(replay);
          final restored = TutorialProgress.fromJson(earned.toJson());
          stars.addAll(restored.resultFor(level)?.stars ?? const {});
          tested++;
          if (stars.containsAll(level.solutionIds)) break;
        }
        expect(tested, greaterThan(0));
        expect(stars, unorderedEquals(level.solutionIds));
      },
    );
  }

  test('the bridge is live across wiring, mirror geometry, and coverage', () {
    final level = EndlessLevel.edgeOfCoverageBridge;
    final board = edgeOfCoverageBridgeBoard;
    final upper = SignalBoardState(
      board,
      links: [
        routingLead('feed', 'emitter'),
        routingLead('pickup', 'broadcaster'),
      ],
      flipped: const {'mirrorA', 'mirrorB'},
    );
    expect(
      upper.deliveries[routingLead('pickup', 'broadcaster')]?.strength,
      60,
    );
    expect(upper.solved, isFalse);
    final lower = routingReplays(level).first.signal!;
    expect(lower.solved, isTrue);
    expect(lower.copyWith(flipped: const {'mirrorB'}).solved, isFalse);
    expect(lower.copyWith(links: lower.links.take(1).toList()).solved, isFalse);
    final crossed = lower.copyWith(
      positions: {
        ...lower.positions,
        'pickup': board.initialPositions['pickup']!,
      },
    );
    expect(crossed.solved, isFalse);
    expect(crossed.deliveries[routingLead('pickup', 'broadcaster')], isNull);
  });

  test('Tutorial completion requires its own antenna solve', () {
    final before = TutorialProgress(
      completed: requiredLessons.take(8).map((lesson) => lesson.id).toSet(),
    );
    final restored = TutorialProgress.fromJson(before.toJson());
    expect(restored.tutorialComplete, isFalse);
    expect(restored.isUnlocked(tutorialAntennaTest), isTrue);
    final old = routingReplays(EndlessLevel.antennaTest).first;
    expect(restored.recordEndless(old), same(restored));
    expect(restored.isEndlessUnlocked(EndlessLevel.antennaTest), isFalse);
    expect(
      () => TutorialProgress.fromJson({
        ...restored.toJson(),
        'endlessBoards': [old.toJson()],
      }),
      throwsFormatException,
    );
    final antenna = GameSave.fromSignal(tutorialAntennaTest, old.signal!);
    expect(restored.record(antenna).tutorialComplete, isTrue);
  });

  test(
    'a revised optical pickup removes its wired supply when light is lost',
    () {
      final replay = routingReplays(EndlessLevel.routedService).first;
      final original = GameSave.fromSignal(
        replay.lesson,
        replay.signal!,
        layout: [
          for (final part in replay.layout)
            part.id == 'M1' ? part.at(const FloorPoint(2, 5)) : part,
        ],
      );
      expect(
        replay.deliveries.values.any((delivery) => delivery.strength == 120),
        isTrue,
      );
      expect(original.solved, isFalse);
      expect(original.deliveries, isEmpty);
    },
  );
}

Future<void> playCurrentOpening(WidgetTester tester, GameStore store) async {
  final next = find.byKey(const ValueKey('lesson-advance'));
  VoidCallback? advance() => tester.widget<IconButton>(next).onPressed;
  final surface = find.byKey(const ValueKey('signal-playfield'));
  Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> wire(String from, String to) async {
    for (final id in [from, to]) {
      await tester.tap(part(id));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
    }
  }

  Future<void> move(
    SignalBoard board,
    String id,
    SignalPoint point, {
    String? preview,
  }) async {
    final rect = tester.getRect(surface);
    final target =
        rect.topLeft +
        Offset(
          point.x / board.size * rect.width,
          point.y / board.height * rect.height,
        );
    final gesture = await tester.startGesture(tester.getCenter(part(id)));
    await gesture.moveTo(target);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('signal-placement-marks')),
      findsOneWidget,
    );
    if (preview != null) expect(find.textContaining(preview), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  await tap(find.byKey(const ValueKey('endless-group-signalRouting')));
  expect(find.byTooltip('Edge of Coverage · Locked'), findsOneWidget);
  expect(find.text('Workbench sheets'), findsNothing);
  expect(find.byTooltip('Legacy replays'), findsNothing);
  await tap(find.byTooltip('Corner Mirror · Start'));
  expect(advance(), isNull);
  expect(find.byTooltip('Hint').hitTestable(), findsOneWidget);
  expect(find.byTooltip('Undo').hitTestable(), findsOneWidget);
  final toolbar = find.byKey(const ValueKey('lesson-toolbar'));
  expect(find.descendant(of: toolbar, matching: next), findsOneWidget);
  expect(
    tester.getRect(next).right,
    closeTo(tester.getRect(toolbar).right, .01),
  );
  expect(
    tester.getRect(toolbar).bottom,
    lessThan(tester.getRect(puzzlePanelTabs).top),
  );
  final puzzleTab = find.descendant(
    of: puzzlePanelTabs,
    matching: find.text('Puzzle'),
  );
  final partsTab = find.descendant(
    of: puzzlePanelTabs,
    matching: find.text('Parts'),
  );
  expect(
    tester.getCenter(puzzleTab).dx,
    lessThan(tester.getCenter(partsTab).dx),
  );
  final stock = find.byKey(const ValueKey('cable-inventory'));
  expect(find.byKey(const ValueKey('puzzle-objective')), findsOneWidget);
  expect(stock, findsNothing);
  await showPuzzleParts(tester);
  expect(find.text('REMOTE LOAD'), findsOneWidget);
  expect(find.text('CABLED LIGHT EMITTER'), findsOneWidget);
  expect(find.byTooltip('Hint'), findsNothing);
  final list = find.byKey(const ValueKey('landscape-lesson-readings'));
  expect(stock, findsOneWidget);
  expect(
    tester.getRect(stock).bottom,
    lessThan(tester.getRect(find.byType(Scaffold)).bottom),
  );
  expect(tester.getRect(stock).top, greaterThan(tester.getRect(list).bottom));
  await showPuzzleInfo(tester);
  expect(find.text('CABLED LIGHT EMITTER'), findsNothing);
  expect(find.byTooltip('Hint').hitTestable(), findsOneWidget);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('puzzle-objective')),
      matching: find.text(cornerMirrorBridgeLesson.goal),
    ),
    findsOneWidget,
  );
  expect(find.text(cornerMirrorBridgeLesson.notes.first), findsNothing);
  expect(stock, findsNothing);
  expect(find.byTooltip('Next').hitTestable(), findsOneWidget);
  expect(advance(), isNull);
  await showPuzzleParts(tester);
  expect(find.text('CABLED LIGHT EMITTER'), findsOneWidget);
  await wire('feed', 'emitter');
  final open1 = cornerMirrorBridgeBoard;
  const offMark = SignalPoint(4, 2);
  await move(open1, 'mirror', offMark);
  expect(
    (await store.load())!
        .endlessBoards[cornerMirrorBridgeLesson.id]!
        .positions['mirror'],
    offMark,
  );
  await move(open1, 'mirror', const SignalPoint(4, 1));
  await tap(part('mirror'));
  await wire('pickup', 'load');
  expect(find.text('60 / 60 u'), findsOneWidget);
  expect(find.text('Achievement earned · First Signal'), findsOneWidget);
  await dismissPuzzleAnnouncement(tester);
  expect(find.text('60 / 60 u'), findsOneWidget);
  expect(advance(), isNotNull);
  await tap(find.byTooltip('Undo'));
  expect(puzzleResultStamp, findsNothing);
  expect(advance(), isNull);
  await tap(find.byTooltip('Redo'));
  await dismissPuzzleAnnouncement(tester);
  await tap(next);
  await showPuzzleInfo(tester);
  expect(find.text('EDGE OF COVERAGE'), findsOneWidget);
  expect(advance(), isNull);
  await showPuzzleParts(tester);
  await wire('feed', 'emitter');
  await wire('pickup', 'broadcaster');
  await tap(part('mirrorA'));
  expect(find.byTooltip('Out of coverage'), findsOneWidget);
  final open2 = edgeOfCoverageBridgeBoard;
  await move(open2, 'mirrorA', const SignalPoint(6, 1));
  await move(open2, 'mirrorB', const SignalPoint(6, 5));
  await move(
    open2,
    'pickup',
    const SignalPoint(8.36, 5),
    preview: 'Cable reach 1',
  );
  await move(
    open2,
    'broadcaster',
    const SignalPoint(10.10, 5),
    preview: 'Radio coverage 4',
  );
  await dismissPuzzleAnnouncement(tester);
  expect(find.text('40 / ≥\u00a040 u'), findsOneWidget);
  final saved = (await store.load())!;
  expect(saved.isEndlessComplete(EndlessLevel.edgeOfCoverageBridge), isTrue);
  await tap(find.byTooltip('Back to puzzles'));
  expect(find.byTooltip('Blind Corner · Start'), findsOneWidget);
}
