import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/alarm_replay.dart';
import 'support/assembly_arrangements.dart';
import 'support/board_arrangements.dart';
import 'support/optical_replay.dart';

void main() {
  for (final lesson in lessonsById.values) {
    test('solver finds playable wins for tutorial ${lesson.title}', () {
      final prerequisite = practiceLessons[lesson] ?? lesson;
      final progress = TutorialProgress(
        completed: {
          for (final step in requiredLessons.takeWhile(
            (step) => step != prerequisite,
          ))
            step.id,
          if (prerequisite != lesson) prerequisite.id,
        },
      );
      expect(progress.isUnlocked(lesson), isTrue);
      expect(progress.record(GameSave(lesson)).isComplete(lesson), isFalse);
      var wins = 0;
      for (final win in _winningSaves(lesson)) {
        final recorded = progress.record(win);
        // Every candidate starts with fresh credit, including interchangeable parts.
        if (!recorded.isComplete(lesson)) {
          fail('No completion for ${win.toJson()}');
        }
        final index = requiredLessons.indexOf(lesson);
        if (index >= 0 && index + 1 < requiredLessons.length) {
          expect(recorded.isUnlocked(requiredLessons[index + 1]), isTrue);
        }
        _checkSave(win);
        wins++;
      }
      expect(wins, greaterThan(0));
      if (lesson == opticalInterlock) expect(wins, 4);
    });
  }

  for (final level in EndlessLevel.values) {
    test('solver finds the registered stars for $level', () {
      final lesson = level.lesson;
      if (lesson == null) fail('${level.title} needs a playable fixture');
      final progress = TutorialProgress(tutorialStarted: false);
      final stars = <String>{};
      expect(progress.recordEndless(GameSave(lesson)).resultFor(level), isNull);
      for (final win in _winningSaves(lesson)) {
        final recorded = progress.recordEndless(win);
        final result = recorded.resultFor(level);
        if (result == null) fail('No star for ${win.toJson()}');
        expect(result.stars, hasLength(1));
        expect(recorded.recordEndless(win), same(recorded));
        final restored = TutorialProgress.fromJson(recorded.toJson());
        expect(restored.resultFor(level)?.stars, result.stars);
        expect(restored.endlessBoards[lesson.id]?.solved, isTrue);
        stars.addAll(result.stars);
      }
      expect(stars, unorderedEquals(level.solutionIds));
    });
  }
}

void _checkSave(GameSave save) {
  final restored = GameSave.fromJson(save.toJson());
  if (!restored.solved) fail('Solve lost on reload for ${save.toJson()}');
}

Iterable<GameSave> _winningSaves(TutorialLesson lesson) sync* {
  switch (lesson) {
    case OpticalLesson(:final board, :final wiredBoard):
      final wired = wiredBoard == null
          ? const <SignalBoardState>[]
          : wiredArrangements(wiredBoard)
                .where((state) => state.solved)
                .toList();
      final designs = splitterDesigns().toList();
      bool bothLatches(OpticalTrace trace) =>
          board.alarms.isNotEmpty && trace.lit.containsAll(board.goal);
      var interrupted = 0;
      for (final layout in opticalArrangements(
        board,
        designs: designs,
        interesting: (trace) => trace.solves(board) || bothLatches(trace),
      )) {
        final trace = traceOptics(board, layout);
        if (bothLatches(trace) && trace.interruptsAlarm(board)) {
          final failed = GameSave(lesson, layout: layout);
          expect(failed.solved, isFalse, reason: '${failed.toJson()}');
          interrupted++;
        }
        if (!trace.solves(board)) continue;
        if (opticalReplay(board, layout, spareDesigns: designs) == null) {
          fail(
            'No legal edit order to reach ${GameSave(lesson, layout: layout).toJson()}',
          );
        }
        if (wiredBoard == null) {
          yield GameSave(lesson, layout: layout);
        } else {
          expect(GameSave(lesson, layout: layout).solved, isFalse);
          for (final state in wired) {
            expect(GameSave.fromSignal(lesson, state).solved, isFalse);
            yield GameSave.fromSignal(lesson, state, layout: layout);
          }
        }
      }
      if (lesson == opticalInterlock) expect(interrupted, 4);
    case WiredLesson(:final board):
      final states = board.alarm == null
          ? wiredArrangements(board)
          : _alarmStates(lesson);
      for (final state in states.where((state) => state.solved)) {
        yield GameSave.fromSignal(lesson, state);
      }
    case AssemblyLesson(:final fixture):
      for (final design in smallAssemblies(fixture).where(fixture.solves)) {
        expect(GameSave(lesson, assembly: design).solved, isFalse);
        yield GameSave(lesson, assembly: design, assemblyInstalled: true);
      }
  }
}

Iterable<SignalBoardState> _alarmStates(WiredLesson lesson) sync* {
  final board = lesson.board;
  if (lesson == keepalive) {
    yield* liveWiring(SignalBoardState(board));
    return;
  }
  if (lesson != testLine) fail('Declare a search domain for ${lesson.title}');
  // Test Line has an open grid. Search the specified component
  // pairings across all their jacks and losses at two different placements.
  for (final (positions, flipped) in [
    (
      {
        ...board.initialPositions,
        'fourWay': const SignalPoint(2.5, 4.5),
        'attenuator': const SignalPoint(2.5, 6.5),
      },
      {'attenuator', 'secondAttenuator'},
    ),
    (
      {
        ...board.initialPositions,
        'beacon': const SignalPoint(2.5, .5),
        'twoWay': const SignalPoint(2.5, 1.5),
        'threeWay': const SignalPoint(1.5, 1.5),
        'fourWay': const SignalPoint(1.5, 2.5),
        'terminal': const SignalPoint(.5, 1.5),
        'recorder': const SignalPoint(1.5, .5),
        'service': const SignalPoint(.5, 4.5),
        'pilot': const SignalPoint(.5, 6.5),
        'alarmBlocker': const SignalPoint(1.5, 6.5),
        'attenuator': const SignalPoint(2.5, 5.5),
      },
      <String>{},
    ),
  ]) {
    final staged = stageLiveWiring(
      SignalBoardState(board, positions: positions, flipped: flipped),
    );
    if (staged == null) fail('Test Line cannot stage $positions with $flipped');
    final wins = liveWiring(
      staged,
      connections: const {
        ('beacon', 'threeWay'),
        ('threeWay', 'twoWay'),
        ('threeWay', 'recorder'),
        ('threeWay', 'fourWay'),
        ('twoWay', 'terminal'),
        ('twoWay', 'attenuator'),
        ('fourWay', 'attenuator'),
        ('fourWay', 'secondAttenuator'),
        ('fourWay', 'alarmBlocker'),
        ('attenuator', 'secondAttenuator'),
        ('secondAttenuator', 'attenuator'),
        ('attenuator', 'alarmBlocker'),
        ('secondAttenuator', 'alarmBlocker'),
        ('pilot', 'alarmBlocker'),
        ('pilot', 'service'),
      },
    ).where((state) => state.solved);
    var found = false;
    for (final win in wins) {
      found = true;
      yield win;
    }
    expect(
      found,
      isTrue,
      reason: 'No live handoff at $positions with $flipped',
    );
  }
}
