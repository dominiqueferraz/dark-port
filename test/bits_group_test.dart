import 'dart:convert';
import 'dart:math' as math;

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_bit_travel.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bits_fixtures.dart';
import 'support/bits_walkthrough.dart';
import 'support/free_grid_search.dart';
import 'support/memory_store.dart';

void main() {
  test('all Bits fixtures start open for edits and solve at par', () {
    for (final level in bitsGroup) {
      final start = GameSave(level.lesson);
      final win = bitsWinningSave(level);
      expect(start.solved, isFalse, reason: level.title);
      final board = start.opticalBoard!;
      for (final layout in [board.initial, win.layout]) {
        for (final optic in layout) {
          if (optic.fixed) {
            expect(board.canMove(optic), isFalse, reason: level.title);
            continue;
          }
          expect(board.canMove(optic), isTrue, reason: level.title);
          expect(
            optic.inTray ? board.canStow(optic) : board.canPlace(optic, layout),
            isTrue,
            reason: level.title,
          );
        }
      }
      expect(win.solved, isTrue, reason: level.title);
      expect(win.parValue(ParMeasure.parts), level.par!.target);
      expect(
        GameSave.fromJson(jsonDecode(jsonEncode(win.toJson()))).solved,
        isTrue,
      );
    }
  });

  test(
    'only powered valid data is captured and input must go quiet to win',
    () {
      final start = GameSave(bitsSendAgain.lesson);
      final win = bitsWinningSave(bitsSendAgain);
      final board = start.opticalBoard!;
      final register = board.register!;
      final startTrace = start.opticalTrace!;
      final powered = [start.layout[0], start.layout[1].rotate()];
      final poweredTrace = traceOptics(board, powered);

      expect(startTrace.receivedBit(register.input), OpticalBit.zero);
      expect(register.isPowered(startTrace), isFalse);
      expect(register.capture(startTrace, emptyOpticalData).storedBit, isNull);

      expect(register.isPowered(poweredTrace), isTrue);
      final captured = register.capture(poweredTrace, emptyOpticalData);
      expect(captured.storedBit, OpticalBit.zero);
      final conflictFeed = GameSave(bitsConflictingLight.lesson).opticalTrace!;
      final conflicting = OpticalTrace(conflictFeed.segments, {
        register.input,
        register.powerInput,
      });
      expect(register.capture(conflicting, emptyOpticalData).storedBit, isNull);
      expect(register.capture(conflicting, captured), captured);
      expect(register.capture(startTrace, captured), captured);

      final quietTrace = traceOptics(board, win.layout);
      expect(quietTrace.receivedBit(register.input), isNull);
      expect(register.isPowered(quietTrace), isFalse);
      expect(register.capture(quietTrace, captured), captured);
      expect(quietTrace.receivedBit(2), isNull);
      expect(win.opticalTrace!.receivedBit(2), OpticalBit.zero);
      expect(
        GameSave(
          start.lesson,
          layout: powered,
          opticalData: win.opticalData,
        ).solved,
        isFalse,
      );
    },
  );

  test('Bits sources share a rating and voltage follows the bit value', () {
    expect(OpticalBit.zero.voltage, 0);
    expect(OpticalBit.one.voltage, 5);
    expect(OpticalBit.conflict.voltage, isNull);
    expect(OpticalBit.zero.inverted().voltage, 5);
    for (final level in bitsGroup) {
      final board = GameSave(level.lesson).opticalBoard!;
      for (final source in board.traceSources.where(
        (source) => source.power > 0,
      )) {
        expect(source.power, 100, reason: '${level.title}: ${source.label}');
      }
    }
  });

  test('both split branches copy zero and disagreeing arrivals conflict', () {
    final split = bitsWinningSave(bitsCopyLight).opticalTrace!;
    for (final index in [0, 1]) {
      expect(split.receivedBit(index), OpticalBit.zero);
      expect(split.receivedPower(index), .5);
    }
    final win = bitsWinningSave(bitsSameBitTwice);
    final agreement = win.opticalTrace!;
    expect(agreement.receivedBit(0), OpticalBit.one);
    final conflicting = GameSave(bitsConflictingLight.lesson);
    final conflict = conflicting.opticalTrace!;
    expect(conflict.receivedPower(0), 2);
    expect(conflict.receivedBit(0), OpticalBit.conflict);
    expect(conflicting.solved, isFalse);
  });

  test('bit motion forks at the splitter and lands at each matcher', () {
    final start = GameSave(bitsCopyLight.lesson);
    final solved = bitsWinningSave(bitsCopyLight);
    final trace = solved.opticalTrace!;
    final travel = OpticalBitTravel.between(start.opticalTrace!, trace)!;
    final fork = trace.segments.indexWhere((beam) => beam.toOptic == 'S1');
    final outgoing = [
      for (final (index, beam) in trace.segments.indexed)
        if (beam.fromOptic == 'S1') travel.legs[index]!,
    ];
    expect(outgoing, hasLength(2));
    for (final leg in outgoing) {
      expect(leg.payload, OpticalBit.zero);
      expect(leg.start, travel.legs[fork]!.end);
    }
    expect(travel.approaching(0, travel.position(0)), isTrue);
    expect(travel.approaching(1, travel.position(0)), isTrue);
    expect(travel.approaching(0, travel.position(1)), isFalse);
    expect(travel.approaching(1, travel.position(1)), isFalse);
    final lastArrival = travel.legs.values
        .map((leg) => leg.end)
        .reduce(math.max);
    final hold = travel.position(1) - lastArrival;
    expect(travel.settledMarkerOpacity(lastArrival), 0);
    expect(travel.settledMarkerOpacity(lastArrival + hold * .1), 0);
    expect(
      travel.settledMarkerOpacity(lastArrival + hold * .5),
      inExclusiveRange(0, 1),
    );
    expect(travel.settledMarkerOpacity(travel.position(1)), closeTo(1, 1e-9));
    expect(OpticalBitTravel.between(trace, trace), isNull);
  });

  test('ordered words preserve all four lanes, including leading zeros', () {
    for (var value = 0; value < 16; value++) {
      final word = OpticalWord(value);
      expect(
        OpticalWord.pack([
          for (var lane = 0; lane < 4; lane++) word.bitAt(lane),
        ]),
        word,
      );
    }
    expect(const OpticalWord(2).label, '[0 0 1 0]');
    for (final missing in [null, OpticalBit.conflict]) {
      expect(
        OpticalWord.pack([
          OpticalBit.zero,
          missing,
          OpticalBit.one,
          OpticalBit.zero,
        ]),
        isNull,
      );
    }
  });

  test('each splitter creates two separate one-bit paths', () {
    final win = bitsWinningSave(bitsBranchOut);
    final trace = win.opticalTrace!;
    expect(trace.sourcePayloads, [OpticalBit.one]);
    for (final optic in win.layout) {
      final outputs = trace.segments.where(
        (beam) => beam.fromOptic == optic.id,
      );
      expect(outputs, hasLength(2));
      expect(outputs.map((beam) => beam.payload), everyElement(OpticalBit.one));
    }
    expect(
      [for (var index = 0; index < 3; index++) trace.receivedPower(index)],
      [.5, .25, .25],
    );
  });

  test('returning a repeater copy to its input cuts the feedback loop', () {
    const board = OpticalLevel(
      title: 'Feedback',
      laser: FloorPoint(1.2, 3.18),
      laserFoot: FloorPoint(.7, 3.18),
      direction: BeamDirection.east,
      laserPayload: OpticalBit.one,
      receivers: [],
      initial: [],
      goal: {},
      floor: math.Rectangle<double>(0, 0, 10, 7),
    );
    final trace = traceOptics(board, const [
      Optic('R1', OpticKind.repeater, FloorPoint(4, 3.5)),
      Optic('M1', OpticKind.mirror, FloorPoint(4, 6), turned: true),
      Optic('M2', OpticKind.mirror, FloorPoint(2, 6)),
      Optic('M3', OpticKind.mirror, FloorPoint(2, 3.82), turned: true),
    ]);
    expect(trace.opticalLoop, isTrue);
    expect(trace.repeaterOutputs, isEmpty);
    expect(trace.segments.map((beam) => beam.source), everyElement(0));
  });

  test(
    'the powered copies animate after the incoming bit reaches the repeater',
    () {
      final win = bitsWinningSave(bitsPoweredCopy);
      final after = win.opticalTrace!;
      final board = win.opticalBoard!;
      final before = traceOptics(board, board.initial);
      final travel = OpticalBitTravel.between(before, after)!;
      final input = after.segments.indexWhere((beam) => beam.toOptic == 'R1');
      final copies = after.segments.indexed
          .where((entry) => entry.$2.fromOptic == 'R1')
          .map((entry) => entry.$1);
      expect(copies, hasLength(2));
      for (final index in copies) {
        expect(travel.legs[index]!.start, travel.legs[input]!.end);
        expect(travel.legs[index]!.payload, OpticalBit.zero);
      }
    },
  );

  test('the branching puzzles require the intended copies and shared turn', () {
    for (final level in [bitsBranchOut, bitsWrongLane, bitsAuditPair]) {
      final stats = FreeGridSearch();
      final wins = freeGridWins(level.lesson, stats: stats);
      expect(wins, isNotEmpty, reason: '${level.title} after $stats');
      for (final win in wins) {
        expect(
          win.parValue(ParMeasure.parts),
          level.par!.target,
          reason: level.title,
        );
        final trace = win.opticalTrace!;
        if (level == bitsAuditPair) {
          final upper = trace.segments.singleWhere(
            (beam) => beam.receiver == 0,
          );
          final lower = trace.segments.singleWhere(
            (beam) => beam.receiver == 1,
          );
          expect(upper.source, 0);
          expect(lower.source, 1);
          expect(upper.fromOptic, isNotNull);
          expect(lower.fromOptic, upper.fromOptic);
        }
        if (level == bitsWrongLane) {
          final arrivals = trace.segments.where(
            (beam) => beam.receiver != null,
          );
          expect(arrivals.map((beam) => beam.source), everyElement(1));
        }
      }
    }
  });

  test('the inverter changes only the copies downstream of its position', () {
    final start = GameSave(bitsOnlyOne.lesson);
    final solved = bitsWinningSave(bitsOnlyOne);
    final board = solved.opticalBoard!;
    final matcher = board.wordMatcher!;
    final before = traceOptics(board, [
      ...solved.layout.take(4),
      start.layout.last,
    ]);
    final after = solved.opticalTrace!;
    expect(start.opticalTrace!.receivedWord(matcher), isNull);
    expect(before.receivedWord(matcher), const OpticalWord(15));
    expect(after.receivedWord(matcher), const OpticalWord(2));
    expect(after.sourcePayloads, [OpticalBit.zero]);
    final input = after.segments.singleWhere((beam) => beam.toOptic == 'I1');
    final output = after.segments.singleWhere((beam) => beam.fromOptic == 'I1');
    expect(input.payload, OpticalBit.zero);
    expect(output.payload, OpticalBit.one);
    expect(output.strength, input.strength);
    expect(output.source, input.source);

    final travel = OpticalBitTravel.between(before, after)!;
    final incoming = travel.legs[after.segments.indexOf(input)]!;
    final outgoing = travel.legs[after.segments.indexOf(output)]!;
    expect(outgoing.start, incoming.end);
    expect(incoming.payload, OpticalBit.zero);
    expect(outgoing.payload, OpticalBit.one);
  });

  test('Invert routes reach par and Audit Register needs each live edit', () {
    for (final level in [bitsInverter, bitsBeforeOrAfter, bitsQuietInput]) {
      final stats = FreeGridSearch();
      final wins = freeGridWins(level.lesson, stats: stats);
      expect(wins, isNotEmpty, reason: '${level.title} after $stats');
      expect(
        wins.map((win) => win.parValue(ParMeasure.parts)),
        everyElement(level.par!.target),
        reason: level.title,
      );
    }
    final win = bitsWinningSave(bitsAuditRegister);
    final board = win.opticalBoard!;
    for (var deployed = 0; deployed <= 3; deployed++) {
      final trace = traceOptics(board, [
        ...win.layout.take(deployed),
        ...board.initial.skip(deployed),
      ]);
      expect(trace.interruptsAlarm(board), isFalse, reason: 'Edit $deployed');
      expect(trace.solves(board), deployed == 3);
    }
    for (final optic in win.layout.take(3)) {
      expect(
        traceOptics(
          board,
          win.layout.where((part) => part != optic).toList(),
        ).solves(board),
        isFalse,
        reason: optic.id,
      );
    }
  });

  test(
    'powered copies preserve the payload and make up only lost strength',
    () {
      final split = GameSave(bitsPoweredCopy.lesson).opticalTrace!;
      final repeat = bitsWinningSave(bitsPoweredCopy).opticalTrace!;
      expect([split.receivedPower(0), split.receivedPower(1)], [.5, .5]);
      expect([repeat.receivedPower(0), repeat.receivedPower(1)], [1, 1]);
      expect(repeat.repeaterOutputs['R1'], OpticalBit.zero);

      final copy = bitsWinningSave(bitsTwoCopies);
      expect(copy.opticalTrace!.receivedBit(0), OpticalBit.one);
      expect(copy.opticalTrace!.receivedPower(0), 2);
      expect(copy.opticalTrace!.crossings, isNotEmpty);
      for (final optic in copy.layout) {
        final layout = copy.layout
            .where((candidate) => candidate != optic)
            .toList();
        expect(
          traceOptics(copy.opticalBoard!, layout).solves(copy.opticalBoard!),
          isFalse,
        );
      }

      for (final level in [
        bitsPoweredCopy,
        bitsBoostOne,
        bitsAroundBothSides,
      ]) {
        final wins = freeGridWins(level.lesson);
        expect(wins, isNotEmpty, reason: level.title);
        expect(
          wins.map((win) => win.parValue(ParMeasure.parts)).reduce(math.min),
          level.par!.target,
          reason: level.title,
        );
        expect(
          wins.every((win) => win.opticalTrace!.repeaterOutputs.isNotEmpty),
          isTrue,
        );
      }
    },
  );

  test('gates compute all valid pairs and reject either invalid input', () {
    const zero = OpticalBit.zero;
    const one = OpticalBit.one;
    for (final (a, b, and, xor) in [
      (zero, zero, zero, zero),
      (zero, one, zero, one),
      (one, zero, zero, one),
      (one, one, one, zero),
    ]) {
      expect(OpticalLogic.and.evaluate(a, b), and);
      expect(OpticalLogic.xor.evaluate(a, b), xor);
    }
    for (final invalid in [null, OpticalBit.conflict]) {
      for (final gate in OpticalLogic.values) {
        for (final bit in [zero, one]) {
          expect(gate.evaluate(invalid, bit), isNull);
          expect(gate.evaluate(bit, invalid), isNull);
        }
      }
    }
  });

  test(
    'ordered sends retain only accepted destinations and survive reload',
    () {
      final winner = bitsWinningSave(bitsSendToOne);
      final level = winner.opticalBoard!;
      final start = level.initialData;
      expect(
        level.send(winner.layout, start.switchSelector()).acceptedSends,
        0,
      );
      final early = level.send(level.initial, start);
      expect(early.acceptedSends, 1);
      expect(
        level.send(level.initial, early.switchSelector()).acceptedSends,
        1,
      );
      final first = level.send(winner.layout, start);
      expect(first.acceptedSends, 1);
      expect(level.send(winner.layout, first).acceptedSends, 1);
      expect(first.switchSelector().sentToB, isFalse);
      expect(first.edited().acceptedSends, 0);
      final midway = GameSave(
        winner.lesson,
        layout: winner.layout,
        opticalData: first.switchSelector(),
      );
      final decoded = GameSave.fromJson(
        jsonDecode(jsonEncode(midway.toJson())),
      );
      expect(decoded.opticalData.acceptedSends, 1);
      expect(decoded.opticalData.selectorB, isTrue);
      expect(decoded.opticalTrace!.lit, contains(4));
      expect(decoded.opticalTrace!.lit, isNot(contains(3)));
      final last = level.send(decoded.layout, decoded.opticalData);
      expect(
        traceOptics(level, winner.layout, data: last).solves(level),
        isTrue,
      );
      expect(
        GameSave(
          winner.lesson,
          layout: winner.layout,
          opticalData: last,
        ).parValue(ParMeasure.parts),
        2,
      );
    },
  );

  test('two registers can capture and replace their values independently', () {
    final win = bitsWinningSave(bitsTwoSaved);
    final board = win.opticalBoard!;
    final layout = [
      for (final optic in board.initial) optic.at(optic.position),
    ];
    final both = board.capture(traceOptics(board, layout), board.initialData);
    expect(both.memory, {0: OpticalBit.zero, 2: OpticalBit.zero});
    final changed = both.changeSource(OpticalBit.one);
    final lowerOnly = [layout[0], layout[1]];
    final replaced = board.capture(
      traceOptics(board, lowerOnly, data: changed),
      changed,
    );
    expect(replaced.memory, {0: OpticalBit.one, 2: OpticalBit.zero});
    expect(
      traceOptics(
        board,
        win.layout,
        data: board.send(win.layout, board.initialData),
      ).solves(board),
      isFalse,
    );
  });

  test('the previous version 14 register format still reloads', () {
    final win = bitsWinningSave(bitsSendAgain);
    final old = win.toJson()
      ..['opticalData'] = {'stored': 'zero', 'sent': true};
    final restored = GameSave.fromJson(jsonDecode(jsonEncode(old)));
    expect(restored.solved, isTrue);
    expect(restored.opticalData.memory, {0: OpticalBit.zero});
    expect(restored.opticalData.sent, isTrue);
  });

  test(
    'retired word-on-one-line boards reopen without losing other progress',
    () {
      const previous = {
        'bits.branch-out': 'bits.breakout',
        'bits.wrong-lane': 'bits.wrong-width',
        'bits.audit-pair-lanes': 'bits.audit-pair',
        'bits.audit-register-bit': 'bits.audit-register',
        'bits.three-desks-bit': 'bits.three-desks',
        'bits.dark-audit-bit': 'bits.dark-audit',
      };
      final progress = bitsGroup.fold(readyForBits(), (progress, level) {
        return progress.recordEndless(bitsWinningSave(level));
      });
      final json =
          jsonDecode(jsonEncode(progress.toJson())) as Map<String, dynamic>;
      final results = json['endlessResults'] as Map;
      for (final board in json['endlessBoards'] as List) {
        final old = previous[board['board']];
        if (old == null) continue;
        results[old] = results.remove(board['board']);
        board['board'] = old;
        if (old == 'bits.three-desks') {
          board['opticalData'] = {
            'source': 2,
            'memory': {'0': 4},
            'sent': true,
          };
        }
      }
      final restored = TutorialProgress.fromJson(json);
      for (final level in bitsGroup) {
        expect(
          restored.isEndlessComplete(level),
          !previous.containsKey(level.lesson.id),
          reason: level.title,
        );
      }
      expect(restored.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
      expect(restored.isEndlessUnlocked(bitsBranchOut), isTrue);
    },
  );

  test(
    'Three Desks requires an older stored bit, power off and two remote copies',
    () {
      final win = bitsWinningSave(bitsThreeDesks);
      final board = win.opticalBoard!;
      final good = win.opticalData.edited().switchSelector();
      expect(board.send(win.layout, good).acceptedSends, 1);
      expect(
        board.send(win.layout, good.changeSource(OpticalBit.one)).acceptedSends,
        0,
      );
      expect(
        board.send(win.layout, good.store(0, OpticalBit.zero)).acceptedSends,
        0,
      );
      final powerOn = [board.initial.first.rotate(), ...win.layout.skip(1)];
      expect(board.send(powerOn, good).acceptedSends, 0);
      final blockedInput = [
        board.initial.first.at(const FloorPoint(2.5, 3.5)),
        ...win.layout.skip(1),
      ];
      expect(board.send(blockedInput, good).acceptedSends, 0);
      final first = board.send(win.layout, good);
      final withoutRepeater = [win.layout.first, win.layout.last];
      final remote = board.send(withoutRepeater, first.switchSelector());
      expect(remote.acceptedSends, 1);
      expect(
        traceOptics(board, withoutRepeater, data: remote).solves(board),
        isFalse,
      );
    },
  );

  test(
    'gate boards require the intended routes and pass their input cases',
    () {
      for (final level in [
        bitsBothOnes,
        bitsDarkIsMissing,
        bitsSharedPermit,
        bitsExactlyOne,
        bitsCompareCopies,
        bitsChangeDetector,
      ]) {
        final wins = freeGridWins(level.lesson);
        expect(wins, isNotEmpty, reason: level.title);
        for (final win in wins) {
          expect(
            win.parValue(ParMeasure.parts),
            level.par!.target,
            reason: level.title,
          );
          expect(
            win.opticalTrace!.caseResults,
            everyElement(isTrue),
            reason: level.title,
          );
          expect(
            win.opticalTrace!.gateOutputs.length,
            win.opticalBoard!.gates.length,
          );
        }
      }
      expect(
        bitsWinningSave(bitsSharedPermit).opticalTrace!.caseResults,
        hasLength(8),
      );
      expect(
        bitsWinningSave(bitsChangeDetector).opticalTrace!.caseResults,
        hasLength(4),
      );
    },
  );

  test('an inverter flips valid bits at their original strength', () {
    const inverter = Optic('I1', OpticKind.inverter, FloorPoint(4, 2));
    for (final (sent, expected) in [
      (OpticalBit.zero, OpticalBit.one),
      (OpticalBit.one, OpticalBit.zero),
      (null, null),
      (OpticalBit.conflict, null),
    ]) {
      final board = OpticalLevel(
        title: 'Inverter test',
        laser: const FloorPoint(1, .5),
        laserFoot: const FloorPoint(.5, .5),
        direction: BeamDirection.east,
        additionalSources: [
          OpticalSource(
            'Input',
            const FloorPoint(1, 2),
            const FloorPoint(.5, 2),
            BeamDirection.east,
            power: 50,
            payload: sent,
          ),
        ],
        receivers: const [
          OpticalReceiver('Output', FloorPoint(7, 2), BeamDirection.east),
        ],
        goal: const {0},
        initial: const [inverter],
        floor: const math.Rectangle<double>(0, 0, 8, 4),
        tileSize: 1,
      );
      final trace = traceOptics(board, board.initial);
      expect(trace.receivedBit(0), expected, reason: sent?.label);
      expect(trace.receivedPower(0), expected == null ? 0 : .5);
      expect(traceOptics(board, [inverter.rotate()]).receivedPower(0), 0);
    }
  });

  test('one inverter can flip two copies before their fork', () {
    final start = GameSave(bitsTwoForOne.lesson);
    final solved = bitsWinningSave(bitsTwoForOne);
    final board = solved.opticalBoard!;
    final matcher = board.wordMatcher!;
    expect(start.opticalTrace!.receivedWord(matcher), isNull);
    expect(solved.opticalTrace!.receivedWord(matcher), const OpticalWord(12));
    expect(
      traceOptics(board, [
        ...solved.layout.take(5),
        solved.layout.last.rotate(),
      ]).receivedWord(matcher),
      isNull,
    );
  });

  test('the final matcher needs all four lanes from the same source', () {
    final solved = bitsWinningSave(bitsAlternating);
    final board = solved.opticalBoard!;
    final matcher = board.wordMatcher!;
    final trace = solved.opticalTrace!;
    expect(trace.receivedWord(matcher), const OpticalWord(5));
    final inputs = trace.segments.where(
      (beam) => matcher.owns(beam.receiver ?? -1),
    );
    expect(inputs, hasLength(4));
    expect(inputs.every((beam) => beam.source == 0), isTrue);
    for (final removed in ['S3', 'I1']) {
      expect(
        traceOptics(
          board,
          solved.layout.where((optic) => optic.id != removed).toList(),
        ).solves(board),
        isFalse,
      );
    }
  });

  test('the shared-light fixtures resolve on the legal snap grid', () {
    for (final level in [
      bitsSameBitTwice,
      bitsConflictingLight,
      bitsSharedSupply,
    ]) {
      final stats = FreeGridSearch();
      final wins = freeGridWins(level.lesson, stats: stats);
      expect(wins, isNotEmpty, reason: '${level.title} after $stats');
      expect(
        wins.map((save) => save.parValue(ParMeasure.parts)),
        everyElement(level.par!.target),
        reason: level.title,
      );
    }
  });

  test('all three word puzzles accept alternate routing placements', () {
    final alternatePositions = {
      bitsOnlyOne: {
        'S1': const FloorPoint(4, 2),
        'S2': const FloorPoint(4, 4),
        'S3': const FloorPoint(4, 5),
        'M1': const FloorPoint(4, 6),
        'I1': const FloorPoint(7, 4),
      },
      bitsTwoForOne: {
        'S1': const FloorPoint(3, 2),
        'S3': const FloorPoint(3, 5),
        'M1': const FloorPoint(3, 6),
        'I1': const FloorPoint(3, 3),
      },
      bitsAlternating: {
        'S3': const FloorPoint(8, 2),
        'M2': const FloorPoint(8, 5),
      },
    };
    for (final MapEntry(key: level, value: positions)
        in alternatePositions.entries) {
      final solved = bitsWinningSave(level);
      final board = solved.opticalBoard!;
      final layout = [
        for (final optic in solved.layout)
          if (positions[optic.id] case final position?)
            optic.at(position)
          else
            optic,
      ];
      for (final optic in layout) {
        expect(board.canPlace(optic, layout), isTrue, reason: level.title);
      }
      final alternate = GameSave(level.lesson, layout: layout);
      expect(alternate.solved, isTrue, reason: level.title);
      expect(alternate.parValue(ParMeasure.parts), level.par!.target);
    }
  });

  test(
    'a stowed part keeps its ID and orientation without occupying space',
    () {
      final win = bitsWinningSave(bitsOnlyOne);
      final board = win.opticalBoard!;
      final inverter = win.layout.last;
      final layout = [
        ...win.layout.take(4),
        inverter.rotate().at(const FloorPoint(3, 5), inTray: true),
      ];
      final save = GameSave(win.lesson, layout: layout);
      expect(
        save.opticalTrace!.receivedWord(board.wordMatcher!),
        const OpticalWord(0),
      );
      expect(board.canPlace(layout[2], layout), isTrue);
      final restored = GameSave.fromJson(jsonDecode(jsonEncode(save.toJson())));
      expect(restored.layout.last.id, inverter.id);
      expect(restored.layout.last.inTray, isTrue);
      expect(restored.layout.last.turned, isTrue);
      expect(restored.parValue(ParMeasure.parts), 4);

      // A missing tray flag in a pre-tray save still describes a placed optic.
      final previous = GameSave.fromJson(jsonDecode(jsonEncode(win.toJson())));
      expect(previous.solved, isTrue);
      expect(previous.layout.every((optic) => !optic.inTray), isTrue);
    },
  );

  test('old Wire access survives and fresh progress goes through Bits', () {
    final fresh = readyForBits();
    expect(fresh.isEndlessUnlocked(bitsOneBit), isTrue);
    expect(fresh.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    final legacy = TutorialProgress.fromJson(
      fresh.toJson()
        ..remove('legacyWireAccess')
        ..remove('wireAccessEarned'),
    );
    expect(legacy.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
    expect(TutorialProgress.fromJson(legacy.toJson()).legacyWireAccess, isTrue);
    final oldBitsPreview = bitsGroup.take(5).fold(fresh, (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    expect(oldBitsPreview.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    expect(
      TutorialProgress.fromJson(oldBitsPreview.toJson())
          .isEndlessGroupUnlocked(EndlessGroup.wire),
      isFalse,
    );
    expect(
      TutorialProgress.fromJson(
        oldBitsPreview.toJson()..remove('wireAccessEarned'),
      ).isEndlessGroupUnlocked(EndlessGroup.wire),
      isTrue,
    );
    final branchPreview = bitsGroup.take(10).fold(fresh, (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    expect(branchPreview.isEndlessUnlocked(bitsInverter), isTrue);
    expect(branchPreview.isEndlessUnlocked(bitsOnlyOne), isFalse);
    final wordPreview = bitsGroup.take(17).fold(fresh, (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    expect(wordPreview.isEndlessUnlocked(bitsPoweredCopy), isTrue);
    expect(wordPreview.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    expect(
      TutorialProgress.fromJson(
        wordPreview.toJson()..['wireAccessEarned'] = true,
      ).isEndlessGroupUnlocked(EndlessGroup.wire),
      isTrue,
    );
    final finished = bitsGroup.fold(fresh, (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    expect(finished.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
  });

  test('each Bits side puzzle opens when its own parent is solved', () {
    final sides = bitsGroup.where((level) => level.parent != null).toList();
    expect(sides.map((level) => level.sideLabel), [
      'A',
      'B',
      'C',
      'D',
      'E',
      'F',
      'G',
    ]);
    var progress = readyForBits();
    for (final main in bitsGroup.where((level) => level.parent == null)) {
      for (final side in sides) {
        expect(
          progress.isEndlessUnlocked(side),
          progress.isEndlessComplete(side.parent!) &&
              side.prerequisites.every(progress.isEndlessComplete),
        );
      }
      progress = progress.recordEndless(bitsWinningSave(main));
    }
    expect(progress.isEndlessUnlocked(bitsLiveHandoff), isFalse);
    progress = progress.recordEndless(bitsWinningSave(bitsLiveCopy));
    expect(sides.every(progress.isEndlessUnlocked), isTrue);
  });

  test(
    'Bits side replays need their active parts and exercise the special rules',
    () {
      final sides = bitsGroup.where((level) => level.parent != null);
      for (final level in sides) {
        final win = bitsWinningSave(level);
        final board = win.opticalBoard!;
        for (final part in win.layout) {
          final reduced = win.layout
              .where((candidate) => candidate != part)
              .toList();
          expect(
            traceOptics(board, reduced).solves(board),
            isFalse,
            reason: '${level.title} without ${part.id}',
          );
        }
      }
      final audit = bitsWinningSave(bitsDarkAudit);
      final withGuardLit = traceOptics(
        audit.opticalBoard!,
        audit.layout.take(2).toList(),
      );
      expect(withGuardLit.receivedBit(1), OpticalBit.one);
      expect(withGuardLit.lit, contains(2));

      final live = bitsWinningSave(bitsLiveCopy);
      final board = live.opticalBoard!;
      expect(
        traceOptics(board, [live.layout.first]).interruptsAlarm(board),
        isFalse,
      );
      expect(
        traceOptics(board, [
          live.layout.last.at(const FloorPoint(4, 2)),
        ]).interruptsAlarm(board),
        isTrue,
      );
      final brownout = bitsWinningSave(bitsBrownout);
      final overfed = traceOptics(
        brownout.opticalBoard!,
        brownout.layout.take(2).toList(),
      );
      expect(overfed.receivedPower(1), 1.5);
      expect(brownout.opticalTrace!.receivedPower(1), 1);
      expect(
        bitsWinningSave(bitsEitherInput).opticalTrace!.caseResults,
        List.filled(4, true),
      );
    },
  );

  test('Live Handoff needs the standby beam before diverting the bit', () {
    final level = bitsLiveHandoff;
    final win = bitsWinningSave(level);
    final board = win.opticalBoard!;
    for (var parts = 0; parts <= win.layout.length; parts++) {
      expect(
        traceOptics(
          board,
          win.layout.take(parts).toList(),
        ).interruptsAlarm(board),
        isFalse,
      );
    }
    final diversion = win.layout[2];
    expect(traceOptics(board, [diversion]).interruptsAlarm(board), isTrue);
    expect(traceOptics(board, [diversion, win.layout.last]).lit, {1, 2});
    expect(win.solved, isTrue);
  });

  test('saved fixed-route Bits wins survive with updated Parts scores', () {
    final sendAgain = bitsWinningSave(bitsSendAgain);
    final previousSend = GameSave(
      bitsSendAgain.lesson,
      layout: [
        for (final optic in sendAgain.opticalBoard!.initial) optic.rotate(),
      ],
      opticalData: sendAgain.opticalData,
    );
    final completed = bitsGroup.fold(readyForBits(), (progress, level) {
      return progress.recordEndless(
        level == bitsSendAgain ? previousSend : bitsWinningSave(level),
      );
    });
    final json =
        jsonDecode(jsonEncode(completed.toJson())) as Map<String, dynamic>;
    final results = json['endlessResults'] as Map;
    final previousScores = {
      bitsSendAgain: 0,
      bitsSameBitTwice: 0,
      bitsOnlyOne: 2,
      bitsTwoForOne: 1,
      bitsAlternating: 2,
    };
    for (final MapEntry(key: level, value: parts) in previousScores.entries) {
      results[level.lesson.id] = {
        'revision': 1,
        'stars': <String>[],
        'bestPar': {'parts': parts},
      };
    }
    final restored = TutorialProgress.fromJson(json);
    expect(bitsGroup.every(restored.isEndlessComplete), isTrue);
    expect(restored.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
    for (final level in previousScores.keys) {
      final result = restored.resultFor(level)!;
      expect(result.revision, level.fixtureRevision);
      expect(
        result.bestPar[ParMeasure.parts],
        level == bitsSendAgain ? 2 : level.par!.target,
      );
    }
    final replayed = restored.recordEndless(sendAgain);
    expect(replayed.resultFor(bitsSendAgain)!.bestPar[ParMeasure.parts], 0);
  });

  test('retired packer fixtures reopen only the redesigned section', () {
    final completed = bitsGroup.fold(readyForBits(), (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    const previousIds = {
      'bits.only-one': 'bits.pack-four',
      'bits.two-for-one': 'bits.missing-zero',
      'bits.alternating': 'bits.three-zeros',
    };
    final json =
        jsonDecode(jsonEncode(completed.toJson())) as Map<String, dynamic>;
    final results = json['endlessResults'] as Map;
    for (final row in json['endlessBoards'] as List) {
      final save = row as Map;
      final previous = previousIds[save['board']];
      if (previous != null) {
        results[previous] = results.remove(save['board']);
        save['board'] = previous;
      }
    }
    final restored = TutorialProgress.fromJson(json);
    expect(restored.isEndlessComplete(bitsSharedSupply), isTrue);
    expect(restored.isEndlessUnlocked(bitsOnlyOne), isTrue);
    expect(restored.isEndlessComplete(bitsOnlyOne), isFalse);
    expect(restored.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
  });

  for (final size in [const Size(667, 375), const Size(568, 320)]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets(
        'plays all Bits boards at ${size.width.toInt()} and $scale× text',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await playBitsPath(tester, MemoryStore());
        },
      );
    }
  }
  testWidgets('reduced motion shows the same final reception states', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await playBitsPath(tester, MemoryStore());
  });
}
