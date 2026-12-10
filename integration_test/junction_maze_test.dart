import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart' show puzzleSet;
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/output_readout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/board_gestures.dart';
import '../test/support/group_builds.dart';
import '../test/support/maze_replay.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('play the Fiber Foundations through the landscape console', (
    tester,
  ) async {
    await useLandscape(tester);
    // The test binding launches DarkPort directly, bypassing main's font notice.
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(const [
        'DINish Condensed',
      ], await rootBundle.loadString('assets/drafting/OFL.txt'));
    });
    final dir = await Directory.systemTemp.createTemp('maze-walkthrough');
    addTearDown(() => dir.delete(recursive: true));
    final store = MazeStore(locate: () async => File('${dir.path}/maze.json'));
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: DarkPort(store: store, audioEnabled: false),
      ),
    );
    await tester.pumpAndSettle();
    for (final style in SheetStyle.playerThemes) {
      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('CAPTURE_JUNCTION_MAZE')) return;
        final prefix = style.id;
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
      await tester.tap(find.text(style.name));
      await tester.pumpAndSettle();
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
      await tap(find.text('Reset progress').last);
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
      expect(find.text('Parts'), findsNothing);
      expect(find.text('Terminals'), findsNothing);
      await tap(find.text('Controls'));
      expect(find.text('Fit and turn').hitTestable(), findsOneWidget);
      await capture('help-controls');
      await tap(find.byTooltip('Close'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.text(' 0 / 93'), findsOneWidget);
      await capture('groups');
      await tap(find.byKey(const ValueKey('group-1')));
      final secondPass = puzzleSet.sheets.singleWhere(
        (sheet) => sheet.title == 'Second Pass',
      );
      expect(
        find.byTooltip('Complete ${secondPass.number} Second Pass to unlock'),
        findsOneWidget,
      );
      expect(find.text('Complete ${secondPass.number}'), findsOneWidget);
      expect(
        tester
            .widget<InkWell>(find.byKey(const ValueKey('open-return-crossing')))
            .onTap,
        isNull,
      );
      await capture('fiber-foundations');
      Future<void> waitFor(Finder target) async {
        final deadline = DateTime.now().add(const Duration(seconds: 150));
        while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(target, findsOneWidget);
      }

      final faces = find.byType(TrayPartFace);
      List<(String, int?)> trayStock() => tester
          .widgetList<TrayPartFace>(faces)
          .map((face) => (face.name, face.count))
          .toList();

      Future<void> waitForDelivery(
        String label,
        List<(String, int?)> stock,
      ) async {
        final mark = find.byKey(const ValueKey('maze-delivery-result'));
        await waitFor(mark);
        expect(tester.widget<Semantics>(mark).properties.label, label);
        expect(find.text(label), findsNothing);
        expect(trayStock(), stock);
        expect(
          tester.widgetList<TrayPartFace>(faces).every((face) => !face.enabled),
          isTrue,
        );
        final info = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
        expect(info.contains(tester.getCenter(mark)), isTrue);
      }

      for (final sheet in puzzleSet.sheets) {
        for (final route in routes[sheet.slot]!) {
          final card = find.byKey(ValueKey('open-${sheet.progressId}'));
          await tester.ensureVisible(card);
          await tap(card);
          await dismissPuzzleTips(tester);
          expect(find.text(sheet.number), findsOneWidget);
          expect(find.text(sheet.objective.replaceAll('{pattern}', 'these bits')), findsOneWidget);
          final digits = find.descendant(
            of: find.byType(OutputReadout),
            matching: find.byType(PuzzleDigitSocket),
          );
          expect(
            tester.widgetList<PuzzleDigitSocket>(digits).map((digit) => digit.digit),
            sheet.outputTarget,
          );
          await capture('sheet-${sheet.number}-opening');

          for (final action in route.fits) {
            await replayFit(tester, action);
          }
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            }
          }

          if (sheet.slot == 5) {
            final action = route.fits.last;
            final (tool, at, _) = action;
            final fitted = find.byKey(ValueKey('fit-${at.x}-${at.y}'));
            final panel = tester.getRect(
              find.byKey(const ValueKey('puzzle-info')),
            );
            await tester.drag(fitted, panel.center - tester.getCenter(fitted));
            await tester.pumpAndSettle();
            expect(find.byKey(ValueKey('tool-${tool.name}')), findsOneWidget);
            await replayFit(tester, action);
          }
          await capture('sheet-${sheet.number}-built');
          if (sheet.slot == 6) {
            final fibers = find.byKey(const ValueKey('maze-fibers'));
            final fitted = tester.getRect(fibers);
            await pinchBoard(tester, fitted.center, fromRadius: 20, toRadius: 80);
            expect(tester.getRect(fibers).width, closeTo(4 * fitted.width, .01));
            final beforePan = tester.getTopLeft(fibers);
            const pan = Offset(32, -24);
            await panWithTwoFingers(tester, fitted.center - const Offset(24, 0), pan);
            expect(
              (tester.getTopLeft(fibers) - beforePan - pan).distance,
              lessThan(.01),
            );
            await capture('sheet-${sheet.number}-zoom');
            await pinchBoard(tester, fitted.center, fromRadius: 96, toRadius: 20);
            expect(tester.getRect(fibers), fitted);
            await capture('sheet-${sheet.number}-refit');
          }
          final stock = trayStock();
          await tester.tap(find.byTooltip('Play'));
          if (sheet.slot == 5) {
            await waitFor(find.text('Beat 1'));
            expect(find.text('Bit 1'), findsNothing);
            await capture('sheet-${sheet.number}-playing');
          }
          await waitForDelivery(route.ending.message, stock);
          expect(find.byKey(const ValueKey('solution-stars')), findsOneWidget);
          await capture('sheet-${sheet.number}-solved');
          await tap(find.byTooltip('Rewind'));
          expect(find.byKey(const ValueKey('solution-stars')), findsOneWidget);
          await tap(find.byTooltip('Back to group'));
        }
        expect((await store.load())[sheet.progressId]! & 7, 7);
      }
      await tap(find.byTooltip('Back to Endless Mode'));
      final saved = await store.load();
      final total = puzzleSet.sheets.fold(0, (sum, sheet) => sum + sheet.starBits.length);
      final earned = puzzleSet.sheets.fold(0, (sum, sheet) => sum + sheet.earnedStars(saved[sheet.progressId] ?? 0));
      expect(find.text(' $earned / $total'), findsOneWidget);
      await capture('groups-complete');
      await tap(find.byTooltip('Return to title'));
    }
  });
}
