import 'package:dark_port/machine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final level = MachineLevel.fromJson({
    'id': 'bench',
    'title': 'Bench',
    'group': 'Logic',
    'goal': '',
    'tip': '',
    'rows': ['.....', '.....', '.....', '.....', '....A'],
    'stock': <String, int>{},
    'star': '0,0',
    'par': 1,
    'want': {
      'A': [1],
    },
  });
  const center = Cell(2, 2);
  Bit input(int direction, int value, {int reach = -1}) => (
    at: center - headings[direction],
    direction: direction,
    value: value,
    life: reach,
  );
  MachineBeat feed(
    Part part,
    int direction,
    List<Bit> inputs, [
    MachineBeat? last,
  ]) => MachineBeat(
    inputs,
    [0],
    memory: last?.memory ?? {},
    sideInputs: last?.sideInputs ?? {},
  ).next(level, {center: (part: part, direction: direction)});

  test('Register samples writes before reads, retains copies and accepts a replacement zero', () {
    for (var d = 0; d < 4; d++) {
      final side = (d + 1) % 4;
      MachineBeat clock(List<Bit> bits, [MachineBeat? state]) =>
          feed(Part.register, d, bits, state);
      expect(clock([input(d, 1)]).bits, isEmpty);
      for (final simultaneous in [
        [input(d, 0), input(side, 1)],
        [input(side, 1), input(d, 0)],
      ]) {
        final written = clock(simultaneous);
        expect(written.bits.single.value, 1);
        final read = clock([input(d, 0)], written);
        expect(read.memory[center], 1);
        expect(read.bits.single.direction, d);
        final replaced = clock([input(side, 0)], read);
        expect(replaced.bits, isEmpty);
        expect(clock([input(d, 1)], replaced).bits.single.value, 0);
        expect(clock([input((d + 2) % 4, 0)], replaced).bits, isEmpty);
        expect(written.memory[center], 1);
      }
    }
    expect(MachineBeat.start(level).memory, isEmpty);
  });

  test(
    'Buffer passes the previous value along the arriving direction and reach',
    () {
      final loaded = feed(Part.buffer, 0, [input(2, 1)]);
      expect(loaded.bits, isEmpty);
      final next = feed(Part.buffer, 0, [input(3, 0, reach: 3)], loaded);
      expect(next.bits.single, (at: center, direction: 3, value: 1, life: 2));
      expect(next.memory[center], 0);
      expect(feed(Part.buffer, 0, [input(0, 1)], next).bits.single.value, 0);
      expect(loaded.memory[center], 1);
    },
  );

  test('Toggle counts arrivals and Sorter reads values in all rotations', () {
    for (final part in [Part.toggle, Part.sorter]) {
      for (var d = 0; d < 4; d++) {
        MachineBeat? previous;
        final digits = [1, 1, 0, 0];
        for (var i = 0; i < digits.length; i++) {
          final ignored = feed(part, d, [input((d + 1) % 4, 1)], previous);
          expect(ignored.bits, isEmpty);
          final next = feed(part, d, [input(d, digits[i])], ignored);
          final right = part == Part.toggle ? i.isOdd : digits[i] == 1;
          expect(next.bits.single.direction, right ? (d + 1) % 4 : d);
          expect(next.bits.single.value, digits[i]);
          previous = next;
        }
      }
    }
  });

  for (final (part, table) in [
    (Part.and, [0, 0, 0, 1]),
    (Part.or, [0, 1, 1, 1]),
    (Part.xor, [0, 1, 1, 0]),
  ]) {
    test(
      '${part.label} pairs both ports, waits across beats and clears for the next pair',
      () {
        for (var d = 0; d < 4; d++) {
          final side = (d + 1) % 4;
          for (var i = 0; i < 4; i++) {
            final a = input(d, i >> 1, reach: 5),
                b = input(side, i % 2, reach: 3);
            for (final pair in [
              [a, b],
              [b, a],
            ]) {
              final result = feed(part, d, pair);
              expect(result.bits.single, (
                at: center,
                direction: d,
                value: table[i],
                life: 2,
              ));
              expect(result.memory, isEmpty);
              expect(result.sideInputs, isEmpty);
              final waiting = feed(part, d, [pair.first], result);
              expect(waiting.bits, isEmpty);
              final occupied = feed(part, d, [
                input(pair.first.direction, 1 - pair.first.value),
              ], waiting);
              expect(occupied.bits, isEmpty);
              final miss = feed(part, d, [input((d + 2) % 4, 1)], occupied);
              expect(miss.bits, isEmpty);
              final later = feed(part, d, [pair.last], miss);
              expect(later.bits.single.value, table[i]);
              expect(later.bits.single.life, pair.last.life - 1);
            }
          }
        }
      },
    );
  }

  test('cycle detection distinguishes identical moving bits with different stored inputs or switch phases', () {
    final fresh = MachineBeat([], [0]);
    expect({
      fresh.cycleKey,
      MachineBeat([], [0], memory: {center: 0}).cycleKey,
      MachineBeat([], [0], memory: {center: 1}).cycleKey,
      MachineBeat([], [0], sideInputs: {center: 0}).cycleKey,
    }, hasLength(4));
  });
}
