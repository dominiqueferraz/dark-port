import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart'
    show
        BarrierMaterial,
        BeamDirection,
        FloorPoint,
        OpticalLevel,
        OpticalReceiver;
import '../optical_data.dart' show OpticalBit;
import '../radio_propagation.dart';
import '../signal_board.dart';
import '../tutorial.dart';

part 'radio_guards.dart';
part 'radio_walls.dart';

SignalDevice _feed(
  SignalPoint position,
  int reach, {
  String id = 'feed',
  String name = 'Feed',
  int channel = 12,
  double strength = 60,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.transmitter,
  position,
  channel: channel,
  strength: strength,
  cableRange: reach,
  fixed: true,
);

SignalDevice _mast(
  SignalPoint position,
  int coverage, {
  String id = 'mast',
  bool fixed = false,
}) => SignalDevice(
  id,
  'Broadcaster',
  SignalDeviceKind.broadcaster,
  position,
  radioRange: coverage,
  fixed: fixed,
);

SignalDevice _antenna(
  SignalPoint position,
  double minimum, {
  String id = 'antenna',
  String name = 'Antenna',
  int channel = 12,
  double? maximum,
}) => SignalDevice(
  id,
  name,
  SignalDeviceKind.antenna,
  position,
  channel: channel,
  minimumStrength: minimum,
  maximumStrength: maximum,
  fixed: true,
);

EndlessLevel _radioPuzzle({
  required int number,
  required String id,
  required String title,
  required EndlessRole role,
  required List<SignalDevice> equipment,
  required List<SignalDevice> antennas,
  required String objective,
  required String goal,
  required List<String> hints,
  String section = 'A',
  int leadCount = 1,
  int trunkCount = 0,
  int? parLeads,
  double width = 8,
  List<RadioWall> walls = const [],
  Map<SignalPoint, Set<LeadType>> feedthroughs = const {},
  ({SignalDevice blocker, String source})? alarm,
  List<SignalLink> initialLinks = const [],
  Set<String> initialFlipped = const {},
  List<String> notes = const [],
}) => EndlessLevel(
  group: EndlessGroup.radio,
  number: number,
  title: title,
  section: section,
  role: role,
  par: (measure: ParMeasure.leads, target: parLeads ?? leadCount),
  hasParChallenge: parLeads != null,
  lesson: WiredLesson(
    'radio.$id',
    SignalBoard(
      size: width,
      height: 5,
      placementNodes: const [],
      devices: [...equipment, ...antennas],
      goals: antennas,
      alarm: alarm,
      patchLeadStock: leadCount - trunkCount,
      trunkLeadStock: trunkCount,
      radioWalls: walls,
      feedthroughs: Map.unmodifiable(feedthroughs),
      initialLinks: initialLinks,
      initialFlipped: initialFlipped,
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

final radioAntennaTest = _radioPuzzle(
  number: 1,
  id: 'antenna-test',
  title: 'Antenna Test',
  role: EndlessRole.intro,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 2),
    _mast(const SignalPoint(2.5, 2.5), 4),
  ],
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 20)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 20 u to the antenna.',
  notes: const [
    'Take the broadcaster from the tray and connect it to the feed.',
    'Each ring costs 10 u. An antenna on the outer edge of a ring is inside it.',
  ],
  hints: const [
    'Drag the broadcaster from the tray and compare its outer ring with the antenna.',
    'The outer ring delivers 20 u, including on its boundary.',
    'Place the broadcaster two steps right of the feed and connect the lead.',
  ],
);

final radioFadingSignal = _radioPuzzle(
  number: 2,
  id: 'fading-signal',
  title: 'Fading Signal',
  role: EndlessRole.test,
  equipment: [
    _feed(const SignalPoint(4.5, 1.5), 3),
    _mast(const SignalPoint(3.5, 2.5), 5),
  ],
  antennas: [
    _antenna(const SignalPoint(1.5, 2.5), 20, id: 'west', name: 'West'),
    _antenna(const SignalPoint(7.5, 2.5), 30, id: 'east', name: 'East'),
  ],
  objective: 'Bring both antennas online.',
  goal: 'Deliver at least 20 u to West and 30 u to East.',
  hints: const [
    'Compare the two readings in State.',
    'East needs to sit in a strong enough ring even when both antennas are inside coverage.',
    'Place the broadcaster one step below the feed and patch it. Both antennas read 30 u.',
  ],
);

final radioTooClose = _radioPuzzle(
  number: 3,
  id: 'too-close',
  title: 'Too Close',
  role: EndlessRole.twist,
  equipment: [
    _feed(const SignalPoint(3.5, 1.5), 4),
    _mast(const SignalPoint(5.5, 2.5), 5),
  ],
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 20, maximum: 30)],
  objective: 'Bring the antenna into its band.',
  goal: 'Deliver 20–30 u to the antenna.',
  hints: const [
    'Compare the live reading with both ends of the target band.',
    'The antenna needs to sit in a weaker ring.',
    'Place the broadcaster three steps left of the antenna and patch it for 30 u.',
  ],
);

final radioCableAndCoverage = _radioPuzzle(
  number: 4,
  id: 'cable-and-coverage',
  title: 'Cable and Coverage',
  role: EndlessRole.review,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 3),
    _mast(const SignalPoint(5.5, 2.5), 5),
  ],
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 30)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 30 u to the antenna.',
  hints: const [
    'Compare the feed’s cable reach with the broadcaster’s coverage.',
    'The broadcaster has to sit within cable reach and still put the antenna in a strong enough ring.',
    'Place the broadcaster halfway between the feed and antenna. Patch it for 30 u.',
  ],
);

final radioEdgeOfCoverage = _radioPuzzle(
  number: 5,
  id: 'edge-of-coverage',
  title: 'Edge of Coverage',
  section: 'B',
  role: EndlessRole.intro,
  equipment: [
    _feed(
      const SignalPoint(1.5, 2.5),
      4,
      id: 'feed9',
      channel: 9,
      strength: 100,
    ),
    _feed(const SignalPoint(4.5, .5), 3, id: 'feed12'),
    _mast(const SignalPoint(4.5, 2.5), 3, fixed: true),
  ],
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 30)],
  initialLinks: const [(from: 'feed9', to: 'mast', input: 0, output: 0)],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 30 u on channel 12.',
  notes: const [
    'The broadcaster takes its channel from the feed. Tap the antenna to inspect what arrives.',
    'Tap a new feed output and the broadcaster’s input to preview a replacement lead.',
  ],
  hints: const [
    'Compare the antenna’s channel with the channel of the connected feed.',
    'Antenna power counts only arrivals on its channel.',
    'Replace the broadcaster’s lead with one from the 60 u feed on channel 12.',
  ],
);

final radioTwoMastsOneFeed = _radioPuzzle(
  number: 6,
  id: 'two-masts-one-feed',
  title: 'Two Masts, One Feed',
  section: 'B',
  role: EndlessRole.test,
  leadCount: 3,
  equipment: [
    _feed(const SignalPoint(.5, 2.5), 2, strength: 100),
    const SignalDevice(
      'splitter',
      'Two-way',
      SignalDeviceKind.splitter,
      SignalPoint(2.5, 2.5),
      splitter: SplitterType.twoWay,
      fixed: true,
    ),
    _mast(const SignalPoint(4.5, 2.5), 4, id: 'mastWest', fixed: true),
    _mast(const SignalPoint(5.5, 2.5), 4, id: 'mastEast'),
  ],
  antennas: [_antenna(const SignalPoint(7.5, 2.5), 50)],
  initialLinks: const [
    (from: 'feed', to: 'splitter', input: 0, output: 0),
    (from: 'splitter', to: 'mastWest', input: 0, output: 0),
  ],
  objective: 'Bring the antenna online.',
  goal: 'Deliver at least 50 u on channel 12.',
  hints: const [
    'Check the antenna’s reading and the splitter’s spare output.',
    'Each mast loses power along its own hop. Arrivals on the same channel add at the antenna.',
    'Place the second mast one step right of the first and patch it to the upper splitter output.',
  ],
);

final radioSharedAir = _radioPuzzle(
  number: 7,
  id: 'shared-air',
  title: 'Shared Air',
  section: 'B',
  role: EndlessRole.twist,
  leadCount: 2,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 3, id: 'feedWest'),
    _mast(const SignalPoint(2.5, 2.5), 4, id: 'mastWest', fixed: true),
    _feed(const SignalPoint(5.5, 1.5), 3, id: 'feedEast', channel: 9),
    _mast(const SignalPoint(5.5, 2.5), 5, id: 'mastEast'),
  ],
  antennas: [
    _antenna(
      const SignalPoint(4.5, 2.5),
      40,
      id: 'west',
      name: 'West',
      maximum: 40,
    ),
    _antenna(
      const SignalPoint(7.5, 4.5),
      40,
      id: 'east',
      name: 'East',
      channel: 9,
    ),
  ],
  initialLinks: const [(from: 'feedWest', to: 'mastWest', input: 0, output: 0)],
  objective: 'Bring both antennas online.',
  goal: 'Keep West at 40 u on channel 12 and deliver at least 40 u to East on channel 9.',
  hints: const [
    'Tap West to see which arrivals count above the readings in State.',
    'An overlapping mast changes the reading only on its own channel.',
    'Patch the east feed to a mast one step up and left of the East antenna.',
  ],
);

final radioChannelMap = _radioPuzzle(
  number: 8,
  id: 'channel-map',
  title: 'Channel Map',
  section: 'B',
  role: EndlessRole.review,
  leadCount: 2,
  equipment: [
    _feed(const SignalPoint(1.5, 2.5), 3, id: 'feed12'),
    _feed(const SignalPoint(5.5, .5), 4, id: 'feed9', channel: 9),
    _mast(const SignalPoint(4.5, 2.5), 4, id: 'mastA'),
    _mast(const SignalPoint(6.5, 2.5), 4, id: 'mastB'),
  ],
  antennas: [
    _antenna(const SignalPoint(3.5, .5), 30, id: 'north', name: 'North'),
    _antenna(const SignalPoint(6.5, 4.5), 30, id: 'south', name: 'South'),
    _antenna(
      const SignalPoint(7.5, 2.5),
      40,
      id: 'east',
      name: 'East',
      channel: 9,
    ),
  ],
  objective: 'Bring all three antennas online.',
  goal: 'Deliver at least 30 u to North and South on channel 12 and at least 40 u to East on channel 9.',
  hints: const [
    'Find the two antennas that accept the same feed.',
    'One mast must cover both channel-12 antennas with enough power at each.',
    'Place the channel-12 mast three steps right of its feed. Place the other mast one step left of East.',
  ],
);

final radioGroup = List<EndlessLevel>.unmodifiable([
  radioAntennaTest,
  radioFadingSignal,
  radioTooClose,
  radioCableAndCoverage,
  radioEdgeOfCoverage,
  radioTwoMastsOneFeed,
  radioSharedAir,
  radioChannelMap,
  radioBlindCorner,
  radioTwoMasts,
  radioThroughTheMesh,
  radioRelayMast,
  radioQuietAntenna,
  radioQuietSector,
  radioPaddedMast,
  radioCoverageGolf,
  radioCrowdedAir,
  radioTwinReturns,
  radioOnWatch,
  radioCellPlan,
]);
