import 'dart:convert';
import 'dart:io';

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/light_fixtures.dart';

void main() {
  test('every puzzle opens with all stowable parts in the tray', () {
    for (final group in EndlessGroup.values) {
      for (final level in group.levels) {
        final start = GameSave.starting(level.lesson);
        final sheet = group.sheetNumber(level);
        expect(start.solved, isFalse, reason: sheet);
        expect(
          start.opticsAlarmFailed || start.alarmFailed,
          isFalse,
          reason: sheet,
        );
        for (final optic in start.layout) {
          expect(
            optic.inTray,
            start.opticalBoard!.canStow(optic),
            reason: sheet,
          );
        }
        if (start.signal case final signal?) {
          expect(signal.stowed, {
            for (final device in signal.board.devices.where(
              signal.board.canStow,
            ))
              device.id,
          }, reason: sheet);
        }
        final restored = GameSave.fromJson(
          jsonDecode(jsonEncode(start.toJson())),
        );
        expect(restored.toJson(), start.toJson(), reason: sheet);
      }
    }
  });

  test('every Light board round trips starting and winning placements', () {
    for (final level in lightGroup) {
      for (final save in [GameSave(level.lesson), lightWinningSave(level)]) {
        final restored = GameSave.fromJson(
          jsonDecode(jsonEncode(save.toJson())),
        );
        expect(restored.toJson(), save.toJson(), reason: level.title);
        expect(restored.solved, save.solved, reason: level.title);
      }
    }

    final invalid = GameSave(lightFirstReflection.lesson).toJson();
    (invalid['layout'] as List).single['x'] = double.infinity;
    expect(() => GameSave.fromJson(invalid), throwsFormatException);
  });

  test(
    'serialized writes survive relaunch and retry after a write failure',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'dark-port-save-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/journey.json');
      final store = GameStore(locate: () async => file);
      final first = TutorialProgress.empty.recordEndless(
        lightWinningSave(lightFirstReflection),
      );
      final second = first.open(lightAroundTheBaffle.lesson);
      expect(await store.load(), isNull);
      await Future.wait([
        store.write(TutorialProgress.empty),
        store.write(first),
        store.write(second),
      ]);
      expect(
        (await GameStore(locate: () async => file).load())!.toJson(),
        second.toJson(),
      );
      expect(await File('${file.path}.tmp').exists(), isFalse);

      var fail = true;
      final retryStore = GameStore(
        locate: () async {
          if (fail) throw const FileSystemException('Unavailable');
          return file;
        },
      );
      await expectLater(
        retryStore.write(TutorialProgress.empty),
        throwsA(isA<FileSystemException>()),
      );
      expect((await store.load())!.toJson(), second.toJson());
      fail = false;
      await retryStore.write(TutorialProgress.empty);
      expect((await retryStore.load())!.opened, isEmpty);
    },
  );
}
