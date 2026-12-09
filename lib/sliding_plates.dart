part of 'junction_maze.dart';

// Both lessons use the same docks. On Return Ticket the second source
// approaches the occupied lower berth and needs the plate back upstairs.
MazeSheet _railSheet({required bool returnTrip}) {
  const source = Cell(0, 1), receiver = Cell(7, 5);
  const secondSource = Cell(9, 5), secondReceiver = Cell(1, 1);
  final outside = MazeSheet._lay([
    [source, const Cell(3, 1)],
    [
      const Cell(5, 1),
      const Cell(10, 1),
      const Cell(10, 7),
      const Cell(1, 7),
      const Cell(1, 5),
      const Cell(3, 5),
    ],
    [const Cell(5, 5), returnTrip ? secondSource : receiver],
  ], (cell) => cell.x < 3 || cell.x > 5 || cell.y == 7);
  return MazeSheet(
    group: 5,
    slot: returnTrip ? 2 : 1,
    progressId: returnTrip ? 'rail-return-ticket' : 'rail-first-ferry',
    title: returnTrip ? 'Return Ticket' : 'First Ferry',
    objective: returnTrip
        ? 'Deliver the 1 downstairs. Bring the 0 back to the upper receiver.'
        : 'Move the plate to deliver a 1 to the lower receiver.',
    width: 11,
    height: 8,
    source: source,
    west: MazePlate(
      origin: const Cell(3, 0),
      side: 3,
      railOffset: const Cell(0, 4),
      fixedPlate: {
        for (var x = 0; x < 3; x++) Cell(x, 1): const [(a: 2, b: 0)],
      },
      sockets: {},
    ),
    outside: outside,
    fixtures: [
      const FiberReceiver(receiver, 0, FiberPart.receiver),
      const FiberReceiver(Cell(10, 4), 1, FiberPart.token),
      if (returnTrip)
        const FiberReceiver(secondReceiver, 2, FiberPart.zeroReceiver),
    ],
    switchSites: {
      const Cell(2, 1): 0,
      const Cell(4, 1): 0,
      const Cell(4, 7): 0,
    },
    stock: const {BuildTool.tripSwitch: 1},
    initialTool: BuildTool.tripSwitch,
    routeGoal: MazeRouteGoal.shortPassage,
    parBeats: returnTrip ? 16 : 7,
    dispatches: returnTrip
        ? const [
            (source: source, heading: 0, digit: 1, sink: receiver),
            (source: secondSource, heading: 2, digit: 0, sink: secondReceiver),
          ]
        : const [],
  );
}
