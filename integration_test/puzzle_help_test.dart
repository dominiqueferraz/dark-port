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

import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final style in SheetStyle.playerThemes) {
    testWidgets('discover parts and try Crossing in ${style.name}', (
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
        if (!const bool.fromEnvironment('CAPTURE_PUZZLE_HELP')) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          await File('${Directory.systemTemp.path}/help-${style.id}-$name.png')
              .writeAsBytes(
                png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
              );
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
      }

      await launch();
      await tap(find.text('How to play'));
      expect(find.text('Parts'), findsNothing);
      expect(find.text('Terminals'), findsNothing);
      await tap(find.byTooltip('Close'));
      await enter('second-pass');
      final bubble = find.byKey(const ValueKey('puzzle-lesson'));
      expect(
        find.descendant(of: bubble, matching: find.text('How to play')),
        findsOneWidget,
      );
      await capture('introduction');
      await tap(find.byKey(const ValueKey('next-tip')));
      expect(
        find.descendant(of: bubble, matching: find.text('Source')),
        findsOneWidget,
      );
      await dismissPuzzleTips(tester);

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
      await tap(find.byTooltip('Close'));
      await enter('second-pass');
      expect(bubble, findsNothing);
      await tap(find.byTooltip('Home'));

      // A stars-only save is sufficient to unlock 1.2 and remember 1.1's parts.
      await store.write({'second-pass': 1});
      await launch();
      await enter('return-crossing');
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
      for (final expected in [0, 1, 2, 0]) {
        expect(tester.widget<MazeToolIcon>(glyph).junctionSetting, expected);
        await capture('crossing-$expected');
        await tap(glyph);
      }
      await dismissPuzzleTips(tester);
      expect(find.byKey(const ValueKey('tool-junction')), findsOneWidget);
      await tap(find.byTooltip('Home'));
      await tap(find.text('Settings'));
      await tap(find.text('Progress'));
      await tap(find.text('Reset progress'));
      await tap(find.text('Reset progress').last);
      await tap(find.byTooltip('Back'));
      await enter('second-pass');
      expect(
        find.descendant(of: bubble, matching: find.text('How to play')),
        findsOneWidget,
      );
      await dismissPuzzleTips(tester);
      await store.loadProgress();
    });
  }
}
