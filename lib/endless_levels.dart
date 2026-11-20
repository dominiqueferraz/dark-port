import 'advanced_routing_boards.dart';
import 'assembly.dart';
import 'endless_boards.dart';
import 'groups/light_group.dart';
import 'light_bridge_boards.dart';
import 'handoff_boards.dart';
import 'optical_bay.dart';
import 'routing_challenge_boards.dart';
import 'routing_release_boards.dart';
import 'signal_board.dart';
import 'signal_board_state.dart';
import 'tutorial.dart';
import 'workbench_boards.dart';

typedef SolutionStar = ({String condition, bool earned});

final antennaTestLesson = WiredLesson(
  'endless.antenna-test',
  antennaTestBoard,
  title: 'Antenna Test',
  objective: 'Bring the test antenna online.',
  goal: 'Deliver at least 30 u to the test antenna.',
  notes: const [
    'Tap or drag the broadcaster to see its four-step radio coverage.',
    'Radio loses 5 u per grid step inside coverage.',
  ],
);

const edgeOfCoverageLesson = WiredLesson(
  'endless.edge-of-coverage',
  edgeOfCoverageBoard,
  title: 'Edge of Coverage',
  objective: 'Bring the channel-12 antenna online.',
  goal: 'Deliver at least 40 u to the channel-12 service antenna.',
  notes: [
    'Drag the broadcaster to a marked mount. Its radio must reach the antenna, and one patch lead must reach it from a feed.',
    'The broadcaster sends the channel from its feed. Tap the antenna to see which channel arrived.',
  ],
);

final blindCornerLesson = WiredLesson(
  'endless.blind-corner',
  blindCornerBoard,
  title: 'Blind Corner',
  objective: 'Bring the corner antenna online.',
  goal: 'Deliver at least 35 u to the corner antenna.',
  notes: const [
    'Radio travels straight to the antenna. Concrete stops a hop, even inside coverage.',
  ],
);

const nightLightsLesson = WiredLesson(
  'endless.night-lights',
  nightLightsBoard,
  title: 'Night Lights',
  objective: 'Power all three lights at once.',
  goal: 'Deliver 75–150 u to each light.',
  notes: [
    'You have five patch leads. Each splitter divides power by its full output count.',
    'Tap a specific output socket to choose which branch to wire.',
  ],
);

final fadingSignalLesson = WiredLesson(
  'endless.fading-signal',
  fadingSignalBoard,
  title: 'Fading Signal',
  objective: 'Bring the service antenna online.',
  goal: 'Deliver at least 40 u to the service antenna.',
  notes: const [
    'Radio loses 5 u per grid step. A signal can reach an antenna and still be too weak.',
    'Use the coverage rings and the antenna reading to compare placements.',
  ],
);

final relayShelfLesson = WiredLesson(
  'endless.relay-shelf',
  relayShelfBoard,
  title: 'Relay Shelf',
  objective: 'Bring the service antenna online.',
  goal: 'Deliver at least 40 u to the service antenna.',
  notes: const [
    'A powered relay passes the signal through at full strength. Its output starts a new cable leg with its own reach.',
    'Tap an output and an input in either order to preview the lead. Its symbol shows which type the route needs. Tap the second port again to install it.',
    'A shielded lead can cross the marked interference zone and reaches up to four units.',
  ],
);

final twoMastsLesson = WiredLesson(
  'endless.two-masts',
  twoMastsBoard,
  title: 'Two Masts',
  objective: 'Bring both antennas online.',
  goal: 'Deliver at least 40 u to Local and 35 u to Remote.',
  notes: const [
    'A two-way splitter gives each mast 60 u from the 120 u feed.',
    'A trunk lead reaches up to six units between aligned sockets. At a wall, it needs a matching feedthrough.',
    'The feedthrough carries the cable. The concrete still blocks radio.',
  ],
);

final quietSectorLesson = WiredLesson(
  'endless.quiet-sector',
  quietSectorBoard,
  title: 'Quiet Sector',
  objective: 'Power North and West. Keep the protected antenna quiet.',
  goal: 'Deliver at least 35 u to North and West with no channel-12 signal at the protected antenna.',
  notes: const [
    'Quiet means zero delivery on the monitored channel. Even a weak signal can fail this goal.',
    'Concrete can screen one antenna while radio reaches another around the edge.',
  ],
);

final cornerMirrorLesson = OpticalLesson(
  'endless.corner-mirror',
  cornerMirrorBoard,
  objective: 'Light the sensor beyond the baffle.',
  goal: 'Deliver 100 u to the sensor from its marked approach.',
  notes: const [
    'Drag the mirror between its two mounts. Tap to change which way it turns the beam.',
    'A baffle stops light. The sensor reads only from its marked approach.',
  ],
);

final splitAroundBaffleLesson = OpticalLesson(
  'endless.split-around-baffle',
  splitAroundBaffleBoard,
  objective: 'Light both sensors at once.',
  goal: 'Deliver 50 u to each sensor from its marked approach.',
  notes: const [
    'Tap the splitter to change which way its turned half travels.',
    'The mirror preserves its branch’s strength. Drag it between the two mounts to change where that branch turns.',
  ],
);

const twinReleaseLesson = AssemblyLesson(
  'endless.twin-release',
  AssemblyFixture(feeds: [100, 60], targets: [50, 50]),
  title: 'Twin Release',
  objective: 'Power both outputs with either feed able to shut them off.',
  goal: 'Fit a part with two inputs and two outputs. Deliver 50 u to each output with both inputs on. Both outputs must stay quiet when either input is off.',
  notes: [
    'An interlock forwards its first input while its second input has power.',
    'A fan-out or an optical splitter divides its input equally between two outputs. The optical splitter uses fiber.',
    'Open Workbench to fabricate a part. Tap an output socket and then an input socket to wire it. Save the part and fit it to the puzzle.',
  ],
);

const dimmedReleaseLesson = AssemblyLesson(
  'endless.dimmed-release',
  AssemblyFixture(feeds: [100, 20], targets: [75]),
  title: 'Dimmed Release',
  objective: 'Deliver 75 u with both feeds active.',
  goal: 'Fit a part with two inputs and one output. Deliver 75 u with both inputs on. The output must stay quiet when either input is off.',
  notes: [
    'A 25 u pad subtracts 25 u down to zero.',
    'The interlock needs power on both of its inputs.',
  ],
);

const cornerMirrorBridgeLesson = WiredLesson(
  'endless.corner-mirror-bridge',
  cornerMirrorBridgeBoard,
  title: 'Corner Mirror',
  objective: 'Use a mirror to power the remote load.',
  goal: 'Deliver 60 u to the remote load through the light bridge.',
  notes: [
    'A powered emitter sends light. The pickup turns light arriving at its marked aperture back into a wired signal.',
  ],
);
const edgeOfCoverageBridgeLesson = WiredLesson(
  'endless.edge-of-coverage-bridge',
  edgeOfCoverageBridgeBoard,
  title: 'Edge of Coverage',
  objective: 'Bring the service antenna online through the light bridge.',
  goal: 'Deliver at least 40 u on channel 12 to the service antenna.',
  notes: [
    'Tap or drag the broadcaster to check its coverage. Cable reach and radio coverage are shown separately.',
    'The mesh fence stops light and lets radio through.',
  ],
);
const blindCornerBridgeLesson = WiredLesson(
  'endless.blind-corner-bridge',
  blindCornerBridgeBoard,
  title: 'Blind Corner',
  objective: 'Bring the corner antenna online around the wall.',
  goal: 'Deliver at least 35 u on channel 12 around the concrete wall.',
  notes: [
    'Radio travels straight to the antenna. Concrete stops a hop, even inside coverage.',
  ],
);
const splitBridgeLesson = WiredLesson(
  'endless.split-bridge',
  splitBridgeBoard,
  title: 'Split Bridge',
  objective: 'Power both loads across the light bridge.',
  goal: 'Deliver exactly 50 u to each wired load.',
  notes: [
    'The beam splitter sends half straight and turns the other half. Both pickups keep the strength of the light they receive.',
  ],
);

final corridorLightsLesson = WiredLesson(
  'endless.night-lights-corridors',
  nightLightsBoard,
  title: 'Night Lights',
  objective: 'Power all three lights at once.',
  goal: 'Deliver 75–150 u to each light.',
  notes: const [
    'Each splitter divides its input evenly across all outputs.',
    'Tap a specific output socket to choose which branch to wire.',
  ],
);
const fadingSplitLesson = WiredLesson(
  'endless.fading-signal-split',
  fadingSplitBoard,
  title: 'Fading Signal',
  objective: 'Keep the local load powered and bring the antenna online.',
  goal: 'Deliver exactly 60 u to the local load and at least 40 u to the antenna.',
  notes: [
    'Radio loses 5 u per grid step. A signal can reach an antenna and still be too weak.',
    'Use the coverage rings and the antenna reading to compare placements.',
  ],
);
final relayLightLesson = WiredLesson(
  'endless.relay-shelf-bridge',
  relayShelfBridgeBoard,
  title: 'Relay Shelf',
  objective:
      'Power the mast through the light bridge and shielded feedthrough.',
  goal: 'Deliver at least 40 u to the service antenna.',
  notes: const [
    'Place loose parts on any clear grid position. Check cable reach and the type of lead the wall opening accepts.',
  ],
);
final mobileMastsLesson = WiredLesson(
  'endless.two-masts-routing',
  twoMastsRoutingBoard,
  title: 'Two Masts',
  objective: 'Use both masts to reach both antennas.',
  goal: 'Deliver at least 40 u to Local and at least 35 u to Remote.',
  notes: const [
    'A trunk lead reaches up to six units between aligned sockets. At a wall, it needs a matching feedthrough.',
  ],
);
final quietSplitLesson = WiredLesson(
  'endless.quiet-sector-split',
  quietSectorSplitBoard,
  title: 'Quiet Sector',
  objective:
      'Power both antennas and the local load while keeping the guard quiet.',
  goal: 'Deliver 60 u to the local load, at least 35 u to North and West, and zero to the protected antenna.',
);
final routedTwinReleaseLesson = WiredLesson(
  'endless.twin-release-routing',
  twinReleaseRoutingBoard,
  title: 'Twin Release',
  objective: 'Enable both outputs through a light-fed interlock.',
  goal: 'Deliver 50 u to both loads. Both outputs must stay quiet with either feed off.',
  notes: const [
    'Switch feeds on and off in the Workbench to test the fitted design. The board checks both single-feed states on the same layout.',
  ],
);
final routedDimmedReleaseLesson = WiredLesson(
  'endless.dimmed-release-routing',
  dimmedReleaseRoutingBoard,
  title: 'Dimmed Release',
  objective: 'Feed a screened mast from a light-enabled assembly.',
  goal: 'Feed the mast at 75 u and deliver at least 55 u to Remote. Keep the protected antenna quiet. Either feed alone must leave the mast quiet.',
  notes: const [
    'Switch feeds on and off in the Workbench to test the fitted design. The board checks both single-feed states on the same layout.',
  ],
);

enum ParMeasure { parts }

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
    this.sideLabel,
    this.par,
    this.fixtureRevision = 1,
    this.legacy = false,
    this.isNightLights = false,
    this.solutionConditions = const {},
    this.classifySolution,
    this.classifyOpticalSolution,
  });

  const EndlessLevel._routing(
    int number,
    String title,
    TutorialLesson lesson,
    Map<String, String> solutionConditions, {
    bool legacy = false,
    bool isNightLights = false,
    int fixtureRevision = 1,
    String? Function(SignalBoardState)? classifySolution,
  }) : this(
         group: EndlessGroup.signalRouting,
         number: number,
         title: title,
         lesson: lesson,
         solutionConditions: solutionConditions,
         legacy: legacy,
         isNightLights: isNightLights,
         fixtureRevision: fixtureRevision,
         classifySolution: classifySolution,
       );

  final EndlessGroup group;
  final int number;
  final String title;
  final TutorialLesson? lesson;
  final String? section;
  final EndlessRole? role;
  final EndlessLevel? parent;
  final String? sideLabel;
  final ({ParMeasure measure, int target})? par;
  final int fixtureRevision;
  final bool legacy;
  final bool isNightLights;
  final Map<String, String> solutionConditions;
  final String? Function(SignalBoardState)? classifySolution;
  final String? Function(OpticalTrace)? classifyOpticalSolution;

  static const completionStarCondition = 'Complete this puzzle.';
  Iterable<String> get solutionIds => solutionConditions.keys;

  Map<String, String> get bonusStarConditions =>
      classifySolution != null ||
          classifyOpticalSolution != null ||
          solutionConditions.length > 1
      ? solutionConditions
      : const {};

  List<SolutionStar> starsFor(Set<String> earned, {required bool completed}) =>
      [
        (condition: completionStarCondition, earned: completed),
        for (final MapEntry(:key, :value) in bonusStarConditions.entries)
          (condition: value, earned: earned.contains(key)),
      ];

  String? solutionFor(SignalBoardState state) {
    final board = switch (lesson) {
      WiredLesson(:final board) => board,
      OpticalLesson(:final wiredBoard) => wiredBoard,
      _ => null,
    };
    if (board != state.board || !state.solved) return null;
    final classify = classifySolution;
    return classify == null ? solutionIds.singleOrNull : classify(state);
  }

  static final antennaTest = EndlessLevel._routing(
    1,
    'Antenna Test',
    antennaTestLesson,
    const {
      'coverage-boundary':
          'Deliver at least 30 u to the test antenna over a powered radio hop.',
    },
    legacy: true,
  );

  static final edgeOfCoverage = EndlessLevel._routing(
    2,
    'Edge of Coverage',
    edgeOfCoverageLesson,
    const {
      'coverage-boundary': 'Use the channel-12 feed to deliver at least 40 u to the service antenna at the coverage boundary.',
    },
    legacy: true,
    fixtureRevision: 2,
  );

  static final blindCorner = EndlessLevel._routing(
    3,
    'Blind Corner',
    blindCornerLesson,
    const {
      'around-concrete': 'Deliver at least 35 u to the corner antenna around the concrete wall.',
    },
    legacy: true,
  );

  static final nightLights = EndlessLevel._routing(
    4,
    'Night Lights',
    nightLightsLesson,
    const {
      'balanced': 'Deliver 100 u to each of the three lights.',
      'cascade': 'Deliver 150 u to one light and 75 u each to the other two.',
    },
    legacy: true,
    isNightLights: true,
    classifySolution: _nightLightsSolution,
  );

  static final fadingSignal = EndlessLevel._routing(
    5,
    'Fading Signal',
    fadingSignalLesson,
    const {
      'four-step-hop': 'Deliver at least 40 u to the service antenna over a four-step radio hop.',
    },
    legacy: true,
  );

  static final relayShelf = EndlessLevel._routing(
    6,
    'Relay Shelf',
    relayShelfLesson,
    const {
      'shielded-relay': 'Deliver 40 u to the service antenna through a powered relay and a shielded cable leg.',
    },
    legacy: true,
  );

  static final twoMasts = EndlessLevel._routing(
    7,
    'Two Masts',
    twoMastsLesson,
    const {
      'trunk-fed-masts':
          'Deliver at least 40 u to Local and at least 35 u to Remote.',
    },
    legacy: true,
  );

  static final quietSector = EndlessLevel._routing(
    8,
    'Quiet Sector',
    quietSectorLesson,
    const {
      'screened-antenna': 'Bring both required antennas online while the concrete screens the protected antenna.',
    },
    legacy: true,
  );

  static final cornerMirror = EndlessLevel._routing(
    9,
    'Corner Mirror',
    cornerMirrorLesson,
    const {
      'clear-turn':
          'Deliver all 100 u to the sensor by turning around the baffle.',
    },
    legacy: true,
  );

  static final splitAroundTheBaffle = EndlessLevel._routing(
    10,
    'Split Around the Baffle',
    splitAroundBaffleLesson,
    const {
      'two-halves': 'Deliver 50 u to each sensor, with one branch routed around the baffle.',
    },
    legacy: true,
  );

  static final bothFaces = EndlessLevel._routing(
    11,
    'Both Faces',
    bothFacesLesson,
    const {
      'shared-diagonal': 'Deliver 100 u to each sensor using the same mirror.',
    },
    legacy: true,
  );

  static final twoBranchesTwoBends = EndlessLevel._routing(
    12,
    'Two Branches, Two Bends',
    twoBranchesTwoBendsLesson,
    const {
      'opposite-ends':
          'Take both 50 u branches around opposite ends of the baffle.',
    },
    legacy: true,
  );

  static final firstConversion = EndlessLevel._routing(
    13,
    'First Conversion',
    firstConversionLesson,
    const {'first-radio-hop': 'Deliver 50 u to Inspection and 30 u to Remote.'},
    legacy: true,
  );

  static final meshWindow = EndlessLevel._routing(
    14,
    'Mesh Window',
    meshWindowLesson,
    const {'mesh-hop': 'Deliver 30 u to Remote through a mesh wall.'},
    legacy: true,
  );

  static final aroundTheShield = EndlessLevel._routing(
    15,
    'Around the Shield',
    aroundTheShieldLesson,
    const {
      'four-step-lane': 'Deliver 30 u to Remote without hitting concrete.',
    },
    legacy: true,
  );

  static final splitTwice = EndlessLevel._routing(
    16,
    'Split Twice',
    splitTwiceLesson,
    const {
      'quarter-quarter-half':
          'Deliver 25 u to each local sensor and reserve 50 u for conversion.',
    },
    legacy: true,
  );

  static final crossedChannels = EndlessLevel._routing(
    17,
    'Crossed Channels',
    crossedChannelsLesson,
    const {
      'matched-channels': 'Deliver 30 u to each antenna on its own channel.',
    },
    legacy: true,
  );

  static final serviceAndInspection = EndlessLevel._routing(
    18,
    'Service and Inspection',
    serviceAndInspectionLesson,
    const {
      'shielded-service':
          'Complete both circuits with a mast lead that needs shielding.',
      'trunk-service':
          'Complete both circuits with a trunk lead through the wall.',
      'ordinary-service': 'Complete both circuits with an ordinary mast lead.',
    },
    legacy: true,
    classifySolution: _serviceSolution,
  );

  static final oneMirrorTwoWindows = EndlessLevel._routing(
    19,
    'One Mirror, Two Windows',
    oneMirrorTwoWindowsLesson,
    const {
      'paired-windows': 'Match both lasers to their converters and deliver 80 u to each remote.',
    },
    legacy: true,
  );

  static final dualHandoff = EndlessLevel._routing(
    20,
    'Dual Handoff',
    dualHandoffLesson,
    const {
      'paired-halves':
          'Deliver 50 u to each local sensor and 30 u to each paired remote.',
    },
    legacy: true,
  );

  static final diagonalLatch = EndlessLevel._routing(
    21,
    'Diagonal Latch',
    workbenchDiagonalLatch,
    {'custom-split': workbenchDiagonalLatch.goal},
    legacy: true,
  );

  static final twinLatches = EndlessLevel._routing(
    22,
    'Twin Latches',
    workbenchTwinLatches,
    {'custom-split': workbenchTwinLatches.goal},
    legacy: true,
  );

  static final offsetLatch = EndlessLevel._routing(
    23,
    'Offset Latch',
    workbenchOffsetLatch,
    {'custom-split': workbenchOffsetLatch.goal},
    legacy: true,
  );

  static final returnFold = EndlessLevel._routing(
    24,
    'Return Fold',
    workbenchReturnFold,
    {'custom-split': workbenchReturnFold.goal},
    legacy: true,
  );

  static final splitTheSplit = EndlessLevel._routing(
    25,
    'Split the Split',
    workbenchSplitTheSplit,
    {'custom-split': workbenchSplitTheSplit.goal},
    legacy: true,
  );

  static final splitAndDim = EndlessLevel._routing(
    26,
    'Split and Dim',
    workbenchSplitAndDim,
    {'filtered-branch': workbenchSplitAndDim.goal},
    legacy: true,
  );

  static final twinRelease = EndlessLevel._routing(
    27,
    'Twin Release',
    twinReleaseLesson,
    {'paired-assembly': twinReleaseLesson.goal},
    legacy: true,
  );

  static final dimmedRelease = EndlessLevel._routing(
    28,
    'Dimmed Release',
    dimmedReleaseLesson,
    {'paired-assembly': dimmedReleaseLesson.goal},
    legacy: true,
  );

  static final cornerMirrorBridge = EndlessLevel._routing(
    1,
    'Corner Mirror',
    cornerMirrorBridgeLesson,
    {'light-bridge': cornerMirrorBridgeLesson.goal},
  );

  static final edgeOfCoverageBridge = EndlessLevel._routing(
    2,
    'Edge of Coverage',
    edgeOfCoverageBridgeLesson,
    {'bridge-and-radio': edgeOfCoverageBridgeLesson.goal},
  );

  static final blindCornerBridge = EndlessLevel._routing(
    3,
    'Blind Corner',
    blindCornerBridgeLesson,
    {'bridge-around-concrete': blindCornerBridgeLesson.goal},
  );

  static final splitBridge = EndlessLevel._routing(
    9,
    'Split Bridge',
    splitBridgeLesson,
    {'two-bridge-halves': splitBridgeLesson.goal},
  );

  static final corridorLights = EndlessLevel._routing(
    4,
    'Night Lights',
    corridorLightsLesson,
    const {
      'balanced': 'Deliver 100 u to each of the three lights.',
      'cascade': 'Deliver 150 u to one light and 75 u each to the other two.',
    },
    isNightLights: true,
    classifySolution: _nightLightsSolution,
  );

  static final fadingSplit = EndlessLevel._routing(
    5,
    'Fading Signal',
    fadingSplitLesson,
    {'complete-route': fadingSplitLesson.goal},
  );

  static final relayLight = EndlessLevel._routing(
    6,
    'Relay Shelf',
    relayLightLesson,
    {'complete-route': relayLightLesson.goal},
  );

  static final mobileMasts = EndlessLevel._routing(
    7,
    'Two Masts',
    mobileMastsLesson,
    {'complete-route': mobileMastsLesson.goal},
  );

  static final quietSplit = EndlessLevel._routing(
    8,
    'Quiet Sector',
    quietSplitLesson,
    {'complete-route': quietSplitLesson.goal},
  );

  static final routedBranches = EndlessLevel._routing(
    12,
    'Two Branches, Two Bends',
    routedBranchesLesson,
    {'complete-route': routedBranchesLesson.goal},
  );

  static final routedConversion = EndlessLevel._routing(
    13,
    'First Conversion',
    routedConversionLesson,
    {'complete-route': routedConversionLesson.goal},
  );

  static final routedMesh = EndlessLevel._routing(
    14,
    'Mesh Window',
    routedMeshLesson,
    {'complete-route': routedMeshLesson.goal},
  );

  static final routedShield = EndlessLevel._routing(
    15,
    'Around the Shield',
    routedShieldLesson,
    {'complete-route': routedShieldLesson.goal},
  );

  static final routedSplitTwice = EndlessLevel._routing(
    16,
    'Split Twice',
    routedSplitTwiceLesson,
    {'complete-route': routedSplitTwiceLesson.goal},
  );

  static final routedChannels = EndlessLevel._routing(
    17,
    'Crossed Channels',
    routedChannelsLesson,
    {'complete-route': routedChannelsLesson.goal},
  );

  static final routedService = EndlessLevel._routing(
    18,
    'Service and Inspection',
    routedServiceLesson,
    const {
      'shielded-service':
          'Complete both circuits with a mast lead that needs shielding.',
      'trunk-service':
          'Complete both circuits with a trunk lead through the wall.',
      'ordinary-service': 'Complete both circuits with an ordinary mast lead.',
    },
    classifySolution: _serviceSolution,
  );

  static final routedWindows = EndlessLevel._routing(
    19,
    'One Mirror, Two Windows',
    routedWindowsLesson,
    {'complete-route': routedWindowsLesson.goal},
  );

  static final routedDual = EndlessLevel._routing(
    20,
    'Dual Handoff',
    routedDualLesson,
    {'complete-route': routedDualLesson.goal},
  );

  static final routedOffset = EndlessLevel._routing(
    23,
    'Offset Latch',
    routedOffsetLesson,
    {'complete-route': routedOffsetLesson.goal},
  );

  static final routedFold = EndlessLevel._routing(
    24,
    'Return Fold',
    routedFoldLesson,
    {'complete-route': routedFoldLesson.goal},
  );

  static final routedSplitCase = EndlessLevel._routing(
    25,
    'Split the Split',
    routedSplitCaseLesson,
    {'complete-route': routedSplitCaseLesson.goal},
  );

  static final routedFiltered = EndlessLevel._routing(
    26,
    'Split and Dim',
    routedFilteredLesson,
    {'complete-route': routedFilteredLesson.goal},
  );

  static final routedTwinRelease = EndlessLevel._routing(
    27,
    'Twin Release',
    routedTwinReleaseLesson,
    {'complete-route': routedTwinReleaseLesson.goal},
  );

  static final routingBaffle = EndlessLevel._routing(
    10,
    'Split Around the Baffle',
    routedBaffleLesson,
    {'complete-route': routedBaffleLesson.goal},
  );

  static final routingBothFaces = EndlessLevel._routing(
    11,
    'Both Faces',
    routedBothFacesLesson,
    {'complete-route': routedBothFacesLesson.goal},
  );

  static final routingDiagonal = EndlessLevel._routing(
    21,
    'Diagonal Latch',
    routingDiagonalLesson,
    {'complete-route': routingDiagonalLesson.goal},
  );

  static final routingTwinLatches = EndlessLevel._routing(
    22,
    'Twin Latches',
    routingTwinLatchesLesson,
    {'complete-route': routingTwinLatchesLesson.goal},
  );

  static final routedDimmedRelease = EndlessLevel._routing(
    28,
    'Dimmed Release',
    routedDimmedReleaseLesson,
    {'complete-route': routedDimmedReleaseLesson.goal},
  );

  static final values = List<EndlessLevel>.unmodifiable([
    ...lightGroup,
    antennaTest,
    edgeOfCoverage,
    blindCorner,
    nightLights,
    fadingSignal,
    relayShelf,
    twoMasts,
    quietSector,
    cornerMirror,
    splitAroundTheBaffle,
    bothFaces,
    twoBranchesTwoBends,
    firstConversion,
    meshWindow,
    aroundTheShield,
    splitTwice,
    crossedChannels,
    serviceAndInspection,
    oneMirrorTwoWindows,
    dualHandoff,
    diagonalLatch,
    twinLatches,
    offsetLatch,
    returnFold,
    splitTheSplit,
    splitAndDim,
    twinRelease,
    dimmedRelease,
    cornerMirrorBridge,
    edgeOfCoverageBridge,
    blindCornerBridge,
    splitBridge,
    corridorLights,
    fadingSplit,
    relayLight,
    mobileMasts,
    quietSplit,
    routedBranches,
    routedConversion,
    routedMesh,
    routedShield,
    routedSplitTwice,
    routedChannels,
    routedService,
    routedWindows,
    routedDual,
    routedOffset,
    routedFold,
    routedSplitCase,
    routedFiltered,
    routedTwinRelease,
    routingBaffle,
    routingBothFaces,
    routingDiagonal,
    routingTwinLatches,
    routedDimmedRelease,
  ]);
}

String? _nightLightsSolution(SignalBoardState state) => switch (state
    .deliveries
    .keys
    .singleWhere((link) => link.from == 'feed')
    .to) {
  'threeWay' => 'balanced',
  'twoWayA' || 'twoWayB' => 'cascade',
  _ => null,
};

String _serviceSolution(SignalBoardState state) {
  final mastLead = state.deliveries.keys.singleWhere(
    (link) => link.to == 'broadcaster',
  );
  if (state.board.cableIssue(
        mastLead,
        state.positions,
        flipped: state.flipped,
      ) ==
      null) {
    return 'ordinary-service';
  }
  return switch (state.leadType(mastLead)) {
    LeadType.patch => 'ordinary-service',
    LeadType.shielded => 'shielded-service',
    LeadType.trunk => 'trunk-service',
  };
}

enum EndlessGroup {
  light(1, 'Light'),
  signalRouting(1, 'Signal Routing');

  const EndlessGroup(this.number, this.title);

  final int number;
  final String title;

  List<EndlessLevel> get levels => _groupLevels[this]!;

  String sheetNumber(EndlessLevel level) =>
      '$number.${level.sideLabel ?? level.number}';
}

final _groupLevels = {
  for (final group in EndlessGroup.values)
    group: List<EndlessLevel>.unmodifiable(
      EndlessLevel.values
          .where((level) => level.group == group && !level.legacy)
          .toList()
        ..sort((a, b) => a.number.compareTo(b.number)),
    ),
};

final endlessLevelsByLessonId = Map<String, EndlessLevel>.unmodifiable({
  for (final group in EndlessGroup.values)
    for (final level in group.levels)
      if (level.lesson case final lesson?) lesson.id: level,
});
