import 'dart:convert';
import 'dart:math';

typedef Cell = Point<int>;
const headings = [Point(1, 0), Point(0, 1), Point(-1, 0), Point(0, -1)];

enum Gate {
  and,
  or,
  xor;

  int combine(int a, int b) => switch (this) {
    and => a & b,
    or => a | b,
    xor => a ^ b,
  };
}

const gatePorts =
    'Feed the back and side ports. Each holds its first digit until both are ready. The result leaves along the arrow and both ports empty.';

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
  ),
  register(
    'G',
    'Register',
    'Write a digit through the side port. Each bit entering the back reads a copy along the arrow. A write on the same beat happens first. An empty Register stays silent.',
    4,
  ),
  buffer(
    'B',
    'Buffer',
    'The first arrival fills the Buffer. Each later arrival takes its place and sends the previous digit on in the arriving direction.',
    1,
  ),
  toggle(
    'L',
    'Toggle',
    'Feed the back port. The first bit goes straight, the second turns right, then the two exits alternate. Rotate to aim both exits.',
    4,
  ),
  sorter(
    'S',
    'Sorter',
    'Feed the back port. A 0 goes straight and a 1 turns right. Rotate to aim both exits.',
    4,
  ),
  and('D', 'AND', 'AND sends 1 only for two ones.', 4, Gate.and),
  or('O', 'OR', 'OR sends 1 when either or both digits are 1.', 4, Gate.or),
  xor(
    'X',
    'XOR',
    'XOR sends 1 for different digits and 0 for a match.',
    4,
    Gate.xor,
  ),
  relay(
    'Y',
    'Relay',
    'A side 1 opens the Relay and a side 0 closes it. Rear bits pass straight through while open. It starts closed and reads the side first on each beat.',
    4,
  ),
  edgeDetector(
    'E',
    'Edge Detector',
    'Feed the back port. It starts at 0 and sends a 1 only when the digit changes from 0 to 1.',
    4,
  ),
  delay(
    'H',
    'Delay',
    'Each rear arrival waits one extra beat, then continues along the arrow with its remaining reach. The next bit can enter while the previous one leaves.',
    4,
  ),
  coincidence(
    'K',
    'Coincidence Gate',
    'Feed the back and side on the same beat to send a 1. A lone arrival expires at the end of that beat.',
    4,
  ),
  queue(
    'Q',
    'Queue',
    'Feed the back and side ports. The Queue releases one digit per beat, alternating ports from the back first. It waits for the expected port. Each port holds four digits in arrival order and drops arrivals when full.',
    4,
  );

  const Part(this.code, this.label, this.rule, this.orientations, [this.gate]);
  final Gate? gate;
  final String code, label, rule;
  final int orientations;
  Piece get initialPiece => (part: this, direction: 0);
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
  static SheetChallenge read(Map<String, dynamic> data, List<Sink> sinks) {
    int sinkIndex(String label) {
      final index = sinks.indexWhere((sink) => sink.label == label);
      if (index == -1) throw FormatException('Unknown sink $label');
      return index;
    }

    return switch (data['challenge']) {
      {'fillBefore': [final String first, final String second]}
          when first != second =>
        FillBefore(sinkIndex(first), sinkIndex(second)),
      {'fillTogether': [final String first, final String second]}
          when first != second =>
        FillTogether(sinkIndex(first), sinkIndex(second)),
      {'via': final String xy} => RouteThrough(parseCell(xy)),
      {'transmitFrom': final String xy} => TransmitFrom(parseCell(xy)),
      {'maxParts': final int n, 'part': final String code} => PartBudget(
        n,
        Part.decode(code),
      ),
      {'maxParts': final int n} => PartBudget(n),
      {'sink': final String label, 'fromSide': final String side}
          when arrivalSides.contains(side) =>
        DeliverySide(sinkIndex(label), arrivalSides.indexOf(side)),
      {'sink': final String label, 'twoSides': true} => TwoDeliverySides(
        sinkIndex(label),
      ),
      {'sink': final String label, 'minReach': final int n} => SpareReach(
        sinkIndex(label),
        n,
      ),
      {'sink': final String label, 'maxGap': final int n} => DeliveryGap(
        sinkIndex(label),
        n,
        every: true,
      ),
      {'sink': final String label, 'pairGap': final int n} => DeliveryGap(
        sinkIndex(label),
        n,
        every: false,
      ),
      null => PartBudget(data['par']),
      _ => throw const FormatException('Unknown sheet challenge'),
    };
  }
}

const arrivalSides = ['left', 'top', 'right', 'bottom'];

class FillBefore extends SheetChallenge {
  const FillBefore(this.first, this.second);
  final int first, second;
}

class FillTogether extends SheetChallenge {
  const FillTogether(this.first, this.second);
  final int first, second;
}

class RouteThrough extends SheetChallenge {
  const RouteThrough(this.cell);
  final Cell cell;
}

class TransmitFrom extends SheetChallenge {
  const TransmitFrom(this.cell);
  final Cell cell;
}

sealed class DeliveryChallenge extends SheetChallenge {
  const DeliveryChallenge(this.sink);
  final int sink;
}

class DeliverySide extends DeliveryChallenge {
  const DeliverySide(super.sink, this.direction);
  final int direction;
}

class TwoDeliverySides extends DeliveryChallenge {
  const TwoDeliverySides(super.sink);
}

class SpareReach extends DeliveryChallenge {
  const SpareReach(super.sink, this.minimum);
  final int minimum;
}

class DeliveryGap extends DeliveryChallenge {
  const DeliveryGap(super.sink, this.limit, {required this.every});
  final int limit;
  final bool every;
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
      brief = data['brief'] ?? data['goal'],
      sinkRoles = Map<String, String>.from(data['sinkRoles'] ?? {}),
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
    for (var y = 0; y < rows.length; y++) {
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

  final String id, title, group, goal, brief, tip;
  final Map<String, String> sinkRoles;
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
  // Row zero on the ruler reclaims the former control strip. Authored cells
  // keep their coordinates in saved layouts, undo history and sheet goals.
  static const firstRow = -1;
  int get lastRow => rows.length - 1;
  int get height => rows.length + 1;
  String markAt(Cell c) => c.y == firstRow ? '.' : rows[c.y][c.x];
  bool contains(Cell c) =>
      c.x >= 0 && c.x < width && c.y >= firstRow && c.y <= lastRow;
  bool passable(Cell c) => contains(c) && markAt(c) == '.';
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

typedef Delivery = ({int beat, int direction, int reach});

class MachineBeat {
  MachineBeat(
    this.bits,
    this.fills, {
    this._number = 0,
    this.challengeDeliveries = const [],
    this.hasDataToken = false,
    this.routeGoalMet = false,
    this.pickedUpToken = false,
    this.won = false,
    this.refused = const {},
    this.antennaHits = const {},
    this.radioOrigins = const {},
    this.memory = const {},
    this.sideInputs = const {},
    this.delayed = const [],
    this.queues = const {},
  });
  factory MachineBeat.start(MachineLevel level) => MachineBeat([
    for (final s in level.sources)
      (at: s.at, direction: s.direction, value: s.value, life: level.reach),
  ], List.filled(level.sinks.length, 0));
  final List<Bit> bits;
  final List<int> fills;
  // Register, Buffer, Relay and Edge Detector state, Toggle and Queue phases,
  // and the rear input of a binary gate.
  final Map<Cell, int> memory, sideInputs;
  // Delayed bits are ready to leave on the next beat. Queued bits keep
  // their own reach while waiting for the other inlet's turn.
  final List<Bit> delayed;
  final Map<({Cell at, bool side}), List<Bit>> queues;

  String? queueDigits(Cell at, {required bool side}) =>
      queues[(at: at, side: side)]?.map((bit) => bit.value).join();
  String? delayedDigits(Cell at) {
    final digits = delayed
        .where((bit) => bit.at == at)
        .map((bit) => bit.value)
        .join();
    return digits.isEmpty ? null : digits;
  }

  bool get hasActivity =>
      bits.isNotEmpty ||
      delayed.isNotEmpty ||
      queues.keys.any((port) => port.side == memory.containsKey(port.at));
  String get cycleKey => '$bits|$fills|$memory|$sideInputs|$delayed|$queues';
  final Set<Cell> refused, antennaHits;
  final Map<Bit, Set<Cell>> radioOrigins;
  final bool hasDataToken, pickedUpToken, routeGoalMet, won;

  final int _number;
  final List<Delivery> challengeDeliveries;

  int earnedStars(MachineLevel level, {required Layout layout}) {
    if (!won) return 0;
    final challenge = switch (level.challenge) {
      RouteThrough() ||
      TransmitFrom() ||
      FillBefore() ||
      FillTogether() => routeGoalMet,
      DeliverySide(:final direction) => challengeDeliveries.every(
        (delivery) => delivery.direction == direction,
      ),
      TwoDeliverySides() =>
        challengeDeliveries
                .map((delivery) => delivery.direction)
                .toSet()
                .length >=
            2,
      SpareReach(:final minimum) => challengeDeliveries.every(
        (delivery) => delivery.reach >= minimum,
      ),
      DeliveryGap(:final limit, :final every) => _deliveryGapMet(
        limit,
        every: every,
      ),
      PartBudget(:final limit, :final part) =>
        (part == null
                ? layout.length
                : layout.values.where((piece) => piece.part == part).length) <=
            limit,
    };
    return 1 | (hasDataToken ? 2 : 0) | (challenge ? 4 : 0);
  }

  bool _deliveryGapMet(int limit, {required bool every}) {
    final gaps = [
      for (var i = 1; i < challengeDeliveries.length; i++)
        challengeDeliveries[i].beat - challengeDeliveries[i - 1].beat,
    ];
    return every
        ? gaps.isNotEmpty && gaps.every((gap) => gap <= limit)
        : gaps.any((gap) => gap <= limit);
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
    final deliverySink = switch (level.challenge) {
      DeliveryChallenge(:final sink) => sink,
      _ => null,
    };
    final deliveriesThisBeat = <Delivery>[];
    final number = _number + 1;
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

    final memory = {...this.memory}, sideInputs = {...this.sideInputs};
    final delayed = <Bit>[];
    final queues = {
      for (final e in this.queues.entries) e.key: [...e.value],
    };
    final queueCells = {for (final port in queues.keys) port.at};
    final coincidenceBack = <Cell, int>{}, coincidenceSide = <Cell, int>{};
    for (final bit in this.delayed) {
      emit(bit.at, bit.direction, bit.value, bit.life);
    }
    final pairs = <Cell>{};
    final inputReach = <Cell, int>{};
    // Sample writes before any reads on this beat, even when their sources
    // occur in the opposite order in the sheet.
    for (final bit in bits) {
      if (bit.life == 0) continue;
      final at = bit.at + headings[bit.direction];
      final piece = layout[at];
      if (piece != null &&
          (piece.part == Part.register || piece.part == Part.relay) &&
          bit.direction == (piece.direction + 1) % 4) {
        memory[at] = bit.value;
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
            if (sink == deliverySink) {
              deliveriesThisBeat.add((
                beat: number,
                direction: bit.direction,
                reach: life,
              ));
            }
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
        case Part.register:
          if (bit.direction == d && memory.containsKey(at)) {
            emit(at, d, memory[at]!, life);
          }
        case Part.relay:
          if (bit.direction == d && memory[at] == 1) {
            emit(at, d, bit.value, life);
          }
        case Part.edgeDetector:
          if (bit.direction != d) continue;
          if (bit.value == 1 && memory[at] != 1) emit(at, d, 1, life);
          memory[at] = bit.value;
        case Part.delay:
          if (bit.direction == d) {
            delayed.add((at: at, direction: d, value: bit.value, life: life));
          }
        case Part.coincidence:
          if (bit.direction == d) coincidenceBack.putIfAbsent(at, () => life);
          if (bit.direction == (d + 1) % 4) {
            coincidenceSide.putIfAbsent(at, () => life);
          }
        case Part.queue:
          final side = bit.direction == (d + 1) % 4;
          if (!side && bit.direction != d) continue;
          final inlet = queues[(at: at, side: side)] ??= [];
          if (inlet.length < 4) {
            inlet.add((at: at, direction: d, value: bit.value, life: life));
          }
          queueCells.add(at);
        case Part.buffer:
          final previous = memory[at];
          memory[at] = bit.value;
          if (previous != null) emit(at, bit.direction, previous, life);
        case Part.toggle:
        case Part.sorter:
          if (bit.direction != d) continue;
          final sideways = piece.part == Part.sorter
              ? bit.value == 1
              : memory.containsKey(at);
          if (piece.part == Part.toggle) {
            if (sideways) {
              memory.remove(at);
            } else {
              memory[at] = 1;
            }
          }
          emit(at, sideways ? (d + 1) % 4 : d, bit.value, life);
        case Part.and:
        case Part.or:
        case Part.xor:
          final inputs = bit.direction == d
              ? memory
              : bit.direction == (d + 1) % 4
              ? sideInputs
              : null;
          if (inputs == null || inputs.containsKey(at)) continue;
          inputs[at] = bit.value;
          final firstLife = inputReach[at];
          inputReach[at] = life;
          if (memory.containsKey(at) && sideInputs.containsKey(at)) {
            pairs.add(at);
            final result = piece.part.gate!.combine(
              memory[at]!,
              sideInputs[at]!,
            );
            // The completing pulse supplies reach. Simultaneous inputs use
            // the shorter reach regardless of which source was visited first.
            emit(
              at,
              d,
              result,
              firstLife == null ? life : min(firstLife, life),
            );
          }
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
    for (final entry in coincidenceBack.entries) {
      final at = entry.key, sideLife = coincidenceSide[at];
      if (sideLife != null) {
        emit(at, layout[at]!.direction, 1, min(entry.value, sideLife));
      }
    }
    for (final at in queueCells) {
      final port = (at: at, side: memory.containsKey(at));
      final inlet = queues[port];
      if (inlet == null) continue;
      final released = inlet.removeAt(0);
      if (inlet.isEmpty) queues.remove(port);
      emit(at, released.direction, released.value, released.life);
      if (port.side) {
        memory.remove(at);
      } else {
        memory[at] = 1;
      }
    }
    for (final at in pairs) {
      memory.remove(at);
      sideInputs.remove(at);
    }
    return MachineBeat(
      out,
      counts,
      number: number,
      delayed: delayed,
      queues: queues,
      memory: memory,
      sideInputs: sideInputs,
      challengeDeliveries: deliveriesThisBeat.isEmpty
          ? challengeDeliveries
          : List.unmodifiable([...challengeDeliveries, ...deliveriesThisBeat]),
      hasDataToken: collected,
      routeGoalMet:
          routeGoalMet ||
          switch (level.challenge) {
            FillBefore(:final first, :final second) =>
              counts[first] == level.sinks[first].wants.length &&
                  counts[second] < level.sinks[second].wants.length,
            FillTogether(:final first, :final second) =>
              fills[first] < level.sinks[first].wants.length &&
                  fills[second] < level.sinks[second].wants.length &&
                  counts[first] == level.sinks[first].wants.length &&
                  counts[second] == level.sinks[second].wants.length,
            RouteThrough() => routedVia || out.any((b) => b.at == via),
            TransmitFrom(:final cell) => radioOrigins.values.any(
              (origins) => origins.contains(cell),
            ),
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
