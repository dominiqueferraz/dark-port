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
        unlocked: {
          ..._previousUnlocks(stars, {}),
          ..._revisionUnlocks(stars),
          if (_hadHomeSignalAccess(stars)) 'branch-home-signal',
        },
      );
    }
    if (saved is! Map || !const {2, 3, 4, 5, 6, 7, 8}.contains(saved['version'])) {
      throw const FormatException('Unknown maze progress format');
    }
    final version = saved['version'] as int;
    final stars = Map<String, int>.from(saved['stars'] as Map);
    if (version < 7) {
      // Initial Value replaced its old T1 route star with a different route.
      if (stars['memory-initial-value'] case final marks?) {
        stars['memory-initial-value'] = marks & ~2;
      }
    }
    if (version < 8) {
      // The old south-inlet star and the two Dock Receipt bonuses score
      // different routes on the revised boards. Keep Delivery on both.
      if (stars['change-bit'] case final marks?) {
        stars['change-bit'] = marks & ~2;
      }
      if (stars['dock-receipt'] case final marks?) {
        stars['dock-receipt'] = marks & 1;
      }
    }
    final opened = Set<String>.from(saved['opened'] as List? ?? []);
    return (
      stars: stars,
      opened: opened,
      acknowledged: Set<String>.from(saved['acknowledged'] as List? ?? []),
      unlocked: {
        if (version == 2)
          ..._previousUnlocks(stars, opened)
        else
          ...Set<String>.from(saved['unlocked'] as List? ?? []),
        if (version < 5) ...opened,
        if (version < 5) ..._revisionUnlocks(stars),
        if (version < 6 && _hadHomeSignalAccess(stars)) 'branch-home-signal',
        // Saved Dispatch used to open Held Comparison directly.
        if (version == 3 && ((stars['memory-saved-dispatch'] ?? 0) & 1) != 0)
          'memory-held-comparison',
      },
    );
  }

  // Crossed Dispatch previously unlocked Home Signal directly.
  static bool _hadHomeSignalAccess(Map<String, int> stars) =>
      ((stars['branch-crossed-dispatch'] ?? 0) & 1) != 0;

  // Only the previous prerequisite edges that changed. Older stars keep
  // their previously available next sheets when the route order is revised.
  static const _beforeProgressionRevision = {
    'branch-signed-return': 'branch-quarter-shift',
    'branch-home-signal': 'latch-loop',
    'polarity-loop': 'spiral-relay',
    'radio-common-bearing': 'radio-harbour-exchange',
    'radio-harbour-exchange': 'radio-selective-hearing',
    'radio-quiet-crossing': 'radio-return-band',
    'radio-beat-exchange': 'radio-last-broadcast',
    'memory-either-high': 'memory-saved-dispatch',
    'memory-four-samples': 'memory-sum-carry',
    'memory-pilot-loop': 'memory-witness-pair',
    'memory-twin-aerials': 'memory-watch-change',
    'memory-watch-change': 'memory-running-difference',
    'memory-running-difference': 'memory-relief-watch',
    'memory-counterweight': 'memory-proof-of-carry',
    'memory-receipt-carrier': 'memory-split-verdict',
    'memory-split-verdict': 'memory-exchange-register',
    'memory-exchange-register': 'memory-held-comparison',
    'memory-held-comparison': 'memory-two-reports',
    'memory-two-reports': 'memory-final-dispatch',
    'rail-second-sailing': 'rail-held-at-dock',
    'rail-berth-ledger': 'rail-port-authority',
    'rail-port-authority': 'rail-traveling-bend',
    'rail-traveling-bend': 'rail-double-transfer',
    'rail-double-transfer': 'rail-waiting-ferry',
    'rail-waiting-ferry': 'rail-stop-check',
  };

  static Iterable<String> _revisionUnlocks(Map<String, int> stars) sync* {
    for (final edge in _beforeProgressionRevision.entries) {
      if ((stars[edge.key] ?? 0) & 1 != 0) yield edge.value;
    }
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
      'version': 8,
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
