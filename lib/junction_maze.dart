import 'maze_grid.dart' show Cell, headings;

part 'puzzle_set.dart';

typedef FiberLane = ({int a, int b});
typedef FiberMap = Map<Cell, List<FiberLane>>;
typedef PlateSocket = ({int plate, Cell local});

enum FiberPart {
  clock('CLK'),
  invert('NOT'),
  dock('B0'),
  token('T1'),
  archive('A1'),
  receiver('R1'),
  zeroReceiver('R0');

  const FiberPart(this.label);
  final String label;
}

/// A directional, inline optical receiver. Heading is the direction of travel.
class FiberReceiver {
  const FiberReceiver(this.at, this.heading, this.part);
  final Cell at;
  final int heading;
  final FiberPart part;

  bool accepts(int travel, int bit) =>
      travel == heading &&
      switch (part) {
        FiberPart.token || FiberPart.receiver => bit == 1,
        FiberPart.dock || FiberPart.zeroReceiver => bit == 0,
        _ => true,
      };
}

enum BuildTool {
  straight('Straight'),
  elbow('Elbow'),
  clock('CLK'),
  invert('NOT'),
  lift('Lift');

  const BuildTool(this.label);
  final String label;
  String get rule => switch (this) {
    straight => 'Joins opposite fiber ends. Tap the fitted piece to turn it.',
    elbow => 'Joins adjacent fiber ends through a quarter turn. Tap the fitted piece to turn it.',
    clock => 'A bit following the arrow turns its plate 90° clockwise on 1 and holds it still on 0. Select CLK to see open clock sites. Tap a clock you installed to reverse its arrow.',
    invert => 'Flips 0 to 1 or 1 to 0 when the bit follows the arrow. Tap the clip to reverse its arrow.',
    lift => 'Tap a fitted piece or clip to return it to the tray.',
  };

  FiberPart? get part => switch (this) {
    clock => FiberPart.clock,
    invert => FiberPart.invert,
    _ => null,
  };
}

class MazeBuild {
  final tiles = <PlateSocket, List<FiberLane>>{};
  final readers = <Cell, FiberReceiver>{};
  BuildTool? toolAt(PlateSocket? cell) {
    final lane = tiles[cell]?.single;
    if (lane == null) return null;
    return (lane.a + 2) % 4 == lane.b ? BuildTool.straight : BuildTool.elbow;
  }

  final MazeSheet sheet;
  MazeBuild(this.sheet);

  int remaining(BuildTool tool) {
    final stock = sheet.stock[tool] ?? 0;
    if (tool.part case final part?) {
      return stock - readers.values.where((r) => r.part == part).length;
    }
    return stock - tiles.keys.where((p) => toolAt(p) == tool).length;
  }

  MazeBuild copy() => MazeBuild(sheet)
    ..tiles.addAll(tiles)
    ..readers.addAll(readers);
}

final puzzleSet = (
  number: 1,
  title: 'Puzzle Set',
  sheets: List<MazeSheet>.unmodifiable([
    MazeSheet.firstLight,
    MazeSheet.underpass,
    ..._openingLessons,
    MazeSheet.switchback,
    ..._returnLessons,
  ]),
);

class MazePlate {
  const MazePlate({
    required this.origin,
    required this.side,
    required this.fixedPlate,
    required this.sockets,
    this.rotates = false,
  }) : assert(side > 0);
  final Cell origin;
  final int side;
  final bool rotates;
  final FiberMap fixedPlate;
  final Set<Cell> sockets;
  bool contains(Cell p) => MazeSheet._inside(p - origin, side);
  Cell rotate(Cell p) => Cell(side - 1 - p.y, p.x);
}

class MazeSheet {
  MazeSheet({
    required this.number,
    required this.title,
    required this.objective,
    required this.initialTool,
    required this.width,
    required this.height,
    required this.source,
    this.sourceHeading = 0,
    required this.outside,
    required this.fixtures,
    required this.stock,
    required this.west,
    this.east,
    this.clockSites,
  });
  final String number, title, objective;
  final BuildTool initialTool;
  final int width, height, sourceHeading;
  final Cell source;
  final FiberMap outside;
  final MazePlate west;
  Cell get origin => west.origin;
  int get side => west.side;
  bool get rotates => west.rotates;
  FiberMap get fixedPlate => west.fixedPlate;
  Set<Cell> get sockets => west.sockets;
  final List<FiberReceiver> fixtures;
  final Map<BuildTool, int> stock;
  late final fixedReaders = {for (final part in fixtures) part.at: part};
  final MazePlate? east;
  // When specified, only these outer cells accept CLK. The value indexes plates.
  final Map<Cell, int>? clockSites;
  late final plates = [west, ?east];
  int plateIndex(Cell p) => plates.indexWhere((plate) => plate.contains(p));
  PlateSocket? socketAt(Cell p) {
    final i = plateIndex(p);
    if (i < 0) return null;
    final local = p - plates[i].origin;
    return plates[i].sockets.contains(local) ? (plate: i, local: local) : null;
  }

  bool onPlate(Cell p) => plateIndex(p) >= 0;
  bool has(FiberPart part) => fixtures.any((r) => r.part == part);
  late final simpleReceiver =
      has(FiberPart.receiver) || has(FiberPart.zeroReceiver);

  static const _firstOrigin = Cell(2, 1), _firstSide = 4;
  static final _firstGaps = {const Cell(0, 2), const Cell(3, 2)};
  static final firstLight = MazeSheet(
    number: '1.1',
    title: 'First light',
    objective: 'Light the receiver.',
    initialTool: BuildTool.straight,
    width: 10,
    height: 7,
    source: const Cell(0, 3),
    stock: const {BuildTool.straight: 2, BuildTool.elbow: 2},
    fixtures: const [FiberReceiver(Cell(7, 3), 0, FiberPart.receiver)],
    outside: _lay(const [
      [Cell(0, 3), Cell(7, 3)],
    ], (p) => !_inside(p - _firstOrigin, _firstSide)),
    west: MazePlate(
      origin: _firstOrigin,
      side: _firstSide,
      sockets: _firstGaps,
      fixedPlate: _lay(const [
        [Cell(0, 2), Cell(3, 2)],
        [Cell(0, 2), Cell(0, 0), Cell(3, 0), Cell(3, 2)],
        [Cell(0, 2), Cell(0, 3), Cell(2, 3), Cell(2, 1)],
      ], (p) => !_firstGaps.contains(p)),
    ),
  );

  static const _underpassOrigin = Cell(2, 2), _underpassSide = 5;
  static final _underpassGaps = {
    const Cell(0, 2),
    const Cell(3, 1),
    const Cell(4, 1),
  };
  static final underpass = MazeSheet(
    number: '1.2',
    title: 'Underpass',
    objective: 'Light the receiver.',
    initialTool: BuildTool.elbow,
    width: 10,
    height: 9,
    source: const Cell(0, 4),
    stock: const {BuildTool.elbow: 3},
    fixtures: const [FiberReceiver(Cell(5, 0), 3, FiberPart.receiver)],
    outside: _lay(const [
      [Cell(0, 4), Cell(2, 4)],
      [Cell(5, 2), Cell(5, 0)],
    ], (p) => !_inside(p - _underpassOrigin, _underpassSide)),
    west: MazePlate(
      origin: _underpassOrigin,
      side: _underpassSide,
      sockets: _underpassGaps,
      fixedPlate: _lay(const [
        // The winding passage runs underneath the direct strand at both bridges.
        [
          Cell(0, 2),
          Cell(0, 4),
          Cell(1, 4),
          Cell(1, 0),
          Cell(2, 0),
          Cell(2, 3),
          Cell(4, 3),
          Cell(4, 1),
          Cell(3, 1),
        ],
        [Cell(0, 2), Cell(0, 1), Cell(3, 1)],
        [Cell(3, 1), Cell(3, -2)],
      ], (p) => _inside(p, _underpassSide) && !_underpassGaps.contains(p)),
    ),
  );

  static const _origin = Cell(4, 3), _side = 7, _source = Cell(11, 7);
  static final switchback = MazeSheet(
    number: '1.8',
    title: 'Switchback',
    objective: 'Deliver the token to A.',
    initialTool: BuildTool.elbow,
    width: 15,
    height: 13,
    source: _source,
    sourceHeading: 2,
    west: MazePlate(
      rotates: true,
      origin: _origin,
      side: _side,
      fixedPlate: _switchbackPlate,
      sockets: {
        for (var y = 1; y < _side - 1; y++)
          for (var x = 1; x < _side - 1; x++)
            if (!_switchbackPlate.containsKey(Cell(x, y))) Cell(x, y),
      },
    ),
    stock: const {
      BuildTool.straight: 6,
      BuildTool.elbow: 7,
      BuildTool.clock: 1,
      BuildTool.invert: 2,
    },
    fixtures: const [
      FiberReceiver(Cell(7, 1), 2, FiberPart.dock),
      FiberReceiver(Cell(2, 6), 3, FiberPart.token),
      FiberReceiver(Cell(11, 5), 0, FiberPart.archive),
    ],
    outside: _switchbackOutside,
  );

  // Each polyline is a separate strand. Extending its ends one cell beyond
  // the rim gives the two halves of each physical connector matching ports.
  static final _switchbackOutside = _lay([
    [_source, Cell(10, 7)],
    [Cell(8, 3), Cell(8, 1), Cell(6, 1), Cell(6, 3)],
    [Cell(4, 7), Cell(2, 7), Cell(2, 5), Cell(4, 5)],
    [Cell(6, 9), Cell(6, 10), Cell(8, 10), Cell(8, 9)],
    [Cell(10, 5), Cell(11, 5)],
  ], (p) => !_inside(p - _origin, _side));
  // The loose ends stay bolted to the plate. The open area between them
  // accepts either type of fiber, including connections between different arms.
  static final FiberMap _switchbackPlate = {
    ..._lay([
      [Cell(2, 7), Cell(2, 5), Cell(1, 5), Cell(1, 4), Cell(-1, 4)],
    ], (p) => _inside(p, _side)),
    for (final p in [const Cell(6, 2), const Cell(6, 4), const Cell(0, 2)])
      p: [(a: 0, b: 2)],
    for (final p in [const Cell(2, 0), const Cell(4, 0), const Cell(4, 6)])
      p: [(a: 1, b: 3)],
    for (final p in [const Cell(2, 2), const Cell(4, 2)])
      p: [(a: 0, b: 2), (a: 1, b: 3)],
  };
  static bool _inside(Cell p, int side) =>
      p.x >= 0 && p.x < side && p.y >= 0 && p.y < side;

  static FiberMap _lay(List<List<Cell>> strands, bool Function(Cell) include) {
    final result = <Cell, List<FiberLane>>{};
    for (final corners in strands) {
      final path = [corners.first];
      for (final corner in corners.skip(1)) {
        final delta = corner - path.last;
        assert((delta.x == 0) != (delta.y == 0));
        final step = Cell(delta.x.sign, delta.y.sign);
        while (path.last != corner) {
          path.add(path.last + step);
        }
      }
      for (final (i, p) in path.indexed) {
        if (!include(p)) continue;
        final a = i == 0 ? -1 : headings.indexOf(path[i - 1] - p);
        final b = i == path.length - 1 ? -1 : headings.indexOf(path[i + 1] - p);
        (result[p] ??= []).add((a: a, b: b));
      }
    }
    return result;
  }
}

class JunctionMaze {
  JunctionMaze({MazeSheet? sheet})
    : build = MazeBuild(sheet ?? MazeSheet.switchback);
  JunctionMaze.fromBuild(MazeBuild launch) : build = launch.copy();
  final MazeBuild build;
  MazeSheet get sheet => build.sheet;
  late final rotations = List.filled(sheet.plates.length, 0);
  int get turns => rotations.first;
  set turns(int value) => rotations[0] = value;
  FiberMap get plate => {
    ...sheet.fixedPlate,
    for (final e in build.tiles.entries)
      if (e.key.plate == 0) e.key.local: e.value,
  };
  FiberReceiver? readerAt(Cell p) => sheet.fixedReaders[p] ?? build.readers[p];
  Cell worldCell(Cell p, [int index = 0]) {
    final plate = sheet.plates[index];
    for (var i = 0; i < rotations[index] % 4; i++) {
      p = plate.rotate(p);
    }
    return plate.origin + p;
  }

  Cell localCell(Cell p, [int index = 0]) {
    final plate = sheet.plates[index];
    p -= plate.origin;
    for (var i = 0; i < (4 - rotations[index] % 4) % 4; i++) {
      p = plate.rotate(p);
    }
    return p;
  }

  BuildTool? fittedToolAt(Cell p) => switch (build.readers[p]?.part) {
    FiberPart.invert => BuildTool.invert,
    FiberPart.clock => BuildTool.clock,
    _ => build.toolAt(sheet.socketAt(p)),
  };

  List<FiberLane>? lanesAt(Cell p) {
    final index = sheet.plateIndex(p);
    if (index < 0) return sheet.outside[p];
    final plate = sheet.plates[index];
    final local = localCell(p, index), turns = rotations[index];
    final lanes =
        build.tiles[(plate: index, local: local)] ?? plate.fixedPlate[local];
    if (lanes == null || turns % 4 == 0) return lanes;
    int direction(int side) => side < 0 ? side : (side + turns) % 4;
    return [for (final l in lanes) (a: direction(l.a), b: direction(l.b))];
  }

  bool get canBuild => beat == 0 && ending == null;
  bool canFit(Cell p, BuildTool tool) {
    if (!canBuild) return false;
    if (tool == BuildTool.lift) {
      return fittedToolAt(p) != null;
    }
    if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      final socket = sheet.socketAt(p);
      return socket != null &&
          (build.toolAt(socket) == tool || build.remaining(tool) > 0);
    }
    if (p == sheet.source || !sheet.stock.containsKey(tool)) return false;
    if (tool == BuildTool.clock &&
        sheet.clockSites != null &&
        !sheet.clockSites!.containsKey(p)) {
      return false;
    }
    final lane = sheet.outside[p]?.singleOrNull;
    return lane != null &&
        lane.a >= 0 &&
        lane.b == (lane.a + 2) % 4 &&
        !sheet.fixedReaders.containsKey(p) &&
        (build.readers[p]?.part == tool.part ||
            (build.readers[p] == null && build.remaining(tool) > 0));
  }

  bool fit(Cell p, BuildTool tool) {
    if (!canFit(p, tool)) return false;
    final socket = sheet.socketAt(p);
    if (tool == BuildTool.lift) {
      build.tiles.remove(socket);
      build.readers.remove(p);
    } else if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      final old = build.tiles[socket]?.single;
      final direction = build.toolAt(socket) == tool ? (old!.a + 1) % 4 : 0;
      build.tiles[socket!] = [
        (
          a: direction,
          b: (direction + (tool == BuildTool.straight ? 2 : 1)) % 4,
        ),
      ];
    } else {
      final part = tool.part!, old = build.readers[p];
      final lane = sheet.outside[p]!.single;
      final heading = old == null ? lane.a % 2 : (old.heading + 2) % 4;
      build.readers[p] = FiberReceiver(p, heading, part);
    }
    return true;
  }

  int digit = 1, beat = 0;
  int get clockTarget => sheet.clockSites?[position] ?? 0;
  late int heading = sheet.sourceHeading;
  late Cell position = sheet.source;
  bool token = false;
  MazeEnding? ending;
  int? clockInput;
  Cell? openJoint;
  ({int beat, bool token})? dockReceipt;
  final _seen = <(Cell, int, int, int, int, bool, bool)>{};
  void step() {
    if (ending != null) return;
    clockInput = null;
    final next = position + headings[heading];
    final entry = (heading + 2) % 4;
    final lanes = lanesAt(next);
    final lane = lanes?.where((l) => l.a == entry || l.b == entry).firstOrNull;
    if (lane == null) {
      openJoint = next;
      ending = MazeEnding.openEnd;
      return;
    }
    position = next;
    beat++;
    final exit = lane.a == entry ? lane.b : lane.a;
    final device = readerAt(next);
    if (device != null && device.accepts(heading, digit)) {
      switch (device.part) {
        case FiberPart.clock:
          clockInput = digit;
          if (sheet.plates[clockTarget].rotates && clockInput == 1) {
            rotations[clockTarget]++;
          }
        case FiberPart.invert:
          digit = 1 - digit;
        case FiberPart.token:
          token = true;
        case FiberPart.dock:
          dockReceipt ??= (beat: beat, token: token);
        case FiberPart.receiver:
        case FiberPart.zeroReceiver:
          ending = sheet.has(FiberPart.dock) && dockReceipt == null
              ? MazeEnding.missingReceipt
              : MazeEnding.lit;
        case FiberPart.archive:
          ending = dockReceipt == null
              ? MazeEnding.locked
              : !token
              ? MazeEnding.missingToken
              : digit == 0
              ? MazeEnding.wrongArchive
              : dockReceipt!.token
              ? MazeEnding.escorted
              : MazeEnding.recovered;
      }
    }
    if (device != null &&
        device.heading == heading &&
        (device.part == FiberPart.receiver ||
            device.part == FiberPart.zeroReceiver) &&
        !device.accepts(heading, digit)) {
      ending = MazeEnding.wrongReceiver;
    }
    if (exit < 0) {
      ending ??= MazeEnding.openEnd;
      return;
    }
    heading = exit;
    if (ending == null &&
        !_seen.add((
          position,
          heading,
          rotations.first % 4,
          rotations.last % 4,
          digit,
          token,
          dockReceipt != null,
        ))) {
      ending = MazeEnding.orbit;
    }
  }
}

enum MazeEnding {
  lit('The receiver lit up.'),
  escorted('Archived. The token travelled through Dock B with the bit.'),
  recovered('Archived. The returning bit recovered the token after Dock B.'),
  wrongReceiver('The bit reached the receiver with the wrong digit.'),
  missingReceipt('Dock B needs a 0 before delivery.'),
  locked('Archive A is locked. Dock B has no 0.'),
  missingToken('The bit reached A without the token.'),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  openEnd('The pulse reached the end of the fiber.'),
  orbit('The pulse is circulating in a closed loop.');

  const MazeEnding(this.message);
  final String message;
  bool get won => this == lit || this == escorted || this == recovered;
}
