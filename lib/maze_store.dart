import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'junction_maze.dart';

typedef MazeProgress = ({
  Map<String, int> stars,
  Set<String> opened,
  Set<String> acknowledged,
  Set<String> unlocked,
});

MazeSheet? prerequisiteFor(MazeSheet sheet) {
  if (sheet.slot > 1) return mazeGroups[sheet.group - 1].sheets[sheet.slot - 2];
  return sheet.group == 1 ? null : mazeGroups[sheet.group - 2].finale;
}

bool isMazeGroupOpen(
  MazeGroup group,
  Map<String, int> stars,
  Set<String> unlocked,
) {
  final prior = prerequisiteFor(group.sheets.first);
  return prior == null ||
      (stars[prior.progressId] ?? 0) & 1 != 0 ||
      group.sheets.any(
        (sheet) =>
            (stars[sheet.progressId] ?? 0) & 1 != 0 ||
            unlocked.contains(sheet.progressId),
      );
}

bool isMazeSheetOpen(
  MazeSheet sheet,
  Map<String, int> stars,
  Set<String> unlocked,
) {
  final prior = prerequisiteFor(sheet);
  return (stars[sheet.progressId] ?? 0) & 1 != 0 ||
      unlocked.contains(sheet.progressId) ||
      (sheet.slot == 1 &&
          isMazeGroupOpen(mazeGroups[sheet.group - 1], stars, unlocked)) ||
      (prior != null && (stars[prior.progressId] ?? 0) & 1 != 0);
}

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
        unlocked: <String>{},
      );
    }
    final saved = jsonDecode(await file.readAsString());
    if (saved is List) {
      final stars = {for (final id in saved.whereType<String>()) id: 1};
      return (
        stars: stars,
        opened: <String>{},
        acknowledged: <String>{},
        unlocked: _previousUnlocks(stars, {}),
      );
    }
    if (saved is! Map || !const {2, 3, 4}.contains(saved['version'])) {
      throw const FormatException('Unknown maze progress format');
    }
    final stars = Map<String, int>.from(saved['stars'] as Map);
    final opened = Set<String>.from(saved['opened'] as List? ?? []);
    return (
      stars: stars,
      opened: opened,
      acknowledged: Set<String>.from(saved['acknowledged'] as List? ?? []),
      unlocked: saved['version'] == 2
          ? _previousUnlocks(stars, opened)
          : {
              ...Set<String>.from(saved['unlocked'] as List? ?? []),
              // The former standalone sheet was open on a player's first visit.
              if (opened.contains(doubleSpiral.progressId)) doubleSpiral.progressId,
              // Saved Dispatch used to open Held Comparison directly.
              if (saved['version'] == 3 &&
                  ((stars['memory-saved-dispatch'] ?? 0) & 1) != 0)
                'memory-held-comparison',
            },
    );
  }

  // Preserve access across the lessons inserted between previously adjacent
  // sheets. An unlock carries neither stars nor a discovery in the Parts guide.
  static Set<String> _previousUnlocks(
    Map<String, int> stars,
    Set<String> opened,
  ) {
    const successors = {
      'return-crossing': '1.8',
      '1.8': 'bit-wheel',
      'coupled-return': 'carbon-copy',
      'hold-position': 'twin-needles',
      'halfway-round': 'change-of-shift',
      'return-passage': 'branch-second-exit',
      'branch-home-signal': 'radio-across-the-gap',
      'radio-across-the-gap': 'radio-within-reach',
      'radio-within-reach': 'radio-narrow-beam',
      'radio-narrow-beam': 'radio-two-channels',
      'radio-shared-channel': 'radio-remote-turn',
      'radio-crossed-channels': 'radio-second-call',
      'radio-second-call': 'radio-two-listeners',
      'radio-two-listeners': 'radio-round-trip',
      'radio-chain-of-custody': 'radio-call-signs',
    };
    return {
      ...opened,
      if (opened.isNotEmpty || stars.isNotEmpty) 'second-pass',
      for (final entry in successors.entries)
        if ((stars[entry.key] ?? 0) & 1 != 0) entry.value,
    };
  }

  Future<void> write(
    Map<String, int> stars, {
    Set<String> opened = const {},
    Set<String> acknowledged = const {},
    Set<String> unlocked = const {},
  }) {
    final snapshot = jsonEncode({
      'version': 4,
      'unlocked': unlocked.toList(),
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
