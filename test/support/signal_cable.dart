import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_wiring.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Offset signalCablePoint(WidgetTester tester, SignalLink link) {
  final field = find.byKey(const ValueKey('signal-playfield'));
  final wiring = tester
      .widgetList<CustomPaint>(
        find.descendant(of: field, matching: find.byType(CustomPaint)),
      )
      .map((paint) => paint.painter)
      .whereType<SignalWiring>()
      .single;
  final metric = wiring.routes
      .singleWhere((route) => route.link == link)
      .path
      .computeMetrics()
      .single;
  final target = find.byKey(ValueKey(link));
  final box = tester.renderObject<RenderBox>(field);
  for (final fraction in [.5, .4, .6, .3, .7]) {
    final point = metric
        .getTangentForOffset(metric.length * fraction)!
        .position;
    if (target
        .hitTestable(
          at: Alignment(
            2 * point.dx / box.size.width - 1,
            2 * point.dy / box.size.height - 1,
          ),
        )
        .evaluate()
        .isNotEmpty) {
      return box.localToGlobal(point);
    }
  }
  throw StateError('No exposed point on $link');
}

Future<void> doubleTapSignalCable(WidgetTester tester, SignalLink link) async {
  final point = signalCablePoint(tester, link);
  await tester.tapAt(point);
  await tester.pump(kDoubleTapMinTime);
  await tester.tapAt(point);
  await tester.pumpAndSettle();
}
