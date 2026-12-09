import 'dart:ui' as ui;

import 'package:dark_port/output_readout.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader(
      'DINish Condensed',
    )..addFont(rootBundle.load('assets/drafting/DINishCondensed-SemiBold.ttf'));
    await font.load();
  });

  testWidgets('the visible bit is centered in empty and filled circles', (
    t,
  ) async {
    for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
      for (final scale in [1.0, 1.8]) {
        final boundary = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            home: Material(
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: SheetLook(
                  choice: SheetLookChoice(style: style),
                  child: Center(
                    child: RepaintBoundary(
                      key: boundary,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final filled in [false, true])
                            for (final digit in [0, 1])
                              PuzzleDigitSocket(
                                digit,
                                filled: filled,
                                color: style.usesFiberConsole
                                    ? SheetStyle.fittingInk
                                    : null,
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await t.runAsync(() async {
          const ratio = 4.0;
          final image = await box.toImage(pixelRatio: ratio);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final side = PuzzleDigitSocket.diameter * scale * ratio;
            for (var i = 0; i < 4; i++) {
              final center = Offset((i + .5) * side, side / 2);
              Rect? ink;
              for (var y = 0; y < image.height; y++) {
                for (var x = (i * side).floor(); x < (i + 1) * side; x++) {
                  final point = Offset(x + .5, y + .5);
                  // Sample inside the border to measure just the numeral.
                  if ((point - center).distance > side / 2 - 2 * ratio) {
                    continue;
                  }
                  final p = (y * image.width + x) * 4;
                  final light = bytes.getUint8(p + 1) > 155;
                  if (light != (i >= 2) || bytes.getUint8(p + 3) < 200) {
                    continue;
                  }
                  final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
                  ink = ink?.expandToInclude(pixel) ?? pixel;
                }
              }
              expect(ink, isNotNull);
              final offset = (ink!.center - center) / ratio;
              expect(
                offset.dx.abs(),
                lessThanOrEqualTo(.5),
                reason: '$style $scale bit ${i % 2} at $offset',
              );
              expect(
                offset.dy.abs(),
                lessThanOrEqualTo(.5),
                reason: '$style $scale bit ${i % 2} at $offset',
              );
            }
          } finally {
            image.dispose();
          }
        });
      }
    }
  });
}
