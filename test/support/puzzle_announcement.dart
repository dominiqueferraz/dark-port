import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final puzzleAnnouncement = find.byKey(const ValueKey('puzzle-announcement'));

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
}
