import '../endless_levels.dart';
import '../radio_propagation.dart';
import '../signal_board.dart';
import '../tutorial.dart';

const _mastLead = (from: 'feed', to: 'mast', input: 0, output: 0);

SignalDevice _feed(SignalPoint position, int reach) => SignalDevice(
  'feed',
  'Feed',
  SignalDeviceKind.transmitter,
  position,
  strength: 60,
  cableRange: reach,
  fixed: true,
);

SignalDevice _mast(SignalPoint position, int coverage) => SignalDevice(
  'mast',
  'Broadcaster',
  SignalDeviceKind.broadcaster,
  position,
  radioRange: coverage,
);

SignalDevice _antenna(
  SignalPoint position,
  double minimum, {
  String id = 'antenna',
  String name = 'Antenna',
  double? maximum,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.antenna,
  position,
  minimumStrength: minimum,
  maximumStrength: maximum,
  fixed: true,
);

EndlessLevel _coveragePuzzle({
  required int number,
  required String id,
  required String title,
  required EndlessRole role,
  required SignalDevice feed,
  required SignalDevice mast,
  required List<SignalDevice> antennas,
  required String objective,
  required String goal,
  required List<String> hints,
  List<String> notes = const [],
}) => EndlessLevel(
  group: EndlessGroup.radio,
  number: number,
  title: title,
  section: 'A',
  role: role,
  par: (measure: ParMeasure.leads, target: 1),
  lesson: WiredLesson(
    'radio.$id',
    SignalBoard(
      size: 8,
      height: 5,
      placementNodes: const [],
      devices: [feed, mast, ...antennas],
      goals: antennas,
      initialLinks: const [_mastLead],
      patchLeadStock: 1,
      radioLoss: RadioLoss.perRing10,
      previewCables: true,
    ),
    title: title,
    objective: objective,
    goal: goal,
    notes: notes,
    hints: hints,
  ),
);

final radioAntennaTest = _coveragePuzzle(
  number: 1,
  id: 'antenna-test',
  title: 'Antenna Test',
  role: EndlessRole.intro,
  feed: _feed(const SignalPoint(1.5, 2.5), 2),
  mast: _mast(const SignalPoint(2.5, 2.5), 4),
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 20)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 20 u to the antenna.',
  notes: const [
    'The lead already powers the broadcaster. Tap or drag it to see its coverage.',
    'Each ring costs 10 u. An antenna on the outer edge of a ring is inside it.',
  ],
  hints: const [
    'Tap the broadcaster and look at its outer ring.',
    'The outer ring delivers 20 u, including on its boundary.',
    'Drag the broadcaster one grid step right. Leave its lead attached.',
  ],
);

final radioFadingSignal = _coveragePuzzle(
  number: 2,
  id: 'fading-signal',
  title: 'Fading Signal',
  role: EndlessRole.test,
  feed: _feed(const SignalPoint(4.5, 1.5), 3),
  mast: _mast(const SignalPoint(3.5, 2.5), 5),
  antennas: [
    _antenna(const SignalPoint(1.5, 2.5), 20, id: 'west', name: 'West'),
    _antenna(const SignalPoint(7.5, 2.5), 30, id: 'east', name: 'East'),
  ],
  objective: 'Bring both antennas online.',
  goal: 'Deliver at least 20 u to West and 30 u to East.',
  hints: const [
    'Compare the two readings in State.',
    'East is already inside coverage. It needs to sit in a stronger ring.',
    'Move the broadcaster one grid step right so both antennas read 30 u.',
  ],
);

final radioTooClose = _coveragePuzzle(
  number: 3,
  id: 'too-close',
  title: 'Too Close',
  role: EndlessRole.twist,
  feed: _feed(const SignalPoint(3.5, 1.5), 4),
  mast: _mast(const SignalPoint(5.5, 2.5), 5),
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 20, maximum: 30)],
  objective: 'Bring the antenna into its band.',
  goal: 'Deliver 20–30 u to the antenna.',
  hints: const [
    'Compare the live reading with both ends of the target band.',
    'The antenna needs to sit in a weaker ring.',
    'Move the broadcaster one grid step left to deliver 30 u.',
  ],
);

final radioCableAndCoverage = _coveragePuzzle(
  number: 4,
  id: 'cable-and-coverage',
  title: 'Cable and Coverage',
  role: EndlessRole.review,
  feed: _feed(const SignalPoint(1.5, 2.5), 3),
  mast: _mast(const SignalPoint(5.5, 2.5), 5),
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 30)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 30 u to the antenna.',
  hints: const [
    'Check the dashed lead and the broadcaster’s reading.',
    'The broadcaster has to sit within cable reach and still put the antenna in a strong enough ring.',
    'Drag the broadcaster one grid step left. The cable goes live and the third ring delivers 30 u.',
  ],
);

final radioGroup = List<EndlessLevel>.unmodifiable([
  radioAntennaTest,
  radioFadingSignal,
  radioTooClose,
  radioCableAndCoverage,
]);
