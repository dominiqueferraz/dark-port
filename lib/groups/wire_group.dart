import 'dart:math' as math;

import '../endless_levels.dart';
import '../optical_bay.dart';
import '../optical_data.dart';
import '../signal_board.dart';
import '../signal_board_state.dart';
import '../tutorial.dart';

part 'wire_pickup_boards.dart';
part 'wire_power_boards.dart';
part 'wire_routing_boards.dart';
part 'wire_practice_boards.dart';

const _patchLampA = SignalDevice(
  'lampOne',
  'Lamp A',
  SignalDeviceKind.receiver,
  SignalPoint(3.5, 1.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);
const _patchLampB = SignalDevice(
  'lampTwo',
  'Lamp B',
  SignalDeviceKind.receiver,
  SignalPoint(5.5, 2.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);

const wirePatchLead = EndlessLevel(
  group: EndlessGroup.wire,
  number: 1,
  title: 'Patch Lead',
  section: 'A',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.leads, target: 1),
  lesson: WiredLesson(
    'wire.patch-lead',
    SignalBoard(
      size: 6,
      height: 5,
      placementNodes: [],
      previewCables: true,
      initialLinks: [(from: 'feed', to: 'lampOne', input: 0, output: 0)],
      devices: [
        SignalDevice(
          'feed',
          'Feed',
          SignalDeviceKind.transmitter,
          SignalPoint(.5, 4.5),
          strength: 100,
        ),
        _patchLampA,
        _patchLampB,
      ],
      goals: [_patchLampB],
    ),
    title: 'Patch Lead',
    objective: 'Power Lamp B.',
    goal: 'Power Lamp B with 90–110 u.',
    notes: [
      'Drag the feed toward Lamp A. A dashed lead is out of reach and carries no signal.',
      'Double-tap a lead to detach it. Tap an output and an input to preview a lead, then tap the second socket again to install it.',
      'Returning a part to the tray releases its attached leads.',
    ],
    hints: [
      'Check the feed’s shaded reach diamond and the position of Lamp B’s input.',
      'A lead measures the distance between its sockets. An output can hold only one lead.',
      'Detach the lead to Lamp A, move the feed just left of Lamp B, and connect the feed’s output to Lamp B’s input.',
    ],
  ),
);

const _rightLamp = SignalDevice(
  'lampB',
  'Lamp B',
  SignalDeviceKind.receiver,
  SignalPoint(5, 2.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);

const wireRightSocket = EndlessLevel(
  group: EndlessGroup.wire,
  number: 2,
  title: 'Right Socket',
  section: 'A',
  role: EndlessRole.test,
  par: (measure: ParMeasure.leads, target: 1),
  lesson: WiredLesson(
    'wire.facing-sockets',
    SignalBoard(
      size: 6,
      height: 5,
      placementNodes: [],
      initialFlipped: {'feedA', 'lampB'},
      patchLeadStock: 1,
      devices: [
        SignalDevice(
          'feedA',
          'Feed A',
          SignalDeviceKind.transmitter,
          SignalPoint(1.5, 2.5),
          strength: 100,
          fixed: true,
        ),
        _rightLamp,
      ],
      goals: [_rightLamp],
    ),
    title: 'Right Socket',
    objective: 'Connect the two bolted parts.',
    goal: 'Power Lamp B with 90–110 u.',
    hints: [
      'Look at where the sockets sit on the two parts.',
      'Reach is measured between the sockets. Double-tap a part’s body to mirror its sockets in place.',
      'Mirror Feed A and Lamp B so their sockets face each other. Then connect the output to the input.',
    ],
  ),
);

const _swapLampA = SignalDevice(
  'lampA',
  'Lamp A',
  SignalDeviceKind.receiver,
  SignalPoint(3.5, 1.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);
const _swapLampB = SignalDevice(
  'lampB',
  'Lamp B',
  SignalDeviceKind.receiver,
  SignalPoint(6.5, 3.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);

const wireSwapTheFeed = EndlessLevel(
  group: EndlessGroup.wire,
  number: 3,
  title: 'Swap the Feed',
  section: 'A',
  role: EndlessRole.twist,
  par: (measure: ParMeasure.leads, target: 2),
  lesson: WiredLesson(
    'wire.free-the-long-feed',
    SignalBoard(
      size: 8,
      height: 5,
      placementNodes: [],
      patchLeadStock: 2,
      initialLinks: [(from: 'feedC', to: 'lampA', input: 0, output: 0)],
      devices: [
        SignalDevice(
          'feedC',
          'Feed C',
          SignalDeviceKind.transmitter,
          SignalPoint(1.5, 1.5),
          strength: 100,
          cableRange: 7,
          fixed: true,
        ),
        SignalDevice(
          'feedD',
          'Feed D',
          SignalDeviceKind.transmitter,
          SignalPoint(2.5, 3.5),
          strength: 100,
          fixed: true,
        ),
        _swapLampA,
        _swapLampB,
      ],
      goals: [_swapLampA, _swapLampB],
    ),
    title: 'Swap the Feed',
    objective: 'Power the second lamp.',
    goal: 'Power Lamps A and B with 90–110 u each.',
    hints: [
      'Compare how far each feed reaches. Look at the lead already powering Lamp A.',
      'An output takes one lead. A new lead to an occupied input frees the old output.',
      'Connect Feed D to Lamp A’s occupied input. Use Feed C’s freed output to power Lamp B.',
    ],
  ),
);

const _twoLampsA = SignalDevice(
  'lampA',
  'Lamp A',
  SignalDeviceKind.receiver,
  SignalPoint(4.5, 1),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);
const _twoLampsB = SignalDevice(
  'lampB',
  'Lamp B',
  SignalDeviceKind.receiver,
  SignalPoint(5, 6.5),
  minimumStrength: 90,
  maximumStrength: 110,
  fixed: true,
);

const wireTwoLamps = EndlessLevel(
  group: EndlessGroup.wire,
  number: 4,
  title: 'Two Lamps',
  section: 'A',
  role: EndlessRole.review,
  par: (measure: ParMeasure.leads, target: 2),
  lesson: WiredLesson(
    'wire.overlapping-reach',
    SignalBoard(
      size: 7,
      height: 7,
      placementNodes: [],
      patchLeadStock: 2,
      devices: [
        SignalDevice(
          'feedC',
          'Feed C',
          SignalDeviceKind.transmitter,
          SignalPoint(1.5, 3.5),
          strength: 100,
          transmitterOutputs: 2,
        ),
        _twoLampsA,
        _twoLampsB,
      ],
      goals: [_twoLampsA, _twoLampsB],
    ),
    title: 'Two Lamps',
    objective: 'Find one feed position for both lamps.',
    goal: 'Power Lamps A and B with 90–110 u each.',
    hints: [
      'Tap each of Feed C’s two output sockets to compare their shaded reach.',
      'Both leads must be in reach at once. The upper output reaches farther up the board.',
      'Move Feed C half a column left and three rows below Lamp A. Use the upper output for A and the other output for B.',
    ],
  ),
);

const _longReachLamp = SignalDevice(
  'lampC',
  'Lamp C',
  SignalDeviceKind.receiver,
  SignalPoint(7.5, 1.5),
  minimumStrength: 30,
  maximumStrength: 30,
  fixed: true,
);

const wireLongReach = EndlessLevel(
  group: EndlessGroup.wire,
  number: 5,
  title: 'Long Reach',
  section: 'B',
  role: EndlessRole.intro,
  par: (measure: ParMeasure.leads, target: 2),
  lesson: WiredLesson(
    'wire.long-reach',
    SignalBoard(
      size: 8,
      height: 5,
      placementNodes: [],
      patchLeadStock: 2,
      devices: [
        SignalDevice(
          'feedA',
          'Feed A',
          SignalDeviceKind.transmitter,
          SignalPoint(2.5, 2.5),
          strength: 30,
          fixed: true,
        ),
        SignalDevice(
          'relayB',
          'Relay B',
          SignalDeviceKind.relay,
          SignalPoint(4.5, 3.5),
        ),
        _longReachLamp,
      ],
      goals: [_longReachLamp],
    ),
    title: 'Long Reach',
    objective: 'Extend the feed to Lamp C.',
    goal: 'Power Lamp C with exactly 30 u.',
    notes: [
      'A relay starts a new cable leg from its output. It passes on the signal from its input.',
      'Drag Relay B and check the reach of each leg separately. Tap the two sockets for each lead.',
    ],
    hints: [
      'Check the distance from Feed A to Lamp C, then look at Relay B’s two sockets.',
      'Both leads must be within reach of their own outputs. A relay’s output stays quiet until its input has a signal.',
      'Place Relay B three grid columns to the right of Feed A, on the same row. Connect Feed A to Relay B and Relay B to Lamp C.',
    ],
  ),
);

final wireGroup = List<EndlessLevel>.unmodifiable([
  wirePatchLead,
  wireRightSocket,
  wireSwapTheFeed,
  wireTwoLamps,
  wireLongReach,
  wireDeadRelay,
  wireRelayChain,
  wireFeedthrough,
  wireCloseButWalled,
  wireTwoRooms,
  wireCableGolf,
  wireBorrowedReach,
  wireShieldedLead,
  wireShieldCap,
  wireNoisyCorridor,
  wireTrunkLine,
  wireOutOfLine,
  wireMixedLeads,
  wireLongCorridor,
  wireTwoExits,
  wireSplitRatings,
  wireFanOut,
  wireUnusedShare,
  wireNightLights,
  wireLitZero,
  wireAcrossTheGap,
  wireSplitDispatch,
  wireBenchPad,
  wireEitherFeed,
  wireKeepalive,
  wireTestLine,
]);
