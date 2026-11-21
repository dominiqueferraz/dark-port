import 'dart:convert';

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
import 'support/memory_store.dart';

void main() {
  test('all five fixtures start open for edits and solve at par', () {
    for (final level in bitsGroup) {
      final start = GameSave(level.lesson);
      final win = bitsWinningSave(level);
      expect(start.solved, isFalse, reason: level.title);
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
      final conflicting = OpticalTrace(
        poweredTrace.segments,
        poweredTrace.lit,
        sourceBits: const [OpticalBit.conflict, null],
      );
      expect(register.capture(conflicting, emptyOpticalData).storedBit, isNull);
      expect(register.capture(conflicting, captured), captured);
      expect(register.capture(startTrace, captured), captured);

      final quietTrace = traceOptics(board, win.layout);
      expect(quietTrace.receivedBit(register.input), isNull);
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

  test('both split branches copy zero and disagreeing arrivals conflict', () {
    final split = bitsWinningSave(bitsCopyLight).opticalTrace!;
    for (final index in [0, 1]) {
      expect(split.receivedBit(index), OpticalBit.zero);
      expect(split.receivedPower(index), .5);
    }
    final win = bitsWinningSave(bitsSameBitTwice);
    final agreement = win.opticalTrace!;
    expect(agreement.receivedBit(0), OpticalBit.one);
    final conflict = OpticalTrace(
      agreement.segments,
      agreement.lit,
      sourceBits: const [OpticalBit.zero, OpticalBit.one],
    );
    expect(conflict.receivedPower(0), 1);
    expect(conflict.receivedBit(0), OpticalBit.conflict);
    expect(conflict.solves(win.opticalBoard!), isFalse);
  });

  test('bit motion forks at the splitter and lands at each matcher', () {
    final start = GameSave(bitsCopyLight.lesson);
    final solved = bitsWinningSave(bitsCopyLight);
    final trace = solved.opticalTrace!;
    final travel = OpticalBitTravel.between(
      start.opticalTrace!,
      trace,
      previousStoredBit: null,
    )!;
    final fork = trace.segments.indexWhere((beam) => beam.toOptic == 'S1');
    final outgoing = [
      for (final (index, beam) in trace.segments.indexed)
        if (beam.fromOptic == 'S1') travel.legs[index]!,
    ];
    expect(outgoing, hasLength(2));
    for (final leg in outgoing) {
      expect(leg.bit, OpticalBit.zero);
      expect(leg.start, travel.legs[fork]!.end);
    }
    expect(travel.approaching(0, travel.position(0)), isTrue);
    expect(travel.approaching(1, travel.position(0)), isTrue);
    expect(travel.approaching(0, travel.position(1)), isFalse);
    expect(travel.approaching(1, travel.position(1)), isFalse);
    expect(
      OpticalBitTravel.between(trace, trace, previousStoredBit: null),
      isNull,
    );
  });

  test('old Wire access survives and fresh progress goes through Bits', () {
    final fresh = readyForBits();
    expect(fresh.isEndlessUnlocked(bitsOneBit), isTrue);
    expect(fresh.isEndlessGroupUnlocked(EndlessGroup.wire), isFalse);
    final legacy = TutorialProgress.fromJson(
      fresh.toJson()..remove('legacyWireAccess'),
    );
    expect(legacy.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
    expect(TutorialProgress.fromJson(legacy.toJson()).legacyWireAccess, isTrue);
    final finished = bitsGroup.fold(fresh, (progress, level) {
      return progress.recordEndless(bitsWinningSave(level));
    });
    expect(finished.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
  });

  for (final size in [const Size(667, 375), const Size(568, 320)]) {
    testWidgets('plays all five Bits boards at ${size.width.toInt()}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await playBitsPath(tester, MemoryStore());
    });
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
