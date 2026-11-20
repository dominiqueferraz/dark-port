import 'assembly.dart';
import 'endless_boards.dart' show antennaTestBoard;
import 'optical_bay.dart';
import 'signal_board.dart';
import 'wired_boards.dart';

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

  /// A wired pickup's transmitter ID and the optical receiver that powers it.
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

final firstReflection = OpticalLesson(
  'bay.reflection',
  reflectionLesson,
  objective: 'Light the latch.',
  goal: 'Get the laser beam into the latch.',
  notes: [
    'A mirror turns the beam 90°. The line across the mirror shows its reflecting face.',
    'Drag the loose mirror until a placement ring appears. Tap either mirror to turn it a quarter turn.',
    'Two bolts mark the anchored mirror. It can turn in place.',
    'Pinch the board to zoom in, then drag open space to scroll.',
  ],
);
final dividedBeam = OpticalLesson(
  'bay.splitting',
  splittingLesson,
  objective: 'Light both latches.',
  goal: 'Light Latch A and Latch B at the same time.',
  notes: [
    'A splitter makes two thinner beams. Half goes straight and half turns 90°.',
    'Tap the loose splitter to change which way the reflected beam turns.',
  ],
);
final opticalInterlock = OpticalLesson(
  'bay.interlock',
  sealedOpticalBay,
  objective: 'Light both latches. Keep the alarm lit.',
  goal: 'Light Latch A and Latch B. Keep the alarm lit after every move.',
  notes: [
    'If the alarm goes dark, the attempt fails. Undo or reset to recover.',
    'The hatched baffle blocks any beam that reaches it.',
  ],
);
final patchLead = WiredLesson(
  'line.patch',
  patchLeadBoard,
  title: 'Patch Lead',
  objective: 'Power Lamp B.',
  goal: 'Power Lamp B with 90–110 u.',
  notes: [
    'Find Lamp B by matching its letter on the board and in Parts.',
    'Tap an output and an input in either order to preview a lead. Tap the second socket again to install it.',
    'The shaded diamond shows the output’s cable reach while you select it or move the part.',
    'A dashed cable is out of reach and carries no signal.',
    'Double-tap a cable on the board to detach it.',
  ],
);
final splitRatings = WiredLesson(
  'line.split',
  splitRatingsBoard,
  title: 'Split Ratings',
  objective: 'Power Load A and Load B.',
  goal: 'Power Load A with 90–110 u and Load B with 45–60 u.',
  notes: [
    'A splitter’s fraction shows the share sent to each output. A 2-way splitter sends half to each output and a 3-way splitter sends a third. The Parts tab shows the live output in units.',
    'A share can be split again. Stronger feeds draw thicker traces.',
  ],
);
final benchPad = WiredLesson(
  'line.pad',
  benchPadBoard,
  title: 'Bench Pad',
  objective: 'Bring the Meter to 30 u.',
  goal: 'Deliver exactly 30 u to the Meter.',
  notes: [
    'An attenuator subtracts its selected loss. Hold it to change the setting.',
    'Double-tap the attenuator to flip its sockets.',
  ],
);
final keepalive = WiredLesson(
  'line.keepalive',
  keepaliveBoard,
  title: 'Keepalive',
  objective: 'Power Service. Keep the alarm blocker powered.',
  goal: 'Deliver 30 u from Pilot to Service. Keep the alarm blocker at 25–35 u and finish with Beacon as its only source.',
  notes: [
    'The alarm blocker must stay within its band at every step. Changing Pilot’s output or a pad’s loss can trip the alarm. Undo or reset to recover.',
    'The alarm blocker has two inputs. Signals on both add together.',
    'Hold Pilot to adjust its output.',
  ],
);
final testLine = WiredLesson(
  'line.capstone',
  testLineBoard,
  title: 'Test Line',
  objective: 'Power all three loads. Keep the alarm blocker powered.',
  goal: 'Deliver 45–60 u to Terminal, 90–110 u to Recorder and 30 u from Pilot to Service. Keep the alarm blocker at 25–35 u and finish with Beacon as its only source.',
  notes: [
    'Pads in series add their losses.',
    'The alarm blocker must stay within range after every edit, including while you change its feed.',
  ],
);
final fanOut = WiredLesson(
  'line.fanout',
  fanOutBoard,
  title: 'Four-way fan-out',
  objective: 'Power all four loads.',
  goal: 'Deliver 75 u to each of North, East, South and West.',
  notes: [
    'The splitter’s fraction shows that each of its four outputs gets a quarter of the input.',
  ],
);

final tutorialAntennaTest = WiredLesson(
  'line.antenna',
  antennaTestBoard,
  title: 'Antenna Test',
  objective: 'Bring the test antenna online.',
  goal: 'Deliver at least 30 u on channel 12 to the test antenna.',
  notes: const [
    'Tap or drag the broadcaster to see four coverage rings. Each ring marks one grid step from the broadcaster.',
    'Radio loses 5 u per grid step. Read the arriving strength at the antenna.',
  ],
);

final requiredLessons = List<TutorialLesson>.unmodifiable([
  firstReflection,
  dividedBeam,
  opticalInterlock,
  patchLead,
  splitRatings,
  benchPad,
  keepalive,
  testLine,
  tutorialAntennaTest,
]);

final practiceLessons = Map<TutorialLesson, TutorialLesson>.unmodifiable({
  fanOut: splitRatings,
});

final lessonsById = Map<String, TutorialLesson>.unmodifiable({
  for (final lesson in [...requiredLessons, ...practiceLessons.keys])
    lesson.id: lesson,
});

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// A lesson's drawing-sheet number: its place on the required path, or its
/// parent's number with a letter for a practice branch.
String sheetNumber(TutorialLesson lesson) {
  final index = requiredLessons.indexOf(lesson);
  if (index >= 0) return _twoDigits(index + 1);
  return '${_twoDigits(requiredLessons.indexOf(practiceLessons[lesson]!) + 1)}A';
}

/// The sheet number with the size of the set, as a title block shows it.
String sheetOfSet(TutorialLesson lesson) =>
    '${sheetNumber(lesson)}/${_twoDigits(requiredLessons.length)}';
