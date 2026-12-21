import 'dart:ui' as ui;

import 'package:dark_port/drafting_controls.dart' show SheetCompletionTick;
import 'package:dark_port/junction_maze.dart'
    show MazeGroup, MazeSheet, mazeGroups;
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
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
  bool inGroup = true,
  int completed = 10,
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
      inGroup: inGroup,
      groupNumber: group.number,
      focus: focus,
      stars: {
        for (final prior in mazeGroups.take(group.number - 1))
          prior.finale.progressId: 1,
        for (final level in group.sheets.take(completed)) level.progressId: 7,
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

  testWidgets(
    'completion marks the box without shifting numbers, art or captions',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final group = mazeGroups.first;
      final puzzle = group.sheets[5];
      for (final (size, scale) in const [
        (Size(852, 393), 1.0),
        (Size(678, 466), 1.5),
        (Size(951, 669), 1.0),
        (Size(1210, 834), 1.5),
      ]) {
        tester.view.physicalSize = size;
        for (final inGroup in [false, true]) {
          final target = inGroup
              ? card(puzzle)
              : find.byKey(const ValueKey('group-1'));
          Finder inside(Finder finder) =>
              find.descendant(of: target, matching: finder);
          final tick = inside(find.byType(SheetCompletionTick));
          final box = inside(find.byType(Ink));
          final number = inside(find.text(inGroup ? puzzle.number : '1'));
          final caption = inside(
            find.text((inGroup ? puzzle.title : group.title).toUpperCase()),
          );
          final content = [
            number,
            caption,
            if (!inGroup) inside(find.byType(Image)),
          ];
          Future<void> show(int completed) async {
            await tester.pumpWidget(
              register(
                group,
                scale: scale,
                inGroup: inGroup,
                completed: completed,
                focus: inGroup ? puzzle : null,
              ),
            );
            await tester.pumpAndSettle();
          }

          if (inGroup) {
            await show(puzzle.slot - 2);
            expect(tester.getCenter(number).dx, tester.getCenter(box).dx);
            expect(
              tester.getBottomLeft(number).dy,
              lessThan(tester.getTopLeft(inside(find.text('LOCKED'))).dy),
            );
          }
          final count = inGroup ? puzzle.slot : group.sheets.length;
          await show(count - 1);
          expect(tick, findsNothing);
          if (inGroup) {
            expect(tester.getCenter(number).dx, tester.getCenter(box).dx);
            expect(tester.widget<Text>(number).style!.fontSize, 21);
          }
          // Compare within the card, even when the register scrolls to the next puzzle.
          List<Rect> positions() => content
              .map(
                (child) => tester.getRect(child).shift(-tester.getTopLeft(box)),
              )
              .toList();
          final before = positions();
          await show(count);
          expect(tick, findsOneWidget);
          expect(
            tester.getTopLeft(tick),
            tester.getTopLeft(box) + const Offset(6, 6),
          );
          expect(positions(), before);
          expect(
            tester.getCenter(caption).dx,
            closeTo(tester.getCenter(box).dx, .01),
          );
        }
      }
    },
  );

  testWidgets('visible puzzle numbers stay centered with stars or a lock', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(951, 669);
    addTearDown(tester.view.reset);
    final group = mazeGroups.first;
    for (final scale in [1.0, 1.5]) {
      for (final style in [
        SheetStyle.harbourEnamel,
        SheetStyle.fiberConsoleDark,
      ]) {
        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: register(
              group,
              style: style,
              scale: scale,
              focus: group.sheets[10],
            ),
          ),
        );
        await tester.pumpAndSettle();
        // Two completed cards, the next playable puzzle and a locked one.
        final boxes = {
          for (final level in group.sheets.skip(8).take(4))
            level.number: tester.getRect(
              find.descendant(of: card(level), matching: find.byType(Ink)),
            ),
        };
        final surface = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundary),
        );
        await tester.runAsync(() async {
          const ratio = 4.0;
          final image = await surface.toImage(pixelRatio: ratio);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            for (final entry in boxes.entries) {
              final center = entry.value.center * ratio;
              // Only sample the number between the corner icons and the footer.
              final band = Rect.fromCenter(
                center: center,
                width: (entry.value.width - 16) * ratio,
                height: 21 * scale * ratio,
              );
              Rect? ink;
              for (var y = band.top.round(); y < band.bottom.round(); y++) {
                for (var x = band.left.round(); x < band.right.round(); x++) {
                  final green = bytes.getUint8((y * image.width + x) * 4 + 1);
                  if (style.isDark ? green < 128 : green > 145) continue;
                  final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
                  ink = ink?.expandToInclude(pixel) ?? pixel;
                }
              }
              expect(ink, isNotNull);
              final delta = (ink!.center - center) / ratio;
              final reason =
                  '${style.id} ${entry.key} at scale $scale, offset $delta';
              expect(delta.dx.abs(), lessThanOrEqualTo(.5), reason: reason);
              expect(delta.dy.abs(), lessThanOrEqualTo(.5), reason: reason);
            }
          } finally {
            image.dispose();
          }
        });
      }
    }
  });

  testWidgets('each sheet opens from its group as progress unlocks it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(951, 669));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final ids = <String>{};
    for (final group in mazeGroups) {
      for (final (completed, sheet) in group.sheets.indexed) {
        expect(ids.add(sheet.progressId), isTrue, reason: sheet.progressId);
        MazeSheet? opened;
        await tester.pumpWidget(
          register(group, completed: completed, onOpen: (level) => opened = level),
        );
        await tester.pumpAndSettle();
        await tester.tap(card(sheet));
        await tester.pumpAndSettle();
        expect(opened, same(sheet), reason: sheet.number);
      }
    }
  }, tags: 'archive');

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
  }, tags: 'archive');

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
