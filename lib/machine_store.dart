import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'machine.dart';

class MachineProgress {
  final layouts = <String, Layout>{};
  // Bits 0, 1 and 2 record completion, the star cell and par independently.
  final stars = <String, int>{};
  int pace = 3;

  Map<String, Object> toJson() => {
    'version': 1,
    'pace': pace,
    'stars': stars,
    'layouts': {for (final e in layouts.entries) e.key: encodeLayout(e.value)},
  };

  static MachineProgress read(
    Map<String, dynamic> data,
    List<MachineLevel> levels,
  ) {
    if (data['version'] != 1) {
      throw const FormatException('Unknown Machine save version');
    }
    final progress = MachineProgress();
    if ([2, 3, 5].contains(data['pace'])) progress.pace = data['pace'];
    for (final level in levels) {
      final marks = data['stars']?[level.id];
      if (marks is int) progress.stars[level.id] = marks & 7;
      final saved = data['layouts']?[level.id];
      if (saved is Map<String, dynamic>) {
        progress.layouts[level.id] = decodeLayout(level, saved);
      }
    }
    return progress;
  }
}

class MachineStore {
  MachineStore({Future<File> Function()? locate})
    : _locate = locate ?? _defaultFile;
  final Future<File> Function() _locate;
  Future<void> _pending = Future.value();
  static Future<File> _defaultFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/machine-v1.json');
  Future<MachineProgress> load(List<MachineLevel> levels) async {
    await _pending;
    final file = await _locate();
    if (!await file.exists()) return MachineProgress();
    return MachineProgress.read(jsonDecode(await file.readAsString()), levels);
  }

  Future<void> write(MachineProgress progress) {
    final snapshot = jsonEncode(progress.toJson());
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
