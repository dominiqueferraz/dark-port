import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial.dart';

import 'assembly_arrangements.dart';
import 'board_arrangements.dart';

SignalLink routingLead(
  String from,
  String to, {
  int output = 0,
  int input = 0,
}) => (from: from, to: to, input: input, output: output);

Iterable<GameSave> routingReplays(EndlessLevel level) sync* {
  final lesson = level.lesson!;
  if (lesson is WiredLesson) {
    final fixture = lesson.board.fabrication;
    if (fixture == null) {
      yield* wiredArrangements(lesson.board)
          .where((state) => state.solved)
          .map((state) => GameSave.fromSignal(lesson, state));
      return;
    }
    final design = smallAssemblies(fixture).firstWhere(fixture.solves);
    final positions = {
      ...lesson.board.initialPositions,
      'mirror': const SignalPoint(4, 1),
      if (level == EndlessLevel.routedDimmedRelease)
        'broadcaster': const SignalPoint(8.5, 3.5),
    };
    yield GameSave(
      lesson,
      positions: positions,
      flipped: const {'mirror'},
      assembly: design,
      assemblyInstalled: true,
      links: [
        routingLead('mainFeed', 'case'),
        routingLead('enableFeed', 'emitter'),
        routingLead('pickup', 'case', input: 1),
        if (level == EndlessLevel.routedDimmedRelease)
          routingLead('case', 'broadcaster')
        else ...[
          routingLead('case', 'loadA'),
          routingLead('case', 'loadB', output: 1),
        ],
      ],
    );
    return;
  }
  if (lesson is AssemblyLesson) {
    final fixture = lesson.fixture;
    final design = smallAssemblies(fixture).firstWhere(fixture.solves);
    yield GameSave(lesson, assembly: design, assemblyInstalled: true);
    return;
  }
  final optical = lesson as OpticalLesson;
  final board = optical.board;
  final cases =
      board.initial.any((part) => part.kind == OpticKind.workbenchSplitter)
      ? splitterDesigns()
      : const <SplitterBlueprint>[];
  final layout = opticalArrangements(
    board,
    designs: cases,
  ).firstWhere((layout) => traceOptics(board, layout).solves(board));
  final wired = optical.wiredBoard;
  if (wired == null) {
    yield GameSave(lesson, layout: layout);
    return;
  }
  yield* wiredArrangements(wired)
      .where((state) => state.solved)
      .map((state) => GameSave.fromSignal(lesson, state, layout: layout))
      .where((state) => state.solved);
}
