import 'package:dark_port/puzzle_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'puzzle_panel.dart';

final puzzleAnnouncement = find.byKey(const ValueKey('puzzle-announcement'));
final puzzleResultStamp = find.byType(PuzzleResultStamp).hitTestable();

Finder puzzleFailureWithMessage(String message) => find.byWidgetPredicate(
  (widget) => widget is PuzzleFailureRow && widget.message.contains(message),
);

Future<void> dismissPuzzleAnnouncement(
  WidgetTester tester, {
  String title = 'Puzzle solved',
}) async {
  await tester.pumpAndSettle();
  expect(puzzleAnnouncement, findsOneWidget);
  expect(
    find.descendant(of: puzzleAnnouncement, matching: find.text(title)),
    findsOneWidget,
  );
  final result = switch (title) {
    'Puzzle solved' => PuzzleResult.passed,
    'Puzzle failed' => PuzzleResult.failed,
    _ => null,
  };
  expect(
    find.descendant(
      of: puzzleAnnouncement,
      matching: find.byType(PuzzleResultStamp),
    ),
    result == null ? findsNothing : findsOneWidget,
  );
  if (result != null) {
    expect(
      find.descendant(
        of: puzzleAnnouncement,
        matching: find.text(result.label),
      ),
      findsOneWidget,
    );
  }
  final dismiss = find.descendant(
    of: puzzleAnnouncement,
    matching: find.byTooltip('Dismiss'),
  );
  expect(dismiss, findsOneWidget);
  expect(
    find.descendant(of: dismiss, matching: find.byIcon(Icons.close)),
    findsOneWidget,
  );
  final returnToParts = find
      .byKey(const ValueKey('landscape-lesson-readings'))
      .evaluate()
      .isNotEmpty;
  await tester.ensureVisible(dismiss);
  await tester.tap(dismiss);
  await tester.pumpAndSettle();
  expect(puzzleAnnouncement, findsNothing);
  if (result != null) {
    final stamp = find.byType(PuzzleResultStamp);
    final goal = find.byKey(const ValueKey('puzzle-objective'));
    if (goal.evaluate().isNotEmpty) {
      if (result == PuzzleResult.passed) {
        expect(find.descendant(of: goal, matching: stamp), findsOneWidget);
      } else {
        final reason = find.byType(PuzzleFailureRow);
        expect(find.descendant(of: reason, matching: stamp), findsOneWidget);
        expect(
          tester.getTopLeft(reason).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(goal).dy),
        );
      }
    }
    await tester.ensureVisible(stamp);
    await tester.pumpAndSettle();
    expect(puzzleResultStamp, findsOneWidget);
    expect(tester.widget<PuzzleResultStamp>(puzzleResultStamp).result, result);
    if (returnToParts) await showPuzzleParts(tester);
  }
}
