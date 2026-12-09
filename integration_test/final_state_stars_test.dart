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

import '../test/support/maze_replay.dart';
import '../test/support/final_state_builds.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final style in SheetStyle.playerThemes) {
    testWidgets('final-state goals at Fit in ${style.name}', (tester) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('state-replays');
      addTearDown(() => dir.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${dir.path}/progress.json'),
      );
      final settings = SettingsStore(
        locate: () async => File('${dir.path}/settings.json'),
      );
      const sample = <String>{
        'return-crossing',
        'latch-loop',
        'radio-return-receipt',
        'memory-split-verdict',
        'rail-closing-time',
      };
      const sampleOnly = bool.fromEnvironment('SAMPLE_STATE_MAZES');
      final sheets = allMazeSheets.where(
        (sheet) =>
            sheet.finalStateGoal != null &&
            (!sampleOnly || sample.contains(sheet.progressId)),
      );
      await store.write({for (final sheet in sheets) sheet.progressId: 7});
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
        if (!const bool.fromEnvironment('CAPTURE_STATE_MAZES')) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File(
            '${Directory.systemTemp.path}/dark-port-state-${style.name}-$name.png',
          ).writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tap(find.text('Play'));
      for (final sheet in sheets) {
        final builds = finalStateBuilds[sheet.progressId]!;
        await tap(find.byKey(ValueKey('group-${sheet.group}')));
        await tap(find.byKey(ValueKey('open-${sheet.progressId}')));
        await dismissPuzzleTips(tester);
        final description = sheet.finalStateGoal!.description;
        final stateDescription = find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              (widget.data == description ||
                  widget.semanticsLabel == description),
          description: 'star description for ${sheet.title}',
        );
        expect(stateDescription, findsNothing);
        await tap(find.byTooltip('Parts guide'));
        expect(stateDescription, findsNothing);
        await tap(find.byTooltip('Close'));
        for (final action in builds.fits) {
          await replayFit(tester, action);
        }
        for (final (cell, turns) in builds.junctions) {
          for (var i = 0; i < turns; i++) {
            await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
          }
        }
        await tap(find.byTooltip('Playback speed 1×'));
        await tap(find.byTooltip('Playback speed 2×'));
        await tester.tap(find.byTooltip('Play'));
        final result = find.byKey(const ValueKey('maze-delivery-result'));
        final deadline = DateTime.now().add(const Duration(seconds: 24));
        while (result.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(result, findsOneWidget, reason: sheet.title);
        final saved = await store.load();
        expect(saved[sheet.progressId], sheet.allStars, reason: sheet.title);
        await tester.pumpAndSettle();
        await capture(sheet.progressId);
        await tap(find.byKey(const ValueKey('solution-stars')));
        expect(find.text(sheet.finalStateGoal!.title), findsOneWidget);
        expect(stateDescription, findsOneWidget);
        if (sheet.progressId == 'rail-berth-ledger') {
          expect(find.text('Full Coverage'), findsOneWidget);
        }
        if (sampleOnly || sheet.progressId == 'rail-berth-ledger') {
          await capture('awards-${sheet.progressId}');
        }
        await tap(find.byTooltip('Close'));
        expect(stateDescription, findsNothing);
        await tap(find.byTooltip('Back to group'));
        await tap(find.byTooltip('Back to Endless Mode'));
      }
    });
  }
}
