import 'dart:io';

import 'package:dark_port/maze_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
      await Future.wait([
        store.write({'1.1'}),
        store.write({'1.1', '1.8'}),
      ]);
      expect(await open().load(), {'1.1', '1.8'});
      await store.write({});
      expect(await open().load(), isEmpty);
      expect(await previous.readAsString(), oldSave);
    },
  );
}
