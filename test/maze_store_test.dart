import 'dart:convert';
import 'dart:io';

import 'package:dark_port/maze_store.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved finale deliveries open construction and the next group independently', () {
    for (final group in mazeGroups.skip(1)) {
      final construction = group.construction;
      expect(construction, hasLength(group.number >= 5 ? 0 : 3));
      final stars = {group.finale.progressId: 1};
      if (group.number < mazeGroups.length) {
        final next = mazeGroups[group.number];
        expect(isMazeGroupOpen(next, stars, {}), isTrue);
        expect(isMazeSheetOpen(next.sheets.first, stars, {}), isTrue);
      }
      for (final sheet in construction) {
        expect(isMazeSheetOpen(sheet, stars, {}), isTrue);
        if (sheet != construction.last) {
          expect(isMazeSheetOpen(group.sheets[sheet.slot], stars, {}), isFalse);
        }
        stars[sheet.progressId] = 1;
      }
    }
  });

  test('Final Window opens Materials and previous lab stars carry forward', () {
    final sheets = materialsLab.sheets;
    expect(isMazeGroupOpen(materialsLab, {}, {}), isFalse);
    final unlocked = {timedPassages.finale.progressId: 1};
    expect(isMazeSheetOpen(sheets.first, unlocked, {}), isTrue);
    expect(isMazeSheetOpen(sheets[1], unlocked, {}), isFalse);
    final priorLab = {'materials-glassBlock': 5};
    expect(isMazeGroupOpen(materialsLab, priorLab, {}), isTrue);
    expect(isMazeSheetOpen(sheets[3], priorLab, {}), isTrue);
    expect(isMazeSheetOpen(sheets[4], priorLab, {}), isTrue);
    expect(isMazeSheetOpen(sheets[5], priorLab, {}), isFalse);
  });

  test('Turning Loom opens Double Spiral and existing stars count in Group 2', () {
    expect(prerequisiteFor(doubleSpiral)?.progressId, 'branch-turning-loom');
    expect(isMazeSheetOpen(doubleSpiral, {branchingPassages.finale.progressId: 1}, {}), isFalse);
    expect(isMazeSheetOpen(doubleSpiral, {'branch-turning-loom': 1}, {}), isTrue);
    const saved = {'lab-double-spiral-clocked-archive': 5};
    expect(isMazeGroupOpen(branchingPassages, saved, {}), isTrue);
    expect(isMazeSheetOpen(doubleSpiral, saved, {}), isTrue);
    expect(doubleSpiral.earnedStars(saved[doubleSpiral.progressId]!), 2);
  });

  test('the sliding rehearsals open in sequence before the finale', () {
    final names = [
      'rail-waiting-ferry',
      'rail-double-transfer',
      'rail-reply-crossing',
      'rail-port-authority',
      'rail-stop-check',
    ];
    final sheets = [
      for (final name in names)
        slidingPlates.sheets.singleWhere((sheet) => sheet.progressId == name),
    ];
    final stars = <String, int>{};
    for (final (index, sheet) in sheets.skip(1).indexed) {
      expect(prerequisiteFor(sheet), sheets[index]);
      expect(isMazeSheetOpen(sheet, stars, {}), isFalse);
      stars[sheets[index].progressId] = 1;
      expect(isMazeSheetOpen(sheet, stars, {}), isTrue);
    }
  });

  test('Return Drill unlocks Home Signal and preserves prior access', () async {
    final cross = branchingPassages.sheets.singleWhere(
      (sheet) => sheet.progressId == 'branch-crossed-dispatch',
    );
    final drill = branchingPassages.sheets.singleWhere(
      (sheet) => sheet.progressId == 'branch-return-drill',
    );
    final home = branchingPassages.sheets.singleWhere(
      (sheet) => sheet.progressId == 'branch-home-signal',
    );
    final directory = await Directory.systemTemp.createTemp('return-drill-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/maze-v1.json');
    final store = MazeStore(locate: () async => file);
    final stars = {cross.progressId: 3};

    expect(prerequisiteFor(drill), cross);
    expect(prerequisiteFor(home), drill);
    expect(isMazeSheetOpen(drill, {}, {}), isFalse);
    await store.write(stars);
    final fresh = await store.loadProgress();
    expect(isMazeSheetOpen(drill, fresh.stars, fresh.unlocked), isTrue);
    expect(isMazeSheetOpen(home, fresh.stars, fresh.unlocked), isFalse);
    expect(isMazeSheetOpen(home, {...stars, drill.progressId: 1}, {}), isTrue);

    for (final oldVersion in [4, 5]) {
      await file.writeAsString(jsonEncode({'version': oldVersion, 'stars': stars}));
      final migrated = await store.loadProgress();
      expect(migrated.stars, stars);
      expect(isMazeSheetOpen(drill, migrated.stars, migrated.unlocked), isTrue);
      expect(isMazeSheetOpen(home, migrated.stars, migrated.unlocked), isTrue);
      await store.write(migrated.stars, unlocked: migrated.unlocked);
      expect((await store.loadProgress()).unlocked, migrated.unlocked);
    }
  });

  test(
    'existing saves retain access through the previous campaign order',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'campaign-migration-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/maze-v1.json');
      final store = MazeStore(locate: () async => file);
      const previousSuccessors = {
        'polarity-loop': 'spiral-relay',
        'radio-beat-exchange': 'radio-last-broadcast',
        'memory-either-high': 'memory-saved-dispatch',
        'rail-berth-ledger': 'rail-port-authority',
      };
      for (final entry in previousSuccessors.entries) {
        final sheet = allMazeSheets.singleWhere(
          (sheet) => sheet.progressId == entry.value,
        );
        final stars = {entry.key: 3};
        expect(isMazeSheetOpen(sheet, stars, {}), isFalse);
        await file.writeAsString(
          jsonEncode({
            'version': 4,
            'stars': stars,
            'opened': [entry.key],
            'acknowledged': ['straight'],
            'unlocked': ['first-fiber'],
          }),
        );
        final migrated = await store.loadProgress();
        expect(migrated.stars, stars);
        expect(migrated.opened, {entry.key});
        expect(migrated.acknowledged, {'straight'});
        expect(
          migrated.unlocked,
          containsAll([entry.key, entry.value, 'first-fiber']),
        );
        expect(
          isMazeSheetOpen(sheet, migrated.stars, migrated.unlocked),
          isTrue,
        );
        await store.write(
          migrated.stars,
          opened: migrated.opened,
          acknowledged: migrated.acknowledged,
          unlocked: migrated.unlocked,
        );
        expect((await store.loadProgress()).unlocked, migrated.unlocked);
        await store.write(stars);
        expect((await store.loadProgress()).unlocked, isEmpty);
      }
    },
  );

  test('the display sheets unlock one at a time after Feedback Grid', () {
    final sheets = [
      routeMemory.construction.last,
      hexReadout,
      storedPattern,
      twinTotals,
      radioReadouts,
    ];
    final stars = {routeMemory.finale.progressId: 1};
    for (final (index, sheet) in sheets.skip(1).indexed) {
      expect(isMazeSheetOpen(sheet, stars, {}), isFalse);
      stars[sheets[index].progressId] = 1;
      expect(isMazeSheetOpen(sheet, stars, {}), isTrue);
    }
  });

  test('only the revised route stars need to be earned again', () async {
    final directory = await Directory.systemTemp.createTemp('route-stars-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/maze.json');
    final store = MazeStore(locate: () async => file);
    const previous = {
      'change-bit': 7,
      'dock-receipt': 7,
      '1.8': 7, // Switchback's legacy ID.
      'memory-initial-value': 3,
      'coupled-return': 15,
      'first-fiber': 7,
    };
    await file.writeAsString(jsonEncode({'version': 6, 'stars': previous}));
    expect(await store.load(), {
      ...previous,
      'change-bit': 5,
      'dock-receipt': 1,
      'memory-initial-value': 1,
    });

    await file.writeAsString(jsonEncode({'version': 7, 'stars': previous}));
    expect(await store.load(), {
      ...previous,
      'change-bit': 5,
      'dock-receipt': 1,
    });

    await store.write(previous);
    expect(await store.load(), previous);
  });

  test(
    'completions survive relaunch and reset independently of older saves',
    () async {
      final directory = await Directory.systemTemp.createTemp('puzzle-set-');
      addTearDown(() => directory.delete(recursive: true));
      final previous = File('${directory.path}/machine-v1.json');
      const oldSave = '{"stars":{"bend":7}}';
      await previous.writeAsString(oldSave);
      MazeStore open() =>
          MazeStore(locate: () async => File('${directory.path}/maze-v1.json'));
      final store = open();
      expect(await store.load(), isEmpty);
      final file = File('${directory.path}/maze-v1.json');
      await file.writeAsString('{"version":4,"stars":{},"opened":["lab-double-spiral-clocked-archive"]}');
      final standalone = await open().loadProgress();
      expect(isMazeGroupOpen(branchingPassages, standalone.stars, standalone.unlocked), isTrue);
      expect(isMazeSheetOpen(doubleSpiral, standalone.stars, standalone.unlocked), isTrue);
      expect(standalone.stars, isEmpty);
      await file.writeAsString('["second-pass","return-crossing","1.1"]');
      expect(await open().load(), {
        'second-pass': 1,
        'return-crossing': 1,
        '1.1': 1,
      });
      expect((await open().loadProgress()).unlocked, contains('1.8'));
      await file.writeAsString('{"version":2,"stars":{"return-passage":1},"opened":["hold-position"]}');
      final legacy = await open().loadProgress();
      expect(legacy.unlocked, {'second-pass', 'branch-second-exit', 'hold-position'});
      await store.write(legacy.stars, opened: legacy.opened, unlocked: legacy.unlocked);
      expect((await open().loadProgress()).unlocked, legacy.unlocked);
      await file.writeAsString(
        '{"version":2,"stars":{"branch-home-signal":1,"radio-within-reach":3},"opened":[]}',
      );
      final radio = await open().loadProgress();
      expect(
        radio.unlocked,
        containsAll(['radio-across-the-gap', 'radio-narrow-beam']),
      );
      expect(radio.stars, {'branch-home-signal': 1, 'radio-within-reach': 3});
      await file.writeAsString(
        '{"version":3,"stars":{"memory-saved-dispatch":1},"unlocked":[]}',
      );
      final memory = await open().loadProgress();
      expect(memory.unlocked, contains('memory-held-comparison'));
      expect(memory.stars, {'memory-saved-dispatch': 1});
      await store.write(memory.stars, unlocked: memory.unlocked);
      expect((await open().loadProgress()).unlocked, memory.unlocked);
      await store.write(memory.stars);
      expect((await open().loadProgress()).unlocked, isEmpty);
      await Future.wait([
        store.write({'second-pass': 3}),
        store.write({'second-pass': 7, 'return-crossing': 5}),
      ]);
      expect(await open().load(), {'second-pass': 7, 'return-crossing': 5});
      await store.write(
        {'second-pass': 7},
        opened: {'return-crossing'},
        acknowledged: {'introduction', 'straight'},
      );
      final progress = await open().loadProgress();
      expect(progress.opened, {'return-crossing'});
      expect(progress.acknowledged, {'introduction', 'straight'});
      await store.write({});
      final reset = await open().loadProgress();
      expect(reset.opened, isEmpty);
      expect(reset.unlocked, isEmpty);
      expect(reset.acknowledged, isEmpty);
      expect(await open().load(), isEmpty);
      expect(await previous.readAsString(), oldSave);
    },
  );
}
