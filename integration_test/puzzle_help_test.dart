import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/drafting_controls.dart' show HelpEntry;
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/board_paint.dart' show waitForPuzzleOpening;
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in SheetStyle.playerThemes) {
    testWidgets('discover parts and view settings in ${style.name}', (
      tester,
    ) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('puzzle-discovery');
      addTearDown(() => dir.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${dir.path}/maze.json'),
      );
      final settings = SettingsStore(
        locate: () async => File('${dir.path}/settings.json'),
      );
      await settings.write(SheetLookChoice(style: style));

      final boundary = GlobalKey();
      Future<void> capture(String name) async {
        const captureSettings = bool.fromEnvironment('CAPTURE_PART_SETTINGS');
        const captureAll = bool.fromEnvironment('CAPTURE_PUZZLE_HELP');
        if (!captureAll &&
            !(captureSettings && style == SheetStyle.playerThemes.first &&
                const {'elbow-settings', 'elbow-fit', 'guide-settings', 'guide-controls'}.contains(name))) {
          return;
        }
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          final path = '${Directory.systemTemp.path}/help-${style.id}-$name.png';
          final pending = await File('$path.pending').writeAsBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          );
          await pending.rename(path);
        } finally {
          image.dispose();
        }
      }

      Future<void> launch() async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: DarkPort(
              key: UniqueKey(),
              store: store,
              settings: settings,
              audioEnabled: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> enter(String id) async {
        await tap(find.text('Play'));
        await tap(find.byKey(const ValueKey('group-1')));
        await tap(find.byKey(ValueKey('open-$id')));
        await waitForPuzzleOpening(tester);
      }

      await launch();
      await capture('home');
      await tap(find.text('How to play'));
      expect(find.text('Parts'), findsNothing);
      expect(find.text('Terminals'), findsNothing);
      await tap(find.byTooltip('Close'));
      await enter('first-fiber');
      final bubble = find.byKey(const ValueKey('puzzle-lesson'));
      expect(
        find.descendant(of: bubble, matching: find.text('How to play')),
        findsOneWidget,
      );
      await capture('introduction');
      await tap(bubble);
      expect(bubble, findsNothing);
      expect(find.byTooltip('Home'), findsNothing);
      await capture('puzzle-toolbar');

      await launch();
      await tap(find.text('How to play'));
      await tap(find.text('Parts'));
      await capture('parts');
      expect(find.text('Straight'), findsOneWidget);
      expect(find.text('Crossing'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is MazeToolIcon && w.tool == BuildTool.straight,
        ),
        findsWidgets,
      );
      await tap(find.text('Terminals'));
      expect(find.text('R1 · Receiver'), findsOneWidget);
      expect(find.text('T1 · Token'), findsOneWidget);
      await tap(find.byTooltip('Close'));
      await enter('first-fiber');
      expect(bubble, findsNothing);
      await tap(find.byTooltip('Back to group'));

      final firstProgress = await store.loadProgress();
      await store.write({'first-fiber': 1}, acknowledged: firstProgress.acknowledged);
      await launch();
      await enter('token-bend');
      expect(find.descendant(of: bubble, matching: find.text('Fixed plate')), findsOneWidget);
      expect(find.descendant(of: bubble, matching: find.textContaining('Fit the elbow')), findsOneWidget);
      await capture('fixed-plate');
      await tap(bubble);
      expect(bubble, findsNothing);
      final elbow = find.byKey(const ValueKey('tool-elbow'));
      await tester.longPress(elbow);
      await tester.pumpAndSettle();
      for (final name in BuildTool.elbow.fiberOrientationNames) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.textContaining('Try next setting'), findsNothing);
      await capture('elbow-settings');
      await tap(find.byTooltip('Close'));

      final socket = find.byKey(const ValueKey('fit-0-1'));
      String? orientation() => tester.widget<Semantics>(
        find.ancestor(of: socket, matching: find.byType(Semantics)).first,
      ).properties.value;
      await tap(socket);
      expect(orientation(), 'East–south');
      await capture('elbow-fit');
      for (final expected in [
        'North–east',
        'South–west',
        'West–north',
        'East–south',
        'North–east',
      ]) {
        await tap(socket);
        expect(orientation(), expected);
      }
      await tap(find.byTooltip('Playback speed 1×'));
      expect(find.widgetWithText(IconButton, '2×'), findsOneWidget);
      await capture('speed-2x');
      await tap(find.byTooltip('Playback speed 2×'));
      expect(find.widgetWithText(IconButton, '4×'), findsOneWidget);
      await capture('speed-4x');
      final play = tester.getRect(find.byTooltip('Play'));
      await tester.tapAt(play.centerRight - const Offset(2, 0));
      await tester.pump();
      expect(tester.getRect(find.byTooltip('Pause')), play);
      expect(find.byTooltip('Playback speed 4×'), findsOneWidget);
      final delivery = find.byKey(const ValueKey('maze-delivery-result'));
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (delivery.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(delivery, findsOneWidget);
      expect(find.descendant(
        of: find.byKey(const ValueKey('playing-area')),
        matching: find.byIcon(Icons.check),
      ), findsNothing);
      await capture('token-bend-won');
      await tap(find.byTooltip('Back to group'));
      final learned = await store.loadProgress();
      await store.write(
        {'first-fiber': 1, 'token-bend': 1},
        opened: learned.opened,
        acknowledged: learned.acknowledged,
      );
      await launch();
      await tap(find.text('How to play'));
      await tap(find.text('Controls'));
      final next = find.widgetWithText(HelpEntry, 'Next puzzle');
      expect(tester.widget<HelpEntry>(next).leading, isNull);
      await capture('guide-controls');
      await tap(find.text('Parts'));
      for (final name in BuildTool.elbow.fiberOrientationNames) {
        expect(find.text(name), findsOneWidget);
      }
      await capture('guide-settings');
      await tap(find.byTooltip('Close'));
      await enter('quarter-turn');
      expect(
        find.descendant(of: bubble, matching: find.text('Rotating plate')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bubble, matching: find.textContaining('Fit CLK')),
        findsOneWidget,
      );
      await tap(bubble);
      expect(bubble, findsNothing);

      // A stars-only save is sufficient to unlock Four Ends and remember earlier parts.
      await store.write({'first-fiber': 1, 'token-bend': 1, 'quarter-turn': 1});
      await launch();
      await enter('four-ends');
      expect(
        find.descendant(of: bubble, matching: find.text('Crossing')),
        findsOneWidget,
      );
      final glyph = find.descendant(
        of: bubble,
        matching: find.byType(MazeToolIcon),
      );
      final trayIcon = find.descendant(
        of: find.byKey(const ValueKey('tool-junction')),
        matching: find.byType(MazeToolIcon),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('lesson-target'))),
        tester.getCenter(trayIcon),
      );
      expect(
        tester
            .widgetList<MazeToolIcon>(glyph)
            .map((icon) => icon.junctionSetting),
        [0, 1, 2],
      );
      await capture('crossing');
      await tap(glyph.at(1));
      await dismissPuzzleTips(tester);
      expect(bubble, findsNothing);
      expect(find.byKey(const ValueKey('tool-junction')), findsOneWidget);
      await tap(find.byTooltip('Back to group'));
      final progress = await store.loadProgress();
      await store.write(
        {
          for (final sheet in puzzleSet.sheets.take(9)) sheet.progressId: 1,
          timedPassages.finale.progressId: 1,
        },
        opened: progress.opened,
        acknowledged: progress.acknowledged,
      );
      await launch();
      await enter('first-write');
      while (bubble.evaluate().isNotEmpty &&
          find.descendant(of: bubble, matching: find.text('Printed NOT')).evaluate().isEmpty) {
        await tap(bubble);
      }
      expect(find.descendant(of: bubble, matching: find.text('Printed NOT')), findsOneWidget);
      expect(find.byKey(const ValueKey('tool-invert')), findsNothing);
      await capture('printed-not');
      await dismissPuzzleTips(tester);
      await tap(find.byTooltip('Parts guide'));
      expect(find.text('Printed NOT'), findsOneWidget);
      expect(find.textContaining('quarter turn'), findsNothing);
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Back to group'));
      await tap(find.byTooltip('Back to Endless Mode'));
      await tap(find.byKey(const ValueKey('group-7')));
      final firstLight = materialsLab.sheets.first;
      await tap(find.byKey(ValueKey('open-${firstLight.progressId}')));
      await waitForPuzzleOpening(tester);
      final detectorTitle = find.descendant(of: bubble, matching: find.text('Fixed detector'));
      while (bubble.evaluate().isNotEmpty && detectorTitle.evaluate().isEmpty) {
        await tap(bubble);
      }
      expect(detectorTitle, findsOneWidget);
      expect(find.byKey(const ValueKey('tool-detector')), findsNothing);
      await capture('fixed-detector');
      await dismissPuzzleTips(tester);
      await tap(find.byTooltip('Back to group'));
      await tap(find.byTooltip('Back to Endless Mode'));
      await tap(find.byTooltip('Return to title'));
      await tap(find.text('Settings'));
      await tap(find.text('Progress'));
      await tap(find.text('Reset progress'));
      await tap(find.text('Reset progress').last);
      await tap(find.byTooltip('Back'));
      await enter('first-fiber');
      expect(
        find.descendant(of: bubble, matching: find.text('How to play')),
        findsOneWidget,
      );
      await dismissPuzzleTips(tester);
      await store.loadProgress();
    });
  }
}
