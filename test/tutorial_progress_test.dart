import 'dart:convert';
import 'dart:io';

import 'package:dark_port/assembly.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/light_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('default storage isolates earlier progress versions', () async {
    final directory = await Directory.systemTemp.createTemp(
      'dark-port-upgrade-',
    );
    addTearDown(() => directory.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => directory.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final previous = File('${directory.path}/journey-v13.json');
    const old = '{"version":13,"completed":["bay.reflection"]}';
    expect(
      () => TutorialProgress.fromJson(jsonDecode(old)),
      throwsFormatException,
    );
    await previous.writeAsString(old);
    final store = GameStore();
    expect(await store.load(), isNull);

    final fresh = TutorialProgress.empty.open(lightFirstReflection.lesson);
    await store.write(fresh);
    expect(await previous.readAsString(), old);
    expect(await File('${directory.path}/journey-v14.json').exists(), isTrue);
    expect((await store.load())!.toJson(), fresh.toJson());
  });

  test(
    'mixed revision 5 saves retain Light and the Workbench libraries',
    () async {
      final progress = TutorialProgress.empty
          .recordEndless(lightWinningSave(lightFirstReflection))
          .recordEndless(GameSave(lightAroundTheBaffle.lesson))
          .revealHint(lightAroundTheBaffle, 1)
          .saveBlueprint(
            SplitterBlueprint(SplitterPort.straight, SplitterPort.right45),
          )
          .saveAssembly(AssemblyBlueprint.blank.place(0, AssemblyModule.pad));
      const retired = 'endless.corner-mirror-bridge';
      final old =
          (jsonDecode(jsonEncode(progress.toJson())) as Map<String, dynamic>)
            ..['tutorialStarted'] = true
            ..['completed'] = ['bay.reflection']
            ..['boards'] = [
              {'board': 'bay.reflection'},
            ];
      (old['endlessBoards'] as List).add({'board': retired});
      old['endlessResults'] = {
        retired: {'revision': 1, 'stars': []},
      };
      (old['hintLevels'] as Map)[retired] = 1;
      (old['opened'] as List).addAll(['bay.reflection', retired]);

      final directory = await Directory.systemTemp.createTemp(
        'dark-port-mixed-progress-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/journey-v14.json');
      final encoded = jsonEncode(old);
      await file.writeAsString(encoded);
      final store = GameStore(locate: () async => file);
      final restored = (await store.load())!;
      expect(restored.toJson(), progress.toJson());
      expect(await file.readAsString(), encoded);
      await store.write(restored);
      expect(jsonDecode(await file.readAsString()), progress.toJson());
    },
  );

  test('saved Light boards reveal parts even without an opened list', () {
    final progress = TutorialProgress.empty.recordEndless(
      lightWinningSave(lightFirstReflection),
    );
    final restored = TutorialProgress.fromJson(
      progress.toJson()..remove('opened'),
    );
    expect(restored.openedLessons, [lightFirstReflection.lesson]);
  });
}
