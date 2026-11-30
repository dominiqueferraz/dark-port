import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';
import 'package:dark_port/machine_room.dart';
import 'package:dark_port/machine_drawing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/drafting_theme.dart';

Future<void> loadPuzzleFonts() async {
  await (FontLoader('DINish Condensed')
        ..addFont(
          rootBundle.load('assets/drafting/DINishCondensed-Regular.ttf'),
        )
        ..addFont(rootBundle.load('assets/drafting/DINishCondensed-Medium.ttf'))
        ..addFont(
          rootBundle.load('assets/drafting/DINishCondensed-SemiBold.ttf'),
        ))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadPuzzleFonts);
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  final refs = jsonDecode(
    File('test/fixtures/prototype-replays.json').readAsStringSync(),
  ) as List;
  Future<void> pumpRoom(
    WidgetTester tester,
    MachineLevel l, {
    Layout initial = const {},
    Size screen = const Size(667, 375),
    EdgeInsets safe = EdgeInsets.zero,
    double scale = 1,
    ValueChanged<int>? award,
    ValueChanged<Layout>? edited,
  }) async {
    await tester.binding.setSurfaceSize(screen);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          fontFamily: 'DINish Condensed',
          colorScheme: ColorScheme.fromSeed(
            seedColor: SheetStyle.paperSheet.ink,
            primary: SheetStyle.paperSheet.ink,
            surface: SheetStyle.paperSheet.paper,
          ),
        ),
        builder: (context, child) => RepaintBoundary(
          key: const ValueKey('sheet-capture'),
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(padding: safe, textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: MachineRoom(
          level: l,
          key: ValueKey(l.id),
          number: levels.indexOf(l) + 1,
          count: levels.length,
          initial: initial,
          stars: 0,
          pace: 5,
          onPace: (_) {},
          onLayout: edited ?? (_) {},
          onStars: award ?? (_) {},
          onBack: () {},
          onNext: () {},
        ),
      ),
    );
    await tester.pump();
  }

  Finder cell(Cell c) => find.byKey(ValueKey('cell-${c.x}-${c.y}'));
  for (final (i, l) in levels.indexed) {
    testWidgets('${l.title} opens and clears through the tray and grid', (
      tester,
    ) async {
      int awards = 0;
      Layout layout = {};
      await pumpRoom(
        tester,
        l,
        award: (v) => awards = v,
        edited: (v) => layout = v,
      );
      final row = refs.firstWhere(
        (r) => r['id'] == l.id && r['reference'] == 'ref',
      );
      final solution = decodeLayout(l, row['parts']);
      for (final entry in solution.entries) {
        final p = entry.value, c = entry.key;
        await tester.tap(find.byKey(ValueKey('tray-${p.part.code}')));
        await tester.pump();
        await tester.tap(cell(c));
        await tester.pump();
        expect(layout[c]?.part, p.part, reason: 'place at $c');
        for (
          var turn = 0;
          layout[c]!.direction != p.direction && turn < 4;
          turn++
        ) {
          await tester.tap(cell(c));
          await tester.pump();
        }
        expect(layout[c], p);
      }
      for (var t = 0; t <= (row['beats'] as List).length * 3 + 2; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(awards & 5, 5);
      expect(find.text('All sinks filled'), findsOneWidget);
      expect(find.text(i == 15 ? 'Finish' : 'Next'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('tray drag, move, removal, undo, redo, and clear restore stock', (
    tester,
  ) async {
    final l = levels.first;
    Layout layout = {};
    await pumpRoom(tester, l, edited: (v) => layout = v);
    final a = parseCell('2,1'), b = parseCell('4,1');
    final tray = find.byKey(const ValueKey('tray-T'));
    await tester.dragFrom(
      tester.getCenter(tray),
      tester.getCenter(cell(a)) - tester.getCenter(tray),
    );
    await tester.pump();
    expect(layout.containsKey(a), isTrue);
    await tester.dragFrom(
      tester.getCenter(cell(a)),
      tester.getCenter(cell(b)) - tester.getCenter(cell(a)),
    );
    await tester.pump();
    expect(layout.keys, [b]);
    await tester.dragFrom(
      tester.getCenter(cell(b)),
      tester.getCenter(tray) - tester.getCenter(cell(b)),
    );
    await tester.pump();
    expect(layout, isEmpty);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(layout.keys, [b]);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
    expect(layout, isEmpty);
    await tester.tap(cell(a));
    await tester.pump();
    await tester.tap(find.byTooltip('Clear'));
    await tester.pump();
    expect(layout, isEmpty);
  });
  testWidgets('canceling a tray drag preserves stock and history', (
    tester,
  ) async {
    Layout layout = {};
    await pumpRoom(tester, levels.first, edited: (v) => layout = v);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('tray-T'))),
    );
    await gesture.moveTo(tester.getCenter(cell(parseCell('5,1'))));
    await tester.pump();
    await gesture.cancel();
    await tester.pump();
    expect(layout, isEmpty);
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == 'Undo',
            ),
          )
          .onPressed,
      isNull,
    );
  });
  testWidgets(
    'a win at par and a separate star-cell win retain all three stars',
    (tester) async {
      final l = levels.first;
      var marks = 0;
      await pumpRoom(tester, l, award: (n) => marks = n);
      await tester.tap(cell(parseCell('5,1')));
      await tester.pump();
      for (var n = 0; n < 22; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(marks, 5);
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Clear'));
      await tester.pump();
      await tester.tap(cell(parseCell('3,1')));
      await tester.pump();
      await tester.tap(cell(parseCell('3,3')));
      await tester.pump();
      // The incoming bit travels south. Two quarter turns swing the default westward exit east.
      for (var n = 0; n < 2; n++) {
        await tester.tap(cell(parseCell('3,3')));
        await tester.pump();
      }
      for (var n = 0; n < 30; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(marks, 7);
      expect(find.text('Earlier solve'), findsOneWidget);
      expect(find.text('This run'), findsNWidgets(2));
    },
  );
  testWidgets('an incomplete edited machine reports the open sink once', (
    tester,
  ) async {
    final l = levels[2];
    await pumpRoom(tester, l);
    for (var t = 0; t < 60; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Run incomplete'), findsNothing);
    // A is on the initial path. An off-route Turn leaves B empty.
    await tester.tap(cell(parseCell('2,1')));
    await tester.pump();
    for (var t = 0; t < 60; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Run incomplete'), findsOneWidget);
    expect(find.text('Sink B'), findsOneWidget);
    expect(find.text('Sink A'), findsNothing);
    await expectLater(
      find.byKey(const ValueKey('sheet-capture')),
      matchesGoldenFile('goldens/machine/failure.png'),
    );
    await tester.tap(find.text('Adjust machine'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (var t = 0; t < 60; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Run incomplete'), findsNothing);
    expect(find.byTooltip('Undo'), findsOneWidget);
  });
  testWidgets(
    'the corner stars and completion show independent award conditions',
    (tester) async {
      final l = levels[2],
          ref = refs.firstWhere(
            (r) => r['id'] == l.id && r['reference'] == 'ref',
          );
      await pumpRoom(tester, l, initial: decodeLayout(l, ref['parts']));
      final corner = find.byKey(const ValueKey('puzzle-solution-stars'));
      final fit = find.byTooltip('Zoom in');
      expect(tester.getCenter(corner).dx, lessThan(tester.getCenter(fit).dx));
      await tester.tap(corner);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Not yet earned'), findsNWidgets(3));
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      for (var t = 0; t < 30; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('All sinks filled'), findsOneWidget);
      expect(find.text('This run'), findsNWidgets(2));
      expect(find.text('Not yet earned'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/completion.png'),
      );
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(corner);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Earned'), findsNWidgets(2));
      expect(find.text('Not yet earned'), findsOneWidget);
    },
  );
  testWidgets('a live repeating route identifies the unfinished sink', (
    tester,
  ) async {
    final l = MachineLevel.fromJson({
      'id': 'recirculate',
      'title': 'Loop',
      'goal': 'Fill A.',
      'tip': '',
      'rows': ['>....', '.....', '....A'],
      'stock': {'T': 4},
      'par': 4,
      'star': '4,1',
      'want': {
        'A': [1],
      },
    });
    final loop = decodeLayout(l, {
      '1,0': ['T', 0],
      '3,0': ['T', 1],
      '3,2': ['T', 2],
      '1,2': ['T', 3],
    });
    await pumpRoom(tester, l, initial: loop);
    for (var t = 0; t < 100; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.text('The bits are circulating without filling another slot.'),
      findsOneWidget,
    );
    expect(find.text('Sink A'), findsOneWidget);
  });
  testWidgets(
    'the frame fills a short phone while tray tools and corner awards stay accessible',
    (tester) async {
      await pumpRoom(
        tester,
        levels.last,
        screen: const Size(568, 320),
        safe: const EdgeInsets.fromLTRB(24, 0, 24, 15),
        scale: 1.5,
      );
      final frame = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is DraftingSheetFrame,
      );
      expect(tester.getRect(frame).top, 0);
      expect(tester.getRect(frame).bottom, 320);
      final stars = find.byKey(const ValueKey('puzzle-solution-stars'));
      final position = tester.getCenter(stars);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(tester.getCenter(stars), position);
      for (final part in levels.last.stock.keys) {
        final tile = find.byKey(ValueKey('tray-${part.code}'));
        await tester.ensureVisible(tile);
        await tester.pump();
        expect(tile.hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Paper schematic renders the inline obstruction and its bypass', (
    tester,
  ) async {
    final l = levels[2],
        ref = refs.firstWhere(
          (r) => r['id'] == l.id && r['reference'] == 'ref',
        );
    await pumpRoom(tester, l, initial: decodeLayout(l, ref['parts']));
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MachineDrawing,
      ),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MachineRoom),
      matchesGoldenFile('goldens/machine/in-line.png'),
    );
  });
}
