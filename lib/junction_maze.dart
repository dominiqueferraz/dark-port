import 'maze_grid.dart' show Cell, headings;

typedef FiberLane = ({int a, int b});
typedef FiberMap = Map<Cell, List<FiberLane>>;

enum FiberPart {
  clock('CLK'),
  invert('NOT'),
  dock('B0'),
  token('T1'),
  archive('A1'),
  receiver('R1');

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
        FiberPart.dock => bit == 0,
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
    clock => 'A bit following the arrow turns the plate a quarter turn on 1 and holds it still on 0. Tap the clip to reverse its arrow.',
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
  final tiles = <Cell, List<FiberLane>>{};
  final readers = <Cell, FiberReceiver>{};
  BuildTool? toolAt(Cell local) {
    final lane = tiles[local]?.single;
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
    MazeSheet.switchback,
  ]),
);

class MazeSheet {
  MazeSheet({
    required this.number,
    required this.title,
    required this.guide,
    required this.objective,
    required this.initialTool,
    required this.width,
    required this.height,
    required this.source,
    this.sourceHeading = 0,
    required this.outside,
    required this.fixtures,
    required this.stock,
    required this.sockets,
    required this.origin,
    required this.side,
    this.rotates = false,
    this.fixedPlate = const {},
  }) : assert(side > 0);
  final String number, title, guide, objective;
  final BuildTool initialTool;
  final int width, height, side, sourceHeading;
  final Cell source, origin;
  final bool rotates;
  final FiberMap outside, fixedPlate;
  final Set<Cell> sockets;
  final List<FiberReceiver> fixtures;
  final Map<BuildTool, int> stock;
  late final fixedReaders = {for (final part in fixtures) part.at: part};
  bool onPlate(Cell p) => _inside(p - origin, side);
  late final simpleReceiver = fixtures.any((r) => r.part == FiberPart.receiver);

  static const _firstOrigin = Cell(2, 1), _firstSide = 4;
  static final _firstGaps = {const Cell(0, 2), const Cell(3, 2)};
  static final firstLight = MazeSheet(
    number: '1.1',
    title: 'First light',
    objective: 'Light the receiver.',
    guide: 'The plate stays still. Send the 1 to R1. Choose a straight or elbow and tap an outlined gap to fit it. Tap the fitted piece again to turn it. Lift returns it to the tray. At a crossing the pulse follows the same strand. Play runs your route, Step follows one cell and Rewind lets you edit it.',
    initialTool: BuildTool.straight,
    width: 10,
    height: 7,
    source: const Cell(0, 3),
    origin: _firstOrigin,
    side: _firstSide,
    sockets: _firstGaps,
    stock: const {BuildTool.straight: 2, BuildTool.elbow: 2},
    fixtures: const [FiberReceiver(Cell(7, 3), 0, FiberPart.receiver)],
    outside: _lay(const [
      [Cell(0, 3), Cell(7, 3)],
    ], (p) => !_inside(p - _firstOrigin, _firstSide)),
    fixedPlate: _lay(const [
      [Cell(0, 2), Cell(3, 2)],
      [Cell(0, 2), Cell(0, 0), Cell(3, 0), Cell(3, 2)],
      [Cell(0, 2), Cell(0, 3), Cell(2, 3), Cell(2, 1)],
    ], (p) => !_firstGaps.contains(p)),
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
    guide: 'Trace each strand across both crossings. An elbow at the first gap chooses the passage. If the pulse passes beneath R1, follow it around the far side and turn it back toward the receiver inlet. Step follows one cell at a time.',
    initialTool: BuildTool.elbow,
    width: 10,
    height: 9,
    source: const Cell(0, 4),
    origin: _underpassOrigin,
    side: _underpassSide,
    sockets: _underpassGaps,
    stock: const {BuildTool.elbow: 3},
    fixtures: const [FiberReceiver(Cell(5, 0), 3, FiberPart.receiver)],
    outside: _lay(const [
      [Cell(0, 4), Cell(2, 4)],
      [Cell(5, 2), Cell(5, 0)],
    ], (p) => !_inside(p - _underpassOrigin, _underpassSide)),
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
  );

  static const _origin = Cell(4, 3), _side = 7, _source = Cell(11, 7);
  static final switchback = MazeSheet(
    number: '1.8',
    title: 'Switchback',
    objective: 'Deliver the token to A.',
    guide: 'Build the entire circuit before launch. The source and archive face the right edge. B sits on the top return, T on the left, and the lower return can take a clock. Choose a straight or elbow, tap a marked cell to fit it, and tap again to turn it. At a fixed crossing the pulse stays on its strand. Fit up to two NOT clips and one optional CLK on straight outer fibers. Tap a clip again to reverse it. Lift returns a part to the tray. NOT flips an aligned bit. CLK copies it to the plate and a 1 turns the assembly. Other traffic passes through. B registers the first aligned 0 and lets it travel on. T loads the token on a 1. Reach A with a 1 and the token after B. Rewind to edit your launch build.',
    initialTool: BuildTool.elbow,
    width: 15,
    height: 13,
    source: _source,
    sourceHeading: 2,
    rotates: true,
    origin: _origin,
    side: _side,
    fixedPlate: _switchbackPlate,
    sockets: {
      for (var y = 1; y < _side - 1; y++)
        for (var x = 1; x < _side - 1; x++)
          if (!_switchbackPlate.containsKey(Cell(x, y))) Cell(x, y),
    },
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
  Cell rotate(Cell p) => Cell(sheet.side - 1 - p.y, p.x);
  FiberMap get plate => {...sheet.fixedPlate, ...build.tiles};
  FiberReceiver? readerAt(Cell p) => sheet.fixedReaders[p] ?? build.readers[p];
  Cell worldCell(Cell p) {
    for (var i = 0; i < turns % 4; i++) {
      p = rotate(p);
    }
    return sheet.origin + p;
  }

  Cell localCell(Cell p) {
    p -= sheet.origin;
    for (var i = 0; i < (4 - turns % 4) % 4; i++) {
      p = rotate(p);
    }
    return p;
  }

  BuildTool? fittedToolAt(Cell p) => switch (build.readers[p]?.part) {
    FiberPart.invert => BuildTool.invert,
    FiberPart.clock => BuildTool.clock,
    _ => build.toolAt(localCell(p)),
  };

  List<FiberLane>? lanesAt(Cell p) {
    if (!sheet.onPlate(p)) return sheet.outside[p];
    final local = localCell(p);
    final lanes = build.tiles[local] ?? sheet.fixedPlate[local];
    if (lanes == null || turns % 4 == 0) return lanes;
    int direction(int side) => side < 0 ? side : (side + turns) % 4;
    return [for (final l in lanes) (a: direction(l.a), b: direction(l.b))];
  }

  bool get canBuild => beat == 0 && ending == null;
  bool canFit(Cell p, BuildTool tool) {
    if (!canBuild) return false;
    final local = localCell(p);
    if (tool == BuildTool.lift) {
      return build.tiles.containsKey(local) || build.readers.containsKey(p);
    }
    if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      return sheet.sockets.contains(local) &&
          (build.toolAt(local) == tool || build.remaining(tool) > 0);
    }
    if (!sheet.stock.containsKey(tool)) return false;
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
    final local = localCell(p);
    if (tool == BuildTool.lift) {
      build.tiles.remove(local);
      build.readers.remove(p);
    } else if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      final old = build.tiles[local]?.single;
      final direction = build.toolAt(local) == tool
          ? (old!.a + 1) % 4
          : (4 - turns % 4) % 4;
      build.tiles[local] = [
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

  int turns = 0, digit = 1, beat = 0;
  late int heading = sheet.sourceHeading;
  late Cell position = sheet.source;
  bool token = false;
  MazeEnding? ending;
  int? clockInput;
  Cell? openJoint;
  ({int beat, bool token})? dockReceipt;
  final _seen = <(Cell, int, int, int, bool, bool)>{};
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
          if (sheet.rotates && clockInput == 1) turns++;
        case FiberPart.invert:
          digit = 1 - digit;
        case FiberPart.token:
          token = true;
        case FiberPart.dock:
          dockReceipt ??= (beat: beat, token: token);
        case FiberPart.receiver:
          ending = MazeEnding.lit;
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
    if (exit < 0) {
      ending ??= MazeEnding.openEnd;
      return;
    }
    heading = exit;
    if (ending == null &&
        !_seen.add((
          position,
          heading,
          turns % 4,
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
  locked('Archive A is locked. Dock B has no 0.'),
  missingToken('The bit reached A without the token.'),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  openEnd('The pulse reached the end of the fiber.'),
  orbit('The pulse is circulating in a closed loop.');

  const MazeEnding(this.message);
  final String message;
  bool get won => this == lit || this == escorted || this == recovered;
}
