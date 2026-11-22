import 'assembly.dart';
import 'optical_bay.dart';
import 'signal_board.dart';

sealed class TutorialLesson {
  const TutorialLesson(
    this.id, {
    required this.title,
    required this.objective,
    required this.goal,
    this.notes = const [],
    this.hints = const [],
  });

  final String id;
  final String title;

  /// The short aim shown on the lesson screen.
  final String objective;

  /// The full requirements, shown in the first-visit guide and the hint.
  final String goal;

  /// A short introduction to the relevant controls and mechanics.
  final List<String> notes;

  final List<String> hints;
}

class OpticalLesson extends TutorialLesson {
  OpticalLesson(
    super.id,
    this.board, {
    required super.objective,
    required super.goal,
    super.notes,
    super.hints,
    this.wiredBoard,
    this.wiredFeeds = const {},
  }) : super(title: board.title);

  final OpticalLevel board;
  final SignalBoard? wiredBoard;

  /// Maps each wired pickup's source ID to its optical receiver.
  /// A bit-matching receiver supplies power only when it accepts its input.
  final Map<String, int> wiredFeeds;
}

class WiredLesson extends TutorialLesson {
  const WiredLesson(
    super.id,
    this.board, {
    required super.title,
    required super.objective,
    required super.goal,
    super.notes,
    super.hints,
  });

  final SignalBoard board;
}

class AssemblyLesson extends TutorialLesson {
  const AssemblyLesson(
    super.id,
    this.fixture, {
    required super.title,
    required super.objective,
    required super.goal,
    super.notes,
    super.hints,
  });

  final AssemblyFixture fixture;
}
