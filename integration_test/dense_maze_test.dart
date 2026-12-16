import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/double_spiral_builds.dart';
import '../test/support/maze_replay.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in SheetStyle.playerThemes) {
    testWidgets('play both Double Spiral routes in ${style.name}', (
      tester,
    ) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('dense-replays');
      addTearDown(() => dir.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${dir.path}/progress.json'),
      );
      await store.write({
        for (final sheet in allMazeSheets.takeWhile((sheet) => sheet != doubleSpiral))
          sheet.progressId: 1,
      });
      final settings = SettingsStore(
        locate: () async => File('${dir.path}/settings.json'),
      );
      await settings.write(SheetLookChoice(style: style));
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: DarkPort(
            store: store,
            settings: settings,
            audioEnabled: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('CAPTURE_DENSE_MAZE')) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          await File(
            '${Directory.systemTemp.path}/dense-maze-${style.name}-$name.png',
          ).writeAsBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tap(find.text('Play'));
      await tap(find.byKey(const ValueKey('group-2')));
      Future<void> press(String key, [int times = 1]) async {
        for (var i = 0; i < times; i++) {
          await tap(find.byKey(ValueKey(key)));
        }
      }

      final card = find.byKey(ValueKey('open-${doubleSpiral.progressId}'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      expect(find.descendant(of: card, matching: find.text('2.21')), findsOneWidget);
      await capture('campaign');
      for (final marks in [5, 7]) {
        await press('open-${doubleSpiral.progressId}');
        await dismissPuzzleTips(tester);
        if (marks == 5) await capture('opening');
        final fits = marks == 5 ? doubleSpiralDelivery : doubleSpiralShortcut;
        for (final action in fits) {
          final (tool, at, _) = action;
          final tile = find.byKey(ValueKey('tool-${tool.name}'));
          final target = find.byKey(ValueKey('fit-${at.x}-${at.y}'));
          await tester.ensureVisible(tile);
          final drag = await tester.startGesture(tester.getCenter(tile));
          await drag.moveBy(const Offset(-30, 0));
          await tester.pump();
          final socket = tester.getCenter(target);
          await drag.moveTo(socket + const Offset(0, 36));
          await tester.pump();
          final preview = find.byKey(const ValueKey('part-drag-preview'));
          expect((tester.getCenter(preview) - socket).distance, lessThan(.01));
          if (tool == BuildTool.invert && marks == 5) {
            final heading = find.descendant(
              of: find.byKey(const ValueKey('tray-frame')),
              matching: find.byType(SheetSectionLabel),
            );
            final toolbar = find.byKey(const ValueKey('edit-toolbar-frame'));
            final gap = tester.getSize(toolbar).height - consoleButtonSize.height;
            expect(gap, anyOf(closeTo(4, .01), closeTo(8, .01)));
            final clearance =
                tester.getTopLeft(tile).dy - tester.getBottomLeft(heading).dy;
            expect(clearance, closeTo(gap, .01));
            await capture('drag');
          }
          await drag.up();
          await tester.pumpAndSettle();
          await replayFit(tester, action, alreadyFitted: true);
        }
        await capture('built-$marks');
        final reference = fitPieces(doubleSpiral, fits);
        while (reference.pulses.length < 2 && reference.ending == null) {
          reference.step();
        }
        expect(reference.pulses, hasLength(2));
        final splitBeat = find.text('Beat ${reference.beat}');
        await tester.tap(find.byTooltip('Play'));
        final result = find.byKey(const ValueKey('maze-delivery-result'));
        final until = DateTime.now().add(const Duration(seconds: 75));
        var sawSplit = false;
        var sawUnlock = false;
        while (result.evaluate().isEmpty && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 60));
          if (!sawSplit && splitBeat.evaluate().isNotEmpty) {
            expect(find.text('2 pulses in flight'), findsNothing);
            sawSplit = true;
            await capture('split-$marks');
          }
          if (!sawUnlock &&
              find.byWidgetPredicate((widget) =>
                widget is Semantics &&
                widget.properties.label == 'A1' &&
                widget.properties.value == 'Archive unlocked'
              ).evaluate().isNotEmpty) {
            expect(find.text('Archive + token'), findsOneWidget);
            expect(find.text('Archive unlocked'), findsNothing);
            sawUnlock = true;
            await capture('unlocked-$marks');
          }
        }
        expect(sawSplit, isTrue);
        expect(sawUnlock, isTrue);
        expect(result, findsOneWidget);
        expect(
          tester.widget<Semantics>(result).properties.label,
          MazeEnding.recovered.message,
        );
        expect((await store.load())[doubleSpiral.progressId], marks);
        await capture('solved-$marks');
        await tap(find.byTooltip('Back to group'));
      }
    });
  }
}
