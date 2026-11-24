import 'dart:ui' show Offset, SemanticsAction, Size;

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
  testWidgets('the groups page ends with a scrollable, read-only notice', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpSilentGame(tester, MemoryStore());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(400, 320));
    await tester.pumpAndSettle();

    final path = find.byKey(const ValueKey('endless-group-line'));
    final notice = find.text('New levels are coming');
    final lastGroup = find.byKey(
      ValueKey('endless-group-${EndlessGroup.values.last.name}'),
    );
    expect(notice.hitTestable(), findsNothing);
    await tester.drag(path, const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(notice.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(notice).left,
      greaterThan(tester.getRect(lastGroup).center.dx),
    );
    expect(
      tester
          .getSemantics(notice)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );

    await tester.drag(path, const Offset(250, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('endless-group-light')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('endless-level-line')), findsOneWidget);
    expect(notice, findsNothing);
  });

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
