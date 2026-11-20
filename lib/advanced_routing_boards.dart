import 'dart:math' as math;

import 'endless_boards.dart' show splitAroundBaffleBoard;
import 'handoff_boards.dart';
import 'optical_bay.dart';
import 'signal_board.dart';
import 'tutorial.dart';
import 'workbench_boards.dart';

const _east = BeamDirection.east;
const _north = BeamDirection.north;
const _south = BeamDirection.south;

GridSpot _mark(FloorPoint point) => (position: point, intersection: true);

/// A bolted copy of a stock optic. It keeps its position and turns in place.
Optic _anchored(Optic optic) => Optic(
  optic.id,
  optic.kind,
  optic.position,
  turned: optic.turned,
  fixed: true,
);

OpticalLevel _sheet(
  OpticalLevel board, {
  List<Optic>? parts,
  List<OpticalReceiver>? receivers,
  List<OpticalAntenna>? antennas,
  Map<String, List<GridSpot>>? marks,
  List<OpticalBarrier>? barriers,
  List<math.Rectangle<double>>? blocks,
  double? power,
}) => OpticalLevel(
  title: board.title,
  laser: board.laser,
  laserFoot: board.laserFoot,
  direction: board.direction,
  sourceLabel: board.sourceLabel,
  additionalSources: board.additionalSources,
  laserPower: power ?? board.laserPower,
  receivers: receivers ?? board.receivers,
  goal: receivers == null
      ? board.goal
      : {for (var index = 0; index < receivers.length; index++) index},
  initial: parts ?? board.initial,
  floor: board.floor,
  mounts: marks ?? board.mounts,
  blocks: blocks ?? board.blocks,
  barriers: barriers ?? board.barriers,
  antennas: antennas ?? board.antennas,
  tileSize: board.tileSize,
);

SignalDevice _pickup(
  String id,
  String label,
  SignalPoint point,
  double power,
) => SignalDevice(
  id,
  label,
  SignalDeviceKind.lightPickup,
  point,
  strength: power,
  cableRange: 1,
  fixed: true,
);

SignalDevice _load(String id, String label, SignalPoint point, double power) =>
    SignalDevice(
      id,
      label,
      SignalDeviceKind.receiver,
      point,
      minimumStrength: power,
      maximumStrength: power,
      fixed: true,
    );

SignalBoard _pickupLoads(List<(String, String, double)> targets) {
  final pickups = <SignalDevice>[];
  final loads = <SignalDevice>[];
  for (final (index, (label, loadLabel, power)) in targets.indexed) {
    final row = 1.5 + index * 2;
    pickups.add(
      _pickup('pickup${index + 1}', label, SignalPoint(.75, row), power),
    );
    loads.add(
      _load('load${index + 1}', loadLabel, SignalPoint(2.49, row), power),
    );
  }
  return SignalBoard(
    devices: [...pickups, ...loads],
    goals: loads,
    size: 4,
    height: 2.0 + targets.length * 2,
    placementNodes: const [],
    patchLeadStock: targets.length,
  );
}

final routedBranchesLesson = OpticalLesson(
  'endless.two-branches-two-bends-routing',
  // The anchored splitter divides the beam before the baffle. A loose one
  // could split beyond it and skip both bends.
  _sheet(
    twoBranchesTwoBendsLesson.board,
    parts: [
      for (final optic in twoBranchesTwoBendsLesson.board.initial)
        optic.id == 'S1' ? _anchored(optic) : optic,
    ],
  ),
  wiredBoard: _pickupLoads(const [
    ('North pickup', 'North load', 50),
    ('East pickup', 'East load', 50),
  ]),
  wiredFeeds: const {'pickup1': 0, 'pickup2': 1},
  objective: 'Power both wired loads around the baffle.',
  goal: 'Deliver 50 u to each wired load.',
  notes: const [
    'A light pickup turns light received at its marked aperture into a wired signal.',
    'The bolted splitter stays in place. Tap it to change which way its turned half travels.',
  ],
);

Optic _converter(
  String id,
  FloorPoint position,
  ConverterLane lane, {
  Map<FloorPoint, ConverterLane>? lanes,
  int channel = 12,
  double reach = 4,
  double? power,
  String? source,
}) => Optic(
  id,
  OpticKind.converter,
  position,
  converter: OpticalConverter(
    channel: channel,
    reach: reach,
    power: power,
    requiredSource: source,
    lanes: lanes ?? {position: lane},
  ),
);

const _tooFar = FloorPoint(4, 3);
const _conversionMount = FloorPoint(5, 3);

final routedConversionLesson = OpticalLesson(
  'endless.first-conversion-routing',
  _sheet(
    firstConversionLesson.board,
    parts: [
      ...firstConversionLesson.board.initial.take(2),
      _converter(
        'C1',
        _tooFar,
        (incoming: _east, outgoing: _east),
        reach: 5,
        power: 50,
      ),
    ],
    marks: {
      ...firstConversionLesson.board.mounts,
      'C1': [_mark(_tooFar), _mark(_conversionMount)],
    },
  ),
  objective: 'Light Inspection and bring Remote online.',
  goal: 'Hold Inspection at 50 u and deliver at least 30 u to Remote from the turned branch.',
  notes: const [
    'The converter sends radio using the light received at its aperture.',
    'Radio loses 5 u per grid step. A signal can reach an antenna and still be too weak.',
  ],
);

final routedMeshLesson = OpticalLesson(
  'endless.mesh-window-routing',
  meshWindowLesson.board,
  wiredBoard: _pickupLoads(const [('Local pickup', 'Local load', 50)]),
  wiredFeeds: const {'pickup1': 0},
  objective: 'Use mesh for radio and the open path for light.',
  goal: 'Deliver 50 u to the local wired load and at least 30 u to Remote through the mesh.',
  notes: const [
    'Concrete blocks both paths. Mesh passes radio but blocks light.',
  ],
);

const _shelfPositions = [
  (position: SignalPoint(4.5, 1.5), intersection: false),
  (position: SignalPoint(3.5, 1.5), intersection: false),
];
const _shelfRemote = SignalDevice(
  'localAntenna',
  'Local antenna',
  SignalDeviceKind.antenna,
  SignalPoint(6.5, 3.5),
  minimumStrength: 30,
  fixed: true,
);
final _shelfWiring = SignalBoard(
  devices: [
    _pickup('pickup', 'Local pickup', const SignalPoint(2.76, 1.5), 50),
    const SignalDevice(
      'broadcaster',
      'Local mast',
      SignalDeviceKind.broadcaster,
      SignalPoint(4.5, 1.5),
      radioRange: 5,
      mounts: _shelfPositions,
    ),
    _shelfRemote,
  ],
  goals: const [_shelfRemote],
  size: 7,
  height: 4.5,
  placementNodes: _shelfPositions,
  patchLeadStock: 1,
);

final routedShieldLesson = OpticalLesson(
  'endless.around-the-shield-routing',
  aroundTheShieldLesson.board,
  wiredBoard: _shelfWiring,
  wiredFeeds: const {'pickup': 0},
  objective: 'Use both branches to reach two antennas.',
  goal: 'Power both antennas with at least 30 u. Use the directional converter and the wired mast.',
  notes: const [
    'Radio travels straight to the antenna. Concrete stops a hop, even inside coverage.',
  ],
);

final routedSplitTwiceLesson = OpticalLesson(
  'endless.split-twice-routing',
  splitTwiceLesson.board,
  wiredBoard: _pickupLoads(const [('North pickup', 'North load', 25)]),
  wiredFeeds: const {'pickup1': 0},
  objective: 'Deliver one half and two quarter shares.',
  goal: 'Deliver 25 u to the wired load, 25 u to East and at least 30 u to Remote.',
);

const _channelLow = FloorPoint(8, 4);
const _channelHigh = FloorPoint(8, 6);
const _horizontalLane = (incoming: _east, outgoing: _east);

final routedChannelsLesson = OpticalLesson(
  'endless.crossed-channels-routing',
  OpticalLevel(
    title: 'Crossed Channels',
    floor: const math.Rectangle(0, 0, 13, 8),
    tileSize: 1,
    laser: const FloorPoint(1.15, 4),
    laserFoot: const FloorPoint(.7, 4),
    direction: _east,
    receivers: const [],
    goal: const {},
    initial: [
      const Optic('S1', OpticKind.splitter, FloorPoint(3, 4), turned: true),
      const Optic('M1', OpticKind.mirror, FloorPoint(3, 5)),
      _converter('C12', _channelLow, _horizontalLane, power: 50),
      _converter('C9', _channelHigh, _horizontalLane, channel: 9, power: 50),
    ],
    mounts: {
      'S1': [_mark(const FloorPoint(3, 4))],
      'M1': [_mark(const FloorPoint(3, 5)), _mark(const FloorPoint(3, 6))],
      for (final id in ['C12', 'C9'])
        id: [
          _mark(_channelLow),
          _mark(_channelHigh),
          _mark(const FloorPoint(8, 2)),
        ],
    },
    antennas: const [
      OpticalAntenna('Antenna 9', FloorPoint(11, 4), channel: 9, minimum: 30),
      OpticalAntenna('Antenna 12', FloorPoint(11, 6), channel: 12, minimum: 30),
    ],
  ),
  objective: 'Route both beams to their matching antenna channels.',
  goal: 'Deliver at least 30 u on channel 9 and channel 12 to their respective antennas.',
  notes: const [
    'Power alone is insufficient. Read the transmitted channel at both antennas.',
  ],
);

final routedServiceLesson = OpticalLesson(
  'endless.service-and-inspection-routing',
  _sheet(
    serviceAndInspectionLesson.board,
    power: 240,
    receivers: const [
      OpticalReceiver(
        'Service pickup',
        FloorPoint(6, 5),
        _east,
        requiredPower: 120,
      ),
    ],
    parts: [
      ...serviceAndInspectionLesson.board.initial.take(2),
      Optic(
        'C1',
        OpticKind.converter,
        const FloorPoint(5, 3),
        fixed: true,
        converter: OpticalConverter(
          channel: 12,
          reach: 4,
          power: 120,
          lanes: {const FloorPoint(5, 3): (incoming: _east, outgoing: _east)},
        ),
      ),
    ],
  ),
  wiredBoard: serviceAndInspectionBoard,
  wiredFeeds: const {'feed': 0},
  objective: 'Power wired Service from the inspection beam.',
  goal: 'Power the 120 u pickup, Inspection Remote and both wired service loads. Keep the guard below 40 u.',
  notes: const [
    'The 240 u optical source supplies both branches. The pickup powers the wired Feed only while its beam reaches it.',
    'Preview the lead type and distance before installing a cable.',
  ],
);

final routedDualLesson = OpticalLesson(
  'endless.dual-handoff-routing',
  _sheet(
    dualHandoffLesson.board,
    parts: [
      // Each laser has a rotatable splitter anchored at its mark.
      for (final optic in dualHandoffLesson.board.initial.take(2))
        _anchored(optic),
      dualHandoffLesson.board.initial[2],
      _converter(
        'CL',
        const FloorPoint(6, 6),
        (incoming: _north, outgoing: _east),
        power: 50,
        source: 'L',
      ),
      _converter(
        'CR',
        const FloorPoint(6, 2),
        (incoming: _south, outgoing: _east),
        power: 50,
        source: 'R',
      ),
    ],
    marks: {
      ...dualHandoffLesson.board.mounts,
      'CL': [_mark(const FloorPoint(5, 6)), _mark(const FloorPoint(6, 6))],
      'CR': [_mark(const FloorPoint(5, 2)), _mark(const FloorPoint(6, 2))],
    },
    antennas: [
      ...dualHandoffLesson.board.antennas,
      const OpticalAntenna(
        'Protected antenna',
        FloorPoint(10, 6),
        channel: 12,
        minimum: 0,
        mustBeQuiet: true,
      ),
    ],
  ),
  objective: 'Power four targets and keep the guard quiet.',
  goal: 'Deliver 50 u to both local sensors and at least 30 u to both remote antennas. Keep the protected antenna quiet.',
  notes: const [
    'Each converter requires light from its matching laser.',
    'The bolted splitters stay in place. Tap one to change which way its turned half travels.',
    'Moving a converter closer powers the intended antenna but can expose the protected antenna.',
  ],
);

const _caseCenter = FloorPoint(0, 0);
const _caseLower = FloorPoint(0, -1.05);
const _sideMirror = FloorPoint(3.15, 0);
const _sideDecoy = FloorPoint(4.2, 0);

final routedOffsetLesson = OpticalLesson(
  'endless.offset-latch-routing',
  _sheet(
    workbenchOffsetLatch.board,
    parts: [
      ...workbenchOffsetLatch.board.initial,
      const Optic('M1', OpticKind.mirror, _sideDecoy, turned: true),
    ],
    marks: {
      ...workbenchOffsetLatch.board.mounts,
      'M1': [_mark(_sideDecoy), _mark(_sideMirror)],
    },
    receivers: [
      workbenchOffsetLatch.board.receivers.first,
      const OpticalReceiver(
        'Side pickup',
        FloorPoint(3.15, 2.1),
        _north,
        requiredPower: 50,
      ),
    ],
  ),
  wiredBoard: _pickupLoads(const [('Side pickup', 'Side load', 50)]),
  wiredFeeds: const {'pickup1': 1},
  objective: 'Feed the diagonal latch and the wired side load.',
  goal: 'Build 45° and 90° branches. Deliver 50 u to the diagonal latch and 50 u to the wired load.',
  notes: const [moveFabricatedCaseNote],
);

const _clearFold = FloorPoint(1.05, 2.10);
const _screenedFold = FloorPoint(4.85, 1.05);

final routedFoldLesson = OpticalLesson(
  'endless.return-fold-routing',
  _sheet(
    workbenchReturnFold.board,
    parts: [
      workbenchReturnFold.board.initial.first,
      const Optic('M1', OpticKind.mirror, FloorPoint(4.85, 0), turned: true),
      _converter(
        'C1',
        _screenedFold,
        (incoming: _north, outgoing: _north),
        power: 50,
        lanes: {
          _screenedFold: (incoming: _north, outgoing: _north),
          _clearFold: (incoming: _north, outgoing: _east),
        },
      ),
    ],
    receivers: [workbenchReturnFold.board.receivers.first],
    marks: {
      'W1': [_mark(_caseCenter)],
      'M1': [
        _mark(const FloorPoint(4.85, 0)),
        _mark(const FloorPoint(1.05, 0)),
      ],
      'C1': [_mark(_screenedFold), _mark(_clearFold)],
    },
    blocks: const [],
    barriers: const [
      (
        bounds: math.Rectangle(4.60, 1.54, .55, .16),
        material: BarrierMaterial.concrete,
      ),
    ],
    antennas: const [
      OpticalAntenna(
        'Remote',
        FloorPoint(4.85, 2.10),
        channel: 12,
        minimum: 30,
      ),
    ],
  ),
  objective: 'Fold the side branch into a clear radio launch.',
  goal: 'Hold the diagonal latch at 50 u and deliver at least 30 u to Remote.',
  notes: const [
    moveFabricatedCaseNote,
    'Radio travels straight to the antenna. Concrete stops a hop, even inside coverage.',
  ],
);

final routedSplitCaseLesson = OpticalLesson(
  'endless.split-the-split-routing',
  workbenchSplitTheSplit.board,
  wiredBoard: _pickupLoads(const [('Side pickup', 'Side load', 25)]),
  wiredFeeds: const {'pickup1': 1},
  objective: 'Match all three target readings.',
  goal: 'Deliver 50 u to the diagonal latch and 25 u each to the straight latch and the wired load.',
  notes: const [moveFabricatedCaseNote],
);

final routedFilteredLesson = OpticalLesson(
  'endless.split-and-dim-routing',
  _sheet(
    workbenchSplitAndDim.board,
    parts: [
      workbenchSplitAndDim.board.initial.first,
      const Optic(
        'M1',
        OpticKind.mirror,
        FloorPoint(2.1, 2.1),
        axialMirror: true,
        turned: true,
      ),
    ],
    receivers: [
      workbenchSplitAndDim.board.receivers.first,
      const OpticalReceiver(
        'Low-power pickup',
        FloorPoint(4.2, 0),
        BeamDirection.southEast,
        requiredPower: 25,
      ),
    ],
    marks: {
      'W1': [_mark(_caseLower), _mark(_caseCenter)],
      'M1': [
        _mark(const FloorPoint(2.1, 2.1)),
        _mark(const FloorPoint(2.1, 1.05)),
      ],
    },
    blocks: const [math.Rectangle(1.4, .15, .35, .4)],
  ),
  wiredBoard: _pickupLoads(const [('Low-power pickup', 'Low-power load', 25)]),
  wiredFeeds: const {'pickup1': 1},
  objective: 'Match the two target readings.',
  goal: 'Deliver 50 u to the straight latch and 25 u to the wired load.',
  notes: const [
    moveFabricatedCaseNote,
    'A half-power filter in a Workbench case passes half the incoming light.',
  ],
);

final routedWindowsLesson = OpticalLesson(
  'endless.one-mirror-two-windows-routing',
  _sheet(
    oneMirrorTwoWindowsLesson.board,
    parts: [
      oneMirrorTwoWindowsLesson.board.initial.first,
      _converter(
        'CL',
        const FloorPoint(4, 6),
        (incoming: _north, outgoing: _east),
        reach: 5,
        power: 100,
        source: 'L',
      ),
      _converter(
        'CR',
        const FloorPoint(4, 2),
        (incoming: _south, outgoing: _east),
        reach: 5,
        power: 100,
        source: 'R',
      ),
    ],
    marks: {
      ...oneMirrorTwoWindowsLesson.board.mounts,
      'CL': [_mark(const FloorPoint(4, 6)), _mark(const FloorPoint(5, 6))],
      'CR': [_mark(const FloorPoint(4, 2)), _mark(const FloorPoint(5, 2))],
    },
    barriers: [
      ...oneMirrorTwoWindowsLesson.board.barriers,
      (
        bounds: const math.Rectangle(4.40, 5.65, .22, .7),
        material: BarrierMaterial.concrete,
      ),
    ],
  ),
  objective: 'Align both converters with their own laser and a clear window.',
  goal:
      'Match lasers L and R and deliver at least 80 u to both remote antennas.',
  notes: const [
    'A blocked or weak radio path can follow an accepted optical input.',
  ],
);

final routedBaffleLesson = OpticalLesson(
  'endless.split-around-the-baffle-routing',
  _sheet(
    splitAroundBaffleBoard,
    blocks: [
      ...splitAroundBaffleBoard.blocks,
      const math.Rectangle(0, -2.72, 3, .32),
      const math.Rectangle(0, -1.28, 3, .32),
    ],
  ),
  objective: 'Light two sensors through their separate apertures.',
  goal: 'Deliver 50 u to each sensor from the marked approach.',
);

final routedBothFacesLesson = OpticalLesson(
  'endless.both-faces-routing',
  _sheet(
    bothFacesLesson.board,
    blocks: const [
      math.Rectangle(3.6, 5.35, 1.45, .26),
      math.Rectangle(3.6, 2.55, 1.45, .26),
    ],
  ),
  objective: 'Send both beams through the inspection slots.',
  goal: 'Deliver 100 u to North and South using both faces of one mirror.',
  notes: const ['Both faces of a mirror reflect light.'],
);

final routingDiagonalLesson = OpticalLesson(
  'endless.diagonal-latch-routing',
  _sheet(
    workbenchDiagonalLatch.board,
    marks: {
      'W1': [_mark(_caseLower), _mark(_caseCenter)],
    },
  ),
  objective: 'Fit and position a straight-and-diagonal case.',
  goal: 'Deliver 50 u to each latch from its marked approach.',
  notes: const [
    'Build a case in the Workbench or use the loaner under Insert part.',
    'Tap the case to mirror both exits.',
  ],
);

final routingTwinLatchesLesson = OpticalLesson(
  'endless.twin-latches-routing',
  _sheet(
    workbenchTwinLatches.board,
    blocks: [
      ...workbenchTwinLatches.board.blocks,
      const math.Rectangle(-2.4, -.30, 1.9, .27),
      const math.Rectangle(.5, -.30, 1.9, .27),
    ],
  ),
  objective: 'Feed both diagonal latches through the clear lane.',
  goal: 'Deliver 50 u from each of two opposing 45° outputs.',
);
