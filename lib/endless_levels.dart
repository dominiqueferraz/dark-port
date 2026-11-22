import 'groups/bits_group.dart';
import 'groups/light_group.dart';
import 'groups/wire_group.dart';
import 'optical_bay.dart';
import 'tutorial.dart';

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

enum EndlessRole { intro, test, twist, review, capstone, optional, challenge }

class EndlessLevel {
  const EndlessLevel({
    required this.group,
    required this.number,
    required this.title,
    required this.lesson,
    this.section,
    this.role,
    this.parent,
    this.prerequisites = const [],
    this.sideLabel,
    this.par,
    this.fixtureRevision = 1,
    this.teachingBoard = false,
    this.solutionConditions = const {},
    this.classifyOpticalSolution,
  });

  final EndlessGroup group;
  final int number;
  final String title;
  final TutorialLesson lesson;
  final String? section;
  final EndlessRole? role;
  final EndlessLevel? parent;
  final List<EndlessLevel> prerequisites;
  final String? sideLabel;
  final ({ParMeasure measure, int target})? par;
  final int fixtureRevision;
  final bool teachingBoard;
  final Map<String, String> solutionConditions;
  final String? Function(OpticalTrace)? classifyOpticalSolution;

  static const completionStarCondition = 'Complete this puzzle.';
  static const parStarCondition = 'Meet or beat par.';
  Iterable<String> get solutionIds => solutionConditions.keys;

  Map<String, String> get bonusStarConditions => solutionConditions;
}

enum EndlessGroup {
  light(1, 'Light', 'Light (medium)'),
  bits(2, 'Bits', 'Bits'),
  wire(3, 'Wire', 'Wire (medium)');

  const EndlessGroup(this.number, this.title, this.titleKey);

  final int number;
  final String title;
  final String titleKey;

  List<EndlessLevel> get levels => switch (this) {
    light => lightGroup,
    bits => bitsGroup,
    wire => wireGroup,
  };

  String sheetNumber(EndlessLevel level) =>
      '$number.${level.sideLabel ?? level.number}';
}

final endlessLevelsByLessonId = Map<String, EndlessLevel>.unmodifiable({
  for (final group in EndlessGroup.values)
    for (final level in group.levels) level.lesson.id: level,
});
