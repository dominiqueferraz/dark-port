import 'groups/bits_group.dart';
import 'groups/light_group.dart';
import 'groups/radio_group.dart';
import 'groups/wire_group.dart';
import 'optical_bay.dart';
import 'tutorial.dart';
import 'signal_board_state.dart';

enum SolutionStarKind {
  completion('Completion'),
  par('Par'),
  bonusRoute('Bonus route');

  const SolutionStarKind(this.label);

  final String label;
}

typedef SolutionStar = ({SolutionStarKind kind, String condition, bool earned});

enum ParMeasure {
  parts,
  leads,
  // Store cable scores in hundredths of a grid unit.
  cable;

  num displayValue(int value) => this == cable ? value / 100 : value;
}

enum EndlessRole { intro, test, twist, review, capstone }

class EndlessLevel {
  const EndlessLevel({
    required this.group,
    required this.number,
    required this.title,
    required this.lesson,
    this.section,
    this.role,
    this.par,
    this.hasParChallenge = false,
    this.fixtureRevision = 1,
    this.teachingBoard = false,
    this.solutionConditions = const {},
    this.classifyOpticalSolution,
    this.classifyWiredSolution,
  });

  final EndlessGroup group;
  final int number;
  final String title;
  final TutorialLesson lesson;
  final String? section;
  final EndlessRole? role;

  /// The solver's target for the authored reference solution.
  final ({ParMeasure measure, int target})? par;
  final bool hasParChallenge;

  /// Award a star only when a winning route can finish above the target.
  ({ParMeasure measure, int target})? get parChallenge =>
      hasParChallenge ? par : null;
  final int fixtureRevision;
  final bool teachingBoard;
  final Map<String, String> solutionConditions;
  final String? Function(OpticalTrace)? classifyOpticalSolution;
  final String? Function(SignalBoardState)? classifyWiredSolution;

  static const completionStarCondition = 'Complete this puzzle.';
  static const parStarCondition = 'Meet or beat par.';
  Iterable<String> get solutionIds => solutionConditions.keys;

  Map<String, String> get bonusStarConditions => solutionConditions;
}

enum EndlessGroup {
  light(1, 'Light', 'Light (medium)'),
  bits(2, 'Bits', 'Bits'),
  wire(3, 'Wire', 'Wire (medium)'),
  radio(4, 'Radio', 'Radio');

  const EndlessGroup(this.number, this.title, this.titleKey);

  final int number;
  final String title;
  final String titleKey;

  List<EndlessLevel> get levels => switch (this) {
    light => lightGroup,
    bits => bitsGroup,
    wire => wireGroup,
    radio => radioGroup,
  };

  String sheetNumber(EndlessLevel level) => '$number.${level.number}';
}

final endlessLevelsByLessonId = Map<String, EndlessLevel>.unmodifiable({
  for (final group in EndlessGroup.values)
    for (final level in group.levels) level.lesson.id: level,
});
