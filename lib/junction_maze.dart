import 'machine.dart' show Cell, headings;

/// The rails carry a bit around bends. Only the five four-way junctions
/// choose an exit. Coordinates in the plan use the same row numbers as the ruler.
class JunctionMaze {
  static const width = 14, height = 10;
  static const source = Cell(0, 4), archive = Cell(1, 6), dock = Cell(11, 5);
  static const drain = Cell(7, 5), inverter = Cell(6, 1), token = Cell(12, 8);
  static const controls = [Cell(8, 4), Cell(8, 6), Cell(8, 8)];
  static const fixed = [Cell(3, 4), Cell(3, 8)];
  static const _plan = [
    '   ┌──┐       ',
    '   │  └─┐     ',
    '   │    │     ',
    '╶──┼────┼────┐',
    '   │   ╷│  ╷ │',
    ' ╷ │ ┌┐└┼──┘ │',
    ' │ │ ││ │    │',
    ' └─┼─┘└─┼────┘',
    '   │    │     ',
    '   └────┘     ',
  ];
  static const _exits = {
    '╶': [0],
    '╷': [1],
    '─': [0, 2],
    '│': [1, 3],
    '┌': [0, 1],
    '┐': [1, 2],
    '└': [0, 3],
    '┘': [2, 3],
    '┼': [0, 1, 2, 3],
  };
  static final rails = {
    for (final (y, row) in _plan.indexed)
      for (var x = 0; x < row.length; x++)
        if (row[x] != ' ') Cell(x, y + 1): _exits[row[x]]!,
  };

  JunctionMaze(List<int> setup)
    : arrows = {
        for (final cell in fixed) cell: 0,
        for (final (index, cell) in controls.indexed) cell: setup[index],
      };

  final Map<Cell, int> arrows;
  final trail = <Cell>[source];
  Cell get position => trail.last;
  int get beat => trail.length - 1;
  var direction = 0, digit = 1;
  var hasToken = false;
  MazeEnding? ending;

  void step() {
    if (ending != null) return;
    final next = position + headings[direction];
    final enteredFrom = (direction + 2) % 4;
    trail.add(next);
    if (next == source) {
      ending = MazeEnding.backfeed;
    } else if (next == drain) {
      ending = MazeEnding.drain;
    } else if (next == dock) {
      ending = digit == 0 ? MazeEnding.docked : MazeEnding.wrongDock;
    } else if (next == archive) {
      ending = !hasToken
          ? MazeEnding.missingToken
          : digit == 0
          ? MazeEnding.wrongArchive
          : MazeEnding.archived;
    } else if (arrows[next] case final exit?) {
      direction = exit;
      arrows[next] = (exit + 1) % 4;
    } else {
      if (next == token) hasToken = true;
      if (next == inverter) digit = 1 - digit;
      direction = rails[next]!.singleWhere((exit) => exit != enteredFrom);
    }
  }
}

enum MazeEnding {
  docked('Dock B accepted the 0.'),
  archived('Archive A received a 1 with the data token.'),
  wrongDock('Dock B rejected the 1. Route through NOT to change its digit.'),
  missingToken(
    'Archive A received an empty carrier. Collect the token on the outer return.',
  ),
  wrongArchive('The data arrived as a 0. Archive A needs a 1.'),
  drain('The bit went down the waste chute.'),
  backfeed('The bit returned to the source and was lost.');

  const MazeEnding(this.message);
  final String message;
  bool get won => this == docked || this == archived;
}
