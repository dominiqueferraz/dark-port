import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/free_grid_search.dart';
import 'support/light_fixtures.dart';
import 'support/light_walkthrough.dart';
import 'support/memory_store.dart';
import 'support/optical_replay.dart';

void main() {
  test('Light 1.1 requires its only mirror and meets Parts par', () {
    final ids = [
      for (final group in EndlessGroup.values)
        for (final slot in group.levels) slot.lesson.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));

    final lesson = lightFirstReflection.lesson;
    final board = firstReflectionBoard;
    expect(traceOptics(board, const []).solves(board), isFalse);
    expect(GameSave(lesson).parValue(ParMeasure.parts), 0);

    final wins = freeOpticalLayouts(board).toList();
    expect(wins, hasLength(1));
    for (final (layout, trace) in wins) {
      final turn = layout.single;
      expect(turn.turned, isFalse);
      expect(trace.segments.any((beam) => beam.fromOptic == turn.id), isTrue);
      expect(GameSave(lesson, layout: layout).parValue(ParMeasure.parts), 1);
      expect(traceOptics(board, [turn.rotate()]).solves(board), isFalse);
    }

    // The ray touches the body outside the shorter reflective face.
    final screen = board.initial.single.at(const FloorPoint(-1.05, -2.07));
    final trace = traceOptics(board, [screen]);
    expect(trace.segments.single.blockingOptic, screen.id);
    expect(GameSave(lesson, layout: [screen]).parValue(ParMeasure.parts), 1);
  });

  for (final (:slot, :wins) in lightMirrorFixtures) {
    test('${slot.title} requires its registered route on the free grid', () {
      final reference = lightWinningSave(slot);
      final board = reference.opticalBoard!;
      expect(reference.solved, isTrue);
      expect(GameSave(slot.lesson).solved, isFalse);
      final arrangements = freeOpticalLayouts(board).toList();
      expect(arrangements, hasLength(wins));
      for (final (layout, trace) in arrangements) {
        expect(trace.receivedPower(0), 1);
        expect(
          GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts),
          slot.par!.target,
        );
        if (slot == lightAroundTheBaffle) {
          expect(trace.segments[1].from.y, lessThan(board.blocks.single.top));
        } else if (slot == lightBackDoor) {
          final arrival = trace.segments.singleWhere(
            (beam) => beam.receiver == 0,
          );
          expect(
            arrival.from.x,
            greaterThan(board.receivers.single.position.x),
          );
        } else {
          final crossing = trace.segments[2];
          final usesServiceGap = crossing.from.y < board.blocks.first.top;
          if (!usesServiceGap) {
            expect(crossing.from.y, greaterThan(board.blocks.first.bottom));
            expect(crossing.from.y, lessThan(board.blocks.last.top));
          }
          expect(
            slot.classifyOpticalSolution!(trace),
            usesServiceGap ? 'service-gap' : isNull,
          );
        }
      }
    });
  }

  test('the baffles and the back of the latch stop the plausible routes', () {
    OpticalTrace route(OpticalLevel board, List<FloorPoint> turns) =>
        traceOptics(board, [
          for (final (index, point) in turns.indexed)
            Optic('M${index + 1}', OpticKind.mirror, point),
        ]);

    final tooHigh = route(aroundTheBaffleBoard, const [
      FloorPoint(2, 4),
      FloorPoint(9, 4),
    ]);
    expect(tooHigh.segments.last.to.x, 5.75);
    expect(tooHigh.lit, isEmpty);

    final wrongSide = route(backDoorBoard, const [
      FloorPoint(5, 2),
      FloorPoint(5, 6),
    ]);
    expect(wrongSide.segments.last.to.x, closeTo(7, .25));
    expect(wrongSide.segments.last.to.y, 6);
    expect(wrongSide.segments.last.blocked, isTrue);
    expect(wrongSide.lit, isEmpty);

    for (final (row, wall) in [(4.0, 4.75), (6.0, 7.75)]) {
      final blocked = route(longWayRoundBoard, [
        const FloorPoint(3, 2),
        FloorPoint(3, row),
        FloorPoint(10, row),
      ]);
      expect(blocked.segments.last.to.x, wall);
      expect(blocked.lit, isEmpty);
    }
  });

  test('Long Way Round awards a bonus for the lower route on replay', () {
    final slot = lightLongWayRound;
    final ordinary = lightWinningSave(slot);
    final lowerRoute = lightServiceGapSave();
    expect(lowerRoute.solved, isTrue);
    expect(
      opticalReplay(lowerRoute.opticalBoard!, lowerRoute.layout),
      isNotNull,
    );
    final ready = TutorialProgress.empty
        .recordEndless(lightWinningSave(lightFirstReflection))
        .recordEndless(lightWinningSave(lightAroundTheBaffle))
        .recordEndless(lightWinningSave(lightBackDoor));
    final firstSolve = ready.recordEndless(lowerRoute);
    expect(firstSolve.starsFor(slot).map((star) => star.earned), [
      true,
      true,
      true,
    ]);
    final regularSolve = ready.recordEndless(ordinary);
    final reloaded = TutorialProgress.fromJson(regularSolve.toJson());
    expect(reloaded.starsFor(slot).map((star) => star.earned), [
      true,
      true,
      false,
    ]);
    // Simulate a saved solve above par. The shipped board requires three parts.
    final aboveParJson = regularSolve.toJson();
    final result =
        (aboveParJson['endlessResults'] as Map)[slot.lesson.id] as Map;
    result['bestPar'] = {'parts': 4};
    final abovePar = TutorialProgress.fromJson(aboveParJson);
    expect(abovePar.starsFor(slot).map((star) => star.earned), [
      true,
      false,
      false,
    ]);
    expect(
      abovePar
          .recordEndless(ordinary)
          .starsFor(slot)
          .map((star) => star.earned),
      [true, true, false],
    );
    final replay = reloaded.recordEndless(lowerRoute);
    final afterReplay = TutorialProgress.fromJson(replay.toJson());
    expect(afterReplay.starsFor(slot).map((star) => star.earned), [
      true,
      true,
      true,
    ]);
    expect(afterReplay.resultFor(slot)!.bestPar, {ParMeasure.parts: 3});
    expect(afterReplay.recordEndless(ordinary), same(afterReplay));
    expect(afterReplay.recordEndless(lowerRoute), same(afterReplay));
  });

  test('the mirror intro opens the test, then the twist and review', () {
    final fresh = TutorialProgress.empty;
    final lockedWin = lightWinningSave(lightBackDoor);
    expect(fresh.recordEndless(lockedWin), same(fresh));
    final intro = fresh.recordEndless(lightWinningSave(lightFirstReflection));
    final restoredIntro = TutorialProgress.fromJson(intro.toJson());
    expect(restoredIntro.isEndlessUnlocked(lightAroundTheBaffle), isTrue);
    expect(intro.isEndlessUnlocked(lightBackDoor), isFalse);
    expect(intro.isEndlessUnlocked(lightLongWayRound), isFalse);
    final tested = intro.recordEndless(lightWinningSave(lightAroundTheBaffle));
    expect(tested.isEndlessUnlocked(lightBackDoor), isTrue);
    expect(tested.isEndlessUnlocked(lightLongWayRound), isFalse);
    final twisted = tested.recordEndless(lightWinningSave(lightBackDoor));
    expect(twisted.isEndlessUnlocked(lightLongWayRound), isTrue);
  });

  test('the splitter intro needs Back Door and allows skipping the review', () {
    final tested = TutorialProgress.empty
        .recordEndless(lightWinningSave(lightFirstReflection))
        .recordEndless(lightWinningSave(lightAroundTheBaffle));
    expect(tested.isEndlessUnlocked(lightStraightAndTurned), isFalse);
    final twisted = tested.recordEndless(lightWinningSave(lightBackDoor));
    expect(twisted.isEndlessUnlocked(lightStraightAndTurned), isTrue);
    expect(twisted.isEndlessComplete(lightLongWayRound), isFalse);
    expect(
      twisted.nextEndlessLevel(EndlessGroup.light, after: lightLongWayRound),
      lightStraightAndTurned,
    );
    final restored = TutorialProgress.fromJson(twisted.toJson());
    expect(restored.isEndlessUnlocked(lightStraightAndTurned), isTrue);
  });

  test('the splitter must intercept the laser before the mirror', () {
    final slot = lightDividedBeam;
    final reference = lightWinningSave(slot);
    final board = dividedBeamBoard;
    expect(reference.solved, isTrue);
    expect(GameSave(slot.lesson).solved, isFalse);

    final arrangements = freeOpticalLayouts(board).toList();
    expect(arrangements, hasLength(6));
    for (final (layout, trace) in arrangements) {
      expect(trace.receivedPower(0), .5);
      expect(trace.receivedPower(1), .5);
      expect(trace.segments.first.toOptic, 'S1');
      expect(
        GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts),
        2,
      );
    }

    final mirrorFirst = traceOptics(board, [
      board.initial.first.at(const FloorPoint(6, 1)).rotate(),
      board.initial.last.at(const FloorPoint(3, 1)),
    ]);
    expect(mirrorFirst.segments.first.toOptic, 'M1');
    expect(mirrorFirst.lit, isEmpty);
    final splitWithoutMirror = traceOptics(board, [reference.layout.first]);
    expect(splitWithoutMirror.receivedPower(0), .5);
    expect(splitWithoutMirror.receivedPower(1), 0);
  });

  final splitterCases = [
    (slot: lightStraightAndTurned, powers: [.5, .5], winsByParts: {1: 1}),
    (slot: lightHalfPower, powers: [.5], winsByParts: {1: 1, 2: 22}),
    (slot: lightQuarterShares, powers: [.5, .25, .25], winsByParts: {2: 2}),
    (slot: lightTwoBranchesTwoBends, powers: [.5, .5], winsByParts: {3: 4}),
  ];

  for (final (:slot, :powers, :winsByParts) in splitterCases) {
    test('${slot.title} has only the registered free-grid wins', () {
      final reference = lightWinningSave(slot);
      final board = reference.opticalBoard!;
      final par = slot.par!.target;
      expect(GameSave(slot.lesson).solved, isFalse);
      expect(reference.solved, isTrue);
      expect(opticalReplay(board, reference.layout), isNotNull);
      expect(reference.parValue(ParMeasure.parts), par);

      final partCounts = <int, int>{};
      for (final (layout, trace) in freeOpticalLayouts(board)) {
        expect(board.goal.map(trace.receivedPower), powers);
        final parts = GameSave(
          slot.lesson,
          layout: layout,
        ).parValue(ParMeasure.parts);
        expect(parts, greaterThanOrEqualTo(par));
        partCounts.update(parts, (count) => count + 1, ifAbsent: () => 1);
        if (slot == lightHalfPower && parts == 1) {
          expect(trace.segments.first.toOptic, 'S1');
        }
        if (slot == lightQuarterShares) {
          expect(
            trace.segments.singleWhere((beam) => beam.receiver == 0).fromOptic,
            trace.segments.first.toOptic,
          );
        }
        if (slot == lightTwoBranchesTwoBends) {
          final baffle = board.blocks.single;
          final upper = trace.segments.singleWhere(
            (beam) => beam.receiver == 0,
          );
          final lower = trace.segments.singleWhere(
            (beam) => beam.receiver == 1,
          );
          expect(upper.from.y, greaterThan(baffle.bottom));
          expect(upper.from.x, lessThan(baffle.left));
          expect(lower.from.y, lessThan(baffle.top));
          expect(lower.from.x, greaterThan(baffle.right));
        }
      }
      expect(partCounts, winsByParts);
    });
  }

  test('a 100 u beam hits the Half Power latch but fails its target', () {
    const board = halfPowerBoard;
    final mirror = board.initial.first;
    final fullPower = traceOptics(board, [mirror]);
    expect(fullPower.lit, {0});
    expect(fullPower.receivedPower(0), 1);
    expect(fullPower.meetsGoal(board, 0), isFalse);

    final splitter = board.initial.last.at(const FloorPoint(6, 4));
    final abovePar = GameSave(
      lightHalfPower.lesson,
      layout: [mirror, splitter],
    );
    expect(abovePar.solved, isTrue);
    expect(abovePar.parValue(ParMeasure.parts), 2);
  });

  test('splitting the wrong half starves the 50 u latch', () {
    final reference = lightWinningSave(lightQuarterShares);
    final layout = [
      reference.layout.first,
      reference.layout.last.at(const FloorPoint(3, 5)),
    ];
    final trace = traceOptics(quarterSharesBoard, layout);
    expect(trace.receivedPower(0), .25);
    expect(trace.receivedPower(1), .5);
    expect(trace.meetsGoal(quarterSharesBoard, 0), isFalse);
    expect(trace.solves(quarterSharesBoard), isFalse);
  });

  test('splitting beside the baffle cuts off the lower branch', () {
    final reference = lightWinningSave(lightTwoBranchesTwoBends);
    final layout = [
      twoBranchesTwoBendsBoard.initial.first,
      ...reference.layout.skip(1),
    ];
    final trace = traceOptics(twoBranchesTwoBendsBoard, layout);
    expect(trace.receivedPower(0), .5);
    expect(trace.receivedPower(1), 0);
    final blocked = trace.segments.singleWhere((beam) => beam.blocked);
    expect(blocked.to, const FloorPoint(5.75, 4));
  });

  test('the splitter ramp teaches one split before a double split', () {
    var progress = TutorialProgress.empty;
    for (final slot in [
      lightFirstReflection,
      lightAroundTheBaffle,
      lightBackDoor,
      lightStraightAndTurned,
    ]) {
      progress = progress.recordEndless(lightWinningSave(slot));
    }
    expect(progress.isEndlessUnlocked(lightDividedBeam), isTrue);
    expect(progress.isEndlessUnlocked(lightHalfPower), isFalse);
    expect(progress.isEndlessUnlocked(lightQuarterShares), isFalse);
    progress = progress.recordEndless(lightWinningSave(lightDividedBeam));
    expect(progress.isEndlessUnlocked(lightHalfPower), isTrue);
    expect(progress.isEndlessUnlocked(lightQuarterShares), isFalse);
    progress = progress.recordEndless(lightWinningSave(lightHalfPower));
    expect(progress.isEndlessUnlocked(lightQuarterShares), isTrue);
    expect(progress.isEndlessUnlocked(lightTwoBranchesTwoBends), isFalse);
    progress = progress.recordEndless(lightWinningSave(lightQuarterShares));
    final restored = TutorialProgress.fromJson(progress.toJson());
    expect(restored.isEndlessUnlocked(lightTwoBranchesTwoBends), isTrue);
  });

  test('Crossing Lanes leaves the beam intersection clear', () {
    final slot = lightCrossingLanes;
    final reference = lightWinningSave(slot);
    const board = crossingLanesBoard;
    final start = traceOptics(board, board.initial);
    expect(start.lit, {0});
    expect(start.crossings.single.point, const FloorPoint(4, 4));
    expect(reference.solved, isTrue);
    expect(opticalReplay(board, reference.layout), isNotNull);

    final (layout, trace) = freeOpticalLayouts(board).single;
    expect(trace.crossings.single.point, const FloorPoint(4, 4));
    expect(board.goal.map(trace.receivedPower), [1, 1]);
    expect(GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts), 1);

    final atCrossing = reference.layout.single.at(const FloorPoint(4, 4));
    final intercepted = traceOptics(board, [atCrossing.rotate()]);
    expect(intercepted.crossings, isEmpty);
    expect(intercepted.lit, isEmpty);
    expect(
      intercepted.segments.where((beam) => beam.toOptic == 'M1'),
      hasLength(2),
    );
  });

  test('Both Faces turns both beams and rejects a swap', () {
    final slot = lightBothFaces;
    final reference = lightWinningSave(slot);
    const board = lightBothFacesBoard;
    expect(GameSave(slot.lesson).solved, isFalse);
    expect(reference.solved, isTrue);
    expect(opticalReplay(board, reference.layout), isNotNull);

    final (layout, trace) = freeOpticalLayouts(board).single;
    final arrivals = trace.segments.where((beam) => beam.receiver != null);
    expect(arrivals.map((beam) => beam.fromOptic), ['M1', 'M1']);
    expect(arrivals.map((beam) => (beam.source, beam.receiver)).toSet(), {
      (0, 0),
      (1, 1),
    });
    expect(GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts), 1);

    final reversed = traceOptics(board, [reference.layout.single.rotate()]);
    expect(reversed.lit, {0, 1});
    expect(board.goal.map(reversed.receivedPower), [.5, 1]);
    expect(reversed.solves(board), isFalse);
  });

  test('One Mirror, One Splitter needs both 50 u arrivals at Latch E', () {
    final slot = lightOneMirrorOneSplitter;
    final reference = lightWinningSave(slot);
    const board = oneMirrorOneSplitterBoard;
    expect(GameSave(slot.lesson).solved, isFalse);
    expect(reference.solved, isTrue);
    expect(opticalReplay(board, reference.layout), isNotNull);

    final (layout, trace) = freeOpticalLayouts(board).single;
    expect(board.goal.map(trace.receivedPower), [1, .5]);
    final arrivals = trace.segments.where((beam) => beam.receiver == 0);
    expect(
      arrivals.map((beam) => (beam.source, beam.strength, beam.to.y)).toSet(),
      {(0, .5, 4), (1, .5, 3.5)},
    );
    expect(GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts), 2);
    for (final optic in layout) {
      final incoming = trace.segments.singleWhere(
        (beam) => beam.toOptic == optic.id,
      );
      expect(incoming.to, optic.position);
    }
    final [splitter, mirror] = reference.layout;
    final missingMirror = traceOptics(board, [splitter]);
    expect(board.goal.map(missingMirror.receivedPower), [.5, .5]);
    final missingSplitter = traceOptics(board, [mirror]);
    expect(board.goal.map(missingSplitter.receivedPower), [.5, 1]);
    final fullPower = traceOptics(board, [mirror.at(splitter.position)]);
    expect(board.goal.map(fullPower.receivedPower), [1, 0]);
    expect(fullPower.solves(board), isFalse);
  });

  test(
    'centering the splitter preserves previous wins and unfinished saves',
    () {
      final slot = lightOneMirrorOneSplitter;
      final lesson = slot.lesson;
      final reference = lightWinningSave(slot);
      final [splitter, mirror] = reference.layout;
      final alternate = GameSave(
        lesson,
        layout: [splitter.at(const FloorPoint(3.5, 4.5)), mirror],
      );
      expect(alternate.solved, isFalse);
      final result = (
        revision: slot.fixtureRevision,
        stars: <String>{},
        bestPar: {ParMeasure.parts: 2},
      );
      final oldWin = TutorialProgress(
        endlessBoards: {lesson.id: alternate},
        endlessResults: {lesson.id: result},
      ).toJson();
      final loadedWin = TutorialProgress.fromJson(oldWin);
      expect(loadedWin.isEndlessComplete(slot), isTrue);
      expect(
        loadedWin.endlessBoards[lesson.id]!.layout.first.position,
        splitter.position,
      );
      expect(loadedWin.starsFor(slot).map((star) => star.earned), [true, true]);

      for (final draft in [
        alternate,
        GameSave(
          lesson,
          layout: [
            splitter.at(const FloorPoint(2.5, .5)),
            mirror.at(const FloorPoint(3, 7)),
          ],
        ),
      ]) {
        final oldDraft = TutorialProgress(endlessBoards: {lesson.id: draft})
            .toJson();
        final loadedDraft = TutorialProgress.fromJson(oldDraft);
        expect(loadedDraft.isEndlessComplete(slot), isFalse);
        expect(
          loadedDraft.endlessBoards[lesson.id]!.layout.map(
            (optic) => optic.position,
          ),
          draft.layout.map((optic) => optic.position),
        );
      }
    },
  );

  test(
    'Two Beams opens after Splitters and the intro opens both follow-ups',
    () {
      var progress = TutorialProgress.empty;
      for (final slot in [
        lightFirstReflection,
        lightAroundTheBaffle,
        lightBackDoor,
        lightStraightAndTurned,
        lightDividedBeam,
        lightHalfPower,
      ]) {
        progress = progress.recordEndless(lightWinningSave(slot));
      }
      expect(progress.isEndlessUnlocked(lightCrossingLanes), isFalse);
      progress = progress.recordEndless(lightWinningSave(lightQuarterShares));
      expect(progress.isEndlessComplete(lightTwoBranchesTwoBends), isFalse);
      expect(progress.isEndlessUnlocked(lightCrossingLanes), isTrue);
      expect(progress.isEndlessUnlocked(lightBothFaces), isFalse);
      expect(progress.isEndlessUnlocked(lightOneMirrorOneSplitter), isFalse);
      expect(
        progress.recordEndless(lightWinningSave(lightBothFaces)),
        same(progress),
      );

      final crossed = progress.recordEndless(
        lightWinningSave(lightCrossingLanes),
      );
      final restored = TutorialProgress.fromJson(crossed.toJson());
      expect(restored.isEndlessUnlocked(lightBothFaces), isTrue);
      expect(restored.isEndlessUnlocked(lightOneMirrorOneSplitter), isFalse);
      final twisted = restored.recordEndless(lightWinningSave(lightBothFaces));
      expect(twisted.isEndlessUnlocked(lightOneMirrorOneSplitter), isTrue);
      expect(
        restored.nextEndlessLevel(
          EndlessGroup.light,
          after: lightCrossingLanes,
        ),
        lightBothFaces,
      );
    },
  );

  final alarmFixtures = [
    (slot: lightInterlock, powers: [.5, .25, .25], wins: 4),
    (slot: lightHoldTheLine, powers: [.5, 1.0], wins: 2),
    (slot: lightAlarmWatch, powers: [.25, 1.0, .25], wins: 8),
  ];

  for (final (:slot, :powers, :wins) in alarmFixtures) {
    test('${slot.title} has a live replay for every winning layout', () {
      final reference = lightWinningSave(slot);
      final board = reference.opticalBoard!;
      final start = traceOptics(board, board.initial);
      expect(start.receivedPower(0), 1);
      expect(start.solves(board), isFalse);
      expect(reference.solved, isTrue);
      expect(opticalReplay(board, reference.layout), isNotNull);
      final solutions = freeOpticalLayouts(board).toList();
      expect(solutions, hasLength(wins));
      for (final (layout, trace) in solutions) {
        expect(
          board.receivers.indexed.map((entry) => trace.receivedPower(entry.$1)),
          powers,
        );
        expect(
          GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts),
          slot.par!.target,
        );
        final replay = opticalReplay(board, layout);
        expect(replay, isNotNull);
        for (final step in replay!) {
          expect(traceOptics(board, step).interruptsAlarm(board), isFalse);
        }
      }
    });
  }

  test(
    'Hold the Line needs the new alarm feed before diverting the old one',
    () {
      const board = holdTheLineBoard;
      final [latchTurn, alarmTurn] = lightWinningSave(lightHoldTheLine).layout;
      final divertFirst = traceOptics(board, [latchTurn, board.initial.last]);
      expect(divertFirst.receivedPower(1), 1);
      expect(divertFirst.interruptsAlarm(board), isTrue);
      final wrongDiagonal = traceOptics(board, [
        board.initial.first,
        alarmTurn.rotate(),
      ]);
      expect(wrongDiagonal.interruptsAlarm(board), isTrue);
      final takeover = traceOptics(board, [board.initial.first, alarmTurn]);
      expect(
        takeover.segments.singleWhere((beam) => beam.receiver == 0).source,
        1,
      );
      expect(takeover.receivedPower(0), .5);
    },
  );

  test(
    'Alarm Watch needs the branch, then the handoff, then the diversion',
    () {
      const board = alarmWatchBoard;
      final start = traceOptics(board, board.initial);
      expect(start.receivedPower(2), .5);
      expect(start.meetsGoal(board, 2), isFalse);
      final [splitter, latchTurn, alarmTurn] = lightWinningSave(lightAlarmWatch)
          .layout;
      final cutBeforeSplit = traceOptics(board, [
        ...board.initial.take(2),
        alarmTurn,
      ]);
      expect(cutBeforeSplit.interruptsAlarm(board), isTrue);
      final cutBeforeHandoff = traceOptics(board, [
        splitter,
        latchTurn,
        board.initial.last,
      ]);
      expect(cutBeforeHandoff.lit, {1, 2});
      expect(cutBeforeHandoff.interruptsAlarm(board), isTrue);
      final staged = traceOptics(board, [splitter, ...board.initial.skip(1)]);
      expect(staged.receivedPower(0), 1);
      expect(staged.receivedPower(2), .25);
      final takeover = traceOptics(board, [
        splitter,
        board.initial[1],
        alarmTurn,
      ]);
      expect(takeover.receivedPower(0), .25);
      expect(
        takeover.segments.singleWhere((beam) => beam.receiver == 0).source,
        1,
      );
    },
  );

  test(
    'the Two Beams twist opens Alarms and the interlock opens its follow-ups',
    () {
      final beforeTwist = lightGroup
          .take(10)
          .fold(
            TutorialProgress.empty,
            (progress, slot) => progress.recordEndless(lightWinningSave(slot)),
          );
      expect(beforeTwist.isEndlessUnlocked(lightInterlock), isFalse);
      final beforeIntro = beforeTwist.recordEndless(
        lightWinningSave(lightBothFaces),
      );
      expect(beforeIntro.isEndlessComplete(lightOneMirrorOneSplitter), isFalse);
      expect(beforeIntro.isEndlessUnlocked(lightInterlock), isTrue);
      expect(beforeIntro.isEndlessUnlocked(lightHoldTheLine), isFalse);
      expect(beforeIntro.isEndlessUnlocked(lightAlarmWatch), isFalse);

      final afterIntro = beforeIntro.recordEndless(
        lightWinningSave(lightInterlock),
      );
      final restored = TutorialProgress.fromJson(afterIntro.toJson());
      expect(restored.isEndlessUnlocked(lightHoldTheLine), isTrue);
      expect(restored.isEndlessUnlocked(lightAlarmWatch), isFalse);
      final twisted = restored.recordEndless(
        lightWinningSave(lightHoldTheLine),
      );
      expect(twisted.isEndlessUnlocked(lightAlarmWatch), isTrue);
      expect(
        restored.nextEndlessLevel(EndlessGroup.light, after: lightInterlock),
        lightHoldTheLine,
      );
    },
  );

  final guardFixtures = [
    (slot: lightKeepItDark, wins: 22),
    (slot: lightOwnShadow, wins: 24),
    (slot: lightSealedBay, wins: 6),
  ];
  for (final (:slot, :wins) in guardFixtures) {
    test('${slot.title} has only the registered free-grid guard routes', () {
      final reference = lightWinningSave(slot);
      final board = reference.opticalBoard!;
      final start = traceOptics(board, board.initial);
      expect(start.solves(board), isFalse);
      expect(reference.solved, isTrue);
      expect(opticalReplay(board, reference.layout), isNotNull);
      final solutions = freeOpticalLayouts(board).toList();
      expect(solutions, hasLength(wins));
      for (final (layout, trace) in solutions) {
        expect(trace.receivedPower(board.dark.single), 0);
        expect(
          GameSave(slot.lesson, layout: layout).parValue(ParMeasure.parts),
          slot.par!.target,
        );
        if (slot == lightOwnShadow) {
          final stopped = trace.segments.singleWhere(
            (beam) => beam.source == 1,
          );
          expect(stopped.blocked, isTrue);
          expect(stopped.blockingOptic, isNotNull);
          expect(stopped.toOptic, isNull);
        }
        if (slot == lightSealedBay) {
          expect(trace.receivedPower(0), .25);
          expect(
            trace.segments.singleWhere((beam) => beam.receiver == 0).source,
            1,
          );
          expect(opticalReplay(board, layout), isNotNull);
        }
      }
    });
  }

  test('the guard can block completion even when both latches meet target', () {
    const board = keepItDarkBoard;
    final initial = traceOptics(board, board.initial);
    expect(
      board.goal.every((index) => initial.meetsGoal(board, index)),
      isTrue,
    );
    expect(initial.receivedPower(2), .5);
    expect(initial.interruptsAlarm(board), isFalse);
    final cleared = traceOptics(board, [
      board.initial.first,
      board.initial.last.rotate(),
    ]);
    expect(cleared.solves(board), isTrue);
  });

  test('Own Shadow leaves only the housing within reach of the guard beam', () {
    const board = ownShadowBoard;
    final [latchTurn, screen] = lightWinningSave(lightOwnShadow).layout;
    final unshielded = traceOptics(board, [latchTurn]);
    expect(unshielded.lit, {0, 1});
    expect(
      board.canPlace(screen.at(const FloorPoint(8.5, 3.5)), [latchTurn]),
      isFalse,
    );
    expect(
      traceOptics(board, [latchTurn, screen.rotate()]).solves(board),
      isTrue,
    );
  });

  test('Sealed Bay rejects both a live guard and an early alarm cut', () {
    const board = lightSealedBayBoard;
    final [branch, handoff, turn] = lightWinningSave(lightSealedBay).layout;
    final guardLane = traceOptics(board, [
      branch.at(const FloorPoint(9, 4)),
      handoff.at(const FloorPoint(3, 4)),
      turn,
    ]);
    expect(guardLane.receivedPower(3), .25);
    expect(
      board.goal.every((index) => guardLane.meetsGoal(board, index)),
      isTrue,
    );
    expect(guardLane.interruptsAlarm(board), isFalse);
    expect(guardLane.solves(board), isFalse);

    final cut = traceOptics(board, [...board.initial.take(2), turn]);
    expect(cut.interruptsAlarm(board), isTrue);
  });

  test(
    'Sealed Bay needs every intro and twist and allows two unfinished boards',
    () {
      TutorialProgress reachGuards({bool skipThirdReview = false}) {
        final skipped = {
          lightLongWayRound,
          lightOneMirrorOneSplitter,
          if (skipThirdReview) lightAlarmWatch,
        };
        return lightGroup
            .takeWhile((slot) => slot != lightOwnShadow)
            .where((slot) => !skipped.contains(slot))
            .fold(
              TutorialProgress.empty,
              (progress, slot) =>
                  progress.recordEndless(lightWinningSave(slot)),
            );
      }

      final exact = reachGuards();
      expect(exact.isEndlessUnlocked(lightOwnShadow), isTrue);
      expect(exact.isEndlessUnlocked(lightSealedBay), isFalse);
      final ready = exact.recordEndless(lightWinningSave(lightOwnShadow));
      expect(ready.isEndlessUnlocked(lightSealedBay), isTrue);
      expect(
        ready.nextEndlessLevel(EndlessGroup.light, after: lightOwnShadow),
        lightSealedBay,
      );
      final missingPractice = reachGuards(skipThirdReview: true)
          .recordEndless(lightWinningSave(lightOwnShadow));
      expect(missingPractice.isEndlessUnlocked(lightSealedBay), isFalse);
      expect(
        missingPractice.recordEndless(lightWinningSave(lightSealedBay)),
        same(missingPractice),
      );
      final completed = ready.recordEndless(lightWinningSave(lightSealedBay));
      final restored = TutorialProgress.fromJson(completed.toJson());
      expect(restored.starsFor(lightSealedBay).map((star) => star.earned), [
        true,
        true,
      ]);
    },
  );

  test('side sheets open from their parent and save at par', () {
    final main = lightGroup.where((slot) => slot.parent == null);
    for (final slot in lightGroup.where((slot) => slot.parent != null)) {
      final parent = slot.parent!;
      final before = main
          .takeWhile((level) => level != parent)
          .fold(
            TutorialProgress.empty,
            (progress, level) =>
                progress.recordEndless(lightWinningSave(level)),
          );
      final solution = lightWinningSave(slot);
      final board = solution.opticalBoard!;
      expect(before.isEndlessUnlocked(slot), isFalse);
      expect(before.recordEndless(solution), same(before));
      expect(GameSave(slot.lesson).solved, isFalse);
      expect(solution.solved, isTrue);
      expect(opticalReplay(board, solution.layout), isNotNull);
      expect(solution.parValue(ParMeasure.parts), slot.par!.target);

      final unlocked = before.recordEndless(lightWinningSave(parent));
      expect(unlocked.isEndlessUnlocked(slot), isTrue);
      final restored = TutorialProgress.fromJson(
        unlocked.recordEndless(solution).toJson(),
      );
      expect(restored.isEndlessComplete(slot), isTrue);
      expect(restored.starsFor(slot).every((star) => star.earned), isTrue);
    }
  });

  for (final size in [const Size(667, 375), const Size(568, 320)]) {
    testWidgets('Light 1.1 solves, saves and replays at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await playFirstReflection(tester, MemoryStore());
    });

    testWidgets('the Light path plays and saves at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await playLightPath(tester, MemoryStore());
    });
  }
}
