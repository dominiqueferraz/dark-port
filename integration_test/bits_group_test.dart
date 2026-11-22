import 'dart:io';

import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/bits_fixtures.dart';
import '../test/support/bits_walkthrough.dart';
import '../test/support/pump_silent_game.dart';
import '../test/support/puzzle_announcement.dart';
import 'support/landscape.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  const capture = bool.fromEnvironment('BITS_CAPTURE');

  testWidgets('native walkthrough solves the playable Bits path', (
    tester,
  ) async {
    await useLandscape(tester);
    final support = await getApplicationSupportDirectory();
    final temp = await support.createTemp('bits-walkthrough-');
    try {
      final save = File('${temp.path}/journey-v14.json');
      final store = GameStore(locate: () async => save);
      await playBitsPath(
        tester,
        store,
        capture: capture
            ? (name) async {
                if (name.endsWith('-travel')) {
                  // Let the test binding's touch marks fade during the flight.
                  for (var frame = 0; frame < 3; frame++) {
                    await tester.pump(const Duration(milliseconds: 16));
                  }
                } else {
                  await tester.pump(const Duration(milliseconds: 500));
                }
                await binding.takeScreenshot(name);
              }
            : null,
      );
      if (capture) {
        final progress = bitsGroup
            .takeWhile((level) => level != bitsOnlyOne)
            .fold(
              readyForBits(),
              (progress, level) =>
                  progress.recordEndless(bitsWinningSave(level)),
            );
        for (final sheet in SheetStyle.all) {
          if (sheet == SheetStyle.fallback) continue;
          await tester.pumpWidget(const SizedBox.shrink());
          await store.write(progress);
          await pumpSilentGame(tester, store, style: sheet);
          await tester.pumpAndSettle();

          for (final target in [
            find.text('Play'),
            find.byKey(const ValueKey('endless-group-bits')),
            find.byKey(
              ValueKey('endless-${bitsOnlyOne.group.sheetNumber(bitsOnlyOne)}'),
            ),
            find.text('Start lesson'),
          ]) {
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            await tester.tap(target);
            await tester.pumpAndSettle();
          }

          final deckFinder = find.byType(OpticalDeck);
          final deck = tester.widget<OpticalDeck>(deckFinder);
          final trayButton = tester.widget<TextButton>(
            find.ancestor(
              of: find.text('Tray'),
              matching: find.byType(TextButton),
            ),
          );
          expect(
            trayButton.style?.foregroundColor?.resolve({}),
            tester.element(find.byKey(const ValueKey('parts-tray'))).sheet.ink,
            reason: sheet.id,
          );
          final origin = tester.getTopLeft(deckFinder);
          for (final (optic, to) in [
            (deck.layout[2], const FloorPoint(3, 5)),
            (deck.layout.last, const FloorPoint(6, 4)),
          ]) {
            final start = optic.inTray
                ? tester.getCenter(
                    find.byKey(ValueKey('tray-part-${optic.id}')),
                  )
                : origin + deck.geometry.project(optic.position);
            final end = origin + deck.geometry.project(to);
            final drag = await tester.startGesture(start);
            await drag.moveTo(Offset.lerp(start, end, .5)!);
            await drag.moveTo(end);
            await drag.up();
            await tester.pumpAndSettle();
          }
          expect(
            tester
                .widget<OpticalDeck>(find.byType(OpticalDeck))
                .trace
                .receivedWord(deck.geometry.level.wordMatcher!),
            const OpticalWord(2),
          );
          await dismissPuzzleAnnouncement(tester);
          await tester.pump(const Duration(milliseconds: 500));
          await binding.takeScreenshot(
            '${bitsOnlyOne.group.sheetNumber(bitsOnlyOne)}-theme-${sheet.id}',
          );
        }
      }
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
