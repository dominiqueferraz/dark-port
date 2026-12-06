import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class MazeStore {
  MazeStore({Future<File> Function()? locate})
    : _locate = locate ?? _defaultFile;
  final Future<File> Function() _locate;
  Future<void> _pending = Future.value();
  static Future<File> _defaultFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/maze-v1.json');
  Future<Map<String, int>> load() async {
    await _pending;
    final file = await _locate();
    if (!await file.exists()) return {};
    final saved = jsonDecode(await file.readAsString());
    if (saved is List) {
      // The original save recorded delivery alone, keyed by puzzle identity.
      return {for (final id in saved.whereType<String>()) id: 1};
    }
    if (saved is! Map || saved['version'] != 2) {
      throw const FormatException('Unknown maze progress format');
    }
    return Map<String, int>.from(saved['stars'] as Map);
  }

  Future<void> write(Map<String, int> stars) {
    final snapshot = jsonEncode({'version': 2, 'stars': stars});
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
