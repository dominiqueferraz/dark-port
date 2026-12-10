part of 'junction_maze.dart';

final _radioFinales = [
  _radioChart(
    slot: 25,
    id: 'return-band',
    title: 'Return Band',
    objective: 'Register a 0 at B0 and deliver it to R0.',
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
    clipMountRule: 'Fit CLK on the lead from RX.',
    heading: 2,
  ),
  _radioChart(
    slot: 26,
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
  _dispatchFinale(group: 3),
];

MazeSheet _dispatchFinale({required int group}) {
  final (slot, progressId, title) = switch (group) {
    3 => (27, 'radio-last-broadcast', 'Last Broadcast'),
    4 => (25, 'memory-final-dispatch', 'Final Dispatch'),
    5 => (16, 'rail-port-authority', 'Receipt Handoff'),
    6 => (21, 'timed-final-window', 'Final Window'),
    7 => (21, 'materials-final-exposure', 'Final Exposure'),
    _ => throw ArgumentError.value(group, 'group'),
  };
  final memory = group >= 4;
  final rail = group >= 5;
  final timed = group >= 6;
  final materials = group == 7;

  // Each later finale extends the original dispatch field at its launch edge.
  // Timed Passages adds a two-arm synchronizer ahead of the memory registers.
  Cell timedCell(int x, int y) =>
      Cell(x, y + (materials ? _materialDispatchRows.length : 0));
  Cell memoryCell(int x, int y) => timedCell(x, y + (timed ? 3 : 0));
  Cell at(int x, int y) => memoryCell(x, y + (memory ? 2 : 0));
  return _chart(
    group: group,
    slot: slot,
    routeGoal: MazeRouteGoal.shortPassage,
    progressId: progressId,
    title: title,
    clipMountRule: materials
        ? 'Follow the upper detector to the radio. The radio and the lower aperture feed the same Read.'
        : timed
        ? 'Choose a crossing for the upper Copy. The sliding plate serves both deliveries.'
        : null,
    objective: switch (group) {
      7 => 'Focus the beam to launch the dispatch. Open SYNC, register 0 at B0 and deliver the token to A1.',
      6 => 'Open SYNC to start the dispatch. Register 0 at B0 before the token reaches A1.',
      5 => 'Use the same sliding plate for the token-bearing bit and the radio reply. Register 0 at B0 and carry the token to A1.',
      _ => 'Register a radio-delivered 0 at B0 and carry the token by fiber to A1.',
    },
    finalStateGoal: memory
        ? null
        : const FinalStateGoal(
            'Broadcast Bearing',
            'Deliver with the West plate triangle at the upper-right corner.',
            bearings: {0: 1},
          ),
    parBeats: switch (group) { 7 => 165, 6 => 147, 5 || 4 => 108, _ => 74 },
    rows: [
      if (materials) ..._materialDispatchRows,
      if (timed) ...[
        materials ? '┌++──+──────────┐' : '┌+───+──────────┐',
        materials ? '│└+──┴──────────┤' : '│└───┴──────────┤',
        materials ? '└─┘┌────────────┘' : '└─╴┌────────────┘',
      ],
      if (memory) ...[
        timed ? '┌──+──+───+───+─┐' : '┌─────+───+───+─┐',
        timed ? '└──┘┌─┴───┴───┴─┘' : '└──╴┌─┴───┴───┴─┘',
      ],
      memory ? '┌┐┌─┤┌┐┌┐┌─┐┌╴╷┌┐' : '┌┐┌─┐┌┐┌┐┌─┐┌╴╷┌┐',
      '└ba┐│oo*v*─┘│┌aa┘',
      '┌aab┘└...│┌┐│└a┘╷',
      '└ax+┬┬.A.+┘│└─+╴│',
      timed ? '┌aba┘i...*─┘╷┌┘┌┘' : '┌aba┘│...*─┘╷┌┘┌┘',
      timed ? '│└xx┐│└+┐├┬─a┘┐└┐' : rail ? '│└xx┐│└*┐├┬─a┘┐└┐' : '│└xx┐│└*┐├┬─a┘┌+┐',
      rail ? '└─┘└┘└─┘└┘└─┘╵└─┘' : '└─┘└┘└─┘└┘└─┘╶┘└┘',
    ],
    source: switch (group) {
      7 => const Cell(0, 1),
      6 => const Cell(2, 2),
      5 || 4 => const Cell(3, 1),
      _ => at(4, 0),
    },
    stock: {
      if (materials)
        for (final tool in BuildTool.values.where((tool) => tool.material))
          tool: 1,
      if (timed) ...{BuildTool.shutter: 1, BuildTool.delayCoil: 2},
      if (rail) BuildTool.tripSwitch: 1,
      if (memory) ...{
        BuildTool.write: 1,
        BuildTool.read: 1,
        BuildTool.xor: materials ? 2 : 1,
        BuildTool.and: materials ? 2 : 1,
        BuildTool.or: 1,
      },
      BuildTool.straight: 1,
      BuildTool.elbow: 1,
      BuildTool.junction: 2,
      BuildTool.copy: timed ? 2 : 1,
      BuildTool.invert: materials ? 2 : 1,
      BuildTool.turn: 2,
      BuildTool.toggle: 1,
      BuildTool.sorter: 1,
      BuildTool.clock: 1,
      BuildTool.transceiver: 1,
      BuildTool.omniAntenna: 1,
      BuildTool.directionalAntenna: 1,
    },
    materialMounts: materials ? _materialDispatchOptics : const {},
    radioMounts: {
      if (materials) ..._materialDispatchRadios,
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
      if (materials) ..._materialDispatchFixtures,
      if (timed) ...[
        FiberReceiver(timedCell(2, 1), 0, FiberPart.delayCoil),
        FiberReceiver(timedCell(3, 1), 0, FiberPart.delayCoil),
        FiberReceiver(timedCell(5, 1), 0, FiberPart.turn),
        FiberReceiver(timedCell(10, 0), 0, FiberPart.delayCoil),
        FiberReceiver(timedCell(16, 1), 1, FiberPart.coincidence),
        FiberReceiver(at(6, 6), 0, FiberPart.shutter),
        FiberReceiver(at(12, 1), 1, FiberPart.shutter, opensOnOdd: false),
      ],
      if (memory) ...[
        FiberReceiver(memoryCell(2, 0), 0, FiberPart.invert),
        FiberReceiver(memoryCell(6, 0), 1, FiberPart.copy),
        FiberReceiver(memoryCell(10, 0), 1, FiberPart.copy),
        FiberReceiver(memoryCell(14, 0), 1, FiberPart.copy),
        FiberReceiver(memoryCell(15, 0), 0, FiberPart.invert),
        FiberReceiver(memoryCell(4, 2), 2, FiberPart.turn),
      ],
      FiberReceiver(at(4, 1), 3, FiberPart.clock),
      FiberReceiver(at(9, 2), 1, FiberPart.token),
      FiberReceiver(at(13, 6), rail ? 1 : 2, FiberPart.dock),
      FiberReceiver(at(14, 0), 3, FiberPart.archive),
    ],
    heading: materials ? 0 : 2,
    coverageStar: true,
    frames: [
      (at(1, 2), 2, true),
      timed ? (at(4, 2), 5, false) : (at(6, 2), 3, false),
      if (rail) (at(13, 4), 1, false),
    ],
    rails: rail ? {2: const Cell(0, 1)} : const {},
    switchSites: rail ? {at(16, 3): 2, at(15, 6): 2} : const {},
    insertPatterns: const [InsertPattern.lowOutlet],
    driveSites: {at(4, 1): 0, at(0, 5): rail ? 3 : 2, at(3, 0): rail ? 3 : 2},
  );
}
