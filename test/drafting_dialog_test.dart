import 'dart:ui' as ui;

import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(WatercolourArt.load);

  for (final style in SheetStyle.playerThemes) {
    testWidgets('dialog background follows the ${style.name} frame', (
      tester,
    ) async {
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: SheetLook(
            choice: SheetLookChoice(style: style),
            child: const MaterialApp(
              home: ColoredBox(
                color: Colors.black,
                child: DraftingAlertDialog(
                  title: 'Title',
                  content: Text('Content'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byType(SheetBackground));
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await render.toImage();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          int redAt(Offset point) => bytes.getUint8(
            (point.dy.floor() * image.width + point.dx.floor()) * 4,
          );

          const inset = Offset(2, 2);
          for (final point in [
            rect.topLeft + inset,
            rect.bottomRight - inset,
          ]) {
            expect(
              redAt(point),
              style.usesFiberConsole ? isZero : greaterThan(100),
            );
          }
          expect(redAt(rect.topRight + const Offset(-2, 2)), greaterThan(100));
          expect(redAt(rect.topLeft + const Offset(12, 2)), greaterThan(100));
        } finally {
          image.dispose();
        }
      });
    });
  }
}
