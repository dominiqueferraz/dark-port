import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/light_fixtures.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';

int _totalStars(EndlessGroup group) => group.levels.fold(
  0,
  (total, level) =>
      total +
      1 +
      (level.parChallenge == null ? 0 : 1) +
      level.bonusStarConditions.length,
);

void main() {
  testWidgets('the group path shows star totals for open and locked groups', (
    tester,
  ) async {
    await pumpSilentGame(tester, MemoryStore());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    for (final group in EndlessGroup.values) {
      final card = find.byKey(ValueKey('endless-group-${group.name}'));
      final total = _totalStars(group);
      expect(
        find.descendant(of: card, matching: find.text('0/$total')),
        findsOneWidget,
      );
      final status = group == EndlessGroup.light ? 'Open' : 'Locked';
      expect(
        tester.getSemantics(find.bySemanticsLabel(group.title)).value,
        '$status. 0 of $total Solution Stars',
      );
    }
  });

  testWidgets('the group path counts saved completion, par and bonus stars', (
    tester,
  ) async {
    var progress = TutorialProgress.empty;
    for (final level in lightGroup.take(lightHalfPower.number)) {
      final win = level == lightLongWayRound
          ? lightServiceGapSave()
          : lightWinningSave(level);
      progress = progress.recordEndless(win);
    }
    final store = MemoryStore();
    await store.write(progress);
    await pumpSilentGame(tester, store);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('endless-group-light'));
    // Eight solved puzzles, one bonus route and one par challenge.
    expect(
      find.descendant(
        of: card,
        matching: find.text('10/${_totalStars(EndlessGroup.light)}'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
