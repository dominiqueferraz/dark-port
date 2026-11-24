import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/solution_stars.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'light_fixtures.dart';
import 'optical_replay.dart';
import 'pump_silent_game.dart';
import 'puzzle_announcement.dart';

Future<void> playFirstReflection(WidgetTester tester, GameStore store) async {
  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await _checkControlsReference(tester);
  expect(await tester.runAsync(store.load), isNull);
  await _openFirstReflection(tester);

  final guide = find.byKey(const ValueKey('lesson-guide'));
  final lesson = lightFirstReflection.lesson;
  expect(guide, findsOneWidget);
  expect(find.text(lesson.notes.first), findsOneWidget);
  expect(find.text(lesson.hints.last), findsNothing);
  await tap(find.text('Start lesson'));
  expect(guide, findsNothing);

  final starButton = find.byKey(const ValueKey('puzzle-solution-stars'));
  final boardStars = find.descendant(
    of: starButton,
    matching: find.byType(SolutionStarIcon),
  );
  expect(
    tester.widgetList<SolutionStarIcon>(boardStars).map((star) => star.earned),
    [false],
  );
  await tap(starButton);
  expect(find.text('Parts · Best — · Par 1'), findsNothing);
  expect(find.text('Completion'), findsOneWidget);
  expect(find.text(EndlessLevel.completionStarCondition), findsOneWidget);
  expect(find.text('Par'), findsNothing);
  expect(find.text(EndlessLevel.parStarCondition), findsNothing);
  for (final hint in lesson.hints) {
    expect(find.text(hint), findsNothing);
  }
  final opened = await tester.runAsync(store.load);
  expect(opened?.hintLevels[lesson.id], isNull);
  await tap(find.text('Show hint'));
  expect(find.text(lesson.hints.first), findsOneWidget);
  await tap(find.text('Next hint'));
  expect(find.text(lesson.hints[1]), findsOneWidget);
  await tap(find.byTooltip('Close hint'));

  final deck = find.byKey(const ValueKey('optical-deck'));
  OpticalDeck board() => tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  Offset at(FloorPoint point) =>
      tester.getTopLeft(deck) + board().geometry.project(point);

  final tray = find.byKey(const ValueKey('parts-tray'));
  final stored = find.byKey(ValueKey('tray-part-${board().layout.single.id}'));
  expect(tray, findsOneWidget);
  expect(stored, findsOneWidget);
  expect(board().layout.single.inTray, isTrue);

  const turn = FloorPoint(1.05, -2.37);
  Future<void> placeMirror() async {
    final start = tester.getCenter(stored);
    final drag = await tester.startGesture(start);
    await drag.moveTo(Offset.lerp(start, at(turn), .5)!);
    await drag.moveTo(at(turn));
    await drag.up();
    await tester.pumpAndSettle();
  }

  await placeMirror();
  expect(stored, findsNothing);
  await tap(find.byTooltip('Reset room'));
  expect(stored, findsOneWidget);
  expect(board().layout.single.inTray, isTrue);
  await placeMirror();
  expect(board().layout.single.position.distanceTo(turn), lessThan(1e-8));
  expect(board().opened, isFalse);

  await tester.pumpWidget(const SizedBox.shrink());
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await _openFirstReflection(tester);
  expect(guide, findsNothing);
  expect(board().layout.single.position.distanceTo(turn), lessThan(1e-8));
  await tap(starButton);
  expect(find.text(lesson.hints[1]), findsNothing);
  await tap(find.text('Show hint'));
  expect(find.text(lesson.hints[1]), findsOneWidget);
  await tap(find.text('Next hint'));
  expect(find.text(lesson.hints.last), findsOneWidget);
  await tap(find.byTooltip('Close hint'));
  await tester.tapAt(at(turn));
  await tester.pumpAndSettle();

  expect(board().opened, isTrue);
  expect(
    find.descendant(
      of: puzzleAnnouncement,
      matching: find.text(EndlessLevel.completionStarCondition),
    ),
    findsOneWidget,
  );
  await dismissPuzzleAnnouncement(tester);
  expect(
    tester.widgetList<SolutionStarIcon>(boardStars).map((star) => star.earned),
    [true],
  );
  await tap(starButton);
  expect(find.text('Parts · Best 1 · Par 1'), findsNothing);
  await tap(find.byTooltip('Close hint'));

  final saved = (await tester.runAsync(store.load))!;
  expect(saved.isEndlessComplete(lightFirstReflection), isTrue);
  expect(saved.starsFor(lightFirstReflection).map((star) => star.earned), [
    true,
  ]);
  expect(saved.resultFor(lightFirstReflection), isNull);
  expect(saved.hintLevels[lesson.id], 3);
  await tap(find.byTooltip('Back to puzzles'));
  expect(find.text('APPROVED'), findsOneWidget);
  final pathStars = find.descendant(
    of: find.byKey(const ValueKey('endless-1.1')),
    matching: find.byType(SolutionStarIcon),
  );
  expect(
    tester.widgetList<SolutionStarIcon>(pathStars).map((star) => star.earned),
    [true],
  );
  await tap(find.byKey(const ValueKey('endless-1.1')));
  expect(guide, findsNothing);
  expect(board().opened, isFalse);
  expect(board().layout.single.inTray, isTrue);
}

Future<void> playLightPath(WidgetTester tester, GameStore store) async {
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final deck = find.byKey(const ValueKey('optical-deck'));
  OpticalDeck displayedBoard() =>
      tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  Offset at(FloorPoint point) =>
      tester.getTopLeft(deck) + displayedBoard().geometry.project(point);

  Future<void> edit(Optic before, Optic after) async {
    final from = before.inTray
        ? tester.getCenter(find.byKey(ValueKey('tray-part-${before.id}')))
        : at(before.position);
    if (before.inTray != after.inTray ||
        before.position.distanceTo(after.position) > 1e-8) {
      final destination = after.inTray
          ? tester.getCenter(find.byKey(const ValueKey('parts-tray')))
          : at(after.position);
      final gesture = await tester.startGesture(from);
      await gesture.moveTo(from + const Offset(0, 35));
      await gesture.moveTo(destination);
      await gesture.up();
    } else {
      await tester.tapAt(from);
    }
    await tester.pumpAndSettle();
  }

  Future<void> playSolution(GameSave save) async {
    final board = save.opticalBoard!;
    var replay = opticalReplay(
      board,
      save.layout,
      start: displayedBoard().layout,
    );
    if (replay == null) {
      // A live alarm can require a part to be turned clear of the beam first.
      for (final (index, target) in save.layout.indexed) {
        final optic = displayedBoard().layout[index];
        if (optic.inTray && optic.turned != target.turned) {
          await edit(optic, optic.at(optic.position));
        }
      }
      replay = opticalReplay(
        board,
        save.layout,
        start: displayedBoard().layout,
      );
    }
    expect(replay, isNotNull, reason: save.lesson.title);
    for (final target in replay!.skip(1)) {
      final current = displayedBoard().layout;
      final (before, after) =
          Iterable.generate(
            current.length,
            (index) => (current[index], target[index]),
          ).singleWhere(
            (pair) =>
                pair.$1.inTray != pair.$2.inTray ||
                pair.$1.position.distanceTo(pair.$2.position) > 1e-8 ||
                pair.$1.turned != pair.$2.turned,
          );
      await edit(before, after);
      expect(displayedBoard().trace.interruptsAlarm(board), isFalse);
    }
    expect(displayedBoard().opened, isTrue, reason: save.lesson.title);
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await _checkControlsReference(tester);
  await _openFirstReflection(tester);

  final main = lightGroup;
  for (final (index, slot) in main.indexed) {
    final save = lightWinningSave(slot);
    final board = save.opticalBoard!;
    final guide = find.byKey(const ValueKey('lesson-guide'));
    if (slot.role == EndlessRole.intro) {
      expect(guide, findsOneWidget, reason: slot.title);
      expect(
        find.descendant(
          of: guide,
          matching: find.text(slot.lesson.notes.first),
        ),
        findsOneWidget,
      );
      await tap(find.text('Start lesson'));
    }
    expect(guide, findsNothing);
    expect(displayedBoard().geometry.level, same(board));
    expect(displayedBoard().layout.every((optic) => optic.inTray), isTrue);

    if (slot == lightHalfPower) {
      expect(displayedBoard().opened, isFalse);
      final mirror = displayedBoard().layout.first;
      await edit(mirror, mirror.at(mirror.position));
      await tap(find.text('State'));
      expect(find.text('100 / 50 u'), findsOneWidget);
      await tap(find.text('Puzzle'));
    }

    if (slot == lightInterlock) {
      final mirror = displayedBoard().layout.last;
      await edit(mirror, mirror.at(const FloorPoint(-3.15, .78)));
      expect(displayedBoard().trace.interruptsAlarm(board), isTrue);
      await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
      expect(
        puzzleFailureWithMessage('Alarm line interrupted.'),
        findsOneWidget,
      );
      expect(
        (await tester.runAsync(store.load))!.isEndlessComplete(slot),
        isFalse,
      );
      await tap(find.byTooltip('Undo'));
      expect(displayedBoard().trace.lit, {0});
    }

    if (slot == lightKeepItDark) {
      expect(displayedBoard().opened, isFalse);
      await tap(find.text('State'));
      expect(find.byTooltip('Guard lit'), findsNothing);
      await tap(find.text('Puzzle'));
      final splitter = displayedBoard().layout.last;
      await edit(splitter, splitter.at(splitter.position));
      await tap(find.text('State'));
      expect(find.text('50 / 0 u'), findsOneWidget);
      expect(find.byTooltip('Guard lit'), findsOneWidget);
      expect(find.text('A lit guard blocks completion.'), findsOneWidget);
      await tap(find.text('Puzzle'));
    }

    await playSolution(save);
    if (slot == lightAroundTheBaffle) {
      expect(
        find.descendant(
          of: puzzleAnnouncement,
          matching: find.text(EndlessLevel.completionStarCondition),
        ),
        findsOneWidget,
      );
      expect(find.text(EndlessLevel.parStarCondition), findsNothing);
    }
    await dismissPuzzleAnnouncement(tester);
    if (slot == lightAroundTheBaffle) {
      final stars = find.descendant(
        of: find.byKey(const ValueKey('puzzle-solution-stars')),
        matching: find.byType(SolutionStarIcon),
      );
      expect(
        tester.widgetList<SolutionStarIcon>(stars).map((star) => star.earned),
        [true],
      );
      await tap(find.byTooltip('Hint'));
      expect(find.text('Completion'), findsOneWidget);
      expect(find.text(EndlessLevel.parStarCondition), findsNothing);
      await tap(find.byTooltip('Close hint'));
    }
    if (slot == lightOneMirrorOneSplitter) {
      await tap(find.text('State'));
      expect(find.text('LATCH E'), findsOneWidget);
      expect(find.text('LATCH F'), findsOneWidget);
      expect(find.text('100 / 100 u'), findsOneWidget);
      expect(find.text('50 / 50 u'), findsOneWidget);
      await tap(find.text('Puzzle'));
    }
    await tap(
      find.byTooltip(index == main.length - 1 ? 'Finish group' : 'Next'),
    );
  }

  final review = find.byKey(const ValueKey('endless-1.4'));
  await tester.ensureVisible(review);
  await tap(review);
  await playSolution(lightServiceGapSave());
  final completionCondition = find.descendant(
    of: puzzleAnnouncement,
    matching: find.text(EndlessLevel.completionStarCondition),
  );
  final bonusCondition = find.descendant(
    of: puzzleAnnouncement,
    matching: find.text(lightLongWayRound.bonusStarConditions.values.single),
  );
  expect(completionCondition, findsNothing);
  expect(bonusCondition, findsOneWidget);
  await dismissPuzzleAnnouncement(tester);

  final starButton = find.byKey(const ValueKey('puzzle-solution-stars'));
  final boardStars = find.descendant(
    of: starButton,
    matching: find.byType(SolutionStarIcon),
  );
  expect(
    tester.widgetList<SolutionStarIcon>(boardStars).map((star) => star.earned),
    [true, true],
  );
  await tap(find.byTooltip('Hint'));
  expect(find.text('Completion'), findsOneWidget);
  expect(find.text('Par'), findsNothing);
  expect(find.text('Bonus route'), findsOneWidget);
  expect(find.text(EndlessLevel.completionStarCondition), findsOneWidget);
  expect(find.text(EndlessLevel.parStarCondition), findsNothing);
  expect(
    find.text(lightLongWayRound.bonusStarConditions.values.single),
    findsOneWidget,
  );
  final firstDescription = tester.getTopLeft(
    find.text(EndlessLevel.completionStarCondition),
  );
  for (final (label, description) in [
    ('Completion', EndlessLevel.completionStarCondition),
    ('Bonus route', lightLongWayRound.bonusStarConditions.values.single),
  ]) {
    final start = tester.getTopLeft(find.text(description));
    expect(start.dx, closeTo(firstDescription.dx, .01));
    expect(start.dy, closeTo(tester.getTopLeft(find.text(label)).dy, .01));
  }
  final firstHint = find.text(lightLongWayRound.lesson.hints.first);
  expect(firstHint, findsNothing);
  await tap(find.text('Show hint'));
  expect(firstHint, findsOneWidget);
  await tap(find.byTooltip('Close hint'));

  await tap(find.byTooltip('Back to puzzles'));
  final saved = (await tester.runAsync(store.load))!;
  expect(
    saved.starsFor(lightLongWayRound).every((star) => star.earned),
    isTrue,
  );
  for (final slot in lightGroup) {
    expect(saved.starsFor(slot).first.earned, isTrue);
    expect(saved.isEndlessComplete(slot), isTrue, reason: slot.title);
    expect(
      saved.resultFor(slot)?.bestPar[ParMeasure.parts],
      slot.parChallenge?.target,
    );
  }
}

Future<void> _checkControlsReference(WidgetTester tester) async {
  expect(find.text('Tutorial'), findsNothing);
  await tester.tap(find.text('How to play'));
  await tester.pumpAndSettle();
  expect(find.byKey(const PageStorageKey('controls')), findsOneWidget);
  expect(find.text('Placement'), findsOneWidget);
  expect(find.text('Practice puzzles'), findsNothing);
  expect(find.text('1.1 First Reflection'), findsNothing);
  await tester.tap(find.text('Close'));
  await tester.pumpAndSettle();
}

Future<void> _openFirstReflection(WidgetTester tester) async {
  await tester.tap(find.text('Play'));
  await tester.pumpAndSettle();
  expect(
    find.byKey(const ValueKey('endless-group-signalRouting')),
    findsNothing,
  );
  await tester.tap(find.byKey(const ValueKey('endless-group-light')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('endless-1.1')));
  await tester.pumpAndSettle();
}
