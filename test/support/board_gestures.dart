import 'package:flutter_test/flutter_test.dart';

Future<void> pinchBoard(
  WidgetTester tester,
  Offset center, {
  required double fromRadius,
  required double toRadius,
}) async {
  Offset radius(double value) => Offset(value, 0);
  final left = await tester.startGesture(center - radius(fromRadius));
  final right = await tester.startGesture(center + radius(fromRadius));
  for (var step = 1; step <= 4; step++) {
    final span = radius(fromRadius + (toRadius - fromRadius) * step / 4);
    await left.moveTo(center - span);
    await right.moveTo(center + span);
    await tester.pump();
  }
  await left.up();
  await right.up();
  await tester.pump();
}

Future<void> panWithTwoFingers(
  WidgetTester tester,
  Offset firstTouch,
  Offset delta,
) async {
  final left = await tester.startGesture(firstTouch);
  final right = await tester.startGesture(firstTouch + const Offset(48, 0));
  await left.moveBy(delta);
  await right.moveBy(delta);
  await left.up();
  await right.up();
  await tester.pump();
}
