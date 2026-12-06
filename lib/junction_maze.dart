import 'machine.dart' show Cell, headings;

typedef FiberLane = ({int a, int b});
typedef FiberMap = Map<Cell, List<FiberLane>>;

enum FiberPart { clock, invert, dock, token, archive }

/// A directional, inline optical receiver. Heading is the direction of travel.
class FiberReceiver {
  const FiberReceiver(this.at, this.heading, this.part);
  final Cell at;
  final int heading;
  final FiberPart part;

  bool accepts(int travel, int bit) =>
      travel == heading &&
      switch (part) {
        FiberPart.token => bit == 1,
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

  int remaining(BuildTool tool) =>
      6 - tiles.keys.where((p) => toolAt(p) == tool).length;
  MazeBuild copy() => MazeBuild()
    ..tiles.addAll(tiles)
    ..readers.addAll(readers);
}

class JunctionMaze {
  static const width = 15, height = 13, side = 7;
  static const origin = Cell(4, 3), source = Cell(0, 1);
  static const fixtures = [
    FiberReceiver(Cell(10, 2), 2, FiberPart.dock),
    FiberReceiver(Cell(11, 11), 2, FiberPart.token),
    FiberReceiver(Cell(12, 8), 1, FiberPart.archive),
  ];
  static final fixedReaders = {for (final part in fixtures) part.at: part};

  // Each polyline is a separate strand. Extending its ends one cell beyond
  // the rim gives the two halves of each physical connector matching ports.
  static final outside = _lay([
    [source, Cell(2, 1), Cell(2, 3), Cell(0, 3), Cell(0, 5), Cell(4, 5)],
    [
      Cell(6, 3),
      Cell(6, 1),
      Cell(3, 1),
      Cell(3, 0),
      Cell(12, 0),
      Cell(12, 2),
      Cell(8, 2),
      Cell(8, 3),
    ],
    [
      Cell(10, 5),
      Cell(13, 5),
      Cell(13, 3),
      Cell(14, 3),
      Cell(14, 11),
      Cell(8, 11),
      Cell(8, 9),
    ],
    [
      Cell(6, 9),
      Cell(6, 12),
      Cell(1, 12),
      Cell(1, 9),
      Cell(3, 9),
      Cell(3, 7),
      Cell(4, 7),
    ],
    [Cell(10, 7), Cell(12, 7), Cell(12, 9)],
  ], (p) => !onPlate(p));
  // The loose ends stay bolted to the plate. The open area between them
  // accepts either type of fiber, including connections between different arms.
  static final FiberMap fixedPlate = {
    ..._lay([
      [Cell(4, 7), Cell(4, 5), Cell(1, 5), Cell(1, 4), Cell(-1, 4)],
      [Cell(2, 7), Cell(2, 3), Cell(3, 3)],
      [Cell(4, -1), Cell(4, 2)],
    ], (p) => _inside(p) && p != const Cell(3, 3) && p != const Cell(4, 2)),
    const Cell(6, 2): [(a: 0, b: 2)],
    const Cell(6, 4): [(a: 0, b: 2)],
    const Cell(2, 0): [(a: 1, b: 3)],
    const Cell(0, 2): [(a: 0, b: 2)],
  };
  static bool _inside(Cell p) =>
      p.x >= 0 && p.x < side && p.y >= 0 && p.y < side;
  static bool onPlate(Cell p) => _inside(p - origin);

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

  static Cell rotate(Cell p) => Cell(side - 1 - p.y, p.x);
  JunctionMaze({MazeBuild? build}) : build = build?.copy() ?? MazeBuild();
  MazeBuild build;
  FiberMap get plate => {...fixedPlate, ...build.tiles};
  FiberReceiver? readerAt(Cell p) => fixedReaders[p] ?? build.readers[p];
  Cell worldCell(Cell p) {
    for (var i = 0; i < turns % 4; i++) {
      p = rotate(p);
    }
    return origin + p;
  }

  Cell localCell(Cell p) {
    p -= origin;
    for (var i = 0; i < (4 - turns % 4) % 4; i++) {
      p = rotate(p);
    }
    return p;
  }

  List<FiberLane>? lanesAt(Cell p) {
    if (!onPlate(p)) return outside[p];
    final local = localCell(p);
    final lanes = build.tiles[local] ?? fixedPlate[local];
    return lanes == null
        ? null
        : [for (final l in lanes) (a: (l.a + turns) % 4, b: (l.b + turns) % 4)];
  }

  bool get canBuild => (beat == 0 && ending == null) || inDock;
  bool canFit(Cell p, BuildTool tool) {
    if (!canBuild) return false;
    final local = localCell(p);
    if (tool == BuildTool.lift) {
      return build.tiles.containsKey(local) || build.readers.containsKey(p);
    }
    if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      return local.x >= 1 &&
          local.x <= 5 &&
          local.y >= 1 &&
          local.y <= 5 &&
          !fixedPlate.containsKey(local) &&
          (build.toolAt(local) == tool || build.remaining(tool) > 0);
    }
    final lane = outside[p]?.singleOrNull;
    return lane != null &&
        lane.a >= 0 &&
        lane.b == (lane.a + 2) % 4 &&
        !fixedReaders.containsKey(p) &&
        (build.readers[p] == null || build.readers[p]!.part == tool.part);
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
      final lane = outside[p]!.single;
      final heading = old == null ? lane.a % 2 : (old.heading + 2) % 4;
      build.readers.removeWhere((_, r) => r.part == part);
      build.readers[p] = FiberReceiver(p, heading, part);
    }
    return true;
  }

  int turns = 0, digit = 1, heading = 0, beat = 0;
  Cell position = source;
  bool token = false, inDock = false;
  MazeEnding? ending;
  int? clockInput;
  Cell? openJoint;
  ({int beat, int turns, bool token, MazeBuild build})? checkpoint;
  final _seen = <(Cell, int, int, int, bool, bool)>{};
  void release() {
    if (inDock) {
      inDock = false;
      _seen.clear();
    }
  }

  void retry() {
    final c = checkpoint;
    if (c == null) return;
    final dock = fixtures.singleWhere((d) => d.part == FiberPart.dock);
    beat = c.beat;
    turns = c.turns;
    token = c.token;
    build = c.build.copy();
    position = dock.at;
    heading = dock.heading;
    digit = 0;
    ending = null;
    openJoint = null;
    clockInput = null;
    inDock = true;
    _seen.clear();
  }

  void step() {
    if (inDock || ending != null) return;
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
          if (clockInput == 1) turns++;
        case FiberPart.invert:
          digit = 1 - digit;
        case FiberPart.token:
          token = true;
        case FiberPart.dock:
          if (checkpoint == null) {
            checkpoint = (
              beat: beat,
              turns: turns,
              token: token,
              build: build.copy(),
            );
            inDock = true;
          }
        case FiberPart.archive:
          ending = checkpoint == null
              ? MazeEnding.locked
              : !token
              ? MazeEnding.missingToken
              : digit == 0
              ? MazeEnding.wrongArchive
              : checkpoint!.token
              ? MazeEnding.escorted
              : MazeEnding.recovered;
      }
    }
    if (exit < 0) {
      ending ??= MazeEnding.openEnd;
      return;
    }
    heading = exit;
    if (!inDock &&
        ending == null &&
        !_seen.add((
          position,
          heading,
          turns % 4,
          digit,
          token,
          checkpoint != null,
        ))) {
      ending = MazeEnding.orbit;
    }
  }
}

enum MazeEnding {
  escorted('Archived. The token travelled through Dock B with the bit.'),
  recovered('Archived. The returning bit recovered the token after Dock B.'),
  locked('Archive A is locked. Deliver a 0 to Dock B first.'),
  missingToken(
    'Archive A received an empty carrier. Collect the token on the outer return.',
  ),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  openEnd('The pulse reached the end of the fiber.'),
  orbit('The pulse is circulating in a closed loop.');

  const MazeEnding(this.message);
  final String message;
  bool get won => this == escorted || this == recovered;
}
