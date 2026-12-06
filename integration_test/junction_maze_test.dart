import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/main.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/switchback_solutions.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('open the maze from home and return to an untouched campaign', (
    tester,
  ) async {
    await useLandscape(tester);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: const DarkPort(audioEnabled: false),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maze prototype'));
    await tester.pumpAndSettle();
    expect(find.text('Switchback'), findsOneWidget);
    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('CAPTURE_JUNCTION_MAZE')) return;
      final box =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 2);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await File(
          '${Directory.systemTemp.path}/switchback-$name.png',
        ).writeAsBytes(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    }

    Future<void> fit(String tool, int x, int y, int count) async {
      final choice = find.byKey(ValueKey('tool-$tool'));
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      for (var i = 0; i < count; i++) {
        await tester.tap(find.byKey(ValueKey('fit-$x-$y')));
        await tester.pumpAndSettle();
      }
    }

    await capture('opening');
    for (final m in placements(clockLoop)) {
      await fit(m.tool.name, m.x, m.y, m.taps);
    }
    await capture('assembled');
    await tester.tap(find.byTooltip('Play'));
    Future<void> waitFor(Finder target) async {
      final deadline = DateTime.now().add(const Duration(seconds: 35));
      while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(target, findsOneWidget);
    }

    await waitFor(
      find.text(
        'Archived. The returning bit recovered the token after Dock B.',
      ),
    );
    expect(find.text('Beat 93'), findsOneWidget);
    await capture('archive');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('ENDLESS MODE'), findsOneWidget);
  });
}
