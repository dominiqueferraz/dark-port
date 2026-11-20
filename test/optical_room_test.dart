import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Workshop beams narrow after a split and keep width at a mirror',
    (tester) async {
      const level = sealedOpticalBay;
      final layout = [
        level.initial[0].rotate().at(const FloorPoint(-3.15, -1.845)),
        level.initial[1],
        level.initial[2],
      ];
      final trace = traceOptics(level, layout);
      expect(trace.segments.map((beam) => beam.strength), [1, .5, .5, .5]);
      expect(trace.segments.last.fromOptic, 'M2');

      const sheet = SheetStyle.harborWorkshop;
      const size = Size(600, 320);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SheetLook(
            choice: SheetLookChoice(style: sheet),
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: OpticalDeck(
                  geometry: const OpticalDeckGeometry(level, size, fill: true),
                  layout: layout,
                  trace: trace,
                  held: null,
                  dropSpot: null,
                  validDrop: false,
                  opened: false,
                ),
              ),
            ),
          ),
        ),
      );

      final drawing = tester.widget<CustomPaint>(
        find
            .descendant(
              of: find.byType(OpticalDeck),
              matching: find.byType(CustomPaint),
            )
            .first,
      );
      final canvas = TestRecordingCanvas();
      drawing.painter!.paint(canvas, size);
      int rgb(Color color) => color.toARGB32() & 0xffffff;
      final beamColors = {rgb(sheet.beam), rgb(sheet.alarmBeam)};
      final beamWidths = <double>[
        for (final record in canvas.invocations)
          if (record.invocation.memberName == #drawPath)
            if (record.invocation.positionalArguments.last
                case final Paint paint
                when paint.style == PaintingStyle.stroke &&
                    beamColors.contains(rgb(paint.color)))
              paint.strokeWidth,
      ];
      expect(beamWidths, hasLength(4));
      expect(beamWidths.first, greaterThan(beamWidths[1] * 2));
      expect(beamWidths.skip(1), everyElement(beamWidths[1]));
    },
  );
}
