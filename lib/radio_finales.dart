part of 'junction_maze.dart';

final _radioReturnLessons = [
  _radioChart(
    slot: 22,
    id: 'return-band',
    title: 'Return Band',
    objective: 'Register 0 at B0 and deliver it to R0.',
    par: 33,
    rows: const [
      '┌─┬─╴┌┐',
      '└┐│┌─*┘',
      '┌a┘│┌*┐',
      '│└╴└┘││',
      '└───╴└┘',
    ],
    source: const Cell(1, 0),
    stock: const {
      BuildTool.clock: 1,
      BuildTool.invert: 1,
      BuildTool.omniAntenna: 1,
      BuildTool.turn: 1,
      BuildTool.junction: 1,
    },
    mounts: {
      Cell(4, 4): RadioMount.tx('A', 0, tool: BuildTool.omniAntenna),
      Cell(4, 0): RadioMount.rx('A', 2),
    },
    fixtures: const [
      FiberReceiver(Cell(3, 1), 2, FiberPart.invert),
      FiberReceiver(Cell(6, 0), 3, FiberPart.invert),
      FiberReceiver(Cell(4, 2), 2, FiberPart.invert),
      FiberReceiver(Cell(5, 3), 1, FiberPart.dock),
      FiberReceiver(Cell(2, 3), 0, FiberPart.zeroReceiver),
    ],
    coverageStar: true,
    frames: const [(Cell(2, 1), 2, true)],
    driveSites: {Cell(3, 0): 0},
    usesWiredClockMounts: true,
    clipMountRule: 'Try CLK on the lead from RX.',
    heading: 2,
  ),
  _radioChart(
    slot: 23,
    id: 'beat-exchange',
    title: 'Beat Exchange',
    objective: orderedOutputObjective,
    par: 28,
    rows: const [
      '┌┐┌─╴┌─┬┐',
      '│╵│┌┐│┌┘│',
      '└+*a┘└+╴│',
      '┌┘└a┐Ox┐│',
      '└──┘╵└┘└┘',
    ],
    source: const Cell(1, 1),
    stock: const {
      BuildTool.copy: 1,
      BuildTool.toggle: 1,
      BuildTool.junction: 1,
      BuildTool.transceiver: 1,
      BuildTool.invert: 1,
    },
    mounts: {
      Cell(4, 0): RadioMount.tx('A', 0),
      Cell(4, 4): RadioMount.tx('A', 1),
      Cell(7, 2): RadioMount.rx('A', 2, tool: BuildTool.transceiver),
    },
    fixtures: const [
      FiberReceiver.collector(Cell(5, 3), [2, 3]),
    ],
    coverageStar: true,
    output: const [0, 1],
    frames: const [(Cell(5, 2), 2, false)],
    heading: 3,
  ),
];

MazeSheet _dispatchFinale({required int group, bool replyCrossing = false}) {
  final (slot, progressId, title) = switch (group) {
    3 => (27, 'radio-last-broadcast', 'Last Broadcast'),
    4 => (25, 'memory-final-dispatch', 'Final Dispatch'),
    5 when replyCrossing => (19, 'rail-reply-crossing', 'Reply Crossing'),
    5 => (20, 'rail-port-authority', 'Receipt Handoff'),
    _ => throw ArgumentError.value(group, 'group'),
  };
  final memory = group >= 4 && !replyCrossing;
  final rail = group == 5;
  final receiptHandoff = rail && memory;

  // The memory feeder occupies the two rows above the shared dispatch field.
  Cell at(int x, int y) => Cell(x, y + (memory ? 2 : 0));
  return _chart(
    group: group,
    slot: slot,
    routeGoal: MazeRouteGoal.shortPassage,
    progressId: progressId,
    title: title,
    clipMountRule: replyCrossing
        ? 'Choose which trip-switch lead moves the rail for the returning radio bit. The token needs the same rail.'
        : null,
    objective: switch (group) {
      5 => 'Use one plate for T1 and the radio reply. Log 0 at B0. Take T1 to A1.',
      _ => 'Register a radio-delivered 0 at B0 and carry the token by fiber to A1.',
    },
    finalStateGoal: group >= 4
        ? null
        : const FinalStateGoal(
            'Broadcast Bearing',
            'Deliver with the West plate triangle at the upper-right corner.',
            bearings: {0: 1},
          ),
    parBeats: memory ? 108 : 74,
    rows: [
      if (memory) ...[
        '┌─────+───+───+─┐',
        '└──╴┌─┴───┴───┴─┘',
      ],
      memory ? '┌┐┌─┤┌┐┌┐┌─┐┌╴╷┌┐' : '┌┐┌─┐┌┐┌┐┌─┐┌╴╷┌┐',
      '└ba┐│oo*v*─┘│┌aa┘',
      // The entry uses this pairing before the split on every reference route.
      '┌qab┘└...│┌┐│└a┘╷',
      '└ax+┬┬.A.+┘│└─+╴│',
      '┌aba┘│...*─┘╷┌┘┌┘',
      rail ? '│└xx┐│└*┐├┬─a┘┐└┐' : '│└xx┐│└*┐├┬─a┘┌+┐',
      rail ? '└─┘└┘└─┘└┘└─┘╵└─┘' : '└─┘└┘└─┘└┘└─┘╶┘└┘',
    ],
    source: memory ? const Cell(3, 1) : at(4, -1),
    launchJoin: memory ? null : at(4, 0),
    stock: {
      if (rail) BuildTool.tripSwitch: 1,
      if (memory) ...{
        BuildTool.write: 1,
        BuildTool.read: 1,
        BuildTool.xor: 1,
        BuildTool.and: 1,
        BuildTool.or: 1,
      },
      BuildTool.straight: 1,
      BuildTool.elbow: 1,
      BuildTool.junction: 2,
      BuildTool.copy: 1,
      BuildTool.invert: 1,
      BuildTool.turn: receiptHandoff ? 1 : 2,
      BuildTool.toggle: 1,
      BuildTool.sorter: 1,
      BuildTool.clock: 1,
      BuildTool.transceiver: 1,
      BuildTool.omniAntenna: 1,
      BuildTool.directionalAntenna: 1,
    },
    radioMounts: {
      at(12, 4): RadioMount.tx('A', 3, tool: BuildTool.transceiver),
      at(15, 3): RadioMount.rx(
        'A',
        2,
        tool: BuildTool.directionalAntenna,
        aim: 1,
      ),
      at(13, 0): RadioMount.tx('A', 0, tool: BuildTool.omniAntenna),
      at(16, 2): RadioMount.rx('A', 1),
    },
    fixtures: [
      if (memory) ...[
        const FiberReceiver(Cell(2, 0), 0, FiberPart.invert),
        const FiberReceiver(Cell(6, 0), 1, FiberPart.copy),
        const FiberReceiver(Cell(10, 0), 1, FiberPart.copy),
        const FiberReceiver(Cell(14, 0), 1, FiberPart.copy),
        const FiberReceiver(Cell(15, 0), 0, FiberPart.invert),
        const FiberReceiver(Cell(4, 2), 2, FiberPart.turn),
      ],
      if (receiptHandoff) FiberReceiver(at(9, 5), 0, FiberPart.turn),
      FiberReceiver(at(4, 1), 3, FiberPart.clock),
      FiberReceiver(at(9, 2), 1, FiberPart.token),
      FiberReceiver(at(13, 6), rail ? 1 : 2, FiberPart.dock),
      FiberReceiver(at(14, 0), 3, FiberPart.archive),
    ],
    heading: 2,
    coverageStar: true,
    frames: [
      (at(1, 2), 2, true),
      (at(6, 2), 3, false),
      if (rail) (at(13, 4), 1, false),
    ],
    rails: rail ? {2: const Cell(0, 1)} : const {},
    switchSites: rail ? {at(16, 3): 2, at(15, 6): 2} : const {},
    insertPatterns: const [InsertPattern.lowOutlet],
    driveSites: {at(4, 1): 0, at(0, 5): rail ? 3 : 2, at(3, 0): rail ? 3 : 2},
  );
}
