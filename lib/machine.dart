import 'dart:convert';
import 'dart:math';

typedef Cell = Point<int>;
const headings = [Point(1, 0), Point(0, 1), Point(-1, 0), Point(0, -1)];

enum Part {
  turn(
    'T',
    'Turn',
    'A Turn points its output in one direction and blocks bits arriving head-on.',
    4,
  ),
  copy(
    'C',
    'Copy',
    'A Copy sends a bit straight ahead and another out its arrow. Its front face blocks incoming bits. At the edge, keep the arrow pointed onto the board.',
    4,
  ),
  mirror(
    'M',
    'Mirror',
    'A Mirror reflects bits from either side of its diagonal.',
    2,
  ),
  invert('N', 'NOT', 'NOT swaps 0 and 1.', 1),
  repeater(
    'R',
    'Repeater',
    'The Repeater restores a bit’s full reach. Its symbol has two dots branching from one point.',
    1,
  ),
  antenna(
    'A',
    'Antenna',
    'The corner number shows the antenna’s range in cells, measured in a straight line from centre to centre. When a bit hits the antenna, every other antenna within range receives a copy, even through walls. Each copy leaves at full reach in the direction of the receiver’s arrow.',
    4,
  );

  const Part(this.code, this.label, this.rule, this.orientations);
  final String code, label, rule;
  final int orientations;
  static Part decode(String code) => values.firstWhere((p) => p.code == code);
}

typedef Piece = ({Part part, int direction});
typedef Layout = Map<Cell, Piece>;
typedef Source = ({Cell at, int direction, int value});
typedef Sink = ({Cell at, String label, List<int> wants});
typedef Bit = ({Cell at, int direction, int value, int life});

Cell parseCell(String key) {
  final xy = key.split(',');
  return Point(int.parse(xy[0]), int.parse(xy[1]));
}

sealed class SheetChallenge {
  const SheetChallenge();
  static SheetChallenge read(Map<String, dynamic> data, List<Sink> sinks) =>
      switch (data['challenge']) {
        {'fillBefore': [final String first, final String second]}
            when first != second =>
          FillBefore(
            sinks.indexWhere((s) => s.label == first),
            sinks.indexWhere((s) => s.label == second),
          ),
        {'byBeat': final int n} => FinishByBeat(n),
        {'via': final String xy} => RouteThrough(parseCell(xy)),
        {'maxParts': final int n, 'part': final String code} => PartBudget(
          n,
          Part.decode(code),
        ),
        {'maxParts': final int n} => PartBudget(n),
        null =>
          data['beatLimit'] == null
              ? PartBudget(data['par'])
              : FinishByBeat(data['beatLimit']),
        _ => throw const FormatException('Unknown sheet challenge'),
      };
}

class FinishByBeat extends SheetChallenge {
  const FinishByBeat(this.limit);
  final int limit;
}

class FillBefore extends SheetChallenge {
  FillBefore(this.first, this.second) {
    if (first < 0 || second < 0) {
      throw const FormatException('Unknown sink in fill order');
    }
  }
  final int first, second;
}

class RouteThrough extends SheetChallenge {
  const RouteThrough(this.cell);
  final Cell cell;
}

class PartBudget extends SheetChallenge {
  const PartBudget(this.limit, [this.part]);
  final int limit;
  final Part? part;
}

class MachineLevel {
  MachineLevel.fromJson(Map<String, dynamic> data)
    : id = data['id'],
      title = data['title'],
      group = data['group'],
      goal = data['goal'],
      tip = data['tip'],
      par = data['par'],
      tokenCell = parseCell(data['star']),
      reach = data['reach'] ?? -1,
      range = data['range'] ?? 4,
      rows = List<String>.from(data['rows']),
      stock = {
        for (final e in (data['stock'] as Map<String, dynamic>).entries)
          Part.decode(e.key): e.value as int,
      } {
    final values = data['vals'] as List? ?? [];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final mark = rows[y][x],
            at = Point(x, y),
            direction = '>v<^'.indexOf(mark);
        if (direction >= 0) {
          final value = sources.length < values.length
              ? values[sources.length] as int
              : 1;
          sources.add((at: at, direction: direction, value: value));
        } else if (mark != '.' && mark != '#') {
          sinkIndex[at] = sinks.length;
          sinks.add((
            at: at,
            label: mark,
            wants: List<int>.from(data['want'][mark]),
          ));
        }
      }
    }
    challenge = SheetChallenge.read(data, sinks);
  }

  final String id, title, group, goal, tip;
  final int par, reach, range;
  late final SheetChallenge challenge;
  final Cell tokenCell;
  final List<String> rows;
  final Map<Part, int> stock;
  final sources = <Source>[], sinks = <Sink>[];
  final sinkIndex = <Cell, int>{};
  Iterable<String> get equipment => [
    if (sources.isNotEmpty) 'Source',
    if (sinks.isNotEmpty) 'Sink',
    if (rows.any((row) => row.contains('#'))) 'Wall',
    'Data token',
    for (final part in stock.keys) part.label,
  ];
  ({int cells, String label})? equipmentRating(String name) => switch (name) {
    'Antenna' when stock.containsKey(Part.antenna) => (
      cells: range,
      label: 'Antenna range · {cells} cells',
    ),
    'Source' when reach >= 0 => (
      cells: reach,
      label: 'Bit reach · {cells} cells',
    ),
    'Repeater' when reach >= 0 && stock.containsKey(Part.repeater) => (
      cells: reach,
      label: 'Bit reach · {cells} cells',
    ),
    _ => null,
  };

  int get width => rows.first.length;
  int get height => rows.length;
  bool contains(Cell c) => c.x >= 0 && c.x < width && c.y >= 0 && c.y < height;
  bool passable(Cell c) => contains(c) && rows[c.y][c.x] == '.';
  bool allowsPart(Cell c) => c != tokenCell && passable(c);
  int left(Layout layout, Part part) =>
      (stock[part] ?? 0) - layout.values.where((p) => p.part == part).length;
  static List<MachineLevel> catalog(String json) =>
      (jsonDecode(json) as List).map((d) => MachineLevel.fromJson(d)).toList();
}

extension SheetRegister on List<MachineLevel> {
  List<String> get groups => map((level) => level.group).toSet().toList();

  String sheetNumber(int index) {
    final group = this[index].group;
    final first = indexWhere((level) => level.group == group);
    return '${groups.indexOf(group) + 1}.${index - first + 1}';
  }
}

class MachineBeat {
  MachineBeat(
    this.bits,
    this.fills, {
    this.hasDataToken = false,
    this.routeGoalMet = false,
    this.pickedUpToken = false,
    this.won = false,
    this.refused = const {},
    this.antennaHits = const {},
    this.radioOrigins = const {},
  });
  factory MachineBeat.start(MachineLevel level) => MachineBeat([
    for (final s in level.sources)
      (at: s.at, direction: s.direction, value: s.value, life: level.reach),
  ], List.filled(level.sinks.length, 0));
  final List<Bit> bits;
  final List<int> fills;
  final Set<Cell> refused, antennaHits;
  final Map<Bit, Set<Cell>> radioOrigins;
  final bool hasDataToken, pickedUpToken, routeGoalMet, won;

  int earnedStars(
    MachineLevel level, {
    required Layout layout,
    required int beat,
  }) {
    if (!won) return 0;
    final challenge = switch (level.challenge) {
      FinishByBeat(:final limit) => beat <= limit,
      RouteThrough() || FillBefore() => routeGoalMet,
      PartBudget(:final limit, :final part) =>
        (part == null
                ? layout.length
                : layout.values.where((piece) => piece.part == part).length) <=
            limit,
    };
    return 1 | (hasDataToken ? 2 : 0) | (challenge ? 4 : 0);
  }

  MachineBeat next(MachineLevel level, Layout layout) {
    final out = <Bit>[], counts = [...fills], refusals = <Cell>{};
    final antennaHits = <Cell>{};
    final radioOrigins = <Bit, Set<Cell>>{};
    final seen = <(Cell, int, int)>{};
    final via = switch (level.challenge) {
      RouteThrough(:final cell) => cell,
      _ => null,
    };
    var collected = hasDataToken, routedVia = false;
    void emit(
      Cell position,
      int heading,
      int value,
      int remaining, {
      Cell? transmitter,
    }) {
      final key = (position, heading, value);
      final bit = (
        at: position,
        direction: heading,
        value: value,
        life: remaining,
      );
      if (!seen.contains(key)) {
        if (out.length >= 80) return;
        seen.add(key);
        out.add(bit);
      }
      if (transmitter != null) {
        (radioOrigins[bit] ??= {}).add(transmitter);
      }
    }

    for (final bit in bits) {
      final at = bit.at + headings[bit.direction];
      if (bit.life == 0 || !level.contains(at)) continue;
      if (at == level.tokenCell) collected = true;
      if (at == via) routedVia = true;
      final life = bit.life < 0 ? -1 : bit.life - 1;
      final sink = level.sinkIndex[at];
      if (sink != null) {
        final wants = level.sinks[sink].wants;
        if (counts[sink] < wants.length) {
          if (wants[counts[sink]] == bit.value) {
            counts[sink]++;
          } else {
            refusals.add(at);
          }
        }
        continue;
      }
      if (!level.passable(at)) continue;
      final piece = layout[at];
      if (piece == null) {
        emit(at, bit.direction, bit.value, life);
        continue;
      }
      final d = piece.direction;
      switch (piece.part) {
        case Part.turn:
        case Part.copy:
          if (d == (bit.direction + 2) % 4) continue;
          if (piece.part == Part.copy) emit(at, bit.direction, bit.value, life);
          emit(at, d, bit.value, life);
        case Part.mirror:
          emit(
            at,
            (d == 0 ? 3 - bit.direction : 5 - bit.direction) % 4,
            bit.value,
            life,
          );
        case Part.invert:
          emit(at, bit.direction, 1 - bit.value, life);
        case Part.repeater:
          emit(at, bit.direction, bit.value, level.reach);
        case Part.antenna:
          antennaHits.add(at);
          for (final entry in layout.entries) {
            if (entry.value.part == Part.antenna &&
                entry.key != at &&
                entry.key.distanceTo(at) <= level.range) {
              emit(
                entry.key,
                entry.value.direction,
                bit.value,
                level.reach,
                transmitter: at,
              );
            }
          }
      }
    }
    return MachineBeat(
      out,
      counts,
      hasDataToken: collected,
      routeGoalMet:
          routeGoalMet ||
          switch (level.challenge) {
            FillBefore(:final first, :final second) =>
              counts[first] == level.sinks[first].wants.length &&
                  counts[second] < level.sinks[second].wants.length,
            RouteThrough() => routedVia || out.any((b) => b.at == via),
            _ => false,
          },
      pickedUpToken: collected && !hasDataToken,
      refused: refusals,
      antennaHits: antennaHits,
      radioOrigins: radioOrigins,
      won: level.sinks.indexed.every((s) => counts[s.$1] == s.$2.wants.length),
    );
  }
}

/// First incoming direction at each visited cell, used to aim newly placed parts.
Map<Cell, int> traceMachine(MachineLevel level, Layout parts) {
  final trace = <Cell, int>{};
  var state = MachineBeat.start(level);
  for (var i = 0; i < 160 && state.bits.isNotEmpty && !state.won; i++) {
    for (final bit in state.bits) {
      final cell = bit.at + headings[bit.direction];
      if (bit.life != 0 && level.contains(cell)) {
        trace.putIfAbsent(cell, () => bit.direction);
      }
    }
    state = state.next(level, parts);
  }
  return trace;
}

Layout decodeLayout(MachineLevel level, Map<String, dynamic> data) {
  final layout = <Cell, Piece>{};
  for (final item in data.entries) {
    final cell = parseCell(item.key), pair = item.value as List;
    final part = Part.decode(pair[0]), d = pair[1] as int;
    if (!level.allowsPart(cell) ||
        level.left(layout, part) <= 0 ||
        d < 0 ||
        d >= part.orientations) {
      throw const FormatException('Invalid machine layout');
    }
    layout[cell] = (part: part, direction: d);
  }
  return layout;
}

Map<String, Object> encodeLayout(Layout layout) => {
  for (final e in layout.entries)
    '${e.key.x},${e.key.y}': [e.value.part.code, e.value.direction],
};
