import 'dart:io';

import 'package:dark_port/game_audio.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final readme = File('README.md').readAsStringSync();

  test('local README links resolve', () {
    for (final link in RegExp(r'\]\(([^)]+)\)').allMatches(readme)) {
      final uri = Uri.parse(link[1]!);
      if (uri.hasScheme || uri.path.isEmpty) continue;
      final path = Uri.decodeComponent(uri.path);
      expect(
        FileSystemEntity.typeSync(path),
        isNot(FileSystemEntityType.notFound),
        reason: path,
      );
    }
  });

  test('README reports the playable sheet count', () {
    expect(readme, contains('bring the campaign to ${allMazeSheets.length}.'));
  });

  test('every sheet has its documented group score', () {
    final rows = [
      for (final group in mazeGroups)
        '| ${group.title} | ${group.musicFile} | ${group.sheets.map((sheet) => sheet.progressId).join(', ')} |',
    ];
    final documented = File('soundtrack.md')
        .readAsLinesSync()
        .where((line) => line.startsWith('| '))
        .skip(2);
    expect(
      rows,
      orderedEquals(documented),
      reason: 'Check the music for each new or moved level and update soundtrack.md.',
    );
  }, tags: 'archive');

  test('every board cue is bundled', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final cue in BoardCue.values) {
      expect(manifest.listAssets(), contains('assets/audio/${cue.name}.wav'));
    }
  }, tags: 'archive');
}
