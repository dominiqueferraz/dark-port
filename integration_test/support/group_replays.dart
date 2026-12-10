import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/expanded_final_state_builds.dart';
import '../../test/support/maze_replay.dart';
import 'landscape.dart';

void replayGroup({
  required MazeGroup group,
  MazeGroup? previous,
  required List<List<ReplayRoute>> routes,
  required String capturePrefix,
  required bool captureBoards,
}) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in SheetStyle.playerThemes) {
    testWidgets('${group.title} replays and saves all stars in ${style.name}', (
      tester,
    ) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('group-replays');
      addTearDown(() => dir.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${dir.path}/progress.json'),
      );
      if (previous != null) await store.write({previous.finale.progressId: 1});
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
        if (!captureBoards) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          await File(
            '${Directory.systemTemp.path}/dark-port-$capturePrefix-${style.name}-$name.png',
          ).writeAsBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tap(find.text('Play'));
      if (captureBoards && group == materialsLab) {
        await tester.ensureVisible(find.byKey(ValueKey('group-${group.number}')));
        await tester.pumpAndSettle();
        await capture('group');
      }
      await tap(find.byKey(ValueKey('group-${group.number}')));
      for (final (index, sheet) in group.sheets.indexed) {
        final builds = [
          ...routes[index],
          ?expandedFinalStateBuilds[sheet.progressId]?.firstOrNull,
        ];
        for (final (routeIndex, route) in builds.indexed) {
          await tap(find.byKey(ValueKey('open-${sheet.progressId}')));
          await dismissPuzzleTips(tester);
          if (routeIndex == 0) await capture('${sheet.number}-opening');
          for (final action in route.fits) {
            await replayFit(tester, action);
          }
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            }
          }
          if (group.number == 3 && index == 2) await capture('3.3-coverage');
          if (group == materialsLab) await capture('${sheet.number}-route-${routeIndex + 1}');
          if (group == timedPassages && routeIndex == 1) {
            await capture('${sheet.number}-${sheet.coverageStar ? 'coverage' : 'token'}-build');
          }
          if ((sheet.progressId == 'radio-remote-turn' || group.number == 5 || group == timedPassages) && routeIndex == 0) {
            await capture('${sheet.number}-build');
          }
          // Later sheets combine multiple deliveries and return trips.
          if ((group == timedPassages || group == materialsLab) && sheet.slot >= 7) {
            await tap(find.byTooltip('Playback speed 1×'));
            await tap(find.byTooltip('Playback speed 2×'));
          }
          await tester.tap(find.byTooltip('Play'));
          final result = find.byKey(const ValueKey('maze-delivery-result'));
          final counter = find.textContaining(RegExp(r'^Beat \d+$'));
          final stalled = Stopwatch()..start();
          int? lastBeat;
          final frame = switch (sheet.progressId) {
            'timed-one-beat-later' => (5, 'held'),
            'timed-two-shutters' => (6, 'held'),
            'timed-meet-in-the-middle' => (12, 'sync'),
            'timed-catch-up' => (7, 'slide'),
            'timed-clear-air' => (17, 'slide'),
            _ => null,
          };
          var pending = captureBoards && routeIndex == 0 ? frame : null;
          while (result.evaluate().isEmpty &&
              stalled.elapsed < const Duration(seconds: 4)) {
            await tester.pump(Duration(milliseconds: pending == null ? 120 : 30));
            final label = tester.widgetList<Text>(counter).firstOrNull?.data;
            if (label != null) {
              final beat = int.parse(label.substring('Beat '.length));
              expect(beat, lessThanOrEqualTo(route.beats), reason: sheet.number);
              if (beat != lastBeat) stalled.reset();
              lastBeat = beat;
            }
            if (pending case (final beat, final name)
                when find.text('Beat $beat').evaluate().isNotEmpty) {
              await tester.pump(JunctionMazeRoom.beatDurationFor(sheet) ~/ 2);
              await capture('${sheet.number}-$name');
              pending = null;
            }
          }
          expect(result, findsOneWidget, reason: sheet.number);
          expect(
            tester.widget<Semantics>(result).properties.label,
            isIn(
              MazeEnding.values
                  .where((end) => end.won)
                  .map((end) => end.message),
            ),
            reason: '${sheet.number}, route ${routeIndex + 1}',
          );
          if (routeIndex == 0) await capture('${sheet.number}-solved');
          await tap(find.byTooltip('Rewind'));
          await tap(find.byTooltip('Back to group'));
        }
        expect((await store.load())[sheet.progressId], sheet.allStars, reason: sheet.number);
      }
      await tap(find.byTooltip('Back to Endless Mode'));
      final total = group.sheets.fold(0, (sum, sheet) => sum + sheet.starBits.length);
      expect(find.text(' $total / $total'), findsOneWidget);
    });
  }
}
