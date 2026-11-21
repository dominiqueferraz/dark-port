import 'dart:io';

import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/bits_fixtures.dart';
import '../test/support/bits_walkthrough.dart';
import '../test/support/pump_silent_game.dart';
import 'support/landscape.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  const capture = bool.fromEnvironment('BITS_CAPTURE');

  testWidgets('native walkthrough solves the first five Bits puzzles', (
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
        final progress = readyForBits()
            .recordEndless(bitsWinningSave(bitsOneBit))
            .recordEndless(bitsWinningSave(bitsLitBlank));
        for (final sheet in SheetStyle.all) {
          if (sheet == SheetStyle.fallback) continue;
          await tester.pumpWidget(const SizedBox.shrink());
          await store.write(progress);
          await pumpSilentGame(tester, store, style: sheet);
          await tester.pumpAndSettle();

          for (final target in [
            find.text('Play'),
            find.byKey(const ValueKey('endless-group-bits')),
            find.byKey(const ValueKey('endless-2.3')),
            find.text('Start lesson'),
          ]) {
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            await tester.tap(target);
            await tester.pumpAndSettle();
          }

          final deck = tester.widget<OpticalDeck>(find.byType(OpticalDeck));
          final origin = tester.getTopLeft(find.byType(OpticalDeck));
          await tester.tapAt(
            origin + deck.geometry.project(deck.layout[1].position),
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<OpticalDeck>(find.byType(OpticalDeck)).data.storedBit,
            OpticalBit.zero,
          );
          await tester.pump(const Duration(milliseconds: 500));
          await binding.takeScreenshot('2.3-theme-${sheet.id}');
        }
      }
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
