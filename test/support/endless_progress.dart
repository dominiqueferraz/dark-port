import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'assembly_arrangements.dart';
import 'board_arrangements.dart';

/// Supply real winning saves before a fixture exercised by a walkthrough.
TutorialProgress completeEndless(
  Iterable<EndlessLevel> levels, {
  TutorialProgress? progress,
}) {
  var updated = progress ?? TutorialProgress.empty;
  for (final level in levels) {
    final lesson = level.lesson!;
    final save = switch (lesson) {
      WiredLesson(:final board) => GameSave.fromSignal(
        lesson,
        wiredArrangements(board).firstWhere((state) => state.solved),
      ),
      OpticalLesson(:final board, :final wiredBoard) => _opticalWin(
        lesson,
        board,
        wiredBoard == null
            ? null
            : wiredArrangements(wiredBoard).firstWhere((state) => state.solved),
      ),
      AssemblyLesson(:final fixture) => GameSave(
        lesson,
        assembly: smallAssemblies(fixture).firstWhere(fixture.solves),
        assemblyInstalled: true,
      ),
    };
    expect(save.solved, isTrue, reason: level.title);
    updated = updated.recordEndless(save);
  }
  return updated;
}

GameSave _opticalWin(
  OpticalLesson lesson,
  OpticalLevel board,
  SignalBoardState? wiring,
) {
  final layout = opticalArrangements(
    board,
    designs: board.initial.any((optic) => optic.fabricationSocket != null)
        ? splitterDesigns()
        : const [],
  ).firstWhere((layout) => traceOptics(board, layout).solves(board));
  return wiring == null
      ? GameSave(lesson, layout: layout)
      : GameSave.fromSignal(lesson, wiring, layout: layout);
}

Future<void> unlockEndless(
  GameStore store,
  EndlessLevel level, {
  TutorialProgress? progress,
}) async {
  await store.write(
    completeEndless(
      level.group.levels
          .takeWhile((candidate) => candidate != level)
          .where((candidate) => candidate.variantOf == null),
      progress: progress ?? await store.load(),
    ),
  );
}
