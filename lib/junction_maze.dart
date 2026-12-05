import 'machine.dart' show Cell, headings;

/// A bit follows the passages until it reaches a device or a blind alley.
class JunctionMaze {
  static const width = 14, height = 10;
  static const source = Cell(0, 1), archive = Cell(1, 6), dock = Cell(11, 5);
  static const drain = Cell(7, 5), inverter = Cell(6, 1), token = Cell(12, 8);
  static const controls = [Cell(8, 4), Cell(8, 6), Cell(8, 8)];
  static const mounts = [Cell(2, 8), Cell(3, 9), Cell(9, 6)];
  // Cell interiors are at odd row and column indices. The intervening bands
  // describe both the visible walls and the openings the bit can traverse.
  static const floorPlan = [
    '#############################',
    '#.....#.......#.....#.....#.#',
    '#####.#.#.#.#.#####.#...#.#.#',
    '#.....#.#.#.#.....#.#...#...#',
    '#.#####.#########.#.###.#.###',
    '#...#.................#.#...#',
    '###.#...#########.###.#.###.#',
    '#.#.....................#.#.#',
    '#.###.#.#########.#.#.###.#.#',
    '#.....#.#.....#.#.#.#.#.#...#',
    '#.###.#.#.#####.#.#.#.#.###.#',
    '#.#.#.#.#.#...#.........#.#.#',
    '###.#.#.#.#.#.#...#.#.###.#.#',
    '#...#.#.....#.....#.#.#...#.#',
    '#.###.#.###.#.###.###.###.#.#',
    '#...........#...............#',
    '###.#...#########.###.#.#####',
    '#...#.................#.....#',
    '###.###.#########.#.###.#.#.#',
    '#.....#...........#...#.#.#.#',
    '#############################',
  ];
  static final passages = {
    for (var y = 1; y <= height; y++)
      for (var x = 0; x < width; x++)
        if (floorPlan[2 * y - 1][2 * x + 1] == '.')
          Cell(x, y): [
            for (final (d, step) in headings.indexed)
              if (floorPlan[2 * y - 1 + step.y][2 * x + 1 + step.x] == '.') d,
          ],
  };

  JunctionMaze(List<int> setup)
    : arrows = {
        const Cell(3, 4): 0,
        const Cell(3, 8): 0,
        const Cell(2, 4): 3,
        const Cell(8, 3): 3,
        for (final (index, cell) in controls.indexed) cell: setup[index],
      };

  final Map<Cell, int> arrows;
  final trail = <Cell>[source];
  Cell get position => trail.last;
  int get beat => trail.length - 1;
  var direction = 0, digit = 1;
  var hasToken = false, inDock = false;
  MazeEnding? ending;

  // One snapshot preserves the first leg while the player tests transfers.
  ({int beat, bool token, Map<Cell, int> arrows})? checkpoint;
  ({Cell from, Cell to})? transfer;

  void moveJunction(Cell from, Cell to) {
    if (!inDock || !controls.contains(from) || !mounts.contains(to)) return;
    arrows
      ..clear()
      ..addAll(checkpoint!.arrows);
    arrows[to] = arrows.remove(from)!;
    transfer = (from: from, to: to);
  }

  void retryTransfer() {
    final saved = checkpoint;
    if (saved == null) return;
    trail.removeRange(saved.beat + 1, trail.length);
    arrows
      ..clear()
      ..addAll(saved.arrows);
    digit = 0;
    direction = 1;
    hasToken = saved.token;
    inDock = true;
    transfer = null;
    ending = null;
  }

  /// Release the stored 0 back along the dock spur.
  void release() {
    inDock = false;
  }

  void step() {
    if (ending != null || inDock) return;
    final next = position + headings[direction];
    final enteredFrom = (direction + 2) % 4;
    trail.add(next);
    if (next == source) {
      ending = MazeEnding.backfeed;
    } else if (next == drain) {
      ending = MazeEnding.drain;
    } else if (next == dock) {
      if (checkpoint != null) {
        ending = MazeEnding.returned;
      } else if (digit == 1) {
        ending = MazeEnding.wrongDock;
      } else {
        checkpoint = (
          beat: beat,
          token: hasToken,
          arrows: Map.unmodifiable(arrows),
        );
        direction = enteredFrom;
        inDock = true;
      }
    } else if (next == archive) {
      if (checkpoint == null) {
        ending = MazeEnding.locked;
      } else if (!hasToken) {
        ending = MazeEnding.missingToken;
      } else if (digit == 0) {
        ending = MazeEnding.wrongArchive;
      } else {
        ending = checkpoint!.token ? MazeEnding.escorted : MazeEnding.recovered;
      }
    } else if (arrows[next] case final exit?) {
      direction = exit;
      arrows[next] = (exit + 1) % 4;
    } else {
      if (next == token) hasToken = true;
      if (next == inverter) digit = 1 - digit;
      final exits = passages[next]!;
      if (!exits.contains(direction)) {
        final right = (direction + 1) % 4, left = (direction + 3) % 4;
        if (exits.contains(right)) {
          direction = right;
        } else if (exits.contains(left)) {
          direction = left;
        } else {
          ending = MazeEnding.blindAlley;
        }
      }
    }
  }
}

enum MazeEnding {
  escorted('Archived. The token travelled through Dock B with the bit.'),
  recovered('Archived. The returning bit recovered the token after Dock B.'),
  locked('Archive A is locked. Deliver a 0 to Dock B first.'),
  returned('The return bit doubled back into Dock B. It needs to reach A.'),
  wrongDock('Dock B rejected the 1. Route through NOT to change its digit.'),
  missingToken(
    'Archive A received an empty carrier. Collect the token on the outer return.',
  ),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  blindAlley('The bit is trapped in a blind alley.'),
  drain('The bit went down the waste chute.'),
  backfeed('The bit returned to the source and was lost.');

  const MazeEnding(this.message);
  final String message;
  bool get won => this == escorted || this == recovered;
}
