import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/alarm_replay.dart';
import 'support/assembly_arrangements.dart';
import 'support/board_arrangements.dart';
import 'support/memory_store.dart';
import 'support/optical_replay.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/signal_cable.dart';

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

  for (final (lesson, size, scale) in [
    (keepalive, const Size(667, 375), 1.0),
    (testLine, const Size(667, 375), 1.0),
    (keepalive, const Size(568, 320), 1.5),
  ]) {
    testWidgets(
      'plays a solver-found handoff for ${lesson.title} at ${size.width.toInt()} wide and ${(scale * 100).toInt()}% text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final route = _alarmWins(lesson, adjustPads: true).first.replay;
        expect(route.last.losses, containsPair('attenuator', 0));
        expect(route.last.losses, containsPair('secondAttenuator', 0));
        final store = MemoryStore();
        await store.write(
          TutorialProgress(
            completed: {
              for (final step in requiredLessons.takeWhile(
                (step) => step != lesson,
              ))
                step.id,
            },
            opened: {lesson.id},
            boards: {lesson.id: GameSave.fromSignal(lesson, route.first)},
          ),
        );
        await pumpSilentGame(tester, store);
        await tester.pumpAndSettle();
        final tutorial = find.text('Tutorial');
        await tester.ensureVisible(tutorial);
        await tester.pumpAndSettle();
        await tester.tap(tutorial);
        await tester.pumpAndSettle();
        final row = find.byKey(ValueKey('lesson-${lesson.id}'));
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        for (var index = 1; index < route.length; index++) {
          final before = route[index - 1];
          final after = route[index];
          final newLink = after.links
              .where((link) => !before.links.contains(link))
              .singleOrNull;
          final removed = before.links.where(
            (link) => !after.links.contains(link),
          );
          final String action;
          if (newLink != null) {
            action = 'connect $newLink';
            await _tapJack(
              tester,
              before,
              newLink.from,
              SignalBoard.outputPort(
                newLink.output,
                flipped: before.flipped.contains(newLink.from),
              ),
            );
            await _tapJack(
              tester,
              before,
              newLink.to,
              SignalBoard.inputPort(
                newLink.input,
                flipped: before.flipped.contains(newLink.to),
              ),
            );
          } else if (removed.isNotEmpty) {
            action = 'disconnect ${removed.single}';
            await doubleTapSignalCable(tester, removed.single);
          } else {
            final device = lesson.board.devices.singleWhere(
              (device) =>
                  lesson.board.lossFor(device, before.losses) !=
                  lesson.board.lossFor(device, after.losses),
            );
            final loss = lesson.board.lossFor(device, after.losses);
            action = 'set ${device.id} loss to $loss';
            await tester.longPress(
              find.byKey(ValueKey('signal-device-${device.id}')),
            );
            await tester.pumpAndSettle();
            final options = find.byType(PopupMenuItem<int>);
            expect(options, findsNWidgets(device.lossOptions.length));
            final menu = tester
                .getRect(options.first)
                .expandToInclude(tester.getRect(options.last))
                .inflate(2);
            if (scale == 1.0) expect(menu.height, lessThanOrEqualTo(100));
            for (final part in lesson.board.devices) {
              final bounds = tester.getRect(
                find.byKey(ValueKey('signal-device-${part.id}')),
              );
              expect(
                menu.overlaps(bounds),
                isFalse,
                reason: '$action covers ${part.id}',
              );
            }
            final adjustment = find
                .byKey(ValueKey('signal-loss-$loss'))
                .hitTestable();
            expect(adjustment, findsOneWidget, reason: action);
            await tester.tap(adjustment);
            await tester.pumpAndSettle();
          }
          final saved = (await store.load())!.boards[lesson.id]!;
          expect(saved.alarmFailed, isFalse, reason: action);
          expect(saved.links, unorderedEquals(after.links), reason: action);
          expect(saved.losses, after.losses, reason: action);
          expect(saved.deliveries, after.deliveries, reason: action);
        }
        final restored = (await store.load())!;
        expect(restored.isComplete(lesson), isTrue);
        expect(restored.boards[lesson.id]!.solved, isTrue);
        await dismissPuzzleAnnouncement(tester);
      },
    );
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

Future<void> _tapJack(
  WidgetTester tester,
  SignalBoardState state,
  String device,
  SignalPoint offset,
) async {
  final field = tester.getSize(find.byKey(const ValueKey('signal-playfield')));
  final center = tester.getCenter(
    find.byKey(ValueKey('signal-device-$device')),
  );
  await tester.tapAt(
    center +
        Offset(
          offset.x * field.width / state.board.size,
          offset.y * field.height / state.board.height,
        ),
  );
  await tester.pumpAndSettle();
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
          : _alarmWins(lesson).map((step) => step.state);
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

Iterable<LiveWiringStep> _alarmWins(
  WiredLesson lesson, {
  bool adjustPads = false,
}) sync* {
  final board = lesson.board;
  if (lesson == keepalive) {
    yield* liveWiring(
      SignalBoardState(board),
      connections: adjustPads
          ? const {('attenuator', 'alarmBlocker'), ('pilot', 'service')}
          : null,
    ).where((step) => step.state.solved);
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
      lossDevices: adjustPads ? null : const {'pilot'},
      connections: {
        ('beacon', 'threeWay'),
        ('threeWay', 'twoWay'),
        ('threeWay', 'recorder'),
        ('threeWay', 'fourWay'),
        ('twoWay', 'terminal'),
        ('fourWay', 'secondAttenuator'),
        ('secondAttenuator', 'attenuator'),
        ('attenuator', 'alarmBlocker'),
        ('pilot', 'service'),
        if (!adjustPads) ...const {
          ('twoWay', 'attenuator'),
          ('fourWay', 'attenuator'),
          ('fourWay', 'alarmBlocker'),
          ('attenuator', 'secondAttenuator'),
          ('secondAttenuator', 'alarmBlocker'),
          ('pilot', 'alarmBlocker'),
        },
      },
    ).where((step) => step.state.solved);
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
