import 'dart:convert';
import 'dart:io';

import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/light_fixtures.dart';

void main() {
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
