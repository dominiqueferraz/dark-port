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
import 'support/puzzle_panel.dart';
import 'support/radio_fixtures.dart';
import 'support/signal_cable.dart';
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
      for (final level in radioGroup.where((level) => level.section == 'A')) {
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

  test('Channels replays keep the section’s four required decisions', () {
    for (final level in radioGroup.where((level) => level.section == 'B')) {
      final start = GameSave.starting(level.lesson).signal!;
      final win = radioWinningSave(level).signal!;
      final board = start.board;
      expect(start.solved, isFalse, reason: level.title);
      expect(win.solved, isTrue, reason: level.title);
      expect(win.links, hasLength(level.par!.target));
      for (final lead in win.links) {
        expect(
          win
              .copyWith(links: win.links.where((link) => link != lead).toList())
              .solved,
          isFalse,
          reason: '${level.title} needs ${lead.from} to ${lead.to}',
        );
      }
      switch (level.number) {
        case 5:
          final antenna = board.goals.single;
          final unwanted = board
              .radioArrivals(antenna, start.deliveries)
              .single;
          expect((unwanted.value.channel, unwanted.value.strength), (9, 70));
          expect(
            board.antennaPower(antenna, start.deliveries).reading,
            SignalReading.wrongChannel,
          );
          expect(board.antennaPower(antenna, win.deliveries).strength, 30);
        case 6:
          final antenna = board.goals.single;
          expect(board.antennaPower(antenna, start.deliveries).strength, 20);
          expect(board.antennaPower(antenna, win.deliveries).strength, 50);
          expect(
            board
                .radioArrivals(antenna, win.deliveries)
                .map((entry) => entry.value.strength),
            unorderedEquals([20, 30]),
          );
        case 7:
          final west = board.device('west')!;
          final east = board.device('east')!;
          expect(board.antennaPower(west, start.deliveries).strength, 40);
          expect(board.antennaPower(west, win.deliveries).strength, 40);
          final closer = win.copyWith(
            positions: {
              ...win.positions,
              'mastEast': const SignalPoint(6.5, 4.5),
            },
          );
          expect(
            board
                .radioPath(board.device('mastEast')!, east, closer.positions)
                .distance,
            1,
          );
          expect(
            board.inReach(lead('feedEast', 'mastEast'), closer.positions),
            isFalse,
          );
          expect(closer.solved, isFalse);
        case 8:
          final trial = win.copyWith(
            positions: {...win.positions, 'mastA': const SignalPoint(3.5, 1.5)},
          );
          expect(
            board.goals.map(
              (goal) => board.antennaPower(goal, trial.deliveries).reading,
            ),
            [
              SignalReading.accepted,
              SignalReading.wrongChannel,
              SignalReading.accepted,
            ],
          );
      }

      final wins = wiredArrangements(
        board,
        freeGrid: true,
      ).where((state) => state.solved).toList();
      expect(wins, isNotEmpty, reason: level.title);
      for (final state in wins) {
        expect(state.links, hasLength(level.par!.target));
        switch (level.number) {
          case 5:
            expect(state.links.single.from, 'feed12');
          case 6:
            final arrivals = board.radioArrivals(
              board.goals.single,
              state.deliveries,
            );
            expect(arrivals, hasLength(2));
            expect(
              arrivals.every(
                (entry) =>
                    entry.value.channel == 12 &&
                    entry.value.source == 'feed' &&
                    entry.value.strength < 50,
              ),
              isTrue,
            );
          case 7:
            expect(
              board.radioArrivals(board.device('west')!, state.deliveries),
              hasLength(2),
            );
          case 8:
            final deliveringMasts = [
              for (final goal in board.goals)
                board
                    .radioArrivals(goal, state.deliveries)
                    .singleWhere((entry) => entry.value.channel == goal.channel)
                    .key
                    .from,
            ];
            expect(deliveringMasts[0], deliveringMasts[1]);
            expect(deliveringMasts[2], isNot(deliveringMasts[0]));
        }
      }
    }
  });

  test('Radio unlocks after Wire and saves each completed sheet in order', () {
    const group = EndlessGroup.radio;
    expect(readyForWire().isEndlessGroupUnlocked(group), isFalse);
    var progress = readyForRadio();
    expect(
      group.levels.map((level) => level.number),
      List.generate(20, (i) => i + 1),
    );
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
        if (level.parChallenge != null) (SolutionStarKind.par, false),
      ]);
    }
  });

  test('Walls requires four different routes past barriers', () {
    for (final level in radioGroup.where((level) => level.section == 'C')) {
      final start = GameSave.starting(level.lesson).signal!;
      final win = radioWinningSave(level).signal!;
      final board = win.board;
      final target = board.goals.last;
      expect(start.solved, isFalse, reason: level.title);
      expect(win.solved, isTrue, reason: level.title);
      expect(
        win.links,
        hasLength(level == radioRelayMast ? 3 : level.par!.target),
      );

      switch (level.number) {
        case 9:
          final blocked = win.copyWith(positions: board.initialPositions);
          final path = board.radioPath(
            board.device('mast')!,
            target,
            blocked.positions,
          );
          expect(path.inRange, isTrue);
          expect(path.blockedAt?.x, 4.5);
          expect(board.antennaPower(target, blocked.deliveries).strength, 0);
          expect(board.antennaPower(target, win.deliveries).strength, 10);
        case 10:
          final westHop = board.radioPath(
            board.device('mastWest')!,
            target,
            start.positions,
          );
          expect(westHop.inRange, isTrue);
          expect(westHop.blockedAt?.x, 5);
          final trunk = lead('splitter', 'mastEast');
          expect(board.cableIssue(trunk, win.positions), LinkIssue.feedthrough);
          expect(board.antennaPower(target, start.deliveries).strength, 0);
          expect(board.antennaPower(target, win.deliveries).strength, 40);
        case 11:
          final straight = start.light!.paths.segments.single;
          expect(straight.blocked, isTrue);
          expect(straight.to.x, closeTo(7.5, .1));
          expect(win.copyWith(flipped: {'mirror'}).solved, isFalse);
          expect(win.copyWith(stowed: {'mirror'}).solved, isFalse);
          expect(
            win.light!.paths.segments.any(
              (beam) => beam.fromOptic == 'mirror' && beam.receiver != null,
            ),
            isTrue,
          );
          final path = board.radioPath(
            board.device('mast')!,
            target,
            win.positions,
          );
          expect(path.blockedAt, isNull);
          expect(win.positions['mast']!.x, lessThan(board.radioWalls.single.x));
          expect(
            target.initialPosition.x,
            greaterThan(board.radioWalls.single.x),
          );
          expect(board.antennaPower(target, win.deliveries).strength, 70);
        case 12:
          final unpadded = win.copyWith(losses: {});
          final tooLow = win.copyWith(losses: {'pad': 20});
          expect(board.antennaPower(target, unpadded.deliveries).strength, 80);
          expect(board.antennaPower(target, tooLow.deliveries).strength, 60);
          expect(unpadded.solved, isFalse);
          expect(tooLow.solved, isFalse);
          expect(win.copyWith(stowed: {'relay'}).solved, isFalse);
          final trunk = relayMastTrunkSolve().signal!;
          final direct = lead('feed', 'pad');
          expect(trunk.solved, isTrue);
          expect(trunk.stowed, {'relay'});
          expect(board.cableIssue(direct, trunk.positions), LinkIssue.range);
          expect(
            board.cableRoute(direct, trunk.positions)!.length,
            closeTo(7.26, .01),
          );
          expect(
            board
                .cableRoute(direct, trunk.positions, type: LeadType.trunk)!
                .length,
            closeTo(5.26, .01),
          );
          expect(trunk.copyWith(losses: {}).solved, isFalse);
          expect(trunk.copyWith(losses: {'pad': 20}).solved, isFalse);
      }

      var winningArrangements = 0;
      for (final state in wiredArrangements(board, freeGrid: true)) {
        if (!state.solved) continue;
        winningArrangements++;
        switch (level.number) {
          case 9:
            expect(state.positions['mast']!.x, lessThan(4.5));
            final interceptY =
                state.positions['mast']!.y +
                (target.initialPosition.y - state.positions['mast']!.y) *
                    (4.5 - state.positions['mast']!.x) /
                    (target.initialPosition.x - state.positions['mast']!.x);
            expect(interceptY, greaterThan(2.5));
          case 10:
            expect(
              state.leadType(lead('splitter', 'mastEast')),
              LeadType.trunk,
            );
          case 11:
            expect(state.copyWith(stowed: {'mirror'}).solved, isFalse);
            expect(
              state.deliveries.keys,
              contains((
                from: 'emitter',
                to: 'pickup',
                input: 0,
                output: SignalBoard.lightOutput,
              )),
            );
          case 12:
            expect(state.losses['pad'], 10);
            final direct = lead('feed', 'pad');
            if (state.deliveries.containsKey(direct)) {
              expect(state.leadType(direct), LeadType.trunk);
              expect(state.links.length, greaterThanOrEqualTo(2));
            } else {
              expect(state.links, unorderedEquals(win.links));
            }
        }
      }
      expect(winningArrangements, greaterThan(0), reason: level.title);
    }
  });

  testWidgets('play all twenty Radio sheets through the shared console', (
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

    final radioCard = find.byKey(const ValueKey('endless-group-radio'));
    Finder radioStars(int earned) =>
        find.descendant(of: radioCard, matching: find.text('$earned/22'));

    await tap(find.text('Play'));
    expect(radioStars(0), findsOneWidget);
    await tap(radioCard);
    await tap(find.byKey(const ValueKey('endless-4.1')));
    final guide = find.text('Start lesson');
    expect(guide, findsOneWidget);
    await tap(guide);

    final field = find.byKey(const ValueKey('signal-playfield'));
    final ringOverlay = find.byKey(const ValueKey('signal-radio-coverage'));
    SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));
    SignalBoardGeometry geometry() =>
        SignalBoardGeometry(playfield().state.board, tester.getSize(field));

    Future<void> tapSocket(SignalSocket socket) async {
      final state = playfield().state;
      final boardGeometry = geometry();
      await tester.tapAt(
        tester.getTopLeft(field) +
            boardGeometry.project(state.positions[socket.id]!) +
            boardGeometry.socketOffset(
              socket,
              flipped: state.flipped.contains(socket.id),
            ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> patch(SignalLink link, LeadType type) async {
      final output = (id: link.from, index: link.output, output: true);
      final input = (id: link.to, index: link.input, output: false);
      await tapSocket(output);
      await tapSocket(input);
      expect(playfield().preview, link);
      expect(playfield().previewType, type);
      await tapSocket(input);
      expect(playfield().state.leadType(link), type);
    }

    Future<void> setPad(int loss) async {
      expect(playfield().state.solved, isFalse);
      await tester.longPress(find.byKey(const ValueKey('signal-device-pad')));
      await tester.pumpAndSettle();
      await tap(find.text('$loss u loss'));
    }

    Future<void> deploy(String id, SignalPoint position) async {
      final trayPart = find.byKey(ValueKey('tray-part-$id'));
      expect(trayPart.hitTestable(), findsOneWidget);
      final end = tester.getTopLeft(field) + geometry().project(position);
      final start = tester.getCenter(trayPart);
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(Offset.lerp(start, end, .5)!);
      await gesture.moveTo(end);
      await gesture.up();
      await tester.pumpAndSettle();
    }

    for (final level in radioGroup) {
      final intro = find.text('Start lesson');
      if (level == radioEdgeOfCoverage ||
          level == radioBlindCorner ||
          level == radioQuietAntenna) {
        expect(intro, findsOneWidget);
        await tap(intro);
      }
      if (level == radioCrowdedAir) {
        await tap(find.byKey(const ValueKey('optical-source-bit')));
        await tap(find.text('Wired'));
      }
      expect(playfield().state.solved, isFalse, reason: level.title);
      final win = radioWinningSave(level);
      for (final id in playfield().state.stowed) {
        await deploy(id, win.positions[id]!);
        if (playfield().state.board.device(id)!.radioRange > 0) {
          await tap(find.byKey(ValueKey('signal-device-$id')));
          expect(ringOverlay, findsOneWidget);
        }
      }
      if (level == radioEdgeOfCoverage) {
        await showPuzzleParts(tester);
        expect(find.text('100 u · Ch 9'), findsNWidgets(2));
        await tap(find.byKey(const ValueKey('signal-device-antenna')));
        expect(
          find.textContaining('ignored on channel 9 (70 u)'),
          findsOneWidget,
        );
      }
      await tester.tapAt(
        tester.getTopLeft(field) +
            geometry().project(const SignalPoint(.2, 4.7)),
      );
      await tester.pumpAndSettle();
      if (level == radioOnWatch) {
        final standby = win.links.first;
        await patch(standby, LeadType.patch);
        final overlap = playfield().state;
        expect(overlap.board.alarmPower(overlap.deliveries)!.strength, 60);
        await doubleTapSignalCable(tester, lead('pilot', 'alarm'));
        expect(playfield().state.alarmFailed, isFalse);
      }
      for (final link in win.links.where(
        (link) => !playfield().state.links.contains(link),
      )) {
        await patch(link, win.signal!.leadType(link));
      }
      if (level == radioThroughTheMesh || level == radioTwinReturns) {
        expect(playfield().state.solved, isFalse);
        await tap(find.byKey(const ValueKey('signal-device-mirror')));
      }
      if (level == radioRelayMast) {
        await setPad(10);
      }
      if (level == radioPaddedMast) {
        await setPad(20);
      }
      final progress = (await store.load())!;
      expect(progress.isEndlessComplete(level), isTrue, reason: level.title);
      await dismissPuzzleAnnouncement(tester);
      await tap(
        find.byTooltip(level == radioCellPlan ? 'Finish group' : 'Next'),
      );
    }
    await tap(find.byTooltip('Back to Endless groups'));
    expect(radioStars(20), findsOneWidget);
    await tap(radioCard);
    final relayMast = find.byKey(const ValueKey('endless-4.12'));
    expect(relayMast, findsOneWidget);
    final longRoute = (await store.load())!;
    expect(longRoute.resultFor(radioRelayMast)!.bestPar[ParMeasure.leads], 3);
    expect(longRoute.starsFor(radioRelayMast).last.earned, isFalse);

    await tap(relayMast);
    expect(playfield().state.stowed, {'relay'});
    await patch(lead('feed', 'pad'), LeadType.trunk);
    await setPad(10);
    await dismissPuzzleAnnouncement(tester);
    final shortRoute = (await store.load())!;
    expect(shortRoute.resultFor(radioRelayMast)!.bestPar[ParMeasure.leads], 2);
    expect(shortRoute.starsFor(radioRelayMast).last.earned, isTrue);
    await tap(find.byTooltip('Finish puzzle'));

    final coverageGolf = find.byKey(const ValueKey('endless-4.16'));
    await tap(coverageGolf);
    final oneMast = coverageGolfOneMastSolve();
    await deploy('mastWest', oneMast.positions['mastWest']!);
    for (final link in oneMast.links) {
      await patch(link, LeadType.patch);
    }
    await setPad(20);
    await dismissPuzzleAnnouncement(tester);
    expect(playfield().state.stowed, {'mastEast'});
    final golfProgress = (await store.load())!;
    expect(
      golfProgress.resultFor(radioCoverageGolf)!.bestPar[ParMeasure.leads],
      2,
    );
    expect(golfProgress.starsFor(radioCoverageGolf).last.earned, isTrue);
    await tap(find.byTooltip('Finish puzzle'));
    await tap(find.byTooltip('Back to Endless groups'));
    expect(radioStars(22), findsOneWidget);
  });
}
