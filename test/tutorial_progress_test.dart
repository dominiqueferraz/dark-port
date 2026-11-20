import 'dart:io';
import 'dart:convert';

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('prior progress versions cannot be restored as current progress', () {
    for (final version in [1, 11, 12, 13]) {
      final old = TutorialProgress(completed: {firstReflection.id}).toJson()
        ..['version'] = version;
      expect(() => TutorialProgress.fromJson(old), throwsFormatException);
    }
  });

  test('default storage starts fresh alongside an incompatible save', () async {
    final directory = await Directory.systemTemp.createTemp(
      'dark-port-upgrade-',
    );
    addTearDown(() => directory.delete(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getApplicationSupportDirectory');
      return directory.path;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final previous = File('${directory.path}/journey-v13.json');
    final old = jsonEncode(
      TutorialProgress(completed: {firstReflection.id}).toJson()
        ..['version'] = 13,
    );
    await previous.writeAsString(old);
    final store = GameStore();
    expect(await store.load(), isNull);
    final corrupt = 'interrupted previous save';
    await previous.writeAsString(corrupt);
    expect(await store.load(), isNull);
    await previous.writeAsString(old);

    final fresh = TutorialProgress.empty.restartTutorial().open(
      firstReflection,
    );
    await store.write(fresh);
    expect(await previous.readAsString(), old);
    expect(await File('${directory.path}/journey-v14.json').exists(), isTrue);
    final restored = (await GameStore().load())!;
    expect(restored.toJson(), fresh.toJson());
    expect(restored.completed, isEmpty);
    expect(restored.endlessBoards, isEmpty);
  });

  test('pending or optional work never bypasses a required lesson', () {
    final beforeSplit = TutorialProgress(
      completed: requiredLessons
          .takeWhile((lesson) => lesson != splitRatings)
          .map((lesson) => lesson.id)
          .toSet(),
    );
    expect(beforeSplit.isUnlocked(splitRatings), isTrue);
    expect(beforeSplit.isUnlocked(fanOut), isFalse);
    expect(beforeSplit.record(GameSave(fanOut)).boards, isEmpty);
    expect(beforeSplit.open(fanOut), same(beforeSplit));
    final afterSplit = TutorialProgress(
      completed: {...beforeSplit.completed, splitRatings.id},
    );
    expect(afterSplit.isUnlocked(fanOut), isTrue);
    expect(afterSplit.isUnlocked(benchPad), isTrue);
    expect(afterSplit.isComplete(fanOut), isFalse);
    expect(afterSplit.isUnlocked(keepalive), isFalse);
  });

  test('saved boards reveal their parts', () {
    final progress = TutorialProgress(
      completed: {firstReflection.id},
      boards: {dividedBeam.id: GameSave(dividedBeam)},
      endlessBoards: {relayLightLesson.id: GameSave(relayLightLesson)},
    );
    final old = progress.toJson()..remove('opened');
    final loaded = TutorialProgress.fromJson(jsonDecode(jsonEncode(old)));
    expect(loaded.openedLessons.toSet(), {
      firstReflection,
      dividedBeam,
      relayLightLesson,
    });
    expect(loaded.open(mobileMastsLesson).opened, {
      ...loaded.opened,
      mobileMastsLesson.id,
    });
    expect(loaded.open(relayLightLesson), same(loaded));
  });

  test('Bench Pad needs a flip and accepts either orientation strategy', () {
    const links = [
      (from: 'feed', to: 'attenuator', input: 0, output: 0),
      (from: 'attenuator', to: 'meter', input: 0, output: 0),
    ];
    final board = benchPad.board;
    for (final node in board.gridNodes) {
      if (!board.canMove('attenuator', node.position, board.initialPositions)) {
        continue;
      }
      final positions = {
        ...board.initialPositions,
        'attenuator': node.position,
      };
      expect(
        GameSave(benchPad, links: links, positions: positions).solved,
        isFalse,
      );
    }

    final inline = {
      ...board.initialPositions,
      'attenuator': const SignalPoint(2.5, 2.5),
    };
    for (final flipped in [
      {'attenuator'},
      {'feed', 'meter'},
    ]) {
      expect(
        GameSave(
          benchPad,
          links: links,
          positions: inline,
          flipped: flipped,
        ).solved,
        isTrue,
      );
    }
  });
}
