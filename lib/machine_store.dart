import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'board_history.dart';
import 'machine.dart';

enum BendStep { source, sink, place, watch, finished }

class MachineLessons {
  final seen = <String>{};
  BendStep bend = BendStep.source;
}

class MachineProgress {
  final lessons = MachineLessons();
  final layouts = <String, Layout>{};
  final _histories = <String, BoardHistory<Layout>>{};

  bool hasStarted(String id) =>
      layouts.containsKey(id) ||
      (stars[id] ?? 0) & 1 != 0 ||
      (id == 'bend' && lessons.bend != BendStep.source);

  void recordLayout(String id, Layout layout) {
    // Keep an empty layout after a played board is cleared or reset.
    if (layout.isNotEmpty || layouts.containsKey(id)) layouts[id] = layout;
  }

  BoardHistory<Layout> historyFor(String id) => _histories.putIfAbsent(id, () {
    final history = BoardHistory<Layout>();
    // Older saves kept only the current arrangement. The empty starting
    // arrangement is the one previous state that can be recovered reliably.
    if (layouts[id]?.isNotEmpty == true) history.record({});
    return history;
  });

  // Bits 0, 1 and 2 record completion, the data token and the sheet challenge independently.
  final stars = <String, int>{};
  final _previouslyUnlocked = <String>{};
  int pace = 3;

  bool isUnlocked(List<MachineLevel> levels, int index) =>
      index == 0 ||
      _previouslyUnlocked.contains(levels[index].id) ||
      (stars[levels[index - 1].id] ?? 0) & 1 != 0 ||
      (stars[levels[index].id] ?? 0) & 1 != 0;

  Map<String, Object> toJson() => {
    'version': 4,
    'previouslyUnlocked': _previouslyUnlocked.toList(),
    'pace': pace,
    'introduced': lessons.seen.toList(),
    'bendStep': lessons.bend.name,
    'stars': stars,
    'layouts': {for (final e in layouts.entries) e.key: encodeLayout(e.value)},
    'histories': {
      for (final e in _histories.entries) e.key: e.value.toJson(encodeLayout),
    },
  };

  static MachineProgress read(
    Map<String, dynamic> data,
    List<MachineLevel> levels,
  ) {
    final version = data['version'];
    if (version != 1 && version != 2 && version != 3 && version != 4) {
      throw const FormatException('Unknown Machine save version');
    }
    final progress = MachineProgress();
    if ([2, 3, 5].contains(data['pace'])) progress.pace = data['pace'];
    final introduced = data['introduced'];
    if (introduced is List) {
      progress.lessons.seen.addAll(introduced.whereType<String>());
    }
    for (final step in BendStep.values) {
      if (step.name == data['bendStep']) progress.lessons.bend = step;
    }
    // Turn was already selected at the old tray-selection step.
    if (data['bendStep'] == 'turn') progress.lessons.bend = BendStep.place;
    for (final level in levels) {
      final marks = data['stars']?[level.id];
      if (marks is int) {
        progress.stars[level.id] = marks & 7;
        if (marks & 2 != 0) progress.lessons.seen.add('Data token');
      }
      Layout readLayout(Map<String, dynamic> saved) {
        // A revised sheet can put its token or a wall on a formerly open cell.
        final compatible = Map.of(saved)
          ..removeWhere((cell, _) => !level.allowsPart(parseCell(cell)));
        return decodeLayout(level, compatible);
      }

      final saved = data['layouts']?[level.id];
      if (saved is Map<String, dynamic>) {
        progress.layouts[level.id] = readLayout(saved);
      }
      final history = data['histories']?[level.id];
      if (history is Map<String, dynamic>) {
        Iterable<Layout> stack(String key) =>
            (history[key] as List).cast<Map<String, dynamic>>().map(readLayout);
        progress._histories[level.id] = BoardHistory(
          past: stack('past'),
          future: stack('future'),
        );
      }
      if (introduced == null && marks is int && marks & 1 != 0) {
        progress.lessons.seen.addAll(level.equipment);
      }
    }
    progress._previouslyUnlocked.addAll(
      (data['previouslyUnlocked'] as List? ?? []).whereType<String>(),
    );
    // Keep the next sheet a player had already opened in a former catalog.
    final formerSuccessors = switch (version) {
      1 => const {
        'faces': 'again',
        'alternate': 'reach',
        'reach': 'sustain',
        'sustain': 'over',
        'broadcast': 'mix',
      },
      2 => const {
        'exchange': 'again',
        'return-feed': 'reach',
        'reach': 'sustain',
        'sustain': 'last-charge',
        'last-charge': 'shared-charge',
        'shared-charge': 'over',
        'broadcast': 'mix',
        'mix': 'relay-bay',
      },
      3 => const {
        'phase-split': 'reach',
        'reach': 'sustain',
        'sustain': 'last-charge',
        'last-charge': 'shared-charge',
        'shared-charge': 'stepping-stones',
        'stepping-stones': 'far-bank',
        'broadcast': 'mix',
        'mix': 'relay-bay',
        'paired-channels': 'blind-landing',
      },
      _ => const <String, String>{},
    };
    for (final entry in formerSuccessors.entries) {
      if ((progress.stars[entry.key] ?? 0) & 1 != 0) {
        progress._previouslyUnlocked.add(entry.value);
      }
    }
    if (version != 4 && progress._previouslyUnlocked.contains('reach')) {
      progress._previouslyUnlocked.add('last-charge');
    }
    // Existing machines remain editable when upgrading a pre-lesson save.
    if ((progress.stars['bend'] ?? 0) & 1 != 0 ||
        (data['bendStep'] == null &&
            (progress.layouts['bend']?.isNotEmpty ?? false))) {
      progress.lessons.bend = BendStep.finished;
    }
    if (progress.lessons.bend == BendStep.watch) {
      progress.lessons.seen.add('Data token');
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
