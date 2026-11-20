import 'package:dark_port/puzzle_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final puzzleAnnouncement = find.byKey(const ValueKey('puzzle-announcement'));
final puzzleResultStamp = find.byType(PuzzleResultStamp).hitTestable();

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
  expect(
    find.descendant(
      of: puzzleAnnouncement,
      matching: find.byType(FilledButton),
    ),
    findsNothing,
  );
  final dismiss = find.descendant(
    of: puzzleAnnouncement,
    matching: find.text('Dismiss'),
  );
  await tester.ensureVisible(dismiss);
  await tester.tap(dismiss);
  await tester.pumpAndSettle();
  expect(puzzleAnnouncement, findsNothing);
  if (result != null) {
    expect(puzzleResultStamp, findsOneWidget);
    expect(tester.widget<PuzzleResultStamp>(puzzleResultStamp).result, result);
  }
}
