import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';
import 'package:dark_port/machine_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  const combinedBonusReferences = {
    'bend',
    'behind',
    'inline',
    'both',
    'again',
    'around',
    'opposite',
    'alternate',
    'reach',
    'sustain',
    'over',
    'mix',
  };
  final references = jsonDecode(
    File('test/fixtures/sheet-replays.json').readAsStringSync(),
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
        'exchange',
        'forked-pier',
        'blind-corner',
        'crosscurrent',
        'three-berths',
        'scissor-gate',
        'again',
        'mloop',
        'around',
        'opposite',
        'alternate',
        'return-feed',
        'lap-counter',
        'twin-returns',
        'inside-out',
        'side-pocket',
        'two-clocks',
        'phase-split',
        'reach',
        'sustain',
        'last-charge',
        'shared-charge',
        'stepping-stones',
        'far-bank',
        'charged-fork',
        'pulse-keeper',
        'cold-socket',
        'shared-reserve',
        'mirror-well',
        'long-alternation',
        'last-junction',
        'over',
        'broadcast',
        'mix',
        'relay-bay',
        'paired-channels',
        'blind-landing',
        'twin-masts',
        'air-circuit',
        'battery-ferry',
        'hidden-inlet',
        'echo-chamber',
        'broken-span',
        'night-watch',
      ]);
      expect(references.map((r) => (r['id'], r['reference'])), [
        for (final l in levels)
          for (final name in ['ref', 'starRef']) (l.id, name),
      ]);
    },
  );
  test(
    'completion opens only the next sheet, including across group boundaries',
    () {
      final progress = MachineProgress();
      expect(levels.map((l) => l.group).toSet().toList(), [
        'Routing',
        'Feedback',
        'Reach',
        'Antennas',
      ]);
      for (var i = 0; i < levels.length; i++) {
        for (var j = 0; j < levels.length; j++) {
          expect(progress.isUnlocked(levels, j), j <= i);
        }
        progress.stars[levels[i].id] = 6;
        if (i + 1 < levels.length) {
          expect(progress.isUnlocked(levels, i + 1), isFalse);
        }
        progress.stars[levels[i].id] = 1;
      }
    },
  );
  test('old group boundaries stay open across save and relaunch', () {
    final upgraded = MachineProgress.read({
      'version': 1,
      'stars': {'faces': 1, 'alternate': 3, 'sustain': 5},
    }, levels);
    final fresh = MachineProgress()..stars.addAll(upgraded.stars);
    for (final id in ['again', 'reach', 'over']) {
      final i = levels.indexWhere((l) => l.id == id);
      expect(upgraded.isUnlocked(levels, i), isTrue);
      expect(
        MachineProgress.read(upgraded.toJson(), levels).isUnlocked(levels, i),
        isTrue,
      );
      expect(fresh.isUnlocked(levels, i), isFalse);
      expect(upgraded.stars[id], isNull);
    }
  });
  test('22-sheet saves keep earned group access after expansion', () {
    final previous = {
      'version': 2,
      'stars': {'exchange': 1, 'return-feed': 5, 'shared-charge': 2},
      'previouslyUnlocked': ['over'],
    };
    final upgraded = MachineProgress.read(previous, levels);
    final restored = MachineProgress.read(upgraded.toJson(), levels);
    for (final id in ['again', 'reach', 'over']) {
      final index = levels.indexWhere((l) => l.id == id);
      expect(restored.isUnlocked(levels, index), isTrue);
      expect(restored.stars[id], isNull);
    }
    final partial = MachineProgress.read({
      ...previous,
      'previouslyUnlocked': [],
    }, levels);
    expect(
      partial.isUnlocked(levels, levels.indexWhere((l) => l.id == 'over')),
      isFalse,
    );
    final fresh = MachineProgress()..stars['exchange'] = 1;
    expect(
      MachineProgress.read(
        fresh.toJson(),
        levels,
      ).isUnlocked(levels, levels.indexWhere((l) => l.id == 'again')),
      isFalse,
    );
  });
  test('only an incoming bit triggers an antenna pulse for that beat', () {
    final level = levels.firstWhere((l) => l.id == 'over');
    final source = level.sources.single;
    final transmitter = source.at + headings[source.direction];
    final receiver = transmitter + const Cell(3, 0);
    final layout = {
      transmitter: (part: Part.antenna, direction: 0),
      receiver: (part: Part.antenna, direction: 3),
    };
    final start = MachineBeat.start(level);
    expect(start.antennaHits, isEmpty);
    final hit = start.next(level, layout);
    expect(hit.antennaHits, {transmitter});
    expect(hit.bits.single.at, receiver);
    expect(hit.radioOrigins, {
      hit.bits.single: {transmitter},
    });
    expect(hit.next(level, layout).antennaHits, isEmpty);
    final isolated = start.next(level, {transmitter: layout[transmitter]!});
    expect(isolated.bits, isEmpty);
    expect(isolated.antennaHits, {transmitter});
  });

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
  test(
    'revised Narrow Way restores legal parts and stars across undo and redo',
    () {
      final level = levels.firstWhere((l) => l.id == 'narrow');
      final saved = {
        '1,0': ['T', 0],
        '5,0': ['T', 1],
        '3,4': ['T', 0],
      };
      final progress = MachineProgress.read({
        'version': 1,
        'stars': {'narrow': 7},
        'layouts': {'narrow': saved},
        'histories': {
          'narrow': {
            'past': [saved],
            'future': [saved],
          },
        },
      }, levels);
      final current = progress.layouts[level.id]!;
      final history = progress.historyFor(level.id);
      expect(progress.stars[level.id], 7);
      expect(current.keys, [parseCell('3,4')]);
      expect(history.toJson(encodeLayout), {
        'past': [encodeLayout(current)],
        'future': [encodeLayout(current)],
      });
    },
  );
  for (final r in references) {
    test(
      '${r['id']} ${r['reference']} matches every recorded beat and token pickup',
      () {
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
        final marks = beat.earnedStars(
          l,
          layout: layout,
          beat: (r['beats'] as List).length,
        );
        expect(marks & 3, r['reference'] == 'ref' ? 1 : 3);
        if (r['reference'] == 'ref') {
          expect(
            marks,
            1,
            reason: 'The standard solution must leave a distinct challenge.',
          );
          expect(layout.length, l.par);
        } else {
          expect(beat.hasDataToken, isTrue);
          if (!combinedBonusReferences.contains(l.id)) expect(marks, 3);
        }
      },
    );
  }
  final bonusRoutes = jsonDecode(
    File('test/fixtures/bonus-routes.json').readAsStringSync(),
  ) as Map;
  for (final level in levels) {
    test('${level.title} has a verified standalone bonus', () {
      final route = bonusRoutes[level.id];
      final layout = decodeLayout(level, route['parts']);
      var state = MachineBeat.start(level);
      expect(state.earnedStars(level, layout: layout, beat: 0), 0);
      for (var n = 0; n < route['beats']; n++) {
        expect(state.won, isFalse);
        state = state.next(level, layout);
      }
      expect(state.won, isTrue);
      expect(state.hasDataToken, route['token']);
      if (!combinedBonusReferences.contains(level.id)) {
        expect(state.hasDataToken, isFalse);
      }
      final beats = route['beats'] as int;
      expect(
        state.earnedStars(level, layout: layout, beat: beats),
        route['token'] ? 7 : 5,
      );
      final base = references.firstWhere(
        (r) => r['id'] == level.id && r['reference'] == 'ref',
      );
      switch (level.challenge) {
        case FinishByBeat(:final limit):
          expect(beats, limit);
          expect(limit, lessThan((base['beats'] as List).length));
          expect(
            state.earnedStars(level, layout: layout, beat: limit + 1) & 4,
            0,
          );
        case FillBefore():
          expect(state.routeGoalMet, isTrue);
        case RouteThrough(:final cell):
          expect(level.allowsPart(cell), isTrue);
          expect(state.routeGoalMet, isTrue);
        case PartBudget(:final part, :final limit):
          final normal = decodeLayout(level, base['parts']);
          expect(
            normal.values.where((p) => part == null || p.part == part).length,
            greaterThan(limit),
          );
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
  test('saved sheets restore undo and redo independently of completion', () {
    final level = levels.first, id = level.id;
    final first = decodeLayout(level, {
      '2,1': ['T', 1],
    });
    final second = decodeLayout(level, {
      '2,1': ['T', 2],
    });
    for (final marks in [0, 7]) {
      final progress = MachineProgress()..stars[id] = marks;
      final edits = progress.historyFor(id)
        ..record({})
        ..record(first);
      progress.layouts[id] = edits.undo(second);
      final resumed = MachineProgress.read(
        jsonDecode(jsonEncode(progress.toJson())),
        levels,
      );
      final history = resumed.historyFor(id);
      expect(resumed.historyFor(levels[1].id).canUndo, isFalse);
      expect(history.redo(resumed.layouts[id]!), second);
      expect(history.undo(second), first);
      expect(history.undo(first), isEmpty);
      history.record({});
      expect(history.canRedo, isFalse);
      expect(resumed.stars[id], marks);
    }
  });
  test('the former tray-selection lesson resumes at placement', () {
    final progress = MachineProgress.read({
      'version': 3,
      'bendStep': 'turn',
      'introduced': ['Source', 'Sink'],
    }, levels);
    expect(progress.lessons.bend, BendStep.place);
    expect(progress.lessons.seen, {'Source', 'Sink'});
  });
  test('older saved arrangements can undo to the start and redo back', () {
    final id = levels.first.id;
    final progress = MachineProgress.read({
      'version': 1,
      'layouts': {
        id: {
          '2,1': ['T', 1],
        },
      },
      'stars': {id: 5},
    }, levels);
    final history = progress.historyFor(id), saved = progress.layouts[id]!;
    expect(history.undo(saved), isEmpty);
    expect(history.redo({}), saved);
    expect(progress.stars[id], 5);
  });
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
