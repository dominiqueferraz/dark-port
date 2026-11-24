import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bits_fixtures.dart';
import 'support/board_arrangements.dart';
import 'support/light_fixtures.dart';
import 'support/optical_replay.dart';
import 'support/radio_fixtures.dart';
import 'support/wire_fixtures.dart';

void main() {
  test('only puzzles with cheaper winning routes offer par stars', () {
    final moreExpensiveWins = {
      lightHalfPower: _opticalAlternative(lightWinningSave(lightHalfPower), {
        'M1': (const FloorPoint(3, 4), false),
        'S1': (const FloorPoint(6, 4), false),
      }),
      bitsSendAgain: _opticalAlternative(bitsWinningSave(bitsSendAgain), {
        'M1': (const FloorPoint(3.5, 4.5), true),
      }),
      bitsAuditRegister: _opticalAlternative(
        bitsWinningSave(bitsAuditRegister),
        {
          'S1': (const FloorPoint(2, 2), false),
          'M1': (const FloorPoint(2, 4), false),
        },
      ),
      bitsPoweredCopy: _opticalAlternative(bitsWinningSave(bitsPoweredCopy), {
        'S1': (const FloorPoint(3, 2), true),
      }),
      bitsTwoSaved: _opticalAlternative(bitsWinningSave(bitsTwoSaved), {
        'M1': (const FloorPoint(2.5, 2.5), true),
      }),
      bitsThreeDesks: _opticalAlternative(bitsWinningSave(bitsThreeDesks), {
        'M1': (const FloorPoint(4, 6), false),
      }),
      wireCableGolf: _longerCableGolf(),
      wireNightLights: wirePowerWin(wireNightLights, cascade: true),
      radioRelayMast: radioWinningSave(radioRelayMast),
      radioCoverageGolf: radioWinningSave(radioCoverageGolf),
    };

    var progress = TutorialProgress.empty;
    final levels = EndlessGroup.values.expand((group) => group.levels).toList();
    expect(
      levels.where((level) => level.parChallenge != null),
      unorderedEquals(moreExpensiveWins.keys),
    );

    for (final level in levels) {
      final reason = '${level.group.sheetNumber(level)} ${level.title}';
      final reference = switch (level.group) {
        EndlessGroup.light => lightWinningSave(level),
        EndlessGroup.bits => bitsWinningSave(level),
        EndlessGroup.wire => wireWinningSave(level),
        EndlessGroup.radio => switch (level) {
          final sheet when sheet == radioRelayMast => relayMastTrunkSolve(),
          final sheet when sheet == radioCoverageGolf =>
            coverageGolfOneMastSolve(),
          _ => radioWinningSave(level),
        },
      };
      expect(progress.isEndlessUnlocked(level), isTrue, reason: reason);
      expect(reference.solved, isTrue, reason: reason);
      final par = level.parChallenge;
      if (par != null) {
        final higherCost = moreExpensiveWins[level]!;
        expect(higherCost.solved, isTrue, reason: reason);
        expect(
          higherCost.parValue(par.measure),
          greaterThan(par.target),
          reason: reason,
        );
        expect(reference.parValue(par.measure), par.target, reason: reason);

        progress = progress.recordEndless(higherCost);
        expect(progress.isEndlessComplete(level), isTrue, reason: reason);
        expect(
          _parStars(progress, level).single.earned,
          isFalse,
          reason: reason,
        );
      }

      progress = progress.recordEndless(reference);
      expect(progress.isEndlessComplete(level), isTrue, reason: reason);
      expect(
        _parStars(progress, level).map((star) => star.earned),
        par == null ? isEmpty : [true],
        reason: reason,
      );
    }

    // Older builds saved reference counts as earned par scores.
    final save = progress.toJson();
    final results = save['endlessResults'] as Map<String, Object>;
    for (final level in levels.where((level) => level.parChallenge == null)) {
      if (level.par case (:final measure, :final target)) {
        results[level.lesson.id] = {
          'revision': level.fixtureRevision,
          'stars': [...?progress.resultFor(level)?.stars],
          'bestPar': {measure.name: target},
        };
      }
    }
    final restored = TutorialProgress.fromJson(save);
    for (final level in levels) {
      final reason = '${level.group.sheetNumber(level)} ${level.title}';
      expect(restored.isEndlessComplete(level), isTrue, reason: reason);
      expect(
        restored.starsFor(level),
        progress.starsFor(level),
        reason: reason,
      );
      expect(
        restored.resultFor(level)?.bestPar,
        progress.resultFor(level)?.bestPar,
        reason: reason,
      );
    }
  });
}

Iterable<SolutionStar> _parStars(
  TutorialProgress progress,
  EndlessLevel level,
) =>
    progress.starsFor(level).where((star) => star.kind == SolutionStarKind.par);

GameSave _opticalAlternative(
  GameSave reference,
  Map<String, (FloorPoint, bool)> changes,
) {
  final board = reference.opticalBoard!;
  final layout = [
    for (final optic in reference.layout)
      if (changes[optic.id] case (final point, final turned))
        (optic.turned == turned ? optic : optic.rotate()).at(point)
      else
        optic,
  ];
  for (final optic in layout.where((optic) => !optic.inTray && !optic.fixed)) {
    expect(
      board.canPlace(optic, layout),
      isTrue,
      reason: '${board.title} ${optic.id}',
    );
  }
  var data = reference.opticalData;
  if (data.sent) {
    data = data.edited();
    if (data.selectorB) data = data.switchSelector();
    data = board.send(layout, data);
    for (final _ in board.sendSteps.skip(1)) {
      data = board.send(layout, data.switchSelector());
    }
  } else {
    expect(
      opticalReplay(
        board,
        layout,
        start: GameSave.starting(reference.lesson).layout,
      ),
      isNotNull,
      reason: board.title,
    );
  }
  return GameSave(reference.lesson, layout: layout, opticalData: data);
}

GameSave _longerCableGolf() {
  final reference = wireWinningSave(wireCableGolf);
  return wiredArrangements(reference.wiredBoard!, freeGrid: true)
      .where((state) => state.solved)
      .map((state) => GameSave.fromSignal(reference.lesson, state))
      .firstWhere(
        (win) =>
            win.parValue(ParMeasure.cable) >
            reference.parValue(ParMeasure.cable),
      );
}
