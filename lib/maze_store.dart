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
  Future<Set<String>> load() async {
    await _pending;
    final file = await _locate();
    if (!await file.exists()) return {};
    final saved = jsonDecode(await file.readAsString()) as List;
    return saved.whereType<String>().toSet();
  }

  Future<void> write(Set<String> completed) {
    final snapshot = jsonEncode(completed.toList()..sort());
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
