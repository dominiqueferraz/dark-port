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
      await tap(find.byKey(const ValueKey('open-lab-double-spiral-exchange')));
      Future<void> press(String key, [int times = 1]) async {
        for (var i = 0; i < times; i++) {
          await tap(find.byKey(ValueKey(key)));
        }
      }

      await capture('opening');
      await press('rotor-A', 2);
      await press('rotor-B', 2);
      await press('junction-7-1');
      await press('junction-4-9');
      await press('tool-clock');
      await press('fit-2-9');
      await press('fit-6-0', 2);
      await press('tool-invert');
      await press('fit-3-3');
      await capture('built');
      for (final marks in [5, 7]) {
        if (marks == 7) {
          await press('rotor-A', 2);
          await press('rotor-B', 3);
          await press('junction-7-1');
          await press('junction-4-9');
        }
        await tester.tap(find.byTooltip('Play'));
        final result = find.byKey(const ValueKey('maze-board-result'));
        final until = DateTime.now().add(const Duration(seconds: 75));
        while (result.evaluate().isEmpty && DateTime.now().isBefore(until)) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(result, findsOneWidget);
        expect(
          tester.widget<Semantics>(result).properties.label,
          (marks == 7 ? MazeEnding.escorted : MazeEnding.recovered).message,
        );
        expect((await store.load())[doubleSpiral.progressId], marks);
        await capture('solved-$marks');
        await tap(find.byTooltip('Edit launch build'));
      }
    }, skip: !const bool.fromEnvironment('DENSE_MAZE'));
  }
}
