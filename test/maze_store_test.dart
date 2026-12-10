import 'dart:io';

import 'package:dark_port/maze_store.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saved finale deliveries open construction and the next group independently', () {
    for (final group in mazeGroups.skip(1)) {
      final construction = group.construction;
      expect(construction, hasLength(group.number >= 6 ? 0 : 3));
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

  test('Stop Check opens after Waiting Ferry', () {
    final previous = slidingPlates.construction.last;
    expect(
      isMazeSheetOpen(stopCheck, {slidingPlates.finale.progressId: 1}, {}),
      isFalse,
    );
    expect(isMazeSheetOpen(stopCheck, {previous.progressId: 1}, {}), isTrue);
  });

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
      expect(memory.unlocked, {'memory-held-comparison'});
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
