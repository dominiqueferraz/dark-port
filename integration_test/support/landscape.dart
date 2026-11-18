import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
