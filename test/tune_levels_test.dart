import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/tune_levels.dart' as tuning;

void main() {
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  test('the bounded search finds the unique one-part crossing', () {
    final level = levels.singleWhere((l) => l.id == 'exchange');
    final candidates = tuning.arrangements(level, 1).toList();
    final emptyCells =
        level.rows.join().split('').where((c) => c == '.').length -
        1 +
        level.width; // All of row 0 is open.
    expect(
      candidates,
      hasLength(
        1 + emptyCells * (Part.turn.orientations + Part.mirror.orientations),
      ),
    );
    final wins = candidates.where(
      (layout) => tuning.replay(level, layout).stop == tuning.Stop.won,
    );
    expect(wins.single, tuning.storedRoute(level, 'standard').layout);
  });

  test(
    'a local search includes removing, moving, rotating and adding a receiver',
    () {
      final level = levels.singleWhere((l) => l.id == 'relay-bay');
      final first = const Cell(1, 2), next = const Cell(3, 2);
      final seed = {first: (part: Part.antenna, direction: 0)};
      final layouts = tuning.edits(level, seed).toList();
      for (final layout in layouts) {
        expect(decodeLayout(level, encodeLayout(layout)), layout);
      }
      final keys = layouts.map((l) => jsonEncode(encodeLayout(l))).toSet();
      expect(keys, hasLength(layouts.length));
      for (final layout in <Layout>[
        {},
        {next: seed[first]!},
        {first: (part: Part.antenna, direction: 2)},
        {...seed, next: seed[first]!},
      ]) {
        expect(layouts, contains(equals(layout)));
      }
    },
  );

  test('a closed loop and a spent source have distinct replay outcomes', () {
    final level = levels.singleWhere((l) => l.id == 'behind');
    final loop = decodeLayout(level, {
      '4,2': ['T', 0],
      '6,2': ['T', 1],
      '6,4': ['T', 2],
      '4,4': ['T', 3],
    });
    expect(tuning.replay(level, loop).stop, tuning.Stop.loop);
    expect(tuning.replay(level, {}).stop, tuning.Stop.exhausted);
  });
}
