import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart' show puzzleSet;
import 'package:dark_port/main.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/group_builds.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('play the Puzzle Set through the landscape console', (
    tester,
  ) async {
    await useLandscape(tester);
    // The test binding launches DarkPort directly, bypassing main's font notice.
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(const [
        'DINish Condensed',
      ], await rootBundle.loadString('assets/drafting/OFL.txt'));
    });
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: const DarkPort(audioEnabled: false),
      ),
    );
    await tester.pumpAndSettle();
    Future<Finder> revealSheet(String title) async {
      final row = find.widgetWithText(ListTile, title);
      final slot = puzzleSet.sheets.indexWhere((sheet) => sheet.title == title);
      for (var step = 0; step < puzzleSet.sheets.length; step++) {
        if (row.evaluate().isNotEmpty) {
          await Scrollable.ensureVisible(tester.element(row), alignment: .5);
          await tester.pumpAndSettle();
          expect(row.hitTestable(), findsOneWidget, reason: title);
          return row;
        }
        final visible = tester
            .widgetList<ListTile>(find.byType(ListTile).hitTestable())
            .first;
        final first = puzzleSet.sheets.indexWhere(
          (sheet) => sheet.number == (visible.leading! as Text).data,
        );
        await tester.drag(
          find.byType(ListView),
          Offset(0, first > slot ? 180 : -180),
        );
        await tester.pumpAndSettle();
      }
      throw StateError('Could not reach $title in Puzzle Set.');
    }

    for (final theme in ['Watercolour', 'Fiber Console']) {
      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('CAPTURE_JUNCTION_MAZE')) return;
        final prefix = theme == 'Watercolour' ? 'switchback' : 'fiber-console';
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File(
            '${Directory.systemTemp.path}/$prefix-$name.png',
          ).writeAsBytes(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(theme));
      await tester.pumpAndSettle();
      final style = theme == 'Watercolour'
          ? SheetStyle.paperSheet
          : SheetStyle.fiberConsole;
      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold).last);
        expect(context.sheet, style);
        expect(Theme.of(context).colorScheme.primary, style.controlInk);
      }

      await capture('settings');
      await tap(find.text('General'));
      await capture('general');
      await tap(find.text('Audio'));
      await capture('audio');
      await tap(find.text('Progress'));
      await capture('progress');
      await tap(find.text('Reset progress'));
      await capture('reset');
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Back'));
      await capture('home');
      await tap(find.text('About'));
      await capture('about');
      await tap(find.text('Open-source licenses'));
      final package = find.widgetWithText(ListTile, 'DINish Condensed');
      expect(package, findsOneWidget);
      await capture('licenses');
      await tap(package);
      await capture('notice');
      await tap(find.byTooltip('Back'));
      await tap(find.byTooltip('Back'));
      await tap(find.byTooltip('Close'));
      await tap(find.text('How to play'));
      await capture('how-to-play');
      for (final (tab, entry) in [
        ('Controls', 'Fit and turn'),
        ('Parts', 'Four-port junction'),
        ('Terminals', 'R1 · Receiver'),
      ]) {
        await tap(find.text(tab));
        expect(find.text(entry).hitTestable(), findsOneWidget);
        await capture('help-${tab.toLowerCase()}');
      }
      await tap(find.byTooltip('Close'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.text('Puzzle Set'), findsOneWidget);
      expect(find.text('Group 1'), findsOneWidget);
      expect(find.text('1.0'), findsOneWidget);
      await capture('puzzle-set');
      Future<void> fit(String tool, int x, int y, int count) async {
        final choice = find.byKey(ValueKey('tool-$tool'));
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        for (var i = 0; i < count; i++) {
          await tester.tap(find.byKey(ValueKey('fit-$x-$y')));
          await tester.pumpAndSettle();
        }
      }

      Future<void> waitFor(Finder target) async {
        final deadline = DateTime.now().add(const Duration(seconds: 150));
        while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(target, findsOneWidget);
      }

      Future<void> waitForBoardResult(String label) async {
        final mark = find.byKey(const ValueKey('maze-board-result'));
        await waitFor(mark);
        expect(tester.widget<Semantics>(mark).properties.label, label);
        expect(find.text(label), findsNothing);
        expect(find.byType(TrayPartFace), findsNothing);
        final info = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
        expect(tester.getRect(mark).right, lessThan(info.left));
      }

      for (final sheet in puzzleSet.sheets) {
        await tap(await revealSheet(sheet.title));
        expect(find.text(sheet.number), findsOneWidget);
        await capture('sheet-${sheet.number}-opening');
        if ([0, 21, 1, 2, 3, 15, 17, 18, 20].contains(sheet.slot)) {
          final route = sheet.slot == 15
              ? routes[15]![2]
              : routes[sheet.slot]!.first;
          for (final (tool, cell, taps) in route.fits) {
            await fit(tool.name, cell.x, cell.y, taps);
          }
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            }
          }
          for (final (i, turns) in route.inserts.indexed) {
            for (var n = 0; n < turns; n++) {
              await tap(
                find.byKey(ValueKey('rotor-${String.fromCharCode(65 + i)}')),
              );
            }
          }
          if (sheet.slot == 0) {
            final (tool, at, taps) = route.fits.last;
            final fitted = find.byKey(ValueKey('fit-${at.x}-${at.y}'));
            final panel = tester.getRect(
              find.byKey(const ValueKey('puzzle-info')),
            );
            await tester.drag(fitted, panel.center - tester.getCenter(fitted));
            await tester.pumpAndSettle();
            expect(find.byKey(ValueKey('tool-${tool.name}')), findsOneWidget);
            await fit(tool.name, at.x, at.y, taps);
          }
          await capture('sheet-${sheet.number}-built');
          if (sheet.slot == 15) {
            await tester.tap(find.byTooltip('Board zoom'));
            await tester.pumpAndSettle();
            await tap(
              find.byWidgetPredicate(
                (w) => w is CheckedPopupMenuItem<double> && w.value == 4,
              ),
            );
            await capture('sheet-${sheet.number}-zoom');
            await tap(find.byTooltip('Board zoom'));
            await tap(
              find.byWidgetPredicate(
                (w) => w is CheckedPopupMenuItem<double> && w.value == 1,
              ),
            );
            await capture('sheet-${sheet.number}-refit');
          }
          await tester.tap(find.byTooltip('Play'));
          await waitForBoardResult(route.ending.message);
          expect(find.text('Beat ${route.beats}'), findsOneWidget);
          await capture('sheet-${sheet.number}-solved');
          await tap(find.byTooltip('Edit launch build'));
          expect(find.text('Beat 0'), findsOneWidget);
        }
        await tap(find.byTooltip('Back to group'));
      }
      await tap(find.byTooltip('Return to title'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Puzzle Set'), findsOneWidget);
    await revealSheet('First light');
    for (final sheet in puzzleSet.sheets) {
      final row = await revealSheet(sheet.title);
      if ([
        'second-pass',
        'return-crossing',
        '1.1',
        '1.2',
        '1.8',
        '1.20',
        'exchange',
        'night',
      ].contains(sheet.progressId)) {
        expect(
          find.descendant(of: row, matching: find.text('DONE')),
          findsOneWidget,
        );
      }
      expect(find.text(sheet.number), findsOneWidget);
      expect(find.text(sheet.title), findsOneWidget);
    }
  });
}
