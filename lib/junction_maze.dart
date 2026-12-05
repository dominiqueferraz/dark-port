import 'machine.dart' show Cell, headings;

typedef FiberLane = ({int a, int b});
typedef FiberMap = Map<Cell, List<FiberLane>>;

enum FiberPart { clock, invert, dock, token, archive }

/// A directional, inline optical receiver. Heading is the direction of travel.
class FiberReceiver {
  const FiberReceiver(this.at, this.heading, this.part, [this.socket]);
  final Cell at;
  final int heading;
  final FiberPart part;
  final String? socket;

  bool accepts(int travel, int bit) =>
      travel == heading &&
      switch (part) {
        FiberPart.token => bit == 1,
        FiberPart.dock => bit == 0,
        _ => true,
      };
}

class JunctionMaze {
  static const width = 15, height = 13, side = 7;
  static const origin = Cell(4, 3), source = Cell(0, 1);
  static const sockets = ['X', 'Y', 'Z'];
  static const devices = [
    FiberReceiver(Cell(5, 1), 2, FiberPart.clock, 'Z'),
    FiberReceiver(Cell(8, 0), 2, FiberPart.invert),
    FiberReceiver(Cell(10, 2), 2, FiberPart.dock),
    FiberReceiver(Cell(12, 5), 0, FiberPart.clock, 'Y'),
    FiberReceiver(Cell(14, 8), 3, FiberPart.invert),
    FiberReceiver(Cell(11, 11), 2, FiberPart.token),
    FiberReceiver(Cell(4, 12), 2, FiberPart.clock, 'X'),
    FiberReceiver(Cell(1, 11), 3, FiberPart.invert),
    FiberReceiver(Cell(12, 8), 1, FiberPart.archive),
  ];
  static final receivers = {for (final part in devices) part.at: part};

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
  static final plate = _lay([
    [Cell(7, 2), Cell(5, 2), Cell(5, 4), Cell(7, 4)],
    [Cell(4, 7), Cell(4, 5), Cell(1, 5), Cell(1, 4), Cell(-1, 4)],
    [Cell(2, 7), Cell(2, 3), Cell(4, 3), Cell(4, -1)],
    [Cell(2, -1), Cell(2, 1), Cell(1, 1), Cell(1, 2), Cell(-1, 2)],
  ], _inside);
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
  static final orientations = List.generate(4, (turns) {
    final layout = <Cell, List<FiberLane>>{...outside};
    for (final e in plate.entries) {
      var p = e.key;
      for (var i = 0; i < turns; i++) {
        p = rotate(p);
      }
      layout[p + origin] = [
        for (final l in e.value) (a: (l.a + turns) % 4, b: (l.b + turns) % 4),
      ];
    }
    return layout;
  });

  JunctionMaze({this.socket = 'Y'});
  String socket;
  int turns = 0, digit = 1, heading = 0, beat = 0;
  Cell position = source;
  bool token = false, inDock = false;
  MazeEnding? ending;
  int? clockInput;
  ({int beat, int turns, bool token, String socket})? checkpoint;
  final _seen = <(Cell, int, int, int, bool, bool)>{};
  bool get canPatch => beat == 0 || inDock;
  void patch(String name) {
    if (canPatch && sockets.contains(name)) socket = name;
  }

  void release() {
    if (inDock) {
      inDock = false;
      _seen.clear();
    }
  }

  void retry() {
    final c = checkpoint;
    if (c == null) return;
    final dock = devices.singleWhere((d) => d.part == FiberPart.dock);
    beat = c.beat;
    turns = c.turns;
    token = c.token;
    socket = c.socket;
    position = dock.at;
    heading = dock.heading;
    digit = 0;
    ending = null;
    clockInput = null;
    inDock = true;
    _seen.clear();
  }

  void step() {
    if (inDock || ending != null) return;
    clockInput = null;
    final next = position + headings[heading];
    final entry = (heading + 2) % 4;
    final lanes = orientations[turns % 4][next];
    final lane = lanes?.where((l) => l.a == entry || l.b == entry).firstOrNull;
    if (lane == null) {
      ending = MazeEnding.openEnd;
      return;
    }
    position = next;
    beat++;
    final exit = lane.a == entry ? lane.b : lane.a;
    final device = receivers[next];
    if (device != null && device.accepts(heading, digit)) {
      switch (device.part) {
        case FiberPart.clock:
          if (device.socket == socket) {
            clockInput = digit;
            if (clockInput == 1) turns++;
          }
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
              socket: socket,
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
