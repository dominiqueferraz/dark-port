part of 'junction_maze.dart';

/// Independent teaching sheets share the campaign engine and save format.
final materialsLab = MazeGroup(
  0,
  'Materials Lab',
  'assets/groups/maze-lab.webp',
  [
    _materialSheet(
      1,
      'First Light',
      BuildTool.laser,
      source: const Cell(0, 2),
      par: 7,
      objective: 'Send the 1 across the gap and light R1.',
      strands: const [
        [Cell(0, 2), Cell(1, 2)],
        [Cell(1, 2), Cell(1, 1), Cell(3, 1)],
        [Cell(1, 2), Cell(1, 3), Cell(3, 3)],
        [Cell(7, 1), Cell(9, 1)],
        [Cell(7, 3), Cell(11, 3), Cell(11, 1), Cell(9, 1)],
      ],
      junctions: {Cell(1, 2): 1},
      mounts: {
        Cell(3, 1): MaterialMount(BuildTool.laser),
        Cell(3, 3): MaterialMount(BuildTool.laser),
        Cell(7, 1): MaterialMount(BuildTool.detector, fixed: true),
        Cell(7, 3): MaterialMount(BuildTool.detector, fixed: true),
      },
      fixtures: const [
        FiberReceiver.collector(Cell(9, 1), [0, 2], part: FiberPart.receiver),
        FiberReceiver(Cell(9, 3), 0, FiberPart.token),
      ],
    ),
    _materialSheet(
      2,
      'Catch Point',
      BuildTool.detector,
      source: const Cell(0, 3),
      par: 8,
      objective: 'Catch the 0 across the gap and deliver it to R0.',
      strands: const [
        [Cell(0, 3), Cell(2, 3)],
        [Cell(5, 3), Cell(5, 1), Cell(8, 1)],
        [Cell(9, 3), Cell(9, 5), Cell(11, 5), Cell(11, 1), Cell(8, 1)],
      ],
      mounts: {
        Cell(2, 3): MaterialMount(BuildTool.laser, fixed: true),
        Cell(5, 3): MaterialMount(BuildTool.detector, heading: 3),
        Cell(9, 3): MaterialMount(BuildTool.detector, heading: 1),
      },
      fixtures: const [
        FiberReceiver(Cell(1, 3), 0, FiberPart.invert),
        FiberReceiver(Cell(10, 5), 0, FiberPart.invert),
        FiberReceiver(Cell(10, 1), 2, FiberPart.invert),
        FiberReceiver.collector(Cell(8, 1), [
          0,
          2,
        ], part: FiberPart.zeroReceiver),
        FiberReceiver(Cell(11, 3), 3, FiberPart.token),
      ],
    ),
    _materialSheet(
      3,
      'Around the Corner',
      BuildTool.mirror,
      source: const Cell(0, 3),
      par: 5,
      objective: 'Reflect the beam to a detector and light R1.',
      strands: const [
        [Cell(0, 3), Cell(2, 3)],
        [Cell(4, 1), Cell(6, 1)],
        [Cell(8, 1), Cell(10, 1), Cell(10, 5), Cell(6, 5), Cell(6, 1)],
      ],
      mounts: {
        Cell(2, 3): MaterialMount(BuildTool.laser, fixed: true),
        Cell(4, 3): MaterialMount(BuildTool.mirror),
        Cell(8, 3): MaterialMount(BuildTool.mirror),
        Cell(4, 1): MaterialMount(BuildTool.detector, fixed: true),
        Cell(8, 1): MaterialMount(BuildTool.detector, fixed: true),
      },
      fixtures: const [
        FiberReceiver.collector(Cell(6, 1), [0, 3], part: FiberPart.receiver),
        FiberReceiver(Cell(8, 5), 2, FiberPart.token),
      ],
    ),
    _materialSheet(
      4,
      'Side Step',
      BuildTool.glassBlock,
      source: const Cell(0, 3),
      par: 13,
      objective: 'Shift the beam past the post and light R1 through the plate.',
      strands: const [
        [Cell(0, 3), Cell(2, 3)],
        [Cell(8, 2), Cell(8, 1), Cell(12, 1), Cell(12, 2)],
        [Cell(8, 4), Cell(8, 6), Cell(12, 6), Cell(12, 4)],
        [Cell(10, 3), Cell(11, 3)],
        [Cell(13, 3), Cell(15, 3)],
      ],
      plate: MazePlate(
        origin: const Cell(11, 2),
        side: 3,
        rotates: true,
        sockets: const {},
        fixedPlate: {
          const Cell(1, 0): [(a: 1, b: 3)],
          const Cell(1, 2): [(a: 1, b: 3)],
          const Cell(0, 1): [(a: 0, b: 2)],
          const Cell(2, 1): [(a: 0, b: 2)],
          const Cell(1, 1): junctionPassages[1],
        },
      ),
      posts: {const Cell(8, 3)},
      mounts: {
        const Cell(2, 3): const MaterialMount(BuildTool.laser, fixed: true),
        const Cell(5, 3): const MaterialMount(BuildTool.glassBlock),
        const Cell(8, 2): const MaterialMount(
          BuildTool.detector,
          fixed: true,
          heading: 3,
        ),
        const Cell(8, 4): const MaterialMount(
          BuildTool.detector,
          fixed: true,
          heading: 1,
        ),
      },
      fixtures: const [
        FiberReceiver(Cell(9, 1), 0, FiberPart.clock, clockTarget: 0),
        FiberReceiver(Cell(10, 6), 0, FiberPart.token),
        FiberReceiver(Cell(15, 3), 0, FiberPart.receiver),
      ],
    ),
    _wedgeSheet(),
    _materialSheet(
      6,
      'Listening Screen',
      BuildTool.copperScreen,
      source: const Cell(0, 3),
      par: 11,
      objective: 'Separate the calls and deliver a 1 to R1.',
      strands: const [
        [Cell(0, 3), Cell(3, 3), Cell(3, 5)],
        [Cell(1, 3), Cell(1, 1), Cell(3, 1)],
        [Cell(6, 3), Cell(11, 3)],
        [
          Cell(8, 3),
          Cell(8, 2),
          Cell(5, 2),
          Cell(5, 0),
          Cell(11, 0),
          Cell(11, 3),
        ],
      ],
      junctions: {Cell(8, 3): 0},
      mounts: {
        Cell(5, 2): MaterialMount(BuildTool.copperScreen),
        Cell(5, 4): MaterialMount(BuildTool.copperScreen),
      },
      radios: {
        Cell(3, 1): RadioMount.tx('A', 0),
        Cell(3, 5): RadioMount.tx('A', 1),
        Cell(6, 3): RadioMount.rx('A', 0),
      },
      fixtures: const [
        FiberReceiver(Cell(1, 3), 3, FiberPart.copy),
        FiberReceiver(Cell(3, 4), 1, FiberPart.invert),
        FiberReceiver(Cell(7, 0), 0, FiberPart.invert),
        FiberReceiver(Cell(9, 0), 0, FiberPart.token),
        FiberReceiver.collector(Cell(11, 3), [0, 1], part: FiberPart.receiver),
      ],
    ),
  ],
);

MazeSheet _wedgeSheet() {
  const tool = BuildTool.glassWedge;
  const x = 10;
  return _materialSheet(
    5,
    'Across the Fan',
    tool,
    source: const Cell(0, 3),
    par: 5,
    objective: 'Bend the beam toward a detector and light R1.',
    strands: [
      [const Cell(0, 3), const Cell(2, 3)],
      [Cell(x, 2), Cell(x + 2, 2)],
      [Cell(x, 4), Cell(x, 5), Cell(x + 4, 5), Cell(x + 4, 2), Cell(x + 2, 2)],
    ],
    mounts: {
      const Cell(2, 3): const MaterialMount(BuildTool.laser, fixed: true),
      const Cell(5, 3): MaterialMount(tool),
      Cell(x, 2): const MaterialMount(BuildTool.detector, fixed: true),
      Cell(x, 4): const MaterialMount(
        BuildTool.detector,
        fixed: true,
        heading: 1,
      ),
    },
    fixtures: [
      FiberReceiver.collector(Cell(x + 2, 2), [0, 2], part: FiberPart.receiver),
      FiberReceiver(Cell(x + 2, 5), 0, FiberPart.token),
    ],
  );
}

MazeSheet _materialSheet(
  int slot,
  String title,
  BuildTool tool, {
  required Cell source,
  required int par,
  required String objective,
  required List<List<Cell>> strands,
  required Map<Cell, MaterialMount> mounts,
  required List<FiberReceiver> fixtures,
  Map<Cell, int> junctions = const {},
  Map<Cell, RadioMount> radios = const {},
  MazePlate plate = const MazePlate.field(),
  Set<Cell> posts = const {},
}) {
  final field = MazeSheet._lay(strands, (p) => !plate.contains(p));
  for (final cell in junctions.keys) {
    field.remove(cell);
  }
  final cells = {...field.keys, ...mounts.keys, ...junctions.keys};
  return MazeSheet(
    group: 0,
    slot: slot,
    progressId: 'materials-${tool.name}',
    title: title,
    objective: objective,
    parBeats: par,
    routeGoal: MazeRouteGoal.shortPassage,
    width: cells.map((p) => p.x).reduce(math.max) + 1,
    height: cells.map((p) => p.y).reduce(math.max) + 1,
    source: source,
    initialTool: tool,
    stock: {tool: 1},
    west: plate,
    opticalPosts: posts,
    outside: field,
    materialMounts: mounts,
    fixtures: fixtures,
    junctions: junctions,
    radioMounts: radios,
  );
}
