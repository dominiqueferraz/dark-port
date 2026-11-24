import 'dart:math' as math;

import 'package:dark_port/drafting_annotations.dart';
import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_bit_travel.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/workbench_boards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bits_fixtures.dart';
import 'support/light_fixtures.dart';

void main() {
  test('optical parts reserve the letters used in their names', () {
    const interlock = sealedOpticalBay;
    expect(interlock.receiverPartLabel(1), 'A');
    expect(interlock.receiverPartLabel(2), 'B');
    expect(interlock.sourcePartLabel(0), 'C');

    final level = lightBothFacesBoard;
    final labels = [
      for (final (index, _) in level.sources.indexed)
        level.sourcePartLabel(index),
      for (final optic in level.initial) level.opticPartLabel(optic.id),
      for (final (index, _) in level.receivers.indexed)
        level.receiverPartLabel(index),
      for (final (index, _) in level.antennas.indexed)
        level.antennaPartLabel(index),
    ];
    expect(labels.take(2), ['A', 'B']);
    expect(labels, everyElement(matches(r'^[A-Z]+$')));
    expect(labels.toSet(), hasLength(labels.length));
  });

  testWidgets('Half Power paints the live reading next to the latch', (
    tester,
  ) async {
    const level = halfPowerBoard;
    const size = Size(328, 292);
    const geometry = OpticalDeckGeometry(level, size, fill: true);
    final mirror = level.initial.first;
    final splitter = level.initial.last.at(mirror.position);

    for (final sheet in SheetStyle.all) {
      for (final (layout, reading, solved) in [
        (level.startingLayout, '0 u', false),
        ([mirror], '100 u', false),
        ([splitter], '50 u', true),
      ]) {
        final trace = traceOptics(level, layout);
        expect(trace.solves(level), solved);
        await tester.pumpWidget(
          SheetLook(
            choice: SheetLookChoice(style: sheet),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox.fromSize(
                  size: size,
                  child: OpticalDeck(
                    geometry: geometry,
                    layout: layout,
                    trace: trace,
                    held: null,
                    dropSpot: null,
                    validDrop: false,
                    opened: solved,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          tester
              .widget<Semantics>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics && widget.properties.label == 'Latch',
                ),
              )
              .properties
              .value,
          reading,
        );

        final canvas = TestRecordingCanvas();
        tester
            .widget<CustomPaint>(find.byType(CustomPaint).first)
            .painter!
            .paint(canvas, size);
        final text = layoutDraftingLettering(
          reading,
          size: (geometry.glyphSize * .75).clamp(8, 11),
          color: sheet.ink,
        );
        final badge = canvas.invocations
            .map((record) => record.invocation)
            .where(
              (call) =>
                  call.memberName == #drawRRect &&
                  ((call.positionalArguments.last as Paint).strokeWidth - .9)
                          .abs() <
                      .001,
            )
            .map((call) => (call.positionalArguments.first as RRect).outerRect);
        expect(badge, hasLength(1), reason: '${sheet.id}: $reading');
        final label = badge.single;
        expect(label.width, closeTo(text.width + 7, .01));
        expect(label.height, closeTo(text.height + 3, .01));
        expect((label.center - geometry.receiver(0)).distance, lessThan(52));
        text.dispose();
      }
    }
  });

  testWidgets('an unpowered converter draws no radio guide during a drag', (
    tester,
  ) async {
    final level = _converterBoard;
    const size = Size(470, 290);
    final converter = level.initial.singleWhere(
      (optic) => optic.converter != null,
    );
    final held = converter.at(const FloorPoint(5, 3));
    final layout = [
      for (final optic in level.initial)
        if (optic == converter) held else optic,
    ];
    final trace = traceOptics(level, layout);
    expect(trace.radioHops, isEmpty);
    await tester.pumpWidget(
      SheetLook(
        choice: const SheetLookChoice(style: SheetStyle.paperSheet),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox.fromSize(
              size: size,
              child: OpticalDeck(
                geometry: OpticalDeckGeometry(level, size),
                layout: layout,
                trace: trace,
                held: held,
                dropSpot: (position: held.position, intersection: true),
                validDrop: true,
                opened: false,
              ),
            ),
          ),
        ),
      ),
    );
    final canvas = TestRecordingCanvas();
    tester
        .widget<CustomPaint>(find.byType(CustomPaint).first)
        .painter!
        .paint(canvas, size);
    final guide = canvas.invocations
        .map((record) => record.invocation)
        .where(
          (call) =>
              call.memberName == #drawLine &&
              (call.positionalArguments.last as Paint).strokeWidth == 1.3,
        );
    expect(guide, isEmpty);
  });

  test('Workbench endpoints clear the wall and stay on their beam axes', () {
    final level = workbenchDiagonalBench;
    final source = level.sources.first;
    final latch = level.receivers[1];
    for (final size in [const Size(300, 240), const Size(540, 340)]) {
      for (final fill in [false, true]) {
        final deck = OpticalDeckGeometry(level, size, fill: fill);
        final laser = deck.source(source);
        expect(laser.dx, closeTo(deck.project(source.foot).dx, 1e-8));
        final laserBack = laser.dy + .32 * deck.endpointSize;
        expect(deck.floorRect.bottom - laserBack, greaterThanOrEqualTo(8.99));

        final straightBack = deck.receiver(0).dy - .22 * deck.endpointSize;
        expect(straightBack - deck.floorRect.top, greaterThanOrEqualTo(8.99));

        final diagonal = deck.receiver(1);
        final along = deck.heading(latch.incoming);
        final offset = diagonal - deck.project(latch.position);
        expect(offset.dx * along.dy - offset.dy * along.dx, closeTo(0, 1e-8));
        final visibleHeight =
            (.22 * along.dy.abs() + .28 * along.dx.abs()) * deck.endpointSize;
        final diagonalBack = diagonal.dy - visibleHeight;
        expect(diagonalBack - deck.floorRect.top, greaterThanOrEqualTo(8.99));
      }
    }
  });

  testWidgets('Brass uses slimmer beams with transparent crossings', (
    tester,
  ) async {
    const size = Size(470, 290);
    final level = firstReflectionBoard;
    final trace = traceOptics(level, level.initial);
    const styles = [
      SheetStyle.paperSheet,
      SheetStyle.brass,
      SheetStyle.blueprint,
    ];
    for (final style in styles) {
      await tester.pumpWidget(
        SheetLook(
          choice: SheetLookChoice(style: style),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: OpticalDeck(
                  geometry: OpticalDeckGeometry(level, size),
                  layout: level.initial,
                  trace: trace,
                  held: null,
                  dropSpot: null,
                  validDrop: false,
                  opened: true,
                ),
              ),
            ),
          ),
        ),
      );
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(find.byType(CustomPaint).first)
          .painter!
          .paint(canvas, size);
      final drawing = canvas.invocations.map((record) => record.invocation);
      expect(
        drawing.any((call) => call.memberName == #drawArc),
        style != SheetStyle.brass,
        reason: style.name,
      );
      final strokes = drawing
          .where((call) => call.memberName == #drawPath)
          .map((call) => call.positionalArguments.last as Paint);
      final fullBeam = strokes.firstWhere(
        (stroke) =>
            stroke.style == PaintingStyle.stroke &&
            stroke.color.toARGB32() == style.beam.toARGB32(),
      );
      expect(
        fullBeam.strokeWidth,
        closeTo(style == SheetStyle.brass ? 3.1 : 4.05, .001),
        reason: style.name,
      );
      final knockout = strokes.first;
      final transparent = style == SheetStyle.brass;
      expect(
        knockout.blendMode,
        transparent ? BlendMode.clear : BlendMode.srcOver,
        reason: style.name,
      );
      expect(
        drawing.where((call) => call.memberName == #saveLayer),
        hasLength(transparent ? 1 : 0),
        reason: style.name,
      );
    }
  });

  testWidgets('two-beam optics keep their faces and inlets aligned', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final font = FontLoader('DINish Condensed')
        ..addFont(
          rootBundle.load('assets/drafting/DINishCondensed-Regular.ttf'),
        );
      await font.load();
    });

    final (mirrorGrid, mirrorTrace, mirrorDrawing) = await _drawOptics(
      tester,
      lightBothFacesBoard,
      lightWinningSave(lightBothFaces).layout,
    );
    final contacts = mirrorTrace.segments
        .where((beam) => beam.toOptic == 'M1')
        .map((beam) => mirrorGrid.project(beam.to));
    expect(contacts, hasLength(2));
    final face = mirrorDrawing.singleWhere(
      (call) =>
          call.memberName == #drawLine &&
          ((call.positionalArguments.last as Paint).strokeWidth - 2.2).abs() <
              .001,
    );
    for (final contact in contacts) {
      expect(
        distanceToDraftingSegment(
          contact,
          face.positionalArguments[0] as Offset,
          face.positionalArguments[1] as Offset,
        ),
        closeTo(0, 1e-8),
      );
    }
    final note = mirrorDrawing.singleWhere(
      (call) =>
          call.memberName == #drawArc &&
          ((call.positionalArguments.last as Paint).strokeWidth - .7).abs() <
              .001,
    );
    expect(contacts, contains((note.positionalArguments.first as Rect).center));

    final (latchGrid, latchTrace, latchDrawing) = await _drawOptics(
      tester,
      oneMirrorOneSplitterBoard,
      lightWinningSave(lightOneMirrorOneSplitter).layout,
    );
    final strokes = latchDrawing
        .where((call) => call.memberName == #drawPath)
        .take(latchTrace.segments.length * 2)
        .toList();
    final inlet = latchDrawing.singleWhere(
      (call) =>
          call.memberName == #drawLine &&
          (call.positionalArguments.last as Paint).strokeWidth == 1.5 &&
          (call.positionalArguments.last as Paint).color.toARGB32() ==
              SheetStyle.paperSheet.ink.toARGB32(),
    );
    final top = inlet.positionalArguments[0] as Offset;
    final bottom = inlet.positionalArguments[1] as Offset;
    final body = latchGrid.receiver(0);
    expect(top.dx, lessThan(body.dx));
    expect((top.dy + bottom.dy) / 2, closeTo(body.dy, 1e-8));
    for (final (index, beam) in latchTrace.segments.indexed) {
      if (beam.receiver != 0) continue;
      final path = strokes[index * 2 + 1].positionalArguments.first as Path;
      final metric = path.computeMetrics().single;
      final end = metric.getTangentForOffset(metric.length)!.position;
      expect(end.dx, closeTo(top.dx, .001));
      expect(end.dy, closeTo(latchGrid.project(beam.to).dy, .001));
      expect(end.dy, inExclusiveRange(top.dy, bottom.dy));
    }
    expect(latchTrace.receivedPower(0), 1);
  });

  testWidgets('a single offset bit beam joins its matcher on the inlet rail', (
    tester,
  ) async {
    final solved = bitsWinningSave(bitsSameBitTwice);
    final level = solved.opticalBoard!;
    final (geometry, trace, drawing) = await _drawOptics(
      tester,
      level,
      level.initial,
    );
    final (index, beam) = trace.segments.indexed.singleWhere(
      (entry) => entry.$2.receiver == 0,
    );
    final port = geometry.receiver(0);
    final (_, end) = _beamPath(drawing, index);
    final rail = drawing.singleWhere(
      (call) =>
          call.memberName == #drawLine &&
          (call.positionalArguments.last as Paint).strokeWidth == 1.5 &&
          (call.positionalArguments.last as Paint).color.toARGB32() ==
              SheetStyle.paperSheet.ink.toARGB32(),
    );
    final top = rail.positionalArguments.first as Offset;
    final bottom = rail.positionalArguments[1] as Offset;
    expect(end.dx, closeTo(top.dx, .001));
    expect(end.dy, closeTo(geometry.project(beam.to).dy, .001));
    expect(end.dy, inExclusiveRange(top.dy, bottom.dy));
    expect((top.dy + bottom.dy) / 2, closeTo(port.dy, .001));
    expect(
      drawing.any(
        (call) =>
            call.memberName == #drawLine &&
            call.positionalArguments.first == (top + bottom) / 2 &&
            call.positionalArguments[1] == port,
      ),
      isTrue,
    );
  });

  testWidgets('register beams run straight to the three visible ports', (
    tester,
  ) async {
    final solved = bitsWinningSave(bitsSendAgain);
    final level = solved.opticalBoard!;
    final register = level.register!;
    for (final size in [const Size(310, 220), const Size(470, 290)]) {
      final powered = [level.initial.first, solved.layout[1]];
      for (final (layout, data) in [
        (level.initial, emptyOpticalData),
        (powered, emptyOpticalData),
        (solved.layout, solved.opticalData),
      ]) {
        final (geometry, trace, drawing) = await _drawOptics(
          tester,
          level,
          layout,
          size: size,
          data: data,
        );
        final body = geometry.registerBounds(register);
        final expectedPorts = {
          register.input: body.centerLeft,
          register.powerInput: body.topCenter,
        };
        for (final (index, beam) in trace.segments.indexed) {
          final (from, to) = _beamPath(drawing, index);
          if (expectedPorts[beam.receiver] case final port?) {
            expect((to - port).distance, lessThan(.001));
          }
          if (beam.source == level.sources.length && beam.fromOptic == null) {
            expect((from - body.centerRight).distance, lessThan(.001));
          }
          final projected =
              geometry.project(beam.to) - geometry.project(beam.from);
          final drawn = to - from;
          expect(
            projected.dx * drawn.dy - projected.dy * drawn.dx,
            closeTo(0, .02),
          );
        }
      }
    }
  });

  testWidgets(
    'the unlabeled interlock renders distinct full, half and quarter power',
    (tester) async {
      const level = sealedOpticalBay;
      const size = Size(320, 352);
      final layout = [
        level.initial[0].at(const FloorPoint(-3.15, .78)).rotate(),
        level.initial[1].at(const FloorPoint(-1.05, .78)),
        level.initial[2].at(const FloorPoint(3.15, .78)).rotate(),
      ];
      final trace = traceOptics(level, layout);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox.fromSize(
              size: size,
              child: OpticalDeck(
                geometry: const OpticalDeckGeometry(level, size),
                layout: layout,
                trace: trace,
                held: null,
                dropSpot: null,
                validDrop: false,
                opened: true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Text), findsNothing);

      final painter = tester
          .widget<CustomPaint>(find.byType(CustomPaint).first)
          .painter!;
      final canvas = TestRecordingCanvas();
      painter.paint(canvas, size);
      final strokes = canvas.invocations
          .map((record) => record.invocation)
          .where((call) => call.memberName == #drawPath)
          .take(trace.segments.length * 2)
          .map((call) => call.positionalArguments.last as Paint)
          .toList();
      Paint core(double strength) =>
          strokes[trace.segments.indexWhere(
                    (beam) => beam.strength == strength,
                  ) *
                  2 +
              1];

      final full = core(1);
      final half = core(.5);
      final quarter = core(.25);
      expect(full.strokeWidth, greaterThan(2 * half.strokeWidth));
      expect(half.strokeWidth, greaterThan(quarter.strokeWidth));
      expect(full.color.a, greaterThan(half.color.a + .4));
      expect(half.color.a, greaterThan(quarter.color.a + .1));
      expect(quarter.strokeWidth, greaterThan(1));
      expect(quarter.color.a, greaterThan(.4));
    },
  );

  testWidgets('a bit beam is thinner than plain light at equal strength', (
    tester,
  ) async {
    final level = bitsWinningSave(bitsLitBlank).opticalBoard!;
    final (_, trace, drawing) = await _drawOptics(tester, level, level.initial);
    final strokes = _beamStrokes(drawing).toList();
    final plain = trace.segments.indexWhere((beam) => beam.payload == null);
    final bit = trace.segments.indexWhere(
      (beam) => beam.payload == OpticalBit.zero,
    );
    expect(trace.segments[plain].strength, trace.segments[bit].strength);
    expect(
      (strokes[bit].positionalArguments.last as Paint).strokeWidth,
      lessThan((strokes[plain].positionalArguments.last as Paint).strokeWidth),
    );
  });

  testWidgets('Only One highlights b1 when its new bit arrives', (
    tester,
  ) async {
    final solved = bitsWinningSave(bitsOnlyOne);
    final board = solved.opticalBoard!;
    final matcher = board.wordMatcher!;
    final inverter = solved.layout.last;
    final before = traceOptics(board, [
      ...solved.layout.take(solved.layout.length - 1),
      inverter.at(inverter.position, inTray: true),
    ]);
    final after = solved.opticalTrace!;
    final motion = OpticalBitTravel.between(before, after)!;
    final changed = after.segments.indexWhere(
      (beam) => beam.receiver == matcher.inputs[2],
    );
    final arrival = motion.legs[changed]!.end / motion.position(1);
    OpticalWordMatcherSymbol panel() =>
        tester.widget(find.byType(OpticalWordMatcherSymbol));

    await _drawOptics(
      tester,
      board,
      solved.layout,
      travel: motion,
      travelProgress: arrival - .01,
    );
    expect(OpticalWord.pack(panel().inputs), const OpticalWord(0));
    expect(panel().laneHighlights, everyElement(0));

    await _drawOptics(
      tester,
      board,
      solved.layout,
      travel: motion,
      travelProgress: arrival + .01,
    );
    expect(OpticalWord.pack(panel().inputs), const OpticalWord(2));
    expect(panel().laneHighlights, [0, 0, greaterThan(0), 0]);

    await _drawOptics(tester, board, solved.layout, travel: motion);
    expect(panel().laneHighlights, everyElement(0));
  });
}

Future<(OpticalDeckGeometry, OpticalTrace, List<Invocation>)> _drawOptics(
  WidgetTester tester,
  OpticalLevel level,
  List<Optic> layout, {
  Size size = const Size(470, 290),
  OpticalData data = emptyOpticalData,
  OpticalBitTravel? travel,
  double travelProgress = 1,
}) async {
  final geometry = OpticalDeckGeometry(level, size, fill: true);
  final trace = traceOptics(level, layout, data: data);
  await tester.pumpWidget(
    SheetLook(
      choice: const SheetLookChoice(style: SheetStyle.paperSheet),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: OpticalDeck(
              geometry: geometry,
              layout: layout,
              trace: trace,
              held: null,
              dropSpot: null,
              validDrop: false,
              opened: true,
              data: data,
              travel: travel,
              travelProgress: travelProgress,
            ),
          ),
        ),
      ),
    ),
  );
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(find.byType(CustomPaint).first)
      .painter!
      .paint(canvas, size);
  return (
    geometry,
    trace,
    canvas.invocations.map((record) => record.invocation).toList(),
  );
}

Iterable<Invocation> _beamStrokes(List<Invocation> drawing) => drawing.where(
  (call) =>
      call.memberName == #drawPath &&
      (call.positionalArguments.last as Paint).style == PaintingStyle.stroke &&
      (call.positionalArguments.last as Paint).strokeCap == StrokeCap.round,
);

(Offset, Offset) _beamPath(List<Invocation> drawing, int index) {
  final path =
      _beamStrokes(drawing).elementAt(index).positionalArguments.first as Path;
  final metric = path.computeMetrics().single;
  return (
    metric.getTangentForOffset(0)!.position,
    metric.getTangentForOffset(metric.length)!.position,
  );
}

final _converterBoard = OpticalLevel(
  title: 'Converter preview',
  laser: FloorPoint(1, 1),
  laserFoot: FloorPoint(.5, 1),
  direction: BeamDirection.east,
  receivers: [],
  goal: {},
  initial: [
    Optic(
      'C1',
      OpticKind.converter,
      FloorPoint(4, 3),
      converter: OpticalConverter(
        channel: 12,
        reach: 4,
        lanes: {
          const FloorPoint(5, 3): (
            incoming: BeamDirection.east,
            outgoing: BeamDirection.north,
          ),
        },
      ),
    ),
  ],
  floor: math.Rectangle<double>(0, 0, 10, 7),
);
