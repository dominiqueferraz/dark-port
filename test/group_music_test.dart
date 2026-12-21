@Tags(['archive'])
library;

import 'package:dark_port/junction_maze.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every sheet selects its group’s distinct bundled score', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final scores = <String>{};
    for (final group in mazeGroups) {
      expect(scores.add(group.musicFile), isTrue, reason: group.title);
      expect(
        manifest.listAssets(),
        contains('assets/audio/${group.musicFile}'),
      );
      for (final sheet in group.sheets) {
        expect(mazeGroups[sheet.group - 1], same(group));
      }
    }
  });
}
