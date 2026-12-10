import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart' show mazeGroups, puzzleSet;
import 'package:dark_port/localization.dart';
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
    testWidgets('campaign cards show what unlocks them in ${style.name}', (
      tester,
    ) async {
      await useLandscape(tester);
      final directory = await Directory.systemTemp.createTemp('campaign-locks');
      addTearDown(() => directory.delete(recursive: true));
      final store = MazeStore(
        locate: () async => File('${directory.path}/maze.json'),
      );
      final settings = SettingsStore(
        locate: () async => File('${directory.path}/settings.json'),
      );
      await settings.write(
        SheetLookChoice(style: style, language: GameLanguage.english),
      );

      final boundary = GlobalKey();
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
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
      }

      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('CAPTURE_CAMPAIGN_LOCKS')) return;
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File(
            '${Directory.systemTemp.path}/campaign-${style.id}-$name.png',
          ).writeAsBytes(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      final first = puzzleSet.sheets[0];
      final second = puzzleSet.sheets[1];
      final third = puzzleSet.sheets[2];
      final finale = puzzleSet.finale;
      final group1 = find.byKey(const ValueKey('group-1'));
      final group2 = find.byKey(const ValueKey('group-2'));
      final group2Hint = 'Complete ${finale.number} ${finale.title} to unlock';
      await store.write({first.progressId: 1});
      await launch();

      void expectLocked(
        Finder card,
        String requiredNumber,
        String requirement,
      ) {
        expect(
          find
              .descendant(of: card, matching: find.text('LOCKED'))
              .hitTestable(),
          findsOneWidget,
        );
        expect(
          find
              .descendant(
                of: card,
                matching: find.text('Complete $requiredNumber'),
              )
              .hitTestable(),
          findsOneWidget,
        );
        expect(tester.widget<InkWell>(card).onTap, isNull);
        final semantics = find.ancestor(
          of: card,
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.button == true,
          ),
        );
        final properties = tester.widget<Semantics>(semantics.first).properties;
        expect(properties.enabled, isFalse);
        expect(properties.value, 'Locked. $requirement');
        expect(properties.onTap, isNull);
      }

      expectLocked(group2, finale.number, group2Hint);
      await capture('groups-spaced');
      if (const bool.fromEnvironment('CAPTURE_CAMPAIGN_LOCKS')) {
        await tester.ensureVisible(
          find.byKey(ValueKey('group-${mazeGroups.last.number}')),
        );
        await tester.pumpAndSettle();
        await capture('groups-later');
        await tester.ensureVisible(group1);
        await tester.pumpAndSettle();
      }
      await tester.tap(group2);
      await tester.pumpAndSettle();
      expect(group1, findsOneWidget);
      await tester.longPress(group2);
      await tester.pumpAndSettle();
      expect(find.text(group2Hint), findsOneWidget);

      await tester.tap(group1);
      await tester.pumpAndSettle();
      final openLevel = find.byKey(ValueKey('open-${second.progressId}'));
      final lockedLevel = find.byKey(ValueKey('open-${third.progressId}'));
      expect(tester.widget<InkWell>(openLevel).onTap, isNotNull);
      expectLocked(
        lockedLevel,
        second.number,
        'Complete ${second.number} ${second.title} to unlock',
      );
      await capture('levels');
      await tester.tap(lockedLevel);
      await tester.pumpAndSettle();
      expect(openLevel, findsOneWidget);
      await tester.tap(openLevel);
      await tester.pumpAndSettle();
      expect(openLevel, findsNothing);
      expect(find.byTooltip('Back to group'), findsOneWidget);

      await store.write({first.progressId: 1, finale.progressId: 1});
      await launch();
      expect(find.byTooltip(group2Hint), findsNothing);
      await tester.tap(group2);
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('open-${mazeGroups[1].sheets.first.progressId}')),
        findsOneWidget,
      );
    });
  }
}
