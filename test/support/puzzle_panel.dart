import 'package:dark_port/puzzle_console.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final puzzlePanelTabs = find.byKey(const ValueKey('lesson-readings-tabs'));

Future<void> showPuzzleInfo(WidgetTester tester) =>
    _selectTab(tester, PuzzlePanelTab.puzzle);

Future<void> showPuzzleParts(WidgetTester tester) =>
    _selectTab(tester, PuzzlePanelTab.parts);

Future<void> _selectTab(WidgetTester tester, PuzzlePanelTab tab) async {
  final active = tester.widget(puzzlePanelTabs);
  if (active is! SegmentedButton<PuzzlePanelTab>) {
    await tester.tap(
      find.descendant(
        of: puzzlePanelTabs,
        matching: find.text(tab == PuzzlePanelTab.puzzle ? 'Puzzle' : 'Parts'),
      ),
    );
    await tester.pumpAndSettle();
    return;
  }
  final tabs = active;
  if (tabs.selected.contains(tab)) return;
  final segment = tabs.segments.singleWhere((segment) => segment.value == tab);
  await tester.tap(find.byWidget(segment.label!));
  await tester.pumpAndSettle();
}
