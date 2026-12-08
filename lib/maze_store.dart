import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

typedef MazeProgress = ({
  Map<String, int> stars,
  Set<String> opened,
  Set<String> acknowledged,
});

class MazeStore {
  MazeStore({Future<File> Function()? locate})
    : _locate = locate ?? _defaultFile;
  final Future<File> Function() _locate;
  Future<void> _pending = Future.value();
  static Future<File> _defaultFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/maze-v1.json');
  Future<Map<String, int>> load() async => (await loadProgress()).stars;

  Future<MazeProgress> loadProgress() async {
    await _pending;
    final file = await _locate();
    if (!await file.exists()) {
      return (
        stars: <String, int>{},
        opened: <String>{},
        acknowledged: <String>{},
      );
    }
    final saved = jsonDecode(await file.readAsString());
    if (saved is List) {
      // The original save recorded delivery alone, keyed by puzzle identity.
      return (
        stars: {for (final id in saved.whereType<String>()) id: 1},
        opened: <String>{},
        acknowledged: <String>{},
      );
    }
    if (saved is! Map || saved['version'] != 2) {
      throw const FormatException('Unknown maze progress format');
    }
    return (
      stars: Map<String, int>.from(saved['stars'] as Map),
      opened: Set<String>.from(saved['opened'] as List? ?? []),
      acknowledged: Set<String>.from(saved['acknowledged'] as List? ?? []),
    );
  }

  Future<void> write(
    Map<String, int> stars, {
    Set<String> opened = const {},
    Set<String> acknowledged = const {},
  }) {
    final snapshot = jsonEncode({
      'version': 2,
      'stars': stars,
      'opened': opened.toList(),
      'acknowledged': acknowledged.toList(),
    });
    final operation = _pending.then((_) async {
      final file = await _locate();
      await file.parent.create(recursive: true);
      final pending = File('${file.path}.tmp');
      await pending.writeAsString(snapshot, flush: true);
      await pending.rename(file.path);
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}
