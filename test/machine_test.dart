import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';
import 'package:dark_port/machine_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/tune_levels.dart' as tuning;

void main() {
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  final references = jsonDecode(
    File('test/fixtures/sheet-replays.json').readAsStringSync(),
  ) as List;
  test(
    'every registered sheet has a par and star replay in teaching order',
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
        'last-charge',
        'stepping-stones',
        'shared-charge',
        'reach',
        'sustain',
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
        'relay-bay',
        'paired-channels',
        'mix',
        'blind-landing',
        'twin-masts',
        'air-circuit',
        'battery-ferry',
        'hidden-inlet',
        'echo-chamber',
        'broken-span',
        'night-watch',
        'first-read',
        'read-again',
        'one-behind',
        'shift-change',
        'readback',
        'reserve-line',
        'archive-broadcast',
        'taking-turns',
        'third-arrival',
        'marked-exits',
        'same-exit',
        'second-switch',
        'dispatch-window',
        'alternating-current',
        'permission',
        'either-high',
        'difference',
        'parity-line',
        'gate-choice',
        'two-stages',
        'held-comparison',
        'sum-and-carry',
        'first-clearance',
        'cutoff',
        'wake-pulse',
        'second-rise',
        'held-open',
        'traffic-control',
        'same-beat',
        'one-beat-early',
        'before-the-fork',
        'back-to-back',
        'round-the-block',
        'transfer-window',
        'rear-first',
        'waiting-room',
        'missing-partner',
        'arrival-order',
        'nested-streams',
        'harbour-dispatch',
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
        'Memory',
        'Switching',
        'Logic',
        'Control',
        'Timing',
        'Streams',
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
  test('reordering keeps previously opened Reach and Antennas sheets', () {
    final former = MachineProgress.read({
      'version': 3,
      'stars': {'phase-split': 1, 'last-charge': 1, 'broadcast': 1},
    }, levels);
    final reloaded = MachineProgress.read(former.toJson(), levels);
    final fresh = MachineProgress()..stars.addAll(former.stars);
    int index(String id) => levels.indexWhere((level) => level.id == id);
    for (final id in ['reach', 'shared-charge', 'mix']) {
      expect(reloaded.isUnlocked(levels, index(id)), isTrue, reason: id);
      expect(fresh.isUnlocked(levels, index(id)), isFalse, reason: id);
      expect(reloaded.stars[id], isNull, reason: id);
    }
    for (final id in ['last-charge', 'stepping-stones', 'relay-bay']) {
      expect(fresh.isUnlocked(levels, index(id)), isTrue, reason: id);
    }
    expect(reloaded.stars, former.stars);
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
        final routeName = r['reference'] == 'ref' ? 'standard' : 'token';
        expect(
          beat.earnedStars(l, layout: layout),
          tuning.storedRoute(l, routeName).stars,
        );
        if (routeName == 'standard') expect(layout.length, l.par);
      },
    );
  }
  for (final level in levels) {
    test('${level.title} awards completion and both independent bonuses', () {
      tuning.checkObjectives(level);
      for (final name in tuning.routeNames) {
        final route = tuning.storedRoute(level, name);
        final run = tuning.replay(
          level,
          route.layout,
          trace: (_, state) {
            if (!state.won) {
              expect(state.earnedStars(level, layout: route.layout), 0);
            }
          },
        );
        expect(run.stop, tuning.Stop.won, reason: name);
        expect(run.beats, route.beats, reason: name);
        expect(run.stars, route.stars, reason: name);
      }
    });
  }

  test(
    'Return Feed fills two B slots on the same beat before awarding the bonus',
    () {
      final level = levels.singleWhere((level) => level.id == 'return-feed');
      final route = tuning.storedRoute(level, 'challenge');
      var state = MachineBeat.start(level);
      for (var step = 0; step < route.beats; step++) {
        state = state.next(level, route.layout);
      }
      expect(state.challengeDeliveries.map((delivery) => delivery.beat), [
        8,
        8,
        12,
        12,
        16,
        16,
        20,
        20,
      ]);
      expect(
        state.challengeDeliveries.take(2).map((d) => d.direction).toSet(),
        {0, 3},
      );
      expect(state.earnedStars(level, layout: route.layout), 5);
    },
  );

  test('waiting for the first bit does not use up a feedback cadence', () {
    final level = levels.singleWhere((level) => level.id == 'again');
    final route = tuning.storedRoute(level, 'challenge');
    var state = MachineBeat.start(level);
    for (var step = 0; step < route.beats; step++) {
      state = state.next(level, route.layout);
    }
    expect(state.challengeDeliveries.map((delivery) => delivery.beat), [
      6,
      10,
      14,
    ]);
    expect(state.earnedStars(level, layout: route.layout), 5);
  });

  test('new sheets resist a one-part bypass with earlier equipment', () {
    final seen = <Part>{};
    for (final group in levels.groups) {
      final sheets = levels.where((sheet) => sheet.group == group);
      if ([
        'Memory',
        'Switching',
        'Logic',
        'Control',
        'Timing',
        'Streams',
      ].contains(group)) {
        for (final level in sheets) {
          for (final layout in tuning.arrangements(level, 1)) {
            if (layout.values.every((piece) => seen.contains(piece.part))) {
              expect(
                tuning.replay(level, layout).stop,
                isNot(tuning.Stop.won),
                reason: level.id,
              );
            }
          }
        }
      }
      for (final sheet in sheets) {
        seen.addAll(sheet.stock.keys);
      }
    }
  });

  test('later sheets require the taught callback in each recorded route', () {
    const requiredParts = {
      'reserve-line': [Part.register, Part.repeater],
      'archive-broadcast': [Part.register, Part.antenna],
      'dispatch-window': [Part.buffer, Part.sorter],
      'alternating-current': [Part.copy, Part.toggle],
      'two-stages': [Part.or, Part.antenna, Part.xor],
      'held-comparison': [Part.register, Part.xor],
      'sum-and-carry': [Part.copy, Part.xor],
      'traffic-control': [Part.relay, Part.sorter, Part.xor],
      'transfer-window': [Part.coincidence, Part.delay, Part.copy],
      'harbour-dispatch': [Part.queue, Part.invert],
    };
    for (final entry in requiredParts.entries) {
      final level = levels.singleWhere((l) => l.id == entry.key);
      for (final name in tuning.routeNames) {
        final route = tuning.storedRoute(level, name);
        for (final part in entry.value) {
          final without = Map.of(route.layout)
            ..removeWhere((_, piece) => piece.part == part);
          expect(
            tuning.replay(level, without).stop,
            isNot(tuning.Stop.won),
            reason: '${level.id} $name without ${part.label}',
          );
        }
      }
    }
  });

  test('the wired and wireless half adders compute all four operand pairs', () {
    final raw =
        (jsonDecode(
              File('assets/machine/levels.json').readAsStringSync(),
            ) as List).singleWhere((l) => l['id'] == 'sum-and-carry')
            as Map<String, dynamic>;
    for (final a in [0, 1]) {
      for (final b in [0, 1]) {
        final level = MachineLevel.fromJson({
          ...raw,
          'vals': [a, b],
          'want': {
            'A': [(a + b) % 2],
            'B': [(a + b) ~/ 2],
          },
        });
        for (final name in tuning.routeNames) {
          final route = tuning.storedRoute(level, name);
          expect(
            tuning.replay(level, route.layout).stop,
            tuning.Stop.won,
            reason: '$name with $a + $b',
          );
        }
      }
    }
  });

  test('Night Watch needs its return, recharge and inverter on every reference route', () {
    final level = levels.singleWhere((level) => level.id == 'night-watch');
    for (final name in tuning.routeNames) {
      final route = tuning.storedRoute(level, name);
      final recharge = route.layout.entries
          .singleWhere((entry) => entry.value.part == Part.repeater)
          .key;
      for (final cell in [const Cell(1, 2), recharge, const Cell(6, 4)]) {
        expect(route.layout, contains(cell), reason: name);
        final withoutPart = Map.of(route.layout)..remove(cell);
        expect(
          tuning.replay(level, withoutPart).stop,
          isNot(tuning.Stop.won),
          reason: '$name without the part at $cell',
        );
      }
    }
  });

  test(
    'Broken Span crosses each wall at a different row on all reference routes',
    () {
      final level = levels.singleWhere((level) => level.id == 'broken-span');
      for (final name in tuning.routeNames) {
        final route = tuning.storedRoute(level, name);
        final rows = <int, Set<int>>{3: {}, 6: {}};
        tuning.replay(
          level,
          route.layout,
          trace: (_, state) {
            for (final entry in state.radioOrigins.entries) {
              for (final origin in entry.value) {
                for (final wall in rows.keys) {
                  if (origin.x < wall && entry.key.at.x > wall) {
                    rows[wall]!.add(origin.y);
                  }
                }
              }
            }
          },
        );
        expect(rows[3], hasLength(1), reason: name);
        expect(rows[6], hasLength(1), reason: name);
        expect(rows[3]!.intersection(rows[6]!), isEmpty, reason: name);
      }
    },
  );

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
  test('a started sheet stays played after a reset and reload', () {
    final id = levels.first.id;
    final part = decodeLayout(levels.first, {
      '2,1': ['T', 1],
    });
    final progress = MachineProgress();
    progress.recordLayout(id, {});
    expect(progress.hasStarted(id), isFalse);
    progress.recordLayout(id, part);
    expect(progress.hasStarted(id), isTrue);
    progress.recordLayout(id, {});
    final restored = MachineProgress.read(progress.toJson(), levels);
    expect(restored.layouts[id], isEmpty);
    expect(restored.hasStarted(id), isTrue);
    expect(restored.hasStarted(levels[1].id), isFalse);
    restored.stars[levels[1].id] = 1;
    expect(restored.hasStarted(levels[1].id), isTrue);
    expect(MachineProgress().hasStarted(id), isFalse);
  });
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
