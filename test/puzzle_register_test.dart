import 'package:dark_port/junction_maze.dart'
    show MazeGroup, MazeSheet, mazeGroups;
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/services.dart'
    show FontLoader, LogicalKeyboardKey, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder card(MazeSheet level) =>
    find.byKey(ValueKey('open-${level.progressId}'));

Widget register(
  MazeGroup group, {
  SheetStyle style = SheetStyle.fallback,
  double scale = 1,
  MazeSheet? focus,
  ValueChanged<MazeSheet>? onOpen,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: SheetLook(
    choice: SheetLookChoice(style: style.playerTheme),
    surface: style,
    child: SheetPicker(
      key: ValueKey(group.number),
      inGroup: true,
      groupNumber: group.number,
      focus: focus,
      stars: {
        for (final prior in mazeGroups.take(group.number - 1))
          prior.finale.progressId: 1,
        for (final level in group.sheets.take(10)) level.progressId: 7,
      },
      onOpen: onOpen ?? (_) {},
      onBack: () {},
      onGroup: (_) {},
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('DINish Condensed')
      ..addFont(rootBundle.load('assets/drafting/DINishCondensed-Medium.ttf'));
    await font.load();
  });

  testWidgets('each group winds through centered rows on Duo and tablet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (size, insets) in const [
      (Size(951, 669), FakeViewPadding(left: 55, right: 55, bottom: 21)),
      (Size(1210, 834), FakeViewPadding(top: 24, bottom: 20)),
    ]) {
      tester.view.physicalSize = size;
      tester.view.padding = insets;
      for (final style in SheetStyle.playerPalettes) {
        for (final group in mazeGroups) {
          await tester.pumpWidget(register(group, style: style));
          await tester.pumpAndSettle();
          final area = tester.getRect(find.byKey(const ValueKey('register')));
          final columns = group.sheets.length <= 21 ? 7 : 8;
          final bounds = group.sheets
              .map((level) => tester.getRect(card(level)))
              .toList();
          Rect? previous;
          for (var i = 0; i < bounds.length; i += columns) {
            final row = bounds.skip(i).take(columns).toList();
            final rect = row.reduce((a, b) => a.expandToInclude(b));
            expect(rect.intersect(area), rect);
            expect(rect.center.dx, closeTo(area.center.dx, 1));
            if (previous != null) {
              expect(rect.top, greaterThan(previous.bottom));
            }
            previous = rect;
            for (var j = 1; j < row.length; j++) {
              expect(row[j].top, row.first.top);
              if ((i ~/ columns).isOdd) {
                expect(row[j].right, lessThanOrEqualTo(row[j - 1].left));
              } else {
                expect(row[j].left, greaterThanOrEqualTo(row[j - 1].right));
              }
            }
          }
          final all = bounds.reduce((a, b) => a.expandToInclude(b));
          expect(all.center.dy, closeTo(area.center.dy, 1));
        }
      }
    }
  });

  testWidgets('accessibility and Tab follow puzzle order around a turn', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(951, 669));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final group = mazeGroups.first;
    MazeSheet? opened;
    await tester.pumpWidget(
      register(
        group,
        focus: group.sheets[7],
        onOpen: (level) => opened = level,
      ),
    );
    await tester.pumpAndSettle();
    final labels = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((node) => node.label)
        .where((label) => label.startsWith('1.'));
    expect(labels, [
      for (final level in group.sheets) '${level.number}. ${level.title}',
    ]);
    for (final index in [8, 9]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(opened, group.sheets[index]);
    }
  });

  testWidgets('folding and larger text keep the selected sheet reachable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final group = mazeGroups.first;
    final selected = group.sheets[10];
    for (final (size, scale) in const [
      (Size(678, 466), 1.0),
      (Size(951, 669), 1.0),
      (Size(951, 669), 1.5),
      (Size(678, 466), 1.5),
    ]) {
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(
        left: 55,
        right: 55,
        bottom: 21,
      );
      await tester.pumpWidget(register(group, focus: selected, scale: scale));
      await tester.pumpAndSettle();
      expect(card(selected).hitTestable(), findsOneWidget);
      final first = tester.getTopLeft(card(group.sheets.first));
      final last = tester.getTopLeft(card(group.sheets.last));
      if (size.width == 678) {
        expect(last.dy, first.dy);
        expect(last.dx, greaterThan(size.width));
      } else {
        expect(last.dy, greaterThan(first.dy));
      }
      await tester.ensureVisible(card(group.sheets.last));
      await tester.pumpAndSettle();
      expect(card(group.sheets.last).hitTestable(), findsOneWidget);
    }
  });
}
