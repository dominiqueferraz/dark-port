import 'package:dark_port/drafting_controls.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;

import 'package:dark_port/localization.dart';
import 'package:dark_port/machine.dart';
import 'package:dark_port/board_history.dart';
import 'package:dark_port/machine_store.dart';
import 'package:dark_port/machine_room.dart';
import 'package:dark_port/machine_result.dart';
import 'package:dark_port/machine_objectives.dart';

import '../tool/tune_levels.dart' show renderObjective, storedRoute;

import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/puzzle_brief.dart';
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/machine_drawing.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:dark_port/watercolour_rules.dart';
import 'package:dark_port/watercolour_icons.dart';
import 'package:dark_port/title_cover.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:dark_port/sheet_style.dart';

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
  setUpAll(() async {
    await loadPuzzleFonts();
    await WatercolourArt.load();
  });
  final levels = MachineLevel.catalog(
    File('assets/machine/levels.json').readAsStringSync(),
  );
  final refs = jsonDecode(
    File('test/fixtures/sheet-replays.json').readAsStringSync(),
  ) as List;
  Future<void> pumpRoom(
    WidgetTester tester,
    MachineLevel l, {
    Layout initial = const {},
    BoardHistory<Layout>? history,
    int stars = 0,
    bool previouslyStarted = false,
    MachineLessons? lessons,
    VoidCallback? home,
    Size screen = const Size(667, 375),
    EdgeInsets safe = EdgeInsets.zero,
    double scale = 1,
    Locale? locale,
    SheetStyle sheet = SheetStyle.paperSheet,
    ValueChanged<int>? award,
    ValueChanged<int>? onPace,
    ValueChanged<Layout>? edited,
  }) async {
    await tester.binding.setSurfaceSize(screen);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: GameLanguage.supportedLocales,
        localizationsDelegates: const [
          GameStrings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: ThemeData(
          fontFamily: 'DINish Condensed',
          colorScheme: ColorScheme.fromSeed(
            seedColor: sheet.ink,
            primary: sheet.ink,
            surface: sheet.paper,
            brightness: sheet.brightness,
            onSurface: sheet.usesFiberConsole ? sheet.ink : null,
          ),
        ),
        builder: (context, child) => RepaintBoundary(
          key: const ValueKey('sheet-capture'),
          child: SheetLook(
            choice: SheetLookChoice(style: sheet),
            child: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: safe, textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
          ),
        ),
        home: MachineRoom(
          level: l,
          key: ValueKey(l.id),
          number: levels.indexOf(l) + 1,
          sheetNumber: levels.contains(l)
              ? levels.sheetNumber(levels.indexOf(l))
              : '1.1',
          count: levels.length,
          initial: initial,
          previouslyStarted: previouslyStarted,
          history: history ?? BoardHistory<Layout>(),
          stars: stars,
          pace: 5,
          lessons:
              lessons ??
              (MachineLessons()
                ..bend = BendStep.finished
                ..seen.addAll(l.equipment)),
          onLessonChanged: () {},
          onPace: onPace ?? (_) {},
          onLayout: edited ?? (_) {},
          onStars: award ?? (_) {},
          onBack: () {},
          onSettings: () {},
          onNext: () {},
          onHome: home ?? () {},
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> startSavedRoute(
    WidgetTester tester,
    MachineLevel level,
    Layout layout, {
    ValueChanged<int>? award,
    ValueChanged<Layout>? edited,
    VoidCallback? home,
  }) async {
    await pumpRoom(
      tester,
      level,
      history: BoardHistory<Layout>(future: [layout]),
      award: award,
      edited: edited,
      home: home,
    );
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();
  }

  ScrollableState helpScroll(WidgetTester tester) =>
      tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Scrollable),
        ),
      );

  bool editEnabled(WidgetTester tester, String label) =>
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == label,
            ),
          )
          .onPressed !=
      null;

  testWidgets('a target digit stays legible on the frame its socket fills', (
    tester,
  ) async {
    for (final sheet in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
      for (final digit in [0, 1]) {
        for (final filled in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: SheetLook(
                choice: SheetLookChoice(style: sheet),
                child: Center(child: PuzzleDigitSocket(digit, filled: filled)),
              ),
            ),
          );
          final socket = find.byType(PuzzleDigitSocket);
          final box = tester.widget<DecoratedBox>(
            find.descendant(of: socket, matching: find.byType(DecoratedBox)),
          );
          final background = Color.alphaBlend(
            (box.decoration as BoxDecoration).color!,
            sheet.paper,
          );
          final text = tester.widget<Text>(
            find.descendant(of: socket, matching: find.text('$digit')),
          );
          final luminance = [
            background.computeLuminance(),
            text.style!.color!.computeLuminance(),
          ]..sort();
          expect(
            (luminance.last + .05) / (luminance.first + .05),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    }
  });

  testWidgets(
    'the sheet register stamps completed sheets and focuses the last sheet on return',
    (tester) async {
      final progress = MachineProgress()
        ..stars.addAll({'bend': 5, 'behind': 7});
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      int? opened;
      String? selected;
      Future<void> show(String? group, [int? focus]) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'DINish Condensed'),
            home: SheetPicker(
              key: ValueKey((group, focus)),
              group: group,
              onGroup: (g) => selected = g,
              levels: levels,
              progress: progress,
              focus: focus,
              onBack: () {},
              onOpen: (i) => opened = i,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Finder starsOn(String card, IconData icon) => find.descendant(
        of: find.byKey(ValueKey(card)),
        matching: find.byIcon(icon),
      );

      await show(null);
      expect(find.text('ENDLESS MODE'), findsOneWidget);
      expect(find.text('2 of ${levels.length} complete'), findsOneWidget);
      expect(find.byKey(const ValueKey('open-bend')), findsNothing);
      final routingCount = levels.where((l) => l.group == 'Routing').length;
      expect(find.text(' 5 / ${routingCount * 3}'), findsOneWidget);
      final lockedGroup = find.byKey(const ValueKey('group-Antennas'));
      expect(tester.widget<InkWell>(lockedGroup).onTap, isNull);
      expect(starsOn('group-Routing', Icons.star_border), findsOneWidget);
      expect(starsOn('group-Antennas', Icons.star_border), findsOneWidget);
      await expectLater(
        find.byType(SheetPicker),
        matchesGoldenFile('goldens/machine/groups.png'),
      );
      await tester.tap(find.byKey(const ValueKey('group-Routing')));
      expect(selected, 'Routing');
      await show(selected);
      expect(find.text('ROUTING'), findsOneWidget);
      expect(find.text('2 of $routingCount complete'), findsOneWidget);
      expect(find.text('DONE'), findsNWidgets(2));
      expect(find.byType(SheetDoneBadge), findsNWidgets(2));
      expect(find.text('1.3'), findsOneWidget);
      expect(starsOn('open-bend', Icons.star), findsNWidgets(2));
      expect(starsOn('open-bend', Icons.star_border), findsOneWidget);
      expect(starsOn('open-behind', Icons.star), findsNWidgets(3));
      expect(starsOn('open-faces', Icons.star_border), findsNWidgets(3));
      expect(find.byKey(const ValueKey('open-mix')), findsNothing);
      expect(
        tester.widget<InkWell>(find.byKey(const ValueKey('open-faces'))).onTap,
        isNull,
      );
      await expectLater(
        find.byType(SheetPicker),
        matchesGoldenFile('goldens/machine/sheets.png'),
      );
      final antennasEnd = levels.lastIndexWhere(
        (level) => level.group == 'Antennas',
      );
      progress.stars[levels[antennasEnd - 1].id] = 1;
      await show(null);
      await tester.tap(lockedGroup);
      expect(selected, 'Antennas');
      await show(selected, antennasEnd);
      expect(find.text(levels.sheetNumber(antennasEnd)), findsOneWidget);
      final last = find.byKey(ValueKey('open-${levels[antennasEnd].id}'));
      await tester.tap(last.hitTestable());
      expect(opened, antennasEnd);

      for (final level in levels.where((level) => level.group == 'Routing')) {
        progress.stars[level.id] = 7;
      }
      progress.stars['bend'] = 5;
      await show(null);
      expect(
        find.text(' ${routingCount * 3 - 1} / ${routingCount * 3}'),
        findsOneWidget,
      );
      expect(starsOn('group-Routing', Icons.star_border), findsOneWidget);
      progress.stars['bend'] = 7;
      await show(null);
      expect(starsOn('group-Routing', Icons.star), findsOneWidget);
    },
  );
  testWidgets('the station cover has four matching icon buttons', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'DINish Condensed'),
        home: TitleCover(onPlay: () {}, onHelp: () {}, onSettings: () {}),
      ),
    );
    await tester.pumpAndSettle();
    for (final (label, icon) in [
      ('Play', Icons.play_arrow),
      ('Maze prototype', Icons.rotate_right),
      ('How to play', Icons.help_outline),
      ('Settings', Icons.settings_outlined),
    ]) {
      final button = find.widgetWithText(OutlinedButton, label);
      expect(button.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: button, matching: find.byIcon(icon)),
        findsOneWidget,
      );
    }
    await expectLater(
      find.byType(TitleCover),
      matchesGoldenFile('goldens/machine/cover.png'),
    );
  });
  for (final (id, golden, sheet) in [
    ('mix', 'standing-by', SheetStyle.paperSheet),
    ('sustain', 'keep-going', SheetStyle.paperSheet),
    ('mix', 'standing-by-console', SheetStyle.fiberConsole),
    ('sustain', 'keep-going-console', SheetStyle.fiberConsole),
  ]) {
    testWidgets('parts on $golden match the board and tray artwork', (
      tester,
    ) async {
      final level = levels.firstWhere((level) => level.id == id);
      final ref = refs.firstWhere(
        (r) => r['id'] == id && r['reference'] == 'starRef',
      );
      await pumpRoom(
        tester,
        level,
        stars: 3,
        initial: decodeLayout(level, ref['parts']),
        sheet: sheet,
      );
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/$golden.png'),
      );
    });
  }
  for (final (golden, sheet) in [
    ('turned-mirror', SheetStyle.paperSheet),
    ('turned-mirror-console', SheetStyle.fiberConsole),
  ]) {
    testWidgets('the mirror changes diagonals on ${sheet.name}', (
      tester,
    ) async {
      final level = levels.firstWhere((level) => level.id == 'faces');
      final ref = refs.firstWhere(
        (r) => r['id'] == level.id && r['reference'] == 'starRef',
      );
      final mirrors = decodeLayout(level, ref['parts']);
      final target = mirrors.keys.first;
      await pumpRoom(tester, level, initial: mirrors, stars: 1, sheet: sheet);
      await tester.tap(find.byKey(ValueKey('cell-${target.x}-${target.y}')));
      await tester.pump(const Duration(milliseconds: 350));
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/$golden.png'),
      );
    });
  }
  Finder dialogSurface() => find.descendant(
    of: find.byType(Dialog),
    matching: find.byWidgetPredicate(
      (w) => w is Material && w.type == MaterialType.card,
    ),
  );
  Finder cell(Cell c) => find.byKey(ValueKey('cell-${c.x}-${c.y}'));
  Finder dialogStars(bool filled) => find.descendant(
    of: find.byType(Dialog),
    matching: find.byIcon(filled ? Icons.star : Icons.star_border),
  );

  testWidgets(
    'Bend teaches each action, resumes and finishes through a real run',
    (tester) async {
      final lessons = MachineLessons();
      final l = levels.first;
      Layout layout = {};
      await pumpRoom(tester, l, lessons: lessons, edited: (v) => layout = v);
      await tester.tap(cell(parseCell('2,1')));
      expect(lessons.bend, BendStep.source);
      expect(find.text('Beat 0'), findsNothing);
      expect(layout, isEmpty);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(find.byTooltip('Fit board'), findsOneWidget);
      await tester.tap(find.byTooltip('Fit board'));
      await tester.pump();
      expect(
        tester.widget<Semantics>(cell(l.sources.first.at)).properties.onTap,
        isNull,
      );
      await tester.tap(cell(l.sources.first.at));
      await tester.pump();
      expect(lessons.bend, BendStep.source);
      await tester.tap(find.text('Next').hitTestable());
      await tester.pump();
      expect(lessons.bend, BendStep.sink);
      await tester.pumpWidget(const SizedBox());
      await pumpRoom(tester, l, lessons: lessons, edited: (v) => layout = v);
      expect(find.text('Tutorial · 2 of 4'), findsOneWidget);
      expect(
        tester.widget<Semantics>(cell(l.sinks.first.at)).properties.onTap,
        isNull,
      );
      await tester.tap(find.text('Next').hitTestable());
      await tester.pump();
      expect(lessons.seen, {'Source', 'Sink'});
      for (var n = 0; n < 5; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/tutorial.png'),
      );
      await tester.tap(cell(parseCell('2,1')));
      expect(layout, isEmpty);
      final turn = cell(parseCell('5,1'));
      final next = find.widgetWithText(OutlinedButton, 'Next').hitTestable();
      await tester.tap(turn);
      await tester.dragFrom(
        tester.getCenter(find.byKey(const ValueKey('tray-T'))),
        tester.getCenter(turn) -
            tester.getCenter(find.byKey(const ValueKey('tray-T'))),
      );
      await tester.pump();
      expect(layout, isEmpty);
      expect(editEnabled(tester, 'Reset'), isFalse);
      await tester.tap(next);
      await tester.pump();
      expect(find.text('Next'), findsNothing);
      expect(layout, isEmpty);
      await tester.tap(turn);
      await tester.pump();
      expect(layout[parseCell('5,1')]?.direction, 0);
      expect(lessons.bend, BendStep.watch);
      expect(editEnabled(tester, 'Play'), isFalse);
      expect(
        find.text(
          'Tap Turn until it points down toward A to start. A bit collects the token if it crosses its cell.',
        ),
        findsOneWidget,
      );
      await tester.tap(turn);
      await tester.pump(const Duration(seconds: 2));
      expect(layout[parseCell('5,1')]?.direction, 0);
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      expect(editEnabled(tester, 'Undo'), isFalse);
      await tester.tap(next);
      await tester.pump();
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(lessons.bend, BendStep.place);
      await tester.tap(next);
      await tester.pump();
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();
      expect(lessons.seen, {'Source', 'Sink', 'Turn', 'Data token'});
      await tester.tap(next);
      await tester.pump();
      await tester.tap(turn);
      await tester.pump();
      expect(layout[parseCell('5,1')]?.direction, 1);
      await tester.pumpWidget(const SizedBox());
      await pumpRoom(tester, l, initial: layout, lessons: lessons);
      expect(find.text('Beat 0'), findsNothing);
      expect(editEnabled(tester, 'Play'), isFalse);
      expect(
        find.text(
          'Tap Play below the tray to start. A bit collects the token if it crosses its cell.',
        ),
        findsOneWidget,
      );
      await tester.tap(next);
      await tester.pump();
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      expect(editEnabled(tester, 'Play'), isTrue);
      await tester.tap(find.byTooltip('Play'));
      await tester.pump();
      expect(lessons.bend, BendStep.watch);
      expect(find.text('Tutorial · 4 of 4'), findsNothing);
      for (var t = 0; t < 28; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('All sinks filled'), findsOneWidget);
      expect(lessons.bend, BendStep.finished);
    },
  );

  testWidgets('Next stays reachable above and below the cell with large text', (
    tester,
  ) async {
    const locale = Locale('pt', 'BR');
    await tester.runAsync(() => GameStrings.delegate.load(locale));
    await pumpRoom(
      tester,
      levels.first,
      lessons: MachineLessons(),
      screen: const Size(568, 320),
      scale: 1.8,
      locale: locale,
      sheet: SheetStyle.fiberConsole,
    );
    final strings = GameStrings.of(tester.element(find.byType(MachineRoom)));
    final next = find.widgetWithText(OutlinedButton, strings.translate('Next'));
    for (final step in [BendStep.source, BendStep.sink, BendStep.place]) {
      final scroll = find.byKey(ValueKey(step));
      final button = tester.getRect(next);
      expect(button.height, greaterThanOrEqualTo(44));
      expect(button.top, greaterThan(tester.getRect(scroll).bottom));
      expect(next.hitTestable(), findsOneWidget);
      await tester.drag(scroll, const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(tester.getRect(next), button);
      await tester.tap(next);
      await tester.pump();
    }
    expect(next, findsNothing);
  });

  testWidgets(
    'an unfinished sheet waits for a placement before its first beat',
    (tester) async {
      final level = levels[1];
      await pumpRoom(tester, level);
      await tester.tap(find.byKey(const ValueKey('tray-T')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      await tester.tap(cell(const Cell(4, 2)));
      await tester.pump();
      expect(find.text('Beat 0'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Beat 1'), findsOneWidget);
    },
  );
  testWidgets(
    'first-use notes follow the equipment encountered across sheets',
    (tester) async {
      void expectAlignedSymbol(String name) {
        final dialog = find.byType(Dialog);
        final symbol = find.descendant(
          of: dialog,
          matching: find.byWidgetPredicate(
            (widget) => switch (widget) {
              CustomPaint(painter: EquipmentDrawing(name: final part)) =>
                part == name,
              _ => false,
            },
          ),
        );
        final title = find.descendant(of: dialog, matching: find.text(name));
        expect(
          tester.getCenter(symbol).dy,
          closeTo(tester.getCenter(title).dy, .1),
        );
      }

      final lessons = MachineLessons();
      final l = levels[2];
      await pumpRoom(tester, l, lessons: lessons);
      expect(find.text('New on this sheet'), findsOneWidget);
      expect(find.text(Part.copy.rule), findsOneWidget);
      expectAlignedSymbol('Copy');
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(lessons.seen, l.equipment.toSet());
      await pumpRoom(
        tester,
        levels.first,
        lessons: lessons..bend = BendStep.finished,
      );
      expect(find.text('New on this sheet'), findsNothing);
      await tester.tap(find.byTooltip('Parts guide'));
      await tester.pump();
      expect(find.text('Signals'), findsNothing);
      expect(find.text('Board'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      final guideFrame = tester.getRect(dialogSurface());
      final closePosition = tester.getRect(find.byTooltip('Close'));
      await tester.tap(find.text('Routing'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.getRect(dialogSurface()), guideFrame);
      expect(tester.getRect(find.byTooltip('Close')), closePosition);
      expect(find.text(Part.copy.rule), findsOneWidget);
      expect(find.text(Part.mirror.rule), findsNothing);
      expectAlignedSymbol('Turn');
      expectAlignedSymbol('Copy');
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/parts-guide.png'),
      );
      expect(
        find.descendant(of: find.byType(Dialog), matching: find.text('Copy')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await pumpRoom(
        tester,
        levels[4],
        lessons: lessons,
        sheet: SheetStyle.fiberConsole,
      );
      expect(
        find.text(
          'A wall is a striped metal plate. It stops any bit that hits it.',
        ),
        findsOneWidget,
      );
      expectAlignedSymbol('Wall');
      expect(find.text(Part.turn.rule), findsNothing);
    },
  );

  for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
    testWidgets('storage, switching and logic guide entries on ${style.name}', (
      tester,
    ) async {
      final level = levels.singleWhere((level) => level.id == 'sum-and-carry');
      final lessons = MachineLessons()..bend = BendStep.finished;
      for (final sheet in levels) {
        lessons.seen.addAll(sheet.equipment);
      }
      await pumpRoom(tester, level, lessons: lessons, sheet: style);
      await tester.tap(find.byTooltip('Parts guide'));
      await tester.pumpAndSettle();
      for (final (tab, parts) in [
        ('Memory', [Part.register, Part.buffer, Part.queue]),
        ('Routing', [Part.toggle, Part.sorter]),
        ('Logic', [Part.and, Part.or, Part.xor, Part.coincidence]),
        ('Signals', [Part.relay, Part.edgeDetector, Part.delay]),
      ]) {
        final tabLabel = find.widgetWithText(Tab, tab);
        await tester.ensureVisible(tabLabel);
        await tester.tap(tabLabel);
        await tester.pumpAndSettle();
        for (final part in parts) {
          final rule = find.text(part.rule);
          await tester.ensureVisible(rule);
          expect(rule.hitTestable(), findsOneWidget);
        }
        if (tab == 'Logic') expect(find.text(gatePorts), findsOneWidget);
      }
    });
  }

  testWidgets('the play-screen help illustrates the route one step at a time', (
    tester,
  ) async {
    await pumpRoom(tester, levels.first, lessons: MachineLessons());
    await tester.tap(find.byTooltip('Parts guide'));
    await tester.pump();
    expect(find.text('Board'), findsOneWidget);
    expect(find.text('Routing'), findsNothing);
    final guide = find.byType(Dialog);
    expect(
      find.descendant(of: guide, matching: find.text('Source')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: guide, matching: find.text('Sink')),
      findsNothing,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byTooltip('How to play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final frame = tester.getRect(dialogSurface());
    final closePosition = tester.getRect(find.byTooltip('Close'));
    final backPosition = tester.getRect(find.text('Back'));
    final nextPosition = tester.getRect(find.text('Next'));
    for (final (i, title) in [
      'Read the sheet',
      'Place a part',
      'Aim the arrow',
      'Follow the bit',
      'Fill the sink',
    ].indexed) {
      expect(tester.getRect(dialogSurface()), frame);
      expect(tester.getRect(find.byTooltip('Close')), closePosition);
      expect(tester.getRect(find.text('Back')), backPosition);
      expect(tester.getRect(find.text('Next')), nextPosition);
      expect(find.text(title), findsOneWidget);
      expect(helpScroll(tester).position.maxScrollExtent, 0, reason: title);
      expect(find.text('Step ${i + 1} of 5'), findsOneWidget);
      if (i == 1) {
        await tester.pump(const Duration(milliseconds: 350));
        await expectLater(
          find.byKey(const ValueKey('sheet-capture')),
          matchesGoldenFile('goldens/machine/how-to-play.png'),
        );
      }
      if (i < 4) {
        await tester.tap(find.text('Next'));
        await tester.pump();
      }
    }
    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(find.text('Follow the bit'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Beat 0'), findsNothing);
  });
  for (final locale in [const Locale('pt', 'BR'), const Locale('es')]) {
    testWidgets('all five help steps fit at standard text size in $locale', (
      tester,
    ) async {
      await tester.runAsync(() => GameStrings.delegate.load(locale));
      await pumpRoom(tester, levels.first, locale: locale);
      final strings = GameStrings.of(tester.element(find.byType(MachineRoom)));
      await tester.tap(find.byTooltip(strings.translate('How to play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      for (var step = 1; step <= 5; step++) {
        expect(
          helpScroll(tester).position.maxScrollExtent,
          0,
          reason: 'Step $step',
        );
        if (step < 5) {
          await tester.tap(find.text(strings.translate('Next')));
          await tester.pump();
        }
      }
    });
  }
  testWidgets(
    'scrolling a long help step starts the next and previous steps at the top',
    (tester) async {
      await pumpRoom(
        tester,
        levels.first,
        screen: const Size(568, 320),
        scale: 1.8,
      );
      await tester.tap(find.byTooltip('How to play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final next = find.text('Next');
      final back = find.text('Back');
      final nextPosition = tester.getRect(next);
      final closePosition = tester.getRect(find.byTooltip('Close'));
      for (final button in [next, back]) {
        final scroll = helpScroll(tester);
        expect(scroll.position.maxScrollExtent, greaterThan(0));
        await tester.drag(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(Scrollable),
          ),
          const Offset(0, -600),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(scroll.position.pixels, greaterThan(0));
        expect(tester.getRect(next), nextPosition);
        expect(tester.getRect(find.byTooltip('Close')), closePosition);
        await tester.tap(button);
        await tester.pump();
        expect(helpScroll(tester).position.pixels, 0);
      }
    },
  );
  testWidgets(
    'the guide explains antenna range and lists the current bit reach',
    (tester) async {
      for (final (id, stat) in [
        ('reach', 'Bit reach · 5 cells'),
        ('mix', 'Antenna range · 4 cells'),
        ('over', 'Antenna range · 3 cells'),
      ]) {
        final level = levels.firstWhere((l) => l.id == id);
        await pumpRoom(tester, level, stars: 1);
        expect(find.text(stat), findsNothing);
        final part = id == 'reach' ? Part.repeater : Part.antenna;
        final symbol = find.descendant(
          of: find.byKey(ValueKey('tray-${part.code}')),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is PieceDrawing,
          ),
        );
        expect(
          (tester.widget<CustomPaint>(symbol).painter as PieceDrawing).rating,
          id == 'reach' ? 5 : level.range,
        );
        await tester.tap(find.byTooltip('Parts guide'));
        await tester.pumpAndSettle(const Duration(milliseconds: 50));
        expect(find.text(stat), id == 'reach' ? findsOneWidget : findsNothing);
        await tester.tap(find.text('Signals'));
        await tester.pumpAndSettle(const Duration(milliseconds: 50));
        expect(find.text(stat), id == 'reach' ? findsOneWidget : findsNothing);
        if (part == Part.antenna) {
          expect(find.text(Part.antenna.rule), findsOneWidget);
        }
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle(const Duration(milliseconds: 50));
      }
    },
  );
  test('radio copies ride the wavefront and exit each receiver on arrival', () {
    final level = levels.firstWhere((l) => l.id == 'mix');
    const origin = Cell(3, 2);
    const near = (at: Cell(5, 2), direction: 0, value: 1, life: -1);
    const far = (at: Cell(5, 4), direction: 0, value: 1, life: -1);
    final beat = MachineBeat(
      [near, far],
      [],
      radioOrigins: {
        near: {origin},
        far: {origin},
      },
    );
    final duration = RadioTiming.beatDuration(beat, level.range, 3, false);
    const size = Size(836, 300); // Deliberately non-square board cells.
    final grid = MachineGrid(size, level);
    final now = ValueNotifier(0.0);
    addTearDown(now.dispose);
    final bits = MovingBits(
      level,
      beat,
      SheetStyle.paperSheet,
      now,
      0,
      duration,
      false,
    );
    List<Offset> centresAt(double age) {
      now.value = age;
      final canvas = TestRecordingCanvas();
      bits.paint(canvas, size);
      return [
        for (final call in canvas.invocations.map((e) => e.invocation))
          if (call.memberName == #translate &&
              call.positionalArguments.any((v) => v != 0))
            Offset(
              call.positionalArguments[0] as double,
              call.positionalArguments[1] as double,
            ),
      ];
    }

    final nearArrival = RadioTiming.arrival(origin, near.at, level.range);
    final farArrival = RadioTiming.arrival(origin, far.at, level.range);
    final first = centresAt(nearArrival);
    expect(first.first, offsetMoreOrLessEquals(grid.at(near.at)));
    final diagonal = grid.at(far.at) - grid.at(origin);
    expect(
      first.last,
      offsetMoreOrLessEquals(
        grid.at(origin) + diagonal * (nearArrival / farArrival),
      ),
    );
    final second = centresAt(farArrival);
    expect(second.first.dx, greaterThan(grid.at(near.at).dx));
    expect(second.last, offsetMoreOrLessEquals(grid.at(far.at)));
    expect(duration - farArrival, closeTo(1 / 3, 1e-9));
  });
  testWidgets('an antenna pulse lasts across beats and expires after the hit', (
    tester,
  ) async {
    final level = levels.firstWhere((level) => level.id == 'over');
    await startSavedRoute(tester, level, {
      const Cell(1, 2): (part: Part.antenna, direction: 0),
      const Cell(4, 2): (part: Part.antenna, direction: 3),
    });
    final pulse = find.byType(AntennaRangePulse);
    expect(pulse, findsNothing);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(pulse, findsOneWidget);
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(pulse, findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    expect(pulse, findsNothing);
  });
  const captureDirectory = String.fromEnvironment('MACHINE_CAPTURE_DIR');
  Future<void> captureSheet(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('sheet-capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      try {
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        final file = File('$captureDirectory/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    });
  }

  for (final l in levels) {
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
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      final prefix = '${levels.sheetNumber(levels.indexOf(l))}-${l.id}';
      if (captureDirectory.isNotEmpty) {
        await captureSheet(tester, '$prefix-opening');
      }
      final titleTab = find.widgetWithText(SheetSectionLabel, l.title);
      expect(titleTab, findsOneWidget);
      final titleBounds = tester.getRect(titleTab);
      final bar = tester.getRect(find.byType(WatercolourBar));
      final objective = tester.getRect(find.byType(MachineBrief));
      expect(objective.top - titleBounds.bottom, greaterThanOrEqualTo(6));
      expect(objective.left - titleBounds.left, greaterThanOrEqualTo(7));
      expect(find.text('Objective'), findsNothing);
      final trayWidth = tester.getSize(find.byType(PartsTray)).width;
      final navigationBar = find.byType(WatercolourBar);
      final number = find.descendant(
        of: navigationBar,
        matching: find.text(levels.sheetNumber(levels.indexOf(l))),
      );
      expect(number, findsOneWidget);
      final trayTab = find.widgetWithText(SheetSectionLabel, 'Tray');
      expect(trayTab, findsOneWidget);
      expect(tester.getSize(trayTab).width, trayWidth);
      expect(
        tester.getBottomLeft(trayTab).dy,
        tester.getTopLeft(find.byType(PartsTray)).dy,
      );
      expect(tester.getSize(navigationBar).width, trayWidth);
      final firstTile = find.byKey(ValueKey('tray-${l.stock.keys.first.code}'));
      final tileHeight = tester.getSize(firstTile).height;
      final columns = ((trayWidth - 12) / (tester.getSize(firstTile).width + 2))
          .round();
      expect(columns, inInclusiveRange(1, 2));
      for (final part in l.stock.keys) {
        final tile = find.byKey(ValueKey('tray-${part.code}'));
        final size = tester.getSize(tile);
        expect(
          size.width,
          closeTo((trayWidth - 14 - (columns - 1) * 2) / columns, .01),
        );
        expect(size.height, 44);
        expect(size.height, tileHeight);
        final name = tester.getRect(
          find.descendant(of: tile, matching: find.text(part.label)),
        );
        final count = tester.getRect(
          find.descendant(of: tile, matching: find.text('×${l.stock[part]}')),
        );
        final glyph = tester.getRect(
          find.descendant(
            of: tile,
            matching: find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is PieceDrawing,
            ),
          ),
        );
        expect(glyph.size, const Size.square(26));
        expect(glyph.right, lessThan(name.left));
        expect(name.right, lessThan(count.left));
        expect(name.center.dy, closeTo(glyph.center.dy, .01));
        expect(tester.getRect(tile).contains(glyph.topLeft), isTrue);
        expect(tester.getRect(tile).contains(glyph.bottomRight), isTrue);
      }
      final tray = find.byType(PartsTray);
      final viewport = find.ancestor(
        of: tray,
        matching: find.byType(SingleChildScrollView),
      );
      final trayBounds = tester.getRect(viewport);
      final trayScroll = tester.state<ScrollableState>(
        find.descendant(of: viewport, matching: find.byType(Scrollable)),
      );
      if (l.stock.length <= columns) {
        expect(trayScroll.position.maxScrollExtent, 0);
      }
      Rect iconBounds(String tooltip) => tester.getRect(
        find.descendant(
          of: find.byTooltip(tooltip),
          matching: find.byType(SheetIcon),
        ),
      );
      final trayFrame = tester.getRect(
        find.byKey(const ValueKey('tray-frame')),
      );
      final briefFrame = tester.getRect(
        find.byKey(const ValueKey('puzzle-brief-frame')),
      );
      expect(briefFrame.bottom, lessThan(trayFrame.top));
      expect(trayFrame.left, briefFrame.left);
      expect(trayFrame.right, briefFrame.right);
      expect(trayFrame.bottom - trayBounds.bottom, closeTo(7, .01));
      for (final part in l.stock.keys) {
        final finder = find.byKey(ValueKey('tray-${part.code}'));
        await tester.ensureVisible(finder);
        await tester.pump();
        final tile = tester.getRect(finder);
        expect(tile.left, greaterThan(trayFrame.left));
        expect(tile.right, lessThan(trayFrame.right));
        expect(tile.top, greaterThanOrEqualTo(trayBounds.top - .01));
        expect(tile.bottom, lessThanOrEqualTo(trayBounds.bottom + .01));
        expect(finder.hitTestable(), findsOneWidget);
      }
      trayScroll.position.jumpTo(0);
      await tester.pump();
      final divider = tester.getRect(
        find.byKey(const ValueKey('edit-toolbar-frame')),
      );
      final gap = divider.top - trayFrame.bottom;
      expect(gap, greaterThan(0));
      expect(titleBounds.top - bar.bottom, closeTo(5, .01));
      expect(trayFrame.top - briefFrame.bottom, closeTo(5, .01));
      final area = tester.getRect(find.byKey(const ValueKey('playing-area')));
      final zoom = tester.getRect(find.byTooltip('Zoom in'));
      expect(bar.top, closeTo(area.top, .01));
      expect(area.overlaps(zoom), isFalse);
      for (var x = 0; x < l.width; x++) {
        final at = Cell(x, MachineLevel.firstRow);
        expect(l.allowsPart(at), isTrue);
        expect(cell(at).hitTestable(), findsOneWidget);
      }
      expect(divider.height, lessThanOrEqualTo(32));
      final actions = [
        'Play',
        'Fast',
        'Reset',
        'Undo',
        'Redo',
        'Erase',
        'Zoom in',
      ];
      for (final (index, action) in actions.indexed) {
        expect(
          iconBounds(action).center.dx,
          closeTo(
            divider.left +
                divider.height / 2 +
                index * (divider.width - divider.height) / (actions.length - 1),
            1,
          ),
        );
        expect(divider.contains(iconBounds(action).center), isTrue);
        expect(
          tester.getSize(find.byTooltip(action)).height,
          greaterThanOrEqualTo(44),
        );
      }
      final surface = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is MachineGridDrawing,
        ),
      );
      expect(surface, rectMoreOrLessEquals(area));
      final back = iconBounds('Back to group'), home = iconBounds('Home');
      final help = iconBounds('How to play'), guide = iconBounds('Parts guide');
      final settings = iconBounds('Settings');
      expect(
        home.left - back.right,
        inInclusiveRange(0, consoleButtonSize.width - back.width),
      );
      expect(
        guide.left - help.right,
        inInclusiveRange(0, consoleButtonSize.width - back.width),
      );
      expect(
        settings.left - guide.right,
        inInclusiveRange(0, consoleButtonSize.width - back.width),
      );
      expect(tester.getRect(number).left, greaterThan(home.right));
      expect(tester.getRect(number).right, lessThan(help.left));
      expect(find.byTooltip('Settings').hitTestable(), findsOneWidget);
      final starsRect = tester.getRect(
        find.byKey(const ValueKey('solution-stars')),
      );
      final first = cell(Cell(0, 0));
      final last = cell(Cell(l.width - 1, l.lastRow));
      expect(tester.getRect(first).left, closeTo(area.left, 2));
      expect(tester.getRect(last).right, closeTo(area.right, 2));
      expect(tester.getRect(last).bottom, closeTo(area.bottom, 2));
      expect(starsRect.left, greaterThan(area.right));
      expect(
        briefFrame.contains(objective.bottomRight - const Offset(1, 1)),
        isTrue,
      );
      expect(
        tester
            .widgetList<PuzzleDigitSocket>(find.byType(PuzzleDigitSocket))
            .map((socket) => socket.digit),
        orderedEquals(l.sinks.expand((sink) => sink.wants)),
      );
      final starButton = find.byKey(const ValueKey('solution-stars'));
      expect(starButton.hitTestable(), findsOneWidget);
      expect(
        find.descendant(of: starButton, matching: find.byType(SolutionStar)),
        findsNWidgets(3),
      );
      for (var x = 0; x < l.width; x++) {
        expect(cell(Cell(x, 0)).hitTestable(), findsOneWidget);
      }
      final tokenGoal = find.text('Collect the data token');
      final sheetChallenge = find.text(renderObjective(challengeObjective(l)));
      expect(tokenGoal, findsNothing);
      expect(sheetChallenge, findsNothing);
      await tester.tap(starButton);
      await tester.pumpAndSettle();
      expect(find.text('Solution stars'), findsOneWidget);
      expect(find.byType(SinkObjective), findsOneWidget);
      expect(
        tester.getTopLeft(sheetChallenge).dy,
        lessThan(tester.getTopLeft(tokenGoal).dy),
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      final row = refs.firstWhere(
        (r) => r['id'] == l.id && r['reference'] == 'ref',
      );
      final solution = decodeLayout(l, row['parts']);
      for (final entry in solution.entries) {
        final p = entry.value, c = entry.key;
        final tile = find.byKey(ValueKey('tray-${p.part.code}'));
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pump();
        await tester.tap(cell(c));
        await tester.pump();
        expect(layout[c], (part: p.part, direction: 0), reason: 'place at $c');
        for (var turn = 0; turn < p.direction; turn++) {
          await tester.tap(cell(c));
          await tester.pump();
        }
        expect(layout[c], p);
      }
      // A radio beat includes the visible hop to the furthest receiver.
      final maxSteps =
          (row['beats'] as List).length *
              (l.stock.containsKey(Part.antenna) ? 13 : 3) +
          2;
      for (var t = 0; awards == 0 && t <= maxSteps; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump();
      expect(awards, 1);
      expect(find.text('All sinks filled'), findsOneWidget);
      expect(find.text('Next'), findsWidgets);
      if (captureDirectory.isNotEmpty) {
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await captureSheet(tester, '$prefix-solved');
        if (l.id == 'sum-and-carry') {
          await tester.tap(starButton);
          await tester.pumpAndSettle();
          await captureSheet(tester, '$prefix-stars');
        }
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpRoom(
        tester,
        l,
        stars: awards,
        previouslyStarted: true,
        sheet: SheetStyle.fiberConsole,
      );
      for (final part in l.stock.keys) {
        final tile = find.byKey(ValueKey('tray-${part.code}'));
        final name = tester.getRect(
          find.descendant(of: tile, matching: find.text(part.label)),
        );
        final count = tester.getRect(
          find.descendant(of: tile, matching: find.text('×${l.stock[part]}')),
        );
        expect(name.right, lessThanOrEqualTo(count.left));
      }
      final status = find.byType(SheetDoneBadge);
      final title = find.widgetWithText(SheetSectionLabel, l.title);
      expect(status.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(status).dy,
        lessThanOrEqualTo(tester.getBottomLeft(title).dy),
      );
      expect(
        tester.getCenter(status).dx,
        greaterThan(tester.getCenter(title).dx),
      );
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      expect(editEnabled(tester, 'Play'), isFalse);
      expect(tester.takeException(), isNull);
    });
  }
  for (final sheet in SheetStyle.playerThemes) {
    testWidgets('the former control strip accepts parts on ${sheet.name}', (
      tester,
    ) async {
      final level = levels.first;
      Layout layout = {};
      await pumpRoom(
        tester,
        level,
        sheet: sheet,
        stars: 1,
        edited: (value) => layout = value,
      );
      final title = find.widgetWithText(SheetSectionLabel, level.title);
      expect(
        find.descendant(of: title, matching: find.byType(SheetDoneBadge)),
        findsOneWidget,
      );
      final brief = find.byKey(const ValueKey('puzzle-brief-frame'));
      final earned = find.descendant(
        of: brief,
        matching: find.byIcon(Icons.star),
      );
      expect(tester.widget<Icon>(earned).color, sheet.stamp);
      expect(
        find.descendant(of: brief, matching: find.byIcon(Icons.star_border)),
        findsNWidgets(2),
      );
      const first = Cell(0, MachineLevel.firstRow);
      final last = Cell(level.width - 1, MachineLevel.firstRow);
      await tester.tap(cell(first));
      await tester.pump();
      expect(
        find.descendant(of: title, matching: find.text('Beat 0')),
        findsOneWidget,
      );
      expect(find.byType(SheetDoneBadge), findsNothing);
      expect(layout[first], Part.turn.initialPiece);
      final from = tester.getCenter(cell(first));
      await tester.dragFrom(from, tester.getCenter(cell(last)) - from);
      await tester.pump();
      expect(layout, {last: Part.turn.initialPiece});
      expect(decodeLayout(level, encodeLayout(layout)), layout);
      expect(level.allowsPart(last), isTrue);
      final fromLast = tester.getCenter(cell(last));
      await tester.dragFrom(
        fromLast,
        tester.getCenter(find.byTooltip('Zoom in')) - fromLast,
      );
      await tester.pump();
      expect(layout, {last: Part.turn.initialPiece});
    });
  }
  testWidgets('the reserved token rejects tray, tap, aim and move gestures', (
    tester,
  ) async {
    final level = levels[2];
    final bonus = refs.firstWhere(
      (r) => r['id'] == level.id && r['reference'] == 'starRef',
    );
    final route = decodeLayout(level, bonus['parts']);
    var layout = Map.of(route);
    await pumpRoom(tester, level, initial: layout, edited: (v) => layout = v);
    final token = cell(level.tokenCell);
    final pos = tester.getCenter(token);
    await tester.tap(token);
    await tester.dragFrom(pos, const Offset(25, 0));
    final tray = tester.getCenter(find.byKey(const ValueKey('tray-T')));
    await tester.dragFrom(tray, pos - tray);
    final part = tester.getCenter(
      cell(Cell(level.tokenCell.x, level.tokenCell.y - 1)),
    );
    await tester.dragFrom(part, pos - part);
    await tester.pump();
    expect(layout, route);
    expect(tester.widget<Semantics>(token).properties.onTap, isNull);
    await expectLater(
      find.byType(MachineRoom),
      matchesGoldenFile('goldens/machine/token-route.png'),
    );
    await tester.pump(const Duration(milliseconds: 60));
  });
  testWidgets(
    'a token disappears on pickup and returns on edit without awarding a failed run',
    (tester) async {
      final level = levels.first;
      var stars = 0;
      await pumpRoom(tester, level, award: (value) => stars = value);
      final token = cell(level.tokenCell);
      String? label() => tester.widget<Semantics>(token).properties.label;
      expect(label(), contains('Data token'));
      // Turn the source bit down the token's column. It misses the sink.
      final turn = cell(Cell(level.tokenCell.x, level.sources.first.at.y));
      await tester.tap(turn);
      await tester.pump();
      await tester.tap(turn);
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(label(), isNot(contains('Data token')));
      expect(label(), contains('Reserved cell'));
      expect(tester.widget<Semantics>(token).properties.onTap, isNull);
      expect(stars, 0);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(label(), contains('Data token'));
    },
  );
  testWidgets('quick taps and a firm touch rotate; only a tray drop removes', (
    tester,
  ) async {
    final a = parseCell('0,2'), b = parseCell('4,2');
    final initial = {
      a: (part: Part.turn, direction: 2),
      b: (part: Part.turn, direction: 1),
    };
    final history = BoardHistory<Layout>();
    final edits = <Layout>[];
    await pumpRoom(
      tester,
      levels.first,
      initial: initial,
      history: history,
      edited: edits.add,
    );
    await tester.tap(cell(a));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(cell(a));
    await tester.pump();
    expect(edits.map((layout) => layout[a]?.direction), [3, 0]);

    final from = tester.getCenter(cell(a));
    const pointer = 201;
    await tester.sendEventToBinding(
      PointerDownEvent(
        pointer: pointer,
        position: from,
        pressure: 1,
        pressureMax: 1,
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendEventToBinding(
      PointerUpEvent(pointer: pointer, position: from),
    );
    await tester.pump();
    expect(edits.last[a]?.direction, 1);

    await tester.dragFrom(
      from,
      tester.getCenter(cell(levels.first.sources.first.at)) - from,
    );
    await tester.pump();
    await tester.dragFrom(from, Offset(-from.dx + 3, 0));
    await tester.pump();
    expect(edits, hasLength(3));

    final beforeRemoval = edits.last;
    final turnTile = find.byKey(const ValueKey('tray-T'));
    expect(turnTile, findsNothing);
    final tray = tester.getCenter(find.byKey(const ValueKey('tray-frame')));
    await tester.dragFrom(from, tray - from);
    await tester.pump();
    expect(edits.last, {b: initial[b]});
    expect(
      find.descendant(of: turnTile, matching: find.text('×1')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(edits.last, beforeRemoval);
    expect(turnTile, findsNothing);
    await tester.tap(find.byTooltip('Erase'));
    await tester.pump();
    expect(edits.last, isEmpty);
    expect(history.canRedo, isFalse);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(edits.last, beforeRemoval);
    await tester.tap(cell(a));
    await tester.pump();
    expect(edits.last[a], (part: Part.turn, direction: 2));
    await tester.tap(find.byTooltip('Erase'));
    await tester.pump();
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(history.canUndo && history.canRedo, isTrue);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(find.byTooltip('Fit board'), findsOneWidget);
    await tester.tap(find.byTooltip('Reset'));
    await tester.pump();
    expect(find.byTooltip('Zoom in'), findsOneWidget);
    expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
    expect(edits.last, isEmpty);
    expect(history.canUndo || history.canRedo, isFalse);
  });

  for (final placement in ['tap', 'tray drag', 'aim drag']) {
    testWidgets('Copy placement respects the orientation for $placement', (
      tester,
    ) async {
      final level = MachineLevel.fromJson({
        'group': 'Routing',
        'id': 'corner-copy',
        'title': 'Corner Copy',
        'goal': 'Fill {targets}.',
        'tip': '',
        'rows': ['.......', '.......', '.......', '......A', '>......'],
        'stock': {'C': 1},
        'par': 1,
        'star': '3,2',
        'want': {
          'A': [1],
        },
      });
      Layout layout = {};
      var stars = 0;
      await pumpRoom(
        tester,
        level,
        edited: (value) => layout = value,
        award: (value) => stars = value,
      );
      const corner = Cell(6, 4);
      final target = cell(corner);
      switch (placement) {
        case 'tap':
          await tester.tap(target);
        case 'tray drag':
          final tray = tester.getCenter(find.byKey(const ValueKey('tray-C')));
          await tester.dragFrom(tray, tester.getCenter(target) - tray);
        case 'aim drag':
          await tester.drag(target, const Offset(0, -40));
      }
      await tester.pump();
      if (placement != 'aim drag') {
        expect(layout[corner], (part: Part.copy, direction: 0));
        for (var i = 0; i < 3; i++) {
          await tester.tap(target);
          await tester.pump();
        }
      }
      expect(layout[corner], (part: Part.copy, direction: 3));
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(stars & 1, 1);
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
    await tester.tap(find.byTooltip('Reset'));
    await tester.pump();
    expect(layout, isEmpty);
    await tester.pump(const Duration(milliseconds: 60));
  });
  for (final action in ['Place', 'Rotate', 'Move', 'Remove', 'Reset']) {
    testWidgets('a reopened sheet handles $action as its first board change', (
      tester,
    ) async {
      final level = levels.first;
      final at = parseCell('5,1');
      final saved = decodeLayout(level, refs.first['parts']);
      final history = BoardHistory<Layout>()..record({});

      await pumpRoom(tester, level, initial: saved, history: history, stars: 7);
      final tray = find.byKey(const ValueKey('tray-T'));
      await tester.tap(tray);
      await tester.tap(cell(level.tokenCell));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final counter = find.byKey(const ValueKey('beat-counter'));
      expect(counter, findsNothing);
      expect(find.byType(SheetDoneBadge), findsOneWidget);
      expect(editEnabled(tester, 'Play'), isTrue);
      expect(editEnabled(tester, 'Undo'), isTrue);
      expect(editEnabled(tester, 'Redo'), isFalse);
      expect(editEnabled(tester, 'Erase'), isTrue);
      final spare = cell(parseCell('2,1'));
      switch (action) {
        case 'Place':
          await tester.tap(spare);
        case 'Rotate':
          await tester.tap(cell(at));
          await tester.pump(const Duration(milliseconds: 350));
        case 'Move' || 'Remove':
          final from = tester.getCenter(cell(at));
          final to = action == 'Move' ? spare : tray;
          await tester.dragFrom(from, tester.getCenter(to) - from);
        case 'Reset':
          await tester.tap(find.byTooltip('Reset'));
      }
      await tester.pump();
      expect(editEnabled(tester, 'Play'), isFalse);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final empty = action == 'Remove' || action == 'Reset';
      if (empty) {
        expect(counter, findsNothing);
        expect(find.byType(SheetDoneBadge), findsOneWidget);
      } else {
        expect(find.text('Beat 1'), findsOneWidget);
        expect(find.byType(SheetDoneBadge), findsNothing);
        final style = tester.widget<Text>(counter).style!;
        expect(style.fontFamily, 'DINish Condensed');
        expect(style.fontFeatures, [const FontFeature.tabularFigures()]);
      }
    });
  }
  testWidgets('holding a painted tray part opens its rule without placing it', (
    tester,
  ) async {
    final level = levels.firstWhere(
      (l) => l.stock.containsKey(Part.copy) && l.stock.keys.first != Part.copy,
    );
    final edits = <Layout>[];
    await pumpRoom(tester, level, edited: edits.add);
    final tile = find.byKey(ValueKey('tray-${Part.copy.code}'));
    final semantics = find.ancestor(
      of: tile,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Semantics && w.properties.label?.startsWith('Copy ×') == true,
      ),
    );
    expect(tester.widget<Semantics>(semantics).properties.selected, isFalse);
    await tester.longPress(tile);
    await tester.pumpAndSettle();
    expect(find.text(Part.copy.rule), findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.text(Part.copy.label)),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(edits, isEmpty);
    expect(tester.widget<Semantics>(semantics).properties.selected, isFalse);
    expect(
      find.descendant(
        of: tile,
        matching: find.text('×${level.stock[Part.copy]}'),
      ),
      findsOneWidget,
    );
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
  testWidgets('a waypoint win and a later token win retain all three stars', (
    tester,
  ) async {
    final l = levels.first;
    var marks = 0;
    await startSavedRoute(tester, l, {
      const Cell(6, 1): (part: Part.turn, direction: 1),
      const Cell(6, 3): (part: Part.turn, direction: 2),
    }, award: (n) => marks = n);
    for (var n = 0; n < 22; n++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(marks, 5);
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (final label in ['Undo', 'Redo', 'Erase']) {
      expect(editEnabled(tester, label), isFalse);
    }
    await tester.tap(find.byTooltip('Reset'));
    await tester.pump();
    final firstTurn = cell(parseCell('3,1'));
    await tester.tap(firstTurn);
    await tester.pump();
    await tester.tap(firstTurn);
    await tester.pump();
    await tester.tap(cell(parseCell('3,3')));
    await tester.pump();
    for (var n = 0; n < 30; n++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(marks, 7);
    expect(dialogStars(false), findsNothing);
    expect(dialogStars(true), findsNWidgets(3));
  });
  testWidgets('Night Watch awards the cadence star on its faster return', (
    tester,
  ) async {
    final level = levels.singleWhere((level) => level.id == 'night-watch');
    final route = storedRoute(level, 'challenge');
    var marks = 0;
    await startSavedRoute(tester, level, route.layout, award: (n) => marks = n);
    for (var frame = 0; marks == 0 && frame <= route.beats * 13; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    expect(marks, 5);
    expect(find.byType(SheetDoneBadge), findsOneWidget);
    expect(dialogStars(true), findsNWidgets(2));
    expect(dialogStars(false), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    if (captureDirectory.isNotEmpty) {
      await captureSheet(tester, '4.13-night-watch-challenge');
    }
  });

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
    expect(
      find.bySemanticsLabel(
        'When the last bit stopped, sink B still needed 1.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'When the last bit stopped, sink A still needed 1.',
      ),
      findsNothing,
    );
    await expectLater(
      find.byKey(const ValueKey('sheet-capture')),
      matchesGoldenFile('goldens/machine/failure.png'),
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (var t = 0; t < 60; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Run incomplete'), findsNothing);
    expect(find.byTooltip('Undo'), findsOneWidget);
  });
  testWidgets(
    'the info panel and completion show independent award conditions',
    (tester) async {
      final l = levels[2],
          ref = refs.firstWhere(
            (r) => r['id'] == l.id && r['reference'] == 'ref',
          );
      await startSavedRoute(tester, l, decodeLayout(l, ref['parts']));
      final goal = find.byKey(const ValueKey('solution-stars'));
      await tester.ensureVisible(goal);
      await tester.tap(goal);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(dialogStars(false), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Complete the objective'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      for (var t = 0; t < 30; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('All sinks filled'), findsOneWidget);
      expect(dialogStars(true), findsOneWidget);
      expect(dialogStars(false), findsNWidgets(2));
      await expectLater(
        find.byKey(const ValueKey('sheet-capture')),
        matchesGoldenFile('goldens/machine/completion.png'),
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(goal);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(dialogStars(true), findsOneWidget);
      expect(dialogStars(false), findsNWidgets(2));
    },
  );
  testWidgets('success actions retry the sheet and return home', (
    tester,
  ) async {
    final l = levels.first;
    final winning = decodeLayout(l, refs.first['parts']);
    Layout lastEdit = winning;
    var wentHome = false;
    await startSavedRoute(
      tester,
      l,
      winning,
      edited: (value) => lastEdit = value,
      home: () => wentHome = true,
    );
    Future<void> run() async {
      for (var i = 0; i < 28; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('All sinks filled'), findsOneWidget);
    }

    await run();
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(lastEdit, isEmpty);
    final turn = cell(parseCell('5,1'));
    await tester.tap(turn);
    await tester.pump();
    await tester.tap(turn);
    await run();
    await tester.tap(find.text('Home'));
    await tester.pump();
    expect(wentHome, isTrue);
  });
  testWidgets('the toolbar cycles speed without moving the board', (
    tester,
  ) async {
    final paces = <int>[];
    await pumpRoom(tester, levels.first, onPace: paces.add);
    final toolbar = tester.getRect(
      find.byKey(const ValueKey('edit-toolbar-frame')),
    );
    final tile = tester.getRect(cell(Cell(0, 0)));
    for (final (name, glyph) in [
      ('Fast', SheetGlyph.fast),
      ('Slow', SheetGlyph.slow),
      ('Normal', SheetGlyph.normal),
    ]) {
      final speed = find.byTooltip(name);
      expect(find.text(name), findsNothing);
      final icon = tester.widget<SheetIcon>(
        find.descendant(of: speed, matching: find.byType(SheetIcon)),
      );
      expect(icon.glyph, glyph);
      expect(toolbar.contains(tester.getCenter(speed)), isTrue);
      await tester.tap(speed);
      await tester.pump();
      expect(tester.getRect(cell(Cell(0, 0))), tile);
    }
    expect(find.byTooltip('Fast'), findsOneWidget);
    expect(paces, [2, 3, 5]);
  });

  testWidgets(
    'Again holds its winning beat and keeps the beat controls steady',
    (tester) async {
      final level = levels.firstWhere((l) => l.id == 'again');
      final route = refs.firstWhere(
        (r) => r['id'] == level.id && r['reference'] == 'ref',
      );
      await startSavedRoute(tester, level, decodeLayout(level, route['parts']));
      final counter = find.byKey(const ValueKey('beat-counter'));
      final counterStart = tester.getTopLeft(counter);
      final speed = tester.getRect(find.byTooltip('Fast'));
      double? twoDigitWidth;
      for (var n = 1; n <= 22; n++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        if (n == 22) {
          expect(counter, findsNothing);
          continue;
        }
        expect(find.text('Beat $n'), findsOneWidget);
        if (n >= 10) {
          final width = tester.getSize(counter).width;
          twoDigitWidth ??= width;
          expect(width, closeTo(twoDigitWidth, .01));
        }
        if (n < 22) {
          expect(tester.getTopLeft(counter), counterStart);
          expect(tester.getRect(find.byTooltip('Fast')), speed);
        }
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('All sinks filled'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(SheetDoneBadge), findsOneWidget);
      expect(tester.widget<MachineBrief>(find.byType(MachineBrief)).fills, [3]);
      expect(editEnabled(tester, 'Play'), isTrue);
      await tester.tap(find.byTooltip('Play'));
      await tester.pump();
      expect(find.text('Beat 0'), findsOneWidget);
      expect(tester.widget<MachineBrief>(find.byType(MachineBrief)).fills, [0]);
      expect(editEnabled(tester, 'Play'), isFalse);
      await tester.tap(find.byTooltip('Reset'));
      await tester.pump();
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      expect(tester.widget<MachineBrief>(find.byType(MachineBrief)).fills, [0]);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
    },
  );
  testWidgets('a live repeating route identifies the unfinished sink', (
    tester,
  ) async {
    final l = MachineLevel.fromJson({
      'group': 'Routing',
      'id': 'recirculate',
      'title': 'Loop',
      'goal': 'Fill {targets}.',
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
    await startSavedRoute(tester, l, loop);
    for (var t = 0; t < 100; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.bySemanticsLabel(
        'The bits keep circulating, and sink A still needs 1.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    final counter = find.byKey(const ValueKey('beat-counter'));
    expect(counter, findsNothing);
    for (var t = 0; t < 10; t++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(counter, findsNothing);
    await tester.tap(cell(parseCell('3,0')));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Beat 0'), findsOneWidget);
    expect(editEnabled(tester, 'Play'), isFalse);
  });
  testWidgets('both tray rows fit above the divider on a landscape phone', (
    tester,
  ) async {
    final level = levels.firstWhere((l) => l.id == 'mix');
    await pumpRoom(
      tester,
      level,
      screen: const Size(932, 430),
      safe: const EdgeInsets.fromLTRB(40, 0, 40, 12),
    );
    final viewport = tester.getRect(
      find.ancestor(
        of: find.byType(PartsTray),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    for (final part in level.stock.keys) {
      final tile = tester.getRect(find.byKey(ValueKey('tray-${part.code}')));
      expect(tile.top, greaterThanOrEqualTo(viewport.top));
      expect(tile.bottom, lessThanOrEqualTo(viewport.bottom));
    }
  });
  for (final (locale, expected) in [
    (const Locale('en'), 'Fill two slots at B on the same beat'),
    (const Locale('pt', 'BR'), 'Preencha dois espaços de B no mesmo pulso'),
    (const Locale('es'), 'Llena dos espacios de B en el mismo pulso'),
  ]) {
    testWidgets(
      'the delivery challenge is reachable on a short phone in $locale',
      (tester) async {
        final level = levels.singleWhere((level) => level.id == 'return-feed');
        await tester.runAsync(() => GameStrings.delegate.load(locale));
        await pumpRoom(
          tester,
          level,
          locale: locale,
          previouslyStarted: true,
          screen: const Size(568, 320),
          scale: 1.5,
        );
        final strings = GameStrings.of(
          tester.element(find.byType(MachineRoom)),
        );
        final brief = find.byKey(const ValueKey('puzzle-brief-frame'));
        final status = find.text(strings.translate('In progress'));
        expect(status.hitTestable(), findsOneWidget);
        expect(
          tester.getCenter(status).dx,
          greaterThan(tester.getCenter(brief).dx),
        );
        expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
        final stars = find.byKey(const ValueKey('solution-stars'));
        await tester.ensureVisible(stars);
        await tester.pump();
        expect(stars.hitTestable(), findsOneWidget);
        await tester.tap(stars);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text(expected),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (locale, sum, carry) in [
    (const Locale('pt', 'BR'), 'Soma', 'Transporte'),
    (const Locale('es'), 'Suma', 'Acarreo'),
  ]) {
    testWidgets(
      'large half-adder readings keep each output with its digit in $locale',
      (tester) async {
        final level = levels.singleWhere(
          (level) => level.id == 'sum-and-carry',
        );
        await tester.runAsync(() => GameStrings.delegate.load(locale));
        await pumpRoom(
          tester,
          level,
          locale: locale,
          scale: 1.5,
          screen: const Size(568, 320),
        );
        final brief = find.byType(MachineBrief);
        for (final (label, value) in [(sum, '0'), (carry, '1')]) {
          final role = find.descendant(of: brief, matching: find.text(label));
          final digit = find.descendant(of: brief, matching: find.text(value));
          expect(
            tester.getCenter(role).dy,
            closeTo(tester.getCenter(digit).dy, 1),
          );
          expect(
            tester.getRect(role).right,
            lessThan(tester.getRect(digit).left),
          );
        }
        final stars = find.byKey(const ValueKey('solution-stars'));
        await tester.ensureVisible(stars);
        await tester.tap(stars);
        await tester.pumpAndSettle();
        expect(find.byType(MachineResultDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'the info panel fills a short phone while tray tools and panel awards stay accessible',
    (tester) async {
      final level = levels.firstWhere((l) => l.id == 'mix');
      await pumpRoom(
        tester,
        level,
        screen: const Size(568, 320),
        safe: const EdgeInsets.fromLTRB(24, 0, 24, 15),
        scale: 1.5,
      );
      final frame = find.byKey(const ValueKey('puzzle-info'));
      expect(tester.getRect(frame).top, 0);
      expect(tester.getRect(frame).bottom, 320);
      final stars = find.byKey(const ValueKey('solution-stars'));
      final area = tester.getRect(find.byKey(const ValueKey('playing-area')));
      expect(area.width, greaterThan(280));
      final panel = tester.getRect(frame);
      expect(area.center, Offset(panel.left / 2, panel.center.dy));
      expect(find.byTooltip('Reset').hitTestable(), findsOneWidget);
      expect(tester.getRect(stars).left, greaterThan(area.right));
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      expect(find.byIcon(Icons.expand_less), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsNothing);
      final position = tester.getCenter(stars);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(tester.getCenter(stars), position);
      final trayTab = find.widgetWithText(SheetSectionLabel, 'Tray');
      final tabBounds = tester.getRect(trayTab);
      for (final part in level.stock.keys) {
        final tile = find.byKey(ValueKey('tray-${part.code}'));
        await tester.ensureVisible(tile);
        await tester.pump();
        expect(tile.hitTestable(), findsOneWidget);
        expect(tester.getRect(trayTab), tabBounds);
        final viewport = tester.getRect(
          find.ancestor(of: tile, matching: find.byType(SingleChildScrollView)),
        );
        final bounds = tester.getRect(tile);
        expect(bounds.top, greaterThanOrEqualTo(viewport.top - .01));
        expect(bounds.bottom, lessThanOrEqualTo(viewport.bottom + .01));
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'the unframed board fills the play area through zoom, pinch, pan and fit',
    (tester) async {
      final edits = <Layout>[];
      await pumpRoom(tester, levels[2], edited: edits.add);
      final area = tester.getRect(find.byKey(const ValueKey('playing-area')));
      final zoom = tester.getRect(find.byTooltip('Zoom in'));
      expect(area.overlaps(zoom), isFalse);
      final tile = cell(parseCell('3,2'));
      final initial = tester.getRect(tile);
      final info = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
      expect(area.right, closeTo(info.left, .01));
      expect(area.topLeft, Offset.zero);
      expect(area.height, tester.getSize(find.byType(MachineRoom)).height);
      final width = tester.getRect(tile).width;
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(tester.getRect(find.byTooltip('Fit board')), zoom);
      expect(tester.getRect(tile).width, closeTo(width * 2, .1));
      final beforePan = tester.getCenter(tile);
      await tester.dragFrom(
        tester.getCenter(cell(parseCell('2,2'))),
        const Offset(-42, 24),
      );
      await tester.pump();
      expect((tester.getCenter(tile) - beforePan).distance, greaterThan(8));
      expect(edits, isEmpty);
      final middle = tester.getCenter(tile);
      final first = await tester.startGesture(middle - const Offset(30, 0));
      final second = await tester.startGesture(middle + const Offset(30, 0));
      await first.moveBy(const Offset(-12, 0));
      await second.moveBy(const Offset(12, 0));
      await tester.pump();
      expect(tester.getRect(tile).width, greaterThan(width * 2));
      final pinched = tester.getCenter(tile);
      await first.moveBy(const Offset(-15, 8));
      await second.moveBy(const Offset(-15, 8));
      await tester.pump();
      expect((tester.getCenter(tile) - pinched).distance, greaterThan(5));
      await first.up();
      await second.up();
      await tester.tap(find.byTooltip('Fit board'));
      await tester.pump();
      expect(tester.getRect(tile), rectMoreOrLessEquals(initial));
    },
  );
  testWidgets('a zoomed board still lets a finger move and rotate a part', (
    tester,
  ) async {
    final from = parseCell('3,2'), to = parseCell('4,2');
    final piece = (part: Part.turn, direction: 1);
    final edits = <Layout>[];
    await pumpRoom(tester, levels[1], initial: {to: piece}, edited: edits.add);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    final destination = cell(parseCell('4,1'));
    final origin = tester.getCenter(cell(to));
    final cameraAnchor = tester.getCenter(cell(from));
    await tester.dragFrom(origin, tester.getCenter(destination) - origin);
    await tester.pump();
    expect(edits, [
      {parseCell('4,1'): piece},
    ]);
    expect(tester.getCenter(cell(from)), cameraAnchor);
    await tester.tap(destination);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(destination);
    await tester.pump();
    expect(edits.last, {parseCell('4,1'): (part: Part.turn, direction: 3)});
  });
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
    final width = tester.getSize(find.byType(MachineRoom)).width;
    final boardWidth = tester
        .getSize(find.byKey(const ValueKey('playing-area')))
        .width;
    expect(boardWidth / width, inInclusiveRange(.62, 2 / 3));
    await expectLater(
      find.byType(MachineRoom),
      matchesGoldenFile('goldens/machine/in-line.png'),
    );
  });
}
