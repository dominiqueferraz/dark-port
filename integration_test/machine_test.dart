import 'dart:io';

import 'package:dark_port/main.dart';
import 'package:dark_port/machine.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:dark_port/machine_store.dart';
import 'package:dark_port/machine_drawing.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  Future<void> awaitResult(WidgetTester tester) async {
    final result = find.text('All sinks filled'),
        deadline = DateTime.now().add(const Duration(seconds: 10));
    while (result.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(result, findsOneWidget);
  }

  testWidgets(
    'Play opens the prototype sheets and a saved Bend survives relaunch',
    (tester) async {
      await useLandscape(tester);
      final sheetCount = MachineLevel.catalog(
        await rootBundle.loadString('assets/machine/levels.json'),
      ).length;
      final dir = await Directory.systemTemp.createTemp('machine-walkthrough');
      addTearDown(() => dir.delete(recursive: true));
      final store = MachineStore(
        locate: () async => File('${dir.path}/machine.json'),
      );
      final settings = SettingsStore(
        locate: () async => File('${dir.path}/settings.json'),
      );
      Finder selectedTheme(SheetStyle theme) => find.descendant(
        of: find.widgetWithText(InkWell, theme.name),
        matching: find.byIcon(Icons.radio_button_checked),
      );
      Future<void> openThemes() async {
        await tester.tap(find.text('Themes'));
        await tester.pumpAndSettle();
      }

      SheetStyle boardTheme() =>
          tester.element(find.byKey(const ValueKey('bend'))).sheet;
      Future<void> launch({bool checkCover = false}) async {
        await tester.pumpWidget(
          DarkPort(store: store, settings: settings, audioEnabled: false),
        );
        await tester.pumpAndSettle();
        if (checkCover) {
          expect(find.text('DARK PORT'), findsOneWidget);
          expect(find.text('Machine'), findsNothing);
          await tester.tap(find.text('How to play'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Settings'));
          await tester.pumpAndSettle();
          await openThemes();
          expect(selectedTheme(SheetStyle.paperSheet), findsOneWidget);
          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        expect(find.text('ENDLESS MODE'), findsOneWidget);
        expect(
          find.text('${checkCover ? 0 : 1} of $sheetCount complete'),
          findsOneWidget,
        );
        final lockedGroup = find.byKey(const ValueKey('group-Antennas'));
        expect(tester.widget<InkWell>(lockedGroup).onTap, isNull);
        await tester.tap(find.byKey(const ValueKey('group-Routing')));
        await tester.pumpAndSettle();
        expect(find.text('ROUTING'), findsOneWidget);
        if (checkCover) {
          final behind = find.byKey(const ValueKey('open-behind'));
          expect(tester.widget<InkWell>(behind).onTap, isNull);
        } else {
          final bend = find.byKey(const ValueKey('open-bend'));
          expect(find.byTooltip('Behind · In progress'), findsOneWidget);
          expect(
            find.descendant(of: bend, matching: find.text('DONE')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: bend, matching: find.byIcon(Icons.star)),
            findsOneWidget,
          );
        }
        await tester.tap(find.byKey(const ValueKey('open-bend')));
        await tester.pump();
      }

      await launch(checkCover: true);
      expect(boardTheme(), SheetStyle.paperSheet);
      expect(find.text('In progress'), findsNothing);
      expect(find.text('DONE'), findsNothing);
      await tester.tap(find.byTooltip('Parts guide'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Board'), findsOneWidget);
      expect(find.text('Routing'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await openThemes();
      await tester.tap(find.text('Watercolour Outline'));
      await tester.pumpAndSettle();
      expect(selectedTheme(SheetStyle.watercolourOutline), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(boardTheme(), SheetStyle.watercolourOutline);
      await tester.tap(find.byTooltip('How to play'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Read the sheet'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Place a part'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump(const Duration(milliseconds: 350));
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Next'));
        await tester.pump();
      }
      final turn = find.byKey(const ValueKey('cell-5-1'));
      String? turnLabel() => tester.widget<Semantics>(turn).properties.label;
      await tester.tap(turn);
      await tester.pump();
      expect(turnLabel(), contains('Turn East'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.tap(turn);
      await tester.pump();
      expect(turnLabel(), contains('Turn South'));
      expect(find.text('Beat 0'), findsOneWidget);
      await awaitResult(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Behind'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('solution-stars')));
      await tester.pumpAndSettle();
      expect(find.text('Complete the objective'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      await tester.tap(find.byTooltip('Back to group'));
      await tester.pumpAndSettle();
      final behind = find.byKey(const ValueKey('open-behind'));
      expect(behind.hitTestable(), findsOneWidget);
      expect(find.byTooltip('Behind · Start'), findsOneWidget);
      expect(find.text('ROUTING'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to Endless Mode'));
      await tester.pumpAndSettle();
      expect(find.text('ENDLESS MODE'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('group-Routing')));
      await tester.pumpAndSettle();
      await tester.tap(behind);
      await tester.pump();
      expect(find.text('In progress'), findsNothing);
      final corner = find.byKey(const ValueKey('cell-6--1'));
      final cornerBounds = tester.getRect(corner);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      await tester.tap(find.byTooltip('Fit board'));
      await tester.pump();
      expect(tester.getRect(corner), cornerBounds);
      await tester.tap(corner);
      await tester.pump();
      expect(
        tester.widget<Semantics>(corner).properties.label,
        contains('Turn East'),
      );
      await tester.tap(find.byTooltip('Reset'));
      await tester.pump();
      await tester.tap(find.byTooltip('Back to group'));
      await tester.pumpAndSettle();
      expect(find.text('In progress'), findsOneWidget);
      await tester.tap(behind);
      await tester.pumpAndSettle();
      expect(find.text('In progress'), findsOneWidget);
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      expect(find.text('DARK PORT'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await launch();
      for (var step = 0; step < 12; step++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('1.1'), findsOneWidget);
      expect(boardTheme(), SheetStyle.watercolourOutline);
      expect(find.text('DONE'), findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
      await openThemes();
      expect(selectedTheme(SheetStyle.watercolourOutline), findsOneWidget);
      await tester.tap(find.text('Paper'));
      await tester.pumpAndSettle();
      expect(selectedTheme(SheetStyle.paperSheet), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('1.1'), findsOneWidget);
      expect(boardTheme(), SheetStyle.paperSheet);
      expect(find.text('Beat 0'), findsNothing);
      expect(find.text('All sinks filled'), findsNothing);
      for (final pace in ['Normal', 'Fast', 'Slow']) {
        final speed = find.byTooltip(pace);
        expect(speed, findsOneWidget);
        expect(find.text(pace), findsNothing);
        await tester.tap(speed);
        await tester.pump();
      }
      expect(find.byTooltip('Normal'), findsOneWidget);
      expect(turnLabel(), contains('Turn South'));
      for (final label in ['Undo', 'Redo', 'Erase']) {
        final button = find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == label,
        );
        expect(
          tester.widget<IconButton>(button).onPressed,
          label == 'Redo' ? isNull : isNotNull,
        );
      }
      final play = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == 'Play',
      );
      expect(tester.widget<IconButton>(play).onPressed, isNotNull);
      await tester.tap(play);
      await tester.pump();
      expect(tester.widget<IconButton>(play).onPressed, isNull);
      await awaitResult(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(turnLabel(), contains('Turn'));
      expect(find.text('DONE'), findsOneWidget);
      expect(tester.widget<IconButton>(play).onPressed, isNotNull);
      await tester.tap(find.byTooltip('Reset'));
      await tester.pump();
      expect(turnLabel(), contains('Empty'));
      expect(find.byKey(const ValueKey('beat-counter')), findsNothing);
      await tester.tap(turn);
      await tester.pump();
      await tester.tap(turn);
      await tester.pump();
      for (final (action, placed) in [
        ('Erase', false),
        ('Undo', true),
        ('Redo', false),
        ('Undo', true),
      ]) {
        await tester.tap(find.byTooltip(action));
        await tester.pump();
        expect(turnLabel(), placed ? contains('Turn') : contains('Empty'));
        expect(find.text('Beat 0'), placed ? findsOneWidget : findsNothing);
        expect(tester.widget<IconButton>(play).onPressed, isNull);
      }
      await awaitResult(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      // Place a straight Turn before the sink's column.
      await tester.tap(find.byKey(const ValueKey('cell-2-1')));
      final deadline = DateTime.now().add(const Duration(seconds: 12));
      while (find.text('Run incomplete').evaluate().isEmpty &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('Run incomplete'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                w.painter is SinkDrawing &&
                (w.painter as SinkDrawing).sink.label == 'A',
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset progress'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Reset progress'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Progress reset.'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('DARK PORT'), findsOneWidget);
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.text('0 of $sheetCount complete'), findsOneWidget);
    },
  );
  for (final (group, first, part, cell, next) in [
    ('Memory', 'first-read', Part.register, 'cell-2-2', 'read-again'),
    ('Streams', 'rear-first', Part.queue, 'cell-3-2', 'waiting-room'),
  ]) {
    testWidgets(
      'a saved game opens $group and clears its first sheet with ${part.label}',
      (tester) async {
        await useLandscape(tester);
        final dir = await Directory.systemTemp.createTemp('machine-$first');
        addTearDown(() => dir.delete(recursive: true));
        final store = MachineStore(
          locate: () async => File('${dir.path}/machine.json'),
        );
        final catalog = MachineLevel.catalog(
          await rootBundle.loadString('assets/machine/levels.json'),
        );
        final progress = MachineProgress()..pace = 5;
        for (final sheet in catalog.takeWhile(
          (sheet) => sheet.group != group,
        )) {
          progress.stars[sheet.id] = 1;
          progress.lessons.seen.addAll(sheet.equipment);
        }
        progress.lessons.bend = BendStep.finished;
        await store.write(progress);
        await tester.pumpWidget(
          DarkPort(
            store: store,
            settings: SettingsStore(
              locate: () async => File('${dir.path}/settings.json'),
            ),
            audioEnabled: false,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('group-$group')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('open-$first')));
        await tester.pumpAndSettle();
        expect(find.text(part.rule), findsOneWidget);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(cell)));
        await awaitResult(tester);
        final saved = await store.load(catalog);
        expect(saved.stars[first], 1);
        expect(
          saved.isUnlocked(
            catalog,
            catalog.indexWhere((sheet) => sheet.id == next),
          ),
          isTrue,
        );
      },
    );
  }
}
