import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/board_paint.dart' show waitForPuzzleOpening;

Future<void> useLandscape(WidgetTester tester) async {
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  addTearDown(() => SystemChrome.setPreferredOrientations([]));

  bool isLandscape() {
    final size = tester.view.physicalSize;
    return size.width > size.height;
  }

  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!isLandscape() && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(isLandscape(), isTrue, reason: 'The walkthrough needs landscape.');
}

Future<void> dismissPuzzleTips(WidgetTester tester) async {
  await waitForPuzzleOpening(tester);
  final bubble = find.byKey(const ValueKey('puzzle-lesson'));
  while (bubble.evaluate().isNotEmpty) {
    final tip = tester
        .widgetList<Text>(
          find.descendant(of: bubble, matching: find.byType(Text)),
        )
        .first;
    await tester.tap(bubble);
    await tester.pumpAndSettle();
    expect(
      find.byWidget(tip),
      findsNothing,
      reason: 'A tap must advance the tip.',
    );
  }
}
