import 'dart:convert';

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/radio_propagation.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/radio_fixtures.dart';
import 'support/wire_fixtures.dart';

void main() {
  test('ring boundaries include the rim and never deliver negative power', () {
    double strength(double distance) =>
        radioStrength(60, distance, loss: RadioLoss.perRing10);
    expect(strength(0), 60);
    expect(strength(3.001), 20);
    expect(strength(4), 20);
    expect(strength(4.001), 10);
    expect(strength(6), 0);
    expect(strength(7), 0);
    expect(radioStrength(60, 4), 40);
  });

  test(
    'Coverage reference routes meet par and preserve the staged failures',
    () {
      for (final level in radioGroup) {
        final start = GameSave.starting(level.lesson).signal!;
        final trial = GameSave(
          level.lesson,
          links: [radioCoverageLead],
        ).signal!;
        final win = radioWinningSave(level);
        final board = start.board;
        expect(start.solved, isFalse, reason: level.title);
        expect(start.stowed, {'mast'});
        expect(start.links, isEmpty);
        expect(win.solved, isTrue, reason: level.title);
        expect(win.parValue(ParMeasure.leads), 1);
        final restore = GameSave.fromJson(jsonDecode(jsonEncode(win.toJson())));
        expect(restore.solved, isTrue);
        expect(restore.positions, win.positions);

        final target = board.goals.last;
        final reading = board.antennaPower(target, trial.deliveries);
        final mast = board.device('mast')!;
        final path = board.radioPath(mast, target, trial.positions);
        switch (level.number) {
          case 1:
            expect(path.inRange, isFalse);
            expect(reading.reading, SignalReading.quiet);
            expect(board.radioPath(mast, target, win.positions).distance, 4);
          case 2:
            expect(path.inRange, isTrue);
            expect(reading.reading, SignalReading.weak);
            expect(
              board.antennaPower(board.goals.first, trial.deliveries).reading,
              SignalReading.accepted,
            );
          case 3:
            expect(reading.reading, SignalReading.strong);
            expect(reading.strength, 40);
          case 4:
            expect(path.inRange, isTrue);
            expect(board.inReach(trial.links.single, trial.positions), isFalse);
            final tooFar = trial.copyWith(
              positions: {
                ...trial.positions,
                'mast': const SignalPoint(3.5, 2.5),
              },
            );
            expect(
              board.inReach(tooFar.links.single, tooFar.positions),
              isTrue,
            );
            expect(
              board.antennaPower(target, tooFar.deliveries).reading,
              SignalReading.weak,
            );
        }

        final wins = wiredArrangements(
          board,
          freeGrid: true,
        ).where((state) => state.solved).toList();
        expect(wins, isNotEmpty, reason: level.title);
        for (final state in wins) {
          expect(state.links, win.links);
          for (final goal in board.goals) {
            final power = board.antennaPower(goal, state.deliveries);
            expect(power.reading, SignalReading.accepted);
            expect(
              board.radioPath(mast, goal, state.positions).inRange,
              isTrue,
            );
          }
          if (level == radioTooClose) {
            expect(
              board.radioPath(mast, target, state.positions).distance,
              greaterThan(2),
            );
          }
        }
      }
    },
  );

  test('Radio unlocks after Wire and saves each completed sheet in order', () {
    const group = EndlessGroup.radio;
    expect(readyForWire().isEndlessGroupUnlocked(group), isFalse);
    var progress = readyForRadio();
    expect(group.levels, hasLength(4));
    for (final level in group.levels) {
      expect(progress.nextEndlessLevel(group), level);
      progress = progress.recordEndless(radioWinningSave(level));
      expect(progress.isEndlessComplete(level), isTrue);
    }
    final restored = TutorialProgress.fromJson(
      jsonDecode(jsonEncode(progress.toJson())),
    );
    expect(restored.nextEndlessLevel(group), isNull);
    for (final level in group.levels) {
      expect(restored.starsFor(level).map((star) => (star.kind, star.earned)), [
        (SolutionStarKind.completion, true),
      ]);
    }
  });

  testWidgets('play all four Radio sheets through the shared console', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.write(readyForRadio());
    await pumpSilentGame(tester, store);
    await tester.pumpAndSettle();

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Play'));
    await tap(find.byKey(const ValueKey('endless-group-radio')));
    await tap(find.byKey(const ValueKey('endless-4.1')));
    final guide = find.text('Start lesson');
    expect(guide, findsOneWidget);
    await tap(guide);

    final field = find.byKey(const ValueKey('signal-playfield'));
    final mast = find.byKey(const ValueKey('signal-device-mast'));
    final trayMast = find.byKey(const ValueKey('tray-part-mast'));
    final ringOverlay = find.byKey(const ValueKey('signal-radio-coverage'));
    SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));
    SignalBoardGeometry geometry() =>
        SignalBoardGeometry(playfield().state.board, tester.getSize(field));

    Future<void> tapSocket(String id, {required bool output}) async {
      final state = playfield().state;
      final boardGeometry = geometry();
      await tester.tapAt(
        tester.getTopLeft(field) +
            boardGeometry.project(state.positions[id]!) +
            boardGeometry.socketOffset((
              id: id,
              index: 0,
              output: output,
            ), flipped: state.flipped.contains(id)),
      );
      await tester.pumpAndSettle();
    }

    for (final level in radioGroup) {
      expect(playfield().state.solved, isFalse, reason: level.title);
      expect(trayMast.hitTestable(), findsOneWidget);
      final end =
          tester.getTopLeft(field) +
          geometry().project(radioWinningPosition(level));
      final start = tester.getCenter(trayMast);
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(Offset.lerp(start, end, .5)!);
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(mast, findsOneWidget);
      await tap(mast);
      expect(ringOverlay, findsOneWidget);
      await tester.tapAt(
        tester.getTopLeft(field) +
            geometry().project(const SignalPoint(.2, 4.7)),
      );
      await tester.pumpAndSettle();
      await tapSocket('feed', output: true);
      await tapSocket('mast', output: false);
      expect(playfield().preview, radioCoverageLead);
      await tapSocket('mast', output: false);
      final progress = (await store.load())!;
      expect(progress.isEndlessComplete(level), isTrue, reason: level.title);
      await dismissPuzzleAnnouncement(tester);
      await tap(
        find.byTooltip(level == radioGroup.last ? 'Finish puzzle' : 'Next'),
      );
    }
    expect(find.byKey(const ValueKey('endless-4.4')), findsOneWidget);
  });
}
