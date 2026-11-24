import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/radio_propagation.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/board_arrangements.dart';
import 'support/radio_fixtures.dart';

AlarmPower _reading(SignalBoardState state, String id) =>
    state.board.antennaPower(state.board.device(id)!, state.deliveries);

void main() {
  test('Quiet Antenna makes an otherwise good spot fail on the guard', () {
    final win = radioWinningSave(radioQuietAntenna).signal!;
    final board = win.board;
    final guard = board.device('guard')!;
    final mast = board.device('mast')!;
    final near = win.copyWith(positions: board.initialPositions);
    expect(_reading(near, 'target').reading, SignalReading.accepted);
    expect(_reading(near, 'guard').strength, 40);
    expect(near.solved, isFalse);
    expect(_reading(win, 'target').strength, 20);
    expect(_reading(win, 'guard').strength, 0);

    final wins = wiredArrangements(
      board,
      freeGrid: true,
    ).where((state) => state.solved);
    expect(wins, isNotEmpty);
    for (final state in wins) {
      expect(board.radioPath(mast, guard, state.positions).inRange, isFalse);
    }
  });

  test('Coverage Golf offers a padded one-mast route and a two-way split', () {
    final split = radioWinningSave(radioCoverageGolf).signal!;
    final shortcut = coverageGolfOneMastSolve().signal!;
    final board = split.board;
    expect(split.solved, isTrue);
    expect(split.links, hasLength(3));
    expect(_reading(split, 'center').strength, 60);
    expect(split.copyWith(stowed: {'mastEast'}).solved, isFalse);
    expect(shortcut.solved, isTrue);
    expect(shortcut.links, hasLength(2));
    expect(shortcut.stowed, {'mastEast'});
    expect(_reading(shortcut, 'center').strength, 60);
    expect(_reading(shortcut.copyWith(losses: {}), 'center').strength, 80);
    expect(shortcut.copyWith(losses: {}).solved, isFalse);

    // Test every site at both unpadded ratings, even if the feed couldn't
    // reach that site by cable. Both masts have the same range.
    final mast = board.device('mastWest')!;
    for (final node in board.gridNodes) {
      if (!board.canMove(mast.id, node.position, shortcut.deployedPositions)) {
        continue;
      }
      final positions = {...shortcut.deployedPositions, mast.id: node.position};
      for (final power in [50.0, 100.0]) {
        final passes = board.goals.every((antenna) {
          final hop = board.radioPath(mast, antenna, positions);
          final strength = radioStrength(
            power,
            hop.distance,
            loss: board.radioLoss,
          );
          return hop.inRange &&
              strength >= antenna.minimumStrength! &&
              strength <= (antenna.maximumStrength ?? double.infinity);
        });
        expect(passes, isFalse, reason: '$power u at ${node.position}');
      }
    }
  });

  test(
    'Crowded Air needs a lit zero and ignores the overlapping channel 6',
    () {
      final win = radioWinningSave(radioCrowdedAir);
      final start = GameSave.starting(win.lesson);
      final wrongBit = GameSave.fromSignal(
        win.lesson,
        win.signal!,
        opticalData: start.opticalData,
      );
      expect(wrongBit.opticalTrace!.receivedPower(0), .6);
      expect(wrongBit.opticsSolved, isFalse);
      expect(_reading(wrongBit.signal!, 'center').strength, 0);
      expect(win.solved, isTrue);
      expect(_reading(win.signal!, 'center').strength, 30);
      final guard = win.wiredBoard!.device('guard')!;
      final arrivals = win.wiredBoard!.radioArrivals(guard, win.deliveries);
      expect(arrivals.map((hop) => hop.value.channel), contains(6));
      expect(_reading(win.signal!, 'guard').strength, 0);
    },
  );

  test('Twin Returns needs both faces of one mirror and preserves channel', () {
    final win = radioWinningSave(radioTwinReturns).signal!;
    expect(win.solved, isTrue);
    expect(win.copyWith(stowed: {'mirror'}).solved, isFalse);
    expect(
      win.light!.paths.segments.where(
        (beam) => beam.fromOptic == 'mirror' && beam.receiver != null,
      ),
      hasLength(2),
    );
    expect(_reading(win, 'north').sources, {'feed12'});
    expect(_reading(win, 'south').sources, {'feed9'});
    final swapped = win.copyWith(flipped: {...win.flipped, 'mirror'});
    expect(_reading(swapped, 'north').reading, SignalReading.wrongChannel);
    expect(_reading(swapped, 'south').reading, SignalReading.wrongChannel);
    expect(swapped.solved, isFalse);
  });

  test('On Watch needs a safe handoff and a quiet radio placement', () {
    final win = radioWinningSave(radioOnWatch).signal!;
    final start = GameSave.starting(radioOnWatch.lesson).signal!;
    final installed = start.links.single;
    final standby = win.links.first;
    expect(start.alarmFailed, isFalse);
    expect(start.copyWith(links: []).alarmFailed, isTrue);
    final overlapped = start.copyWith(links: [installed, standby]);
    expect(overlapped.alarmFailed, isFalse);
    expect(overlapped.board.alarmPower(overlapped.deliveries)!.strength, 60);
    final handedOff = start.copyWith(links: [standby]);
    expect(handedOff.alarmFailed, isFalse);
    expect(handedOff.board.alarmPower(handedOff.deliveries)!.strength, 30);
    expect(win.solved, isTrue);
    final exposed = win.copyWith(
      positions: {...win.positions, 'mast': const SignalPoint(6.5, 2.5)},
    );
    expect(exposed.alarmFailed, isFalse);
    expect(_reading(exposed, 'antenna').strength, 20);
    expect(_reading(exposed, 'guard').strength, 10);
    expect(exposed.solved, isFalse);
  });

  test(
    'Cell Plan needs the joined overlap, concrete screen and remote relay',
    () {
      final win = radioWinningSave(radioCellPlan).signal!;
      expect(win.solved, isTrue);
      expect(win.links, hasLength(5));
      expect(_reading(win, 'west').strength, 40);
      expect(_reading(win, 'middle').strength, 50);
      expect(_reading(win, 'east').strength, 40);
      expect(_reading(win, 'guard').strength, 0);
      expect(win.copyWith(stowed: {'relay'}).solved, isFalse);
      for (final lead in win.links) {
        expect(
          win
              .copyWith(links: win.links.where((link) => link != lead).toList())
              .solved,
          isFalse,
          reason: 'Reference circuit needs $lead',
        );
      }

      final open = win.copyWith(
        positions: {
          ...win.positions,
          'mastMiddle': const SignalPoint(7.5, 4.5),
        },
      );
      expect(_reading(open, 'middle').strength, 50);
      expect(_reading(open, 'east').strength, 40);
      expect(_reading(open, 'guard').strength, 30);
      expect(open.solved, isFalse);
    },
  );
}
