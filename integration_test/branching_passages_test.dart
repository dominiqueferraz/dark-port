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

import '../test/support/branch_builds.dart';
import '../test/support/maze_replay.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in SheetStyle.playerThemes) {
    testWidgets('play every Branching Passages route in ${style.name}', (
      tester,
    ) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('branch-replays');
      addTearDown(() => dir.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${dir.path}/progress.json'),
      );
      await store.write({'last-collection': 1});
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
        if (!const bool.fromEnvironment('CAPTURE_BRANCH_MAZES')) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 1);
        try {
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          await File(
            '${Directory.systemTemp.path}/branch-maze-${style.name}-$name.png',
          ).writeAsBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tap(find.text('Play'));
      await tap(find.byKey(const ValueKey('group-2')));
      for (final (i, sheet) in branchingPassages.sheets.indexed) {
        for (final (j, route) in branchBuilds[i].indexed) {
          await tap(find.byKey(ValueKey('open-${sheet.progressId}')));
          await dismissPuzzleTips(tester);
          for (final action in route) {
            final (part, cell, taps) = action;
            if (part == BuildTool.junction && sheet.junctions.containsKey(cell)) {
              for (var n = 0; n < taps; n++) {
                await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
              }
              continue;
            }
            await replayFit(tester, action);
          }
          if (j == 0) await capture('${sheet.number}-built');
          await tester.tap(find.byTooltip('Play'));
          final result = find.byKey(const ValueKey('maze-delivery-result'));
          final until = DateTime.now().add(const Duration(seconds: 30));
          while (result.evaluate().isEmpty && DateTime.now().isBefore(until)) {
            await tester.pump(const Duration(milliseconds: 120));
          }
          expect(result, findsOneWidget);
          expect(
            tester.widget<Semantics>(result).properties.label,
            isIn(MazeEnding.values.where((e) => e.won).map((e) => e.message)),
            reason: sheet.number,
          );
          await capture('${sheet.number}-solved-$j');
          await tap(find.byTooltip('Rewind'));
          await tap(find.byTooltip('Back to group'));
        }
        expect((await store.load())[sheet.progressId]! & 7, 7);
      }
      await tap(find.byTooltip('Back to Endless Mode'));
      final saved = await store.load();
      final total = branchingPassages.sheets.fold(0, (sum, sheet) => sum + sheet.starBits.length);
      final earned = branchingPassages.sheets.fold(0, (sum, sheet) => sum + sheet.earnedStars(saved[sheet.progressId] ?? 0));
      expect(find.text(' $earned / $total'), findsOneWidget);
    });
  }
}
