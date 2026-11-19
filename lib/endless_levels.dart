import 'light_bridge_boards.dart';
import 'advanced_routing_boards.dart';
import 'assembly.dart';
import 'endless_boards.dart';
import 'handoff_boards.dart';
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
    'Connect the feed to the broadcaster with a patch lead.',
    'Drag the broadcaster until a placement ring appears. Its shaded coverage diamond follows it and reaches four grid steps.',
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

const _signalRouting = EndlessGroup.signalRouting;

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
    'Feed → emitter → mirror → pickup → remote load.',
    'The leads reach one unit. Patch the feed to the emitter and the pickup to the load.',
    'Drag the mirror into the beam. Tap it to turn the beam into the pickup’s marked aperture.',
  ],
);
const edgeOfCoverageBridgeLesson = WiredLesson(
  'endless.edge-of-coverage-bridge',
  edgeOfCoverageBridgeBoard,
  title: 'Edge of Coverage',
  objective: 'Bring the service antenna online through the light bridge.',
  goal: 'Deliver at least 40 u on channel 12 to the service antenna.',
  notes: [
    'Feed → emitter → two mirrors → pickup → broadcaster → antenna.',
    'Patch the two one-unit gaps. Turn the beam twice to reach a pickup lane.',
    'Align the pickup and broadcaster on the same lane. Tap the broadcaster to check which lane covers the antenna.',
  ],
);
const blindCornerBridgeLesson = WiredLesson(
  'endless.blind-corner-bridge',
  blindCornerBridgeBoard,
  title: 'Blind Corner',
  objective: 'Bring the corner antenna online around the wall.',
  goal: 'Deliver at least 35 u on channel 12 around the concrete wall.',
  notes: [
    'The spare feed carries channel 9. The antenna needs channel 12 from the light bridge.',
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
    'Position the mirror and pickup so the turned beam reaches the pickup and the short lead reaches the load.',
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
    'Preview each lead and confirm it at the second socket. Solve with four leads for the efficiency record.',
  ],
);
const fadingSplitLesson = WiredLesson(
  'endless.fading-signal-split',
  fadingSplitBoard,
  title: 'Fading Signal',
  objective: 'Keep the local load powered and bring the antenna online.',
  goal: 'Deliver exactly 60 u to the local load and at least 40 u to the antenna.',
  notes: [
    'Split the 120 u feed into two 60 u shares.',
    'Radio loses 5 u per grid step. A signal can reach an antenna and still be too weak.',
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
    'Use the mirror to feed the light pickup. Reach the mast through a relay and the shielded feedthrough.',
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
    'The splitter gives each mast 60 u. Align the remote mast with the straight trunk feedthrough.',
    'Keep the shorter branch within patch reach and the local mast close enough for its 40 u target.',
  ],
);
final quietSplitLesson = WiredLesson(
  'endless.quiet-sector-split',
  quietSectorSplitBoard,
  title: 'Quiet Sector',
  objective:
      'Power both antennas and the local load while keeping the guard quiet.',
  goal: 'Deliver 60 u to the local load, at least 35 u to North and West, and zero to the protected antenna.',
  notes: const [
    'Split the feed between the local load and the mast. Use the concrete to screen the guard.',
  ],
);
final routedTwinReleaseLesson = WiredLesson(
  'endless.twin-release-routing',
  twinReleaseRoutingBoard,
  title: 'Twin Release',
  objective: 'Enable both outputs through a light-fed interlock.',
  goal: 'Deliver 50 u to both loads. Both outputs must stay quiet with either feed off.',
  notes: const [
    'Fit a case with an interlock and a fan-out. Patch the main feed and the recovered enable feed to its inputs.',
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
    'Route the 20 u enable feed around the barrier. Fit an interlock and pad the 100 u main leg to 75 u.',
    'Screen the guard while keeping enough radio power at Remote. The board checks both single-feed states.',
  ],
);

enum EndlessLevel {
  antennaTest(_signalRouting, 1, 'Antenna Test', legacy: true),
  edgeOfCoverage(_signalRouting, 2, 'Edge of Coverage', legacy: true),
  blindCorner(_signalRouting, 3, 'Blind Corner', legacy: true),
  nightLights(_signalRouting, 4, 'Night Lights', legacy: true),
  fadingSignal(_signalRouting, 5, 'Fading Signal', legacy: true),
  relayShelf(_signalRouting, 6, 'Relay Shelf', legacy: true),
  twoMasts(_signalRouting, 7, 'Two Masts', legacy: true),
  quietSector(_signalRouting, 8, 'Quiet Sector', legacy: true),
  cornerMirror(_signalRouting, 9, 'Corner Mirror', legacy: true),
  splitAroundTheBaffle(
    _signalRouting,
    10,
    'Split Around the Baffle',
    legacy: true,
  ),
  bothFaces(_signalRouting, 11, 'Both Faces', legacy: true),
  twoBranchesTwoBends(
    _signalRouting,
    12,
    'Two Branches, Two Bends',
    legacy: true,
  ),
  firstConversion(_signalRouting, 13, 'First Conversion', legacy: true),
  meshWindow(_signalRouting, 14, 'Mesh Window', legacy: true),
  aroundTheShield(_signalRouting, 15, 'Around the Shield', legacy: true),
  splitTwice(_signalRouting, 16, 'Split Twice', legacy: true),
  crossedChannels(_signalRouting, 17, 'Crossed Channels', legacy: true),
  serviceAndInspection(
    _signalRouting,
    18,
    'Service and Inspection',
    legacy: true,
  ),
  oneMirrorTwoWindows(
    _signalRouting,
    19,
    'One Mirror, Two Windows',
    legacy: true,
  ),
  dualHandoff(_signalRouting, 20, 'Dual Handoff', legacy: true),
  diagonalLatch(_signalRouting, 21, 'Diagonal Latch', legacy: true),
  twinLatches(_signalRouting, 22, 'Twin Latches', legacy: true),
  offsetLatch(_signalRouting, 23, 'Offset Latch', legacy: true),
  returnFold(_signalRouting, 24, 'Return Fold', legacy: true),
  splitTheSplit(_signalRouting, 25, 'Split the Split', legacy: true),
  splitAndDim(_signalRouting, 26, 'Split and Dim', legacy: true),
  twinRelease(_signalRouting, 27, 'Twin Release', legacy: true),
  dimmedRelease(_signalRouting, 28, 'Dimmed Release', legacy: true),
  cornerMirrorBridge(_signalRouting, 1, 'Corner Mirror'),
  edgeOfCoverageBridge(_signalRouting, 2, 'Edge of Coverage'),
  blindCornerBridge(_signalRouting, 3, 'Blind Corner'),
  splitBridge(_signalRouting, 9, 'Split Bridge'),
  corridorLights(_signalRouting, 4, 'Night Lights'),
  fadingSplit(_signalRouting, 5, 'Fading Signal'),
  relayLight(_signalRouting, 6, 'Relay Shelf'),
  mobileMasts(_signalRouting, 7, 'Two Masts'),
  quietSplit(_signalRouting, 8, 'Quiet Sector'),
  routedBranches(_signalRouting, 12, 'Two Branches, Two Bends'),
  routedConversion(_signalRouting, 13, 'First Conversion'),
  routedMesh(_signalRouting, 14, 'Mesh Window'),
  routedShield(_signalRouting, 15, 'Around the Shield'),
  routedSplitTwice(_signalRouting, 16, 'Split Twice'),
  routedChannels(_signalRouting, 17, 'Crossed Channels'),
  routedService(_signalRouting, 18, 'Service and Inspection'),
  routedWindows(_signalRouting, 19, 'One Mirror, Two Windows'),
  routedDual(_signalRouting, 20, 'Dual Handoff'),
  routedOffset(_signalRouting, 23, 'Offset Latch'),
  routedFold(_signalRouting, 24, 'Return Fold'),
  routedSplitCase(_signalRouting, 25, 'Split the Split'),
  routedFiltered(_signalRouting, 26, 'Split and Dim'),
  routedTwinRelease(_signalRouting, 27, 'Twin Release'),
  routingBaffle(_signalRouting, 10, 'Split Around the Baffle'),
  routingBothFaces(_signalRouting, 11, 'Both Faces'),
  routingDiagonal(_signalRouting, 21, 'Diagonal Latch'),
  routingTwinLatches(_signalRouting, 22, 'Twin Latches'),
  routedDimmedRelease(_signalRouting, 28, 'Dimmed Release');

  const EndlessLevel(
    this.group,
    this.number,
    this.title, {
    this.legacy = false,
  });

  final int number;
  final String title;
  final EndlessGroup group;
  final bool legacy;
  TutorialLesson? get lesson => switch (this) {
    corridorLights => corridorLightsLesson,
    fadingSplit => fadingSplitLesson,
    relayLight => relayLightLesson,
    mobileMasts => mobileMastsLesson,
    quietSplit => quietSplitLesson,
    routedBranches => routedBranchesLesson,
    routedConversion => routedConversionLesson,
    routedMesh => routedMeshLesson,
    routedShield => routedShieldLesson,
    routedSplitTwice => routedSplitTwiceLesson,
    routedChannels => routedChannelsLesson,
    routedService => routedServiceLesson,
    routedWindows => routedWindowsLesson,
    routedDual => routedDualLesson,
    routedOffset => routedOffsetLesson,
    routedFold => routedFoldLesson,
    routedSplitCase => routedSplitCaseLesson,
    routedFiltered => routedFilteredLesson,
    routedTwinRelease => routedTwinReleaseLesson,
    routedDimmedRelease => routedDimmedReleaseLesson,
    cornerMirrorBridge => cornerMirrorBridgeLesson,
    edgeOfCoverageBridge => edgeOfCoverageBridgeLesson,
    blindCornerBridge => blindCornerBridgeLesson,
    splitBridge => splitBridgeLesson,
    antennaTest => antennaTestLesson,
    edgeOfCoverage => edgeOfCoverageLesson,
    blindCorner => blindCornerLesson,
    nightLights => nightLightsLesson,
    fadingSignal => fadingSignalLesson,
    relayShelf => relayShelfLesson,
    twoMasts => twoMastsLesson,
    quietSector => quietSectorLesson,
    cornerMirror => cornerMirrorLesson,
    routingBaffle => routedBaffleLesson,
    splitAroundTheBaffle => splitAroundBaffleLesson,
    routingBothFaces => routedBothFacesLesson,
    bothFaces => bothFacesLesson,
    twoBranchesTwoBends => twoBranchesTwoBendsLesson,
    firstConversion => firstConversionLesson,
    meshWindow => meshWindowLesson,
    aroundTheShield => aroundTheShieldLesson,
    splitTwice => splitTwiceLesson,
    crossedChannels => crossedChannelsLesson,
    serviceAndInspection => serviceAndInspectionLesson,
    oneMirrorTwoWindows => oneMirrorTwoWindowsLesson,
    dualHandoff => dualHandoffLesson,
    routingDiagonal => routingDiagonalLesson,
    diagonalLatch => workbenchDiagonalLatch,
    routingTwinLatches => routingTwinLatchesLesson,
    twinLatches => workbenchTwinLatches,
    offsetLatch => workbenchOffsetLatch,
    returnFold => workbenchReturnFold,
    splitTheSplit => workbenchSplitTheSplit,
    splitAndDim => workbenchSplitAndDim,
    twinRelease => twinReleaseLesson,
    dimmedRelease => dimmedReleaseLesson,
  };

  bool get isNightLights => this == nightLights || this == corridorLights;

  int get fixtureRevision => this == edgeOfCoverage ? 2 : 1;

  Map<String, String> get solutionConditions => switch (this) {
    fadingSplit ||
    relayLight ||
    mobileMasts ||
    quietSplit ||
    routedBranches ||
    routedConversion ||
    routedMesh ||
    routedShield ||
    routedSplitTwice ||
    routedChannels ||
    routedWindows ||
    routedDual ||
    routedOffset ||
    routedFold ||
    routedSplitCase ||
    routedFiltered ||
    routedTwinRelease ||
    routingBaffle ||
    routingBothFaces ||
    routingDiagonal ||
    routingTwinLatches ||
    routedDimmedRelease => {'complete-route': lesson!.goal},
    cornerMirrorBridge => {'light-bridge': cornerMirrorBridgeLesson.goal},
    edgeOfCoverageBridge => {
      'bridge-and-radio': edgeOfCoverageBridgeLesson.goal,
    },
    blindCornerBridge => {
      'bridge-around-concrete': blindCornerBridgeLesson.goal,
    },
    splitBridge => {'two-bridge-halves': splitBridgeLesson.goal},
    antennaTest => const {
      'coverage-boundary':
          'Deliver at least 30 u to the test antenna over a powered radio hop.',
    },
    edgeOfCoverage => const {
      'coverage-boundary': 'Use the channel-12 feed to deliver at least 40 u to the service antenna at the coverage boundary.',
    },
    blindCorner => const {
      'around-concrete': 'Deliver at least 35 u to the corner antenna around the concrete wall.',
    },
    nightLights || corridorLights => const {
      'balanced': 'Deliver 100 u to each of the three lights.',
      'cascade': 'Deliver 150 u to one light and 75 u each to the other two.',
    },
    fadingSignal => const {
      'four-step-hop': 'Deliver at least 40 u to the service antenna over a four-step radio hop.',
    },
    relayShelf => const {
      'shielded-relay': 'Deliver 40 u to the service antenna through a powered relay and a shielded cable leg.',
    },
    twoMasts => const {
      'trunk-fed-masts':
          'Deliver 40 u to Local and 35 u to Remote at the same time.',
    },
    quietSector => const {
      'screened-antenna': 'Bring both required antennas online while the concrete screens the protected antenna.',
    },
    cornerMirror => const {
      'clear-turn':
          'Deliver all 100 u to the sensor by turning around the baffle.',
    },
    splitAroundTheBaffle => const {
      'two-halves': 'Deliver 50 u to each sensor, with one branch routed around the baffle.',
    },
    bothFaces => const {
      'shared-diagonal': 'Deliver 100 u to each sensor using the same mirror.',
    },
    twoBranchesTwoBends => const {
      'opposite-ends':
          'Take both 50 u branches around opposite ends of the baffle.',
    },
    firstConversion => const {
      'first-radio-hop': 'Deliver 50 u to Inspection and 30 u to Remote.',
    },
    meshWindow => const {
      'mesh-hop': 'Deliver 30 u to Remote through a mesh wall.',
    },
    aroundTheShield => const {
      'four-step-lane': 'Deliver 30 u to Remote without hitting concrete.',
    },
    splitTwice => const {
      'quarter-quarter-half':
          'Deliver 25 u to each local sensor and reserve 50 u for conversion.',
    },
    crossedChannels => const {
      'matched-channels': 'Deliver 30 u to each antenna on its own channel.',
    },
    serviceAndInspection || routedService => const {
      'shielded-service':
          'Complete both circuits with a mast lead that needs shielding.',
      'trunk-service':
          'Complete both circuits with a trunk lead through the wall.',
      'ordinary-service': 'Complete both circuits with an ordinary mast lead.',
    },
    oneMirrorTwoWindows => const {
      'paired-windows': 'Match both lasers to their converters and deliver 80 u to each remote.',
    },
    dualHandoff => const {
      'paired-halves':
          'Deliver 50 u to each local sensor and 30 u to each paired remote.',
    },
    diagonalLatch ||
    twinLatches ||
    offsetLatch ||
    returnFold ||
    splitTheSplit => {'custom-split': lesson!.goal},
    splitAndDim => {'filtered-branch': lesson!.goal},
    twinRelease || dimmedRelease => {'paired-assembly': lesson!.goal},
  };

  Iterable<String> get solutionIds => solutionConditions.keys;

  List<SolutionStar> starsFor(Set<String> earned) => [
    for (final MapEntry(:key, :value) in solutionConditions.entries)
      (condition: value, earned: earned.contains(key)),
  ];

  String? solutionFor(SignalBoardState state) {
    final fixture = lesson;
    if (this == serviceAndInspection || this == routedService) {
      if (state.board != serviceAndInspectionBoard || !state.solved) {
        return null;
      }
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
    final board = switch (fixture) {
      WiredLesson(:final board) => board,
      OpticalLesson(:final wiredBoard) => wiredBoard,
      _ => null,
    };
    if (board != state.board || !state.solved) return null;
    if (!isNightLights) return solutionIds.single;
    return switch (state.deliveries.keys
        .singleWhere((link) => link.from == 'feed')
        .to) {
      'threeWay' => 'balanced',
      'twoWayA' || 'twoWayB' => 'cascade',
      _ => null,
    };
  }
}

enum EndlessGroup {
  signalRouting(1, 'Signal Routing');

  const EndlessGroup(this.number, this.title);

  final int number;
  final String title;
  List<EndlessLevel> get levels =>
      EndlessLevel.values
          .where((level) => level.group == this && !level.legacy)
          .toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  String sheetNumber(EndlessLevel level) => '$number.${level.number}';
}

final endlessLevelsByLessonId = Map<String, EndlessLevel>.unmodifiable({
  for (final group in EndlessGroup.values)
    for (final level in group.levels)
      if (level.lesson case final lesson?) lesson.id: level,
});
