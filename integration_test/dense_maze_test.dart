import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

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
      await tap(find.byKey(const ValueKey('group-1')));
      Future<void> press(String key, [int times = 1]) async {
        for (var i = 0; i < times; i++) {
          await tap(find.byKey(ValueKey(key)));
        }
      }

      for (final marks in [5, 7]) {
        await press('open-${doubleSpiral.progressId}');
        if (marks == 5) await capture('opening');
        await press('rotor-A', 3);
        if (marks == 5) {
          await press('rotor-B', 2);
        } else {
          await press('fit-10-2', 2);
        }
        for (final (tool, at, taps) in [
          ('copy', '1-2', 3),
          ('invert', '6-4', 1),
          ('turn', '2-2', 2),
          ('sorter', '8-2', 1),
        ]) {
          await press('tool-$tool');
          await press('fit-$at', taps);
        }
        await capture('built-$marks');
        await tester.tap(find.byTooltip('Play'));
        final result = find.byKey(const ValueKey('maze-board-result'));
        final until = DateTime.now().add(const Duration(seconds: 75));
        var sawSplit = false;
        var sawUnlock = false;
        while (result.evaluate().isEmpty && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 120));
          if (!sawSplit &&
              find.text('2 pulses in flight').evaluate().isNotEmpty &&
              find
                  .textContaining(RegExp(r'^Beat 5[0-9]$'))
                  .evaluate()
                  .isNotEmpty) {
            sawSplit = true;
            await capture('split-$marks');
          }
          if (!sawUnlock &&
              find.text('Archive unlocked').evaluate().isNotEmpty) {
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
    }, skip: !const bool.fromEnvironment('DENSE_MAZE'));
  }
}
