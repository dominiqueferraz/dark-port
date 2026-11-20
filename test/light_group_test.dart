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
        for (final slot in group.levels) slot.lesson!.id,
    ];
    expect(ids.toSet(), hasLength(ids.length));

    final lesson = lightFirstReflection.lesson!;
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
      expect(GameSave(slot.lesson!).solved, isFalse);
      final arrangements = freeOpticalLayouts(board).toList();
      expect(arrangements, hasLength(wins));
      for (final (layout, trace) in arrangements) {
        expect(trace.receivedPower(0), 1);
        expect(
          GameSave(slot.lesson!, layout: layout).parValue(ParMeasure.parts),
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
        .recordEndless(lightWinningSave(lightAroundTheBaffle));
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
        (aboveParJson['endlessResults'] as Map)[slot.lesson!.id] as Map;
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
    expect(tested.isEndlessUnlocked(lightLongWayRound), isTrue);
  });

  test('the splitter intro needs Back Door and allows skipping the review', () {
    final tested = TutorialProgress.empty
        .recordEndless(lightWinningSave(lightFirstReflection))
        .recordEndless(lightWinningSave(lightAroundTheBaffle));
    final reviewed = tested.recordEndless(lightWinningSave(lightLongWayRound));
    expect(reviewed.isEndlessUnlocked(lightDividedBeam), isFalse);
    final twisted = tested.recordEndless(lightWinningSave(lightBackDoor));
    expect(twisted.isEndlessUnlocked(lightDividedBeam), isTrue);
    expect(twisted.isEndlessComplete(lightLongWayRound), isFalse);
    expect(
      twisted.nextEndlessLevel(EndlessGroup.light, after: lightLongWayRound),
      lightDividedBeam,
    );
    final restored = TutorialProgress.fromJson(twisted.toJson());
    expect(restored.isEndlessUnlocked(lightDividedBeam), isTrue);
  });

  test('the splitter must intercept the laser before the mirror', () {
    final slot = lightDividedBeam;
    final reference = lightWinningSave(slot);
    final board = dividedBeamBoard;
    expect(reference.solved, isTrue);
    expect(GameSave(slot.lesson!).solved, isFalse);

    final arrangements = freeOpticalLayouts(board).toList();
    expect(arrangements, hasLength(6));
    for (final (layout, trace) in arrangements) {
      expect(trace.receivedPower(0), .5);
      expect(trace.receivedPower(1), .5);
      expect(trace.segments.first.toOptic, 'S1');
      expect(
        GameSave(slot.lesson!, layout: layout).parValue(ParMeasure.parts),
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
