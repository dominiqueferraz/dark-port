import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/puzzle_panel.dart';
import 'support/radio_twist_fixtures.dart';
import 'support/wire_fixtures.dart' show lead;

AlarmPower powerAt(SignalBoardState state, String antenna) =>
    state.board.antennaPower(state.board.device(antenna)!, state.deliveries);

SignalBoardState moved(SignalBoardState state, String id, SignalPoint point) =>
    state.copyWith(positions: {...state.positions, id: point});

void main() {
  test('Shared Air requires an overlapping off-channel hop', () {
    final board = sharedAirBoard();
    final start = SignalBoardState(board);
    expect(powerAt(start, 'west').strength, 40);
    expect(powerAt(start, 'east').reading, SignalReading.weak);
    expect(start.solved, isFalse);

    final win = moved(start, 'mastEast', sharedAirWin);
    expect(win.solved, isTrue);
    expect(powerAt(win, 'west').strength, 40);
    expect(powerAt(win, 'west').sources, {'feedWest'});
    expect(powerAt(win, 'east').strength, 40);
    final west = board.device('west')!;
    expect(
      board
          .radioArrivals(west, win.deliveries)
          .map((entry) => (entry.value.channel, entry.value.strength)),
      unorderedEquals([(12, 40), (9, 30)]),
    );

    final wrongOnly = win.copyWith(links: [lead('feedEast', 'mastEast')]);
    expect(powerAt(wrongOnly, 'west').strength, 0);
    expect(powerAt(wrongOnly, 'west').reading, SignalReading.wrongChannel);

    final sameChannel = moved(
      SignalBoardState(sharedAirBoard(otherChannel: 12)),
      'mastEast',
      sharedAirWin,
    );
    expect(powerAt(sameChannel, 'west').strength, 70);
    expect(powerAt(sameChannel, 'west').sources, {'feedWest', 'feedEast'});
    expect(powerAt(sameChannel, 'west').reading, SignalReading.strong);
    const joinedTarget = SignalDevice(
      'west',
      'West',
      SignalDeviceKind.antenna,
      SignalPoint(4.5, 2.5),
      minimumStrength: 70,
    );
    final matching = sameChannel.board.radioArrivals(
      joinedTarget,
      sameChannel.deliveries,
    );
    for (final entry in matching) {
      expect(joinedTarget.read(entry.value), SignalReading.weak);
    }
    expect(
      sameChannel.board
          .antennaPower(joinedTarget, sameChannel.deliveries)
          .reading,
      SignalReading.accepted,
    );
    const thresholdGuard = SignalDevice(
      'west',
      'Guard',
      SignalDeviceKind.antenna,
      SignalPoint(4.5, 2.5),
      tripStrength: 65,
    );
    final joined = sameChannel.board.antennaPower(
      thresholdGuard,
      sameChannel.deliveries,
    );
    expect(
      sameChannel.board.antennaMeetsTarget(thresholdGuard, joined),
      isFalse,
    );

    final wins = wiredArrangements(
      board,
      freeGrid: true,
    ).where((state) => state.solved).toList();
    expect(wins, isNotEmpty);
    for (final state in wins) {
      expect(board.radioArrivals(west, state.deliveries), hasLength(2));
      expect(powerAt(state, 'west').strength, 40);
      expect(powerAt(state, 'east').sources, {'feedEast'});
    }
  });

  test('Quiet Sector requires concrete to screen the still-in-range guard', () {
    final board = quietSectorBoard();
    final start = SignalBoardState(board);
    final mast = board.device('mast')!;
    final guard = board.device('guard')!;
    expect(powerAt(start, 'target').reading, SignalReading.accepted);
    expect(powerAt(start, 'guard').strength, 60);
    expect(start.solved, isFalse);
    expect(board.radioPath(mast, guard, start.positions).blockedAt, isNull);

    final win = moved(start, 'mast', quietSectorWin);
    expect(win.solved, isTrue);
    expect(powerAt(win, 'target').strength, 60);
    expect(powerAt(win, 'guard').strength, 0);
    final wins = wiredArrangements(
      board,
      freeGrid: true,
    ).where((state) => state.solved).toList();
    expect(wins, isNotEmpty);
    for (final state in wins) {
      final path = board.radioPath(mast, guard, state.positions);
      expect(path.inRange, isTrue);
      expect(path.blockedAt?.x, 5);
      expect(board.radioArrivals(guard, state.deliveries), isEmpty);
    }
  });

  test(
    'Padded Mast needs the full loss with both receivers still in range',
    () {
      final board = paddedMastBoard();
      final start = SignalBoardState(board);
      final mast = board.device('mast')!;
      final guard = board.device('guard')!;
      for (final (loss, targetPower, guardPower) in [
        (0, 40, 20),
        (10, 30, 10),
        (20, 20, 0),
      ]) {
        final state = start.copyWith(losses: {'pad': loss});
        expect(powerAt(state, 'target').strength, targetPower);
        expect(powerAt(state, 'guard').strength, guardPower);
        expect(state.solved, loss == 20);
        final path = board.radioPath(mast, guard, state.positions);
        expect(path.distance, 4);
        expect(path.inRange, isTrue);
        expect(path.blockedAt, isNull);
      }
      final bypass = start.copyWith(
        links: [lead('feed', 'mast')],
        losses: {'pad': 20},
      );
      expect(bypass.solved, isFalse);
      expect(powerAt(bypass, 'guard').strength, 20);
      final wins = wiredArrangements(
        board,
        freeGrid: true,
      ).where((state) => state.solved).toList();
      expect(wins, isNotEmpty);
      for (final state in wins) {
        expect(state.losses['pad'], 20);
        expect(state.links, unorderedEquals(start.links));
      }
    },
  );

  testWidgets('Shared Air shows the ignored mast and unchanged West reading', (
    tester,
  ) async {
    await _open(tester, sharedAirBoard(), 'Shared Air');
    expect(_indicator(tester, 'west').state, powerReading(40, target: '40'));
    expect(_indicator(tester, 'east').status, 'Too weak');
    await _drag(tester, 'mastEast', sharedAirWin);
    expect(_indicator(tester, 'east').status, 'Online');
    expect(_indicator(tester, 'west').state, powerReading(40, target: '40'));
    await tester.tap(find.byKey(const ValueKey('signal-device-west')));
    await tester.pumpAndSettle();
    expect(find.textContaining('ignored on channel 9'), findsOneWidget);
  });

  testWidgets('Quiet Sector reports the screened guard and live target', (
    tester,
  ) async {
    await _open(tester, quietSectorBoard(), 'Quiet Sector');
    expect(_indicator(tester, 'target').status, 'Online');
    expect(_indicator(tester, 'guard').status, 'Signal detected');
    await _drag(tester, 'mast', quietSectorWin);
    expect(_indicator(tester, 'guard').status, 'Quiet');
    expect(_indicator(tester, 'target').status, 'Online');
    await tester.tap(find.byKey(const ValueKey('signal-device-guard')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Blocked by concrete'), findsOneWidget);
  });

  testWidgets('Padded Mast shows 20 u at the target and 0 u at the guard', (
    tester,
  ) async {
    await _open(tester, paddedMastBoard(), 'Padded Mast');
    expect(_indicator(tester, 'guard').status, 'Signal detected');
    await tester.longPress(find.byKey(const ValueKey('signal-device-pad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20 u loss'));
    await tester.pumpAndSettle();
    expect(_indicator(tester, 'guard').state, powerReading(0, target: '0'));
    expect(_indicator(tester, 'guard').status, 'Quiet');
    expect(_indicator(tester, 'target').status, 'Online');
    expect(_indicator(tester, 'target').state, startsWith('20'));
  });
}

Future<void> _open(WidgetTester tester, SignalBoard board, String title) async {
  await tester.binding.setSurfaceSize(const Size(667, 375));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  var state = SignalBoardState(board);
  await tester.pumpWidget(
    MaterialApp(
      home: StatefulBuilder(
        builder: (_, setState) => SignalRoom(
          boardState: state,
          brief: PuzzleBrief(title: title),
          navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
          onChange: (next) => setState(() => state = next),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await showPuzzleParts(tester);
}

DraftingPartRow _indicator(WidgetTester tester, String id) => tester.widget(
  find.descendant(
    of: find.byKey(ValueKey('signal-goal-$id')),
    matching: find.byType(DraftingPartRow),
  ),
);

Future<void> _drag(WidgetTester tester, String id, SignalPoint point) async {
  final field = find.byKey(const ValueKey('signal-playfield'));
  final playfield = tester.widget<SignalPlayfield>(
    find.byType(SignalPlayfield),
  );
  final geometry = SignalBoardGeometry(
    playfield.state.board,
    tester.getSize(field),
  );
  final start = tester.getCenter(find.byKey(ValueKey('signal-device-$id')));
  final end = tester.getTopLeft(field) + geometry.project(point);
  final gesture = await tester.startGesture(start);
  await gesture.moveTo(Offset.lerp(start, end, .5)!);
  await gesture.moveTo(end);
  await gesture.up();
  await tester.pumpAndSettle();
}
