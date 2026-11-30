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
  test('every token has clear space for routing parts on opposite sides', () {
    for (final l in levels) {
      final cell = l.tokenCell;
      expect(l.passable(cell), isTrue, reason: l.id);
      expect(l.allowsPart(cell), isFalse, reason: l.id);
      expect(
        headings.any((d) => l.allowsPart(cell + d) && l.allowsPart(cell - d)),
        isTrue,
        reason: l.id,
      );
      expect(
        () => decodeLayout(l, {
          '${cell.x},${cell.y}': [l.stock.keys.first.code, 0],
        }),
        throwsFormatException,
      );
    }
  });
  test(
    'resuming an old sheet returns only the part on its reserved cell to stock',
    () {
      final l = levels.first;
      final progress = MachineProgress.read({
        'version': 1,
        'stars': {l.id: 7},
        'layouts': {
          l.id: {
            '3,2': ['T', 1],
            '3,1': ['T', 1],
          },
        },
      }, levels);
      final layout = progress.layouts[l.id]!;
      expect(layout.keys, [parseCell('3,1')]);
      expect(l.left(layout, Part.turn), 1);
      expect(progress.stars[l.id], 7);
    },
  );
  for (final r in references) {
    test('${r['id']} ${r['reference']} matches every prototype beat', () {
      final l = levels.firstWhere((l) => l.id == r['id']);
      final layout = decodeLayout(l, r['parts']);
      var beat = MachineBeat.start(l);
      var pickups = 0;
      for (final expected in r['beats']) {
        expect(beat.won, isFalse);
        beat = beat.next(l, layout);
        if (beat.pickedUpToken) pickups++;
        expect([
          beat.bits
              .map(
                (b) =>
                    '${b.at.x},${b.at.y},${b.direction},${b.value},${b.life}',
              )
              .join('|'),
          beat.fills.join(','),
          beat.hasDataToken,
          beat.won,
        ], expected);
      }
      expect(beat.won, isTrue);
      expect(pickups, beat.hasDataToken ? 1 : 0);
      if (r['reference'] == 'ref') {
        expect(layout.length, l.par);
      } else {
        expect(beat.hasDataToken, isTrue);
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
  test(
    'saves from before lessons preserve solved sheets and unfinished machines',
    () {
      final progress = MachineProgress.read({
        'version': 1,
        'stars': {'inline': 5},
        'layouts': {
          'bend': {
            '2,1': ['T', 1],
          },
        },
      }, levels);
      expect(progress.lessons.seen, levels[2].equipment.toSet());
      expect(progress.lessons.bend, BendStep.finished);
      expect(progress.layouts['bend'], isNotEmpty);
      expect(
        MachineProgress.read({'version': 1}, levels).lessons.bend,
        BendStep.source,
      );
    },
  );
  test('queued saves restore the last layout, stars and pace', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/machine-v1.json');
    final store = MachineStore(locate: () async => file),
        progress = MachineProgress();
    progress.lessons.bend = BendStep.sink;
    progress.lessons.seen.add('Source');
    await store.write(progress);
    final resumed = await store.load(levels);
    expect(resumed.lessons.bend, BendStep.sink);
    expect(resumed.lessons.seen, {'Source'});
    final first = store.write(progress);
    progress.layouts['bend'] = decodeLayout(
      levels.first,
      references.first['parts'],
    );
    progress.stars['bend'] = 7;
    progress.lessons.seen.addAll(levels.first.equipment);
    progress.lessons.bend = BendStep.finished;
    progress.pace = 5;
    await Future.wait([first, store.write(progress)]);
    expect((await store.load(levels)).toJson(), progress.toJson());
  });
}
