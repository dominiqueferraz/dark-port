import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';
import 'package:dark_port/machine_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  final references = jsonDecode(
    File('test/fixtures/prototype-replays.json').readAsStringSync(),
  ) as List;
  test(
    'every registered sheet has a par and star replay in the original order',
    () {
      expect(levels.map((l) => l.id), [
        'bend',
        'behind',
        'inline',
        'both',
        'narrow',
        'faces',
        'again',
        'mloop',
        'around',
        'opposite',
        'alternate',
        'reach',
        'sustain',
        'over',
        'broadcast',
        'mix',
      ]);
      expect(references.map((r) => (r['id'], r['reference'])), [
        for (final l in levels)
          for (final name in ['ref', 'starRef']) (l.id, name),
      ]);
    },
  );
  for (final r in references) {
    test('${r['id']} ${r['reference']} matches every prototype beat', () {
      final l = levels.firstWhere((l) => l.id == r['id']);
      final layout = decodeLayout(l, r['parts']);
      var beat = MachineBeat.start(l);
      for (final expected in r['beats']) {
        expect(beat.won, isFalse);
        beat = beat.next(l, layout);
        expect([
          beat.bits
              .map(
                (b) =>
                    '${b.at.x},${b.at.y},${b.direction},${b.value},${b.life}',
              )
              .join('|'),
          beat.fills.join(','),
          beat.star,
          beat.won,
        ], expected);
      }
      expect(beat.won, isTrue);
      if (r['reference'] == 'ref') {
        expect(layout.length, l.par);
      } else {
        expect(beat.star, isTrue);
      }
    });
  }
  test('an empty layout never clears a prototype sheet', () {
    for (final l in levels) {
      var beat = MachineBeat.start(l);
      for (var i = 0; i < 160 && beat.bits.isNotEmpty; i++) {
        beat = beat.next(l, {});
        expect(beat.won, isFalse, reason: l.id);
      }
    }
  });
  test('queued saves restore the last layout, stars and pace', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/machine-v1.json');
    final store = MachineStore(locate: () async => file),
        progress = MachineProgress();
    final first = store.write(progress);
    progress.layouts['bend'] = decodeLayout(
      levels.first,
      references.first['parts'],
    );
    progress.stars['bend'] = 7;
    progress.pace = 5;
    await Future.wait([first, store.write(progress)]);
    expect((await store.load(levels)).toJson(), progress.toJson());
  });
}
