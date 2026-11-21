import 'dart:ui'
    show Image, ImageByteFormat, PictureRecorder, instantiateImageCodec;

import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/part_guide.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_board.dart';
import 'package:flutter/material.dart' hide Image;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Brass has in-bounds artwork for every board device', () async {
    final images = <BrassAtlas, Image>{};
    for (final atlas in BrassAtlas.values) {
      final bytes = await rootBundle.load(atlas.asset);
      final codec = await instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      images[atlas] = image;
      addTearDown(image.dispose);
    }
    final devices = [
      for (final kind in SignalDeviceKind.values)
        if (kind != SignalDeviceKind.splitter)
          SignalDevice(kind.name, kind.name, kind, const SignalPoint(0, 0)),
      for (final splitter in SplitterType.values)
        SignalDevice(
          splitter.name,
          splitter.label,
          SignalDeviceKind.splitter,
          const SignalPoint(0, 0),
          splitter: splitter,
        ),
    ];
    for (final device in devices) {
      final kind = device.kind;
      final atlas = images[BrassSymbols.atlasFor(device)]!;
      final drawing = _record((canvas) {
        if (device.opticKind case final optic?) {
          PartSymbols.brass.paintOptic(
            canvas,
            OpticGlyph(
              center: Offset.zero,
              radius: 12,
              kind: optic,
              turned: false,
              fixed: false,
              artwork: atlas,
            ),
            SheetStyle.brass,
          );
        } else {
          final drawn = PartSymbols.brass.paintInstrument(
            canvas,
            atlas,
            device,
            20,
            SheetStyle.brass.ink,
            flipped: false,
            aperture: switch (kind) {
              SignalDeviceKind.lightEmitter ||
              SignalDeviceKind.lightPickup => const Offset(20, 0),
              _ => null,
            },
            lightPowered: true,
          );
          expect(drawn, isTrue, reason: kind.name);
        }
      });
      final source =
          drawing
                  .singleWhere((call) => call.memberName == #drawImageRect)
                  .positionalArguments[1]
              as Rect;
      expect(source.left, greaterThanOrEqualTo(0), reason: kind.name);
      expect(source.top, greaterThanOrEqualTo(0), reason: kind.name);
      expect(source.right, lessThanOrEqualTo(atlas.width), reason: kind.name);
      expect(source.bottom, lessThanOrEqualTo(atlas.height), reason: kind.name);
      if (device.splitter case final splitter?) {
        // Every window is filled and outlined exactly once.
        expect(
          drawing.where((call) => call.memberName == #drawOval),
          hasLength(splitter.outputs * 2),
        );
      }
    }
  });

  testWidgets('matcher states differ in shape and fill on every sheet', (
    tester,
  ) async {
    const size = Size.square(36);
    for (final sheet in SheetStyle.all) {
      for (final symbols
          in sheet.fixedSymbols == null
              ? PartSymbols.standard
              : [sheet.fixedSymbols!]) {
        final shapes = <(int, int)>[];
        for (final state in MatcherState.values) {
          await tester.pumpWidget(
            SheetLook(
              choice: SheetLookChoice(style: sheet, standardSymbols: symbols),
              child: Center(
                child: SizedBox.fromSize(
                  size: size,
                  child: OpticalPartSymbol.receiver(matcher: state),
                ),
              ),
            ),
          );
          final painter = tester.widget<CustomPaint>(find.byType(CustomPaint));
          final drawing = _record(
            (canvas) => painter.painter!.paint(canvas, size),
          );
          final indicator = drawing.lastIndexWhere(
            (call) => call.memberName == #drawCircle,
          );
          final fill = drawing[indicator - 1].positionalArguments.last as Paint;
          shapes.add((fill.color.toARGB32(), drawing.length - indicator - 1));
        }
        expect(shapes[MatcherState.waiting.index], (sheet.paper.toARGB32(), 0));
        expect(shapes[MatcherState.accepted.index], (
          sheet.approval.toARGB32(),
          0,
        ));
        expect(shapes[MatcherState.rejected.index], (sheet.beam.toARGB32(), 1));
        expect(shapes[MatcherState.conflict.index], (
          sheet.paper.toARGB32(),
          2,
        ));
      }
    }
  });

  testWidgets('register has a compact symbol for every sheet and symbol set', (
    tester,
  ) async {
    const housing = Size(28, 22);
    final forms = <(RRect, Color)>{};
    for (final sheet in SheetStyle.all) {
      for (final symbols
          in sheet.fixedSymbols == null
              ? PartSymbols.standard
              : [sheet.fixedSymbols!]) {
        await tester.pumpWidget(
          SheetLook(
            choice: SheetLookChoice(style: sheet, standardSymbols: symbols),
            child: Center(
              child: SizedBox.fromSize(
                size: housing,
                child: const OpticalRegisterSymbol(powered: true, ready: true),
              ),
            ),
          ),
        );
        final painter = tester.widget<CustomPaint>(find.byType(CustomPaint));
        final drawing = _record(
          (canvas) => painter.painter!.paint(canvas, housing),
        );
        final shell = drawing.firstWhere(
          (draw) => draw.memberName == #drawRRect,
        );
        final shape = shell.positionalArguments[0] as RRect;
        expect(
          (Offset.zero & housing).contains(shape.outerRect.topLeft),
          isTrue,
        );
        expect(
          (Offset.zero & housing).contains(shape.outerRect.bottomRight),
          isTrue,
        );
        expect(drawing.any((draw) => draw.memberName == #drawPath), isTrue);
        forms.add((shape, (shell.positionalArguments[1] as Paint).color));
      }
    }
    expect(forms.length, greaterThanOrEqualTo(PartSymbols.all.length));
  });

  testWidgets(
    'the word matcher draws four lanes and its readout in every theme',
    (tester) async {
      const housing = Size(38, 92);
      for (final sheet in SheetStyle.all) {
        await tester.pumpWidget(
          SheetLook(
            choice: SheetLookChoice(style: sheet),
            child: Center(
              child: SizedBox.fromSize(
                size: housing,
                child: const OpticalWordMatcherSymbol(
                  inputs: [
                    OpticalBit.zero,
                    OpticalBit.one,
                    OpticalBit.zero,
                    null,
                  ],
                  laneOffsets: [9, 34, 58, 83],
                ),
              ),
            ),
          ),
        );
        final painter = tester.widget<CustomPaint>(find.byType(CustomPaint));
        final drawing = _record(
          (canvas) => painter.painter!.paint(canvas, housing),
        );
        expect(
          drawing.where((call) => call.memberName == #drawParagraph),
          hasLength(5),
        );
        final marks = drawing
            .where((call) => call.memberName == #drawCircle)
            .where(
              (call) =>
                  (call.positionalArguments.last as Paint).style ==
                  PaintingStyle.fill,
            )
            .toList();
        expect(marks, hasLength(4), reason: sheet.name);
        expect(
          marks.map((call) => (call.positionalArguments.first as Offset).dy),
          [9, 34, 58, 83],
        );
      }
    },
  );

  testWidgets('Workshop guide draws every component and loads each housing', (
    tester,
  ) async {
    const guideButton = ValueKey('open-workshop-guide');
    await tester.pumpWidget(
      const SheetLook(
        choice: SheetLookChoice(style: SheetStyle.harborWorkshop),
        child: HarborWorkshopArtwork(
          child: MaterialApp(home: _OpenWorkshopGuide(guideButton)),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        HarborWorkshopArtwork.asset,
        tester.element(find.byKey(guideButton)),
      ),
    );
    await tester.tap(find.byKey(guideButton));
    await tester.pumpAndSettle();
    final scrollable = find.descendant(
      of: find.byKey(const PageStorageKey('puzzle')),
      matching: find.byType(Scrollable),
    );
    const drawnOnBoard = {
      GuidePart.opticalRegister,
      GuidePart.opticalSelector,
      GuidePart.wordMatcher,
      GuidePart.wordUnpacker,
      GuidePart.bitInverter,
      GuidePart.poweredRepeater,
      GuidePart.andGate,
      GuidePart.xorGate,
      GuidePart.baffle,
      GuidePart.mesh,
      GuidePart.concrete,
      GuidePart.interference,
      GuidePart.feedthrough,
      GuidePart.opticalFiber,
      GuidePart.patch,
      GuidePart.shielded,
      GuidePart.trunk,
    };
    final regions = <Rect>{};
    for (final part in GuidePart.values) {
      final row = find.byKey(ValueKey(part));
      await tester.scrollUntilVisible(row, 90, scrollable: scrollable);
      await tester.pumpAndSettle();
      final symbol = find.descendant(
        of: row,
        matching: find.byType(CustomPaint),
      );
      final drawing = tester.widget<CustomPaint>(symbol);
      final size = tester.getSize(symbol);
      final operations = _record(
        (canvas) => drawing.painter!.paint(canvas, size),
      );
      expect(operations, isNotEmpty, reason: part.label);
      final sprites = operations.where(
        (draw) => draw.memberName == #drawImageRect,
      );
      if (drawnOnBoard.contains(part)) {
        expect(sprites, isEmpty, reason: part.label);
      } else {
        expect(sprites, hasLength(1), reason: part.label);
        regions.add(sprites.single.positionalArguments[1] as Rect);
      }
    }
    expect(regions, hasLength(18));
  });

  test(
    'Glass glow changes from cool to warm as delivered power rises',
    () async {
      Future<({int red, int blue, int alpha})> glow(double power) async {
        final recording = PictureRecorder();
        GlassSymbols.paintPower(
          Canvas(recording),
          const Rect.fromLTWH(18, 18, 24, 24),
          power,
        );
        final picture = recording.endRecording();
        final image = await picture.toImage(60, 60);
        final samples = (await image.toByteData(
          format: ImageByteFormat.rawRgba,
        ))!;
        const center = (30 * 60 + 30) * 4;
        final pixel = (
          red: samples.getUint8(center),
          blue: samples.getUint8(center + 2),
          alpha: samples.getUint8(center + 3),
        );
        image.dispose();
        picture.dispose();
        return pixel;
      }

      final off = await glow(0);
      final cool = await glow(20);
      final hot = await glow(140);
      expect(off.alpha, 0);
      expect(cool.blue, greaterThan(cool.red));
      expect(hot.red, greaterThan(hot.blue));
      expect(hot.alpha, greaterThan(cool.alpha));
    },
  );

  const sheet = SheetStyle.paperSheet;
  for (final symbols in PartSymbols.all) {
    test('${symbols.name} retains the loose wired housing when bolted', () {
      const bounds = Rect.fromLTWH(4, 8, 45, 28);
      List<Invocation> paint({required bool fixed}) => _record(
        (canvas) => symbols.paintWiredPlate(
          canvas,
          bounds,
          sheet,
          fixed: fixed,
          rim: sheet.ink,
        ),
      );

      final bolted = paint(fixed: true);
      _expectSameBody(paint(fixed: false).first, bolted.first);
      _expectTwoBolts(bolted, bounds.center);
    });

    for (final kind in [
      OpticKind.mirror,
      OpticKind.splitter,
      OpticKind.workbenchSplitter,
    ]) {
      test('${symbols.name} retains the loose ${kind.name} when bolted', () {
        const center = Offset(20, 20);
        for (final turned in [false, true]) {
          List<Invocation> paint({required bool fixed}) => _record(
            (canvas) => symbols.paintOptic(
              canvas,
              OpticGlyph(
                center: center,
                radius: 12,
                kind: kind,
                turned: turned,
                fixed: fixed,
              ),
              sheet,
            ),
          );

          final bolted = paint(fixed: true);
          _expectSameBody(paint(fixed: false).first, bolted.first);
          _expectTwoBolts(bolted, center);
        }
      });
    }
  }
}

class _OpenWorkshopGuide extends StatelessWidget {
  const _OpenWorkshopGuide(this.buttonKey);

  final Key buttonKey;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      key: buttonKey,
      onPressed: () => showPartGuide(
        context,
        puzzleParts: GuidePart.values.toSet(),
        revealedParts: const {},
      ),
      child: const Text('Open guide'),
    ),
  );
}

List<Invocation> _record(void Function(Canvas) paint) {
  final canvas = TestRecordingCanvas();
  paint(canvas);
  return canvas.invocations.map((record) => record.invocation).toList();
}

void _expectSameBody(Invocation loose, Invocation bolted) {
  expect(bolted.memberName, loose.memberName);
  List<Object?> geometry(Invocation draw) => [
    for (final argument in draw.positionalArguments)
      if (argument is Path)
        [
          argument.getBounds(),
          for (final contour in argument.computeMetrics()) contour.length,
        ]
      else if (argument is! Paint)
        argument,
  ];
  expect(geometry(bolted), geometry(loose));
}

void _expectTwoBolts(List<Invocation> drawing, Offset center) {
  // Bolt heads are small filled circles in a symmetric pair on the housing.
  final bolts = [
    for (final draw in drawing)
      if (draw.memberName == #drawCircle &&
          (draw.positionalArguments[1] as double) < 3 &&
          (draw.positionalArguments[2] as Paint).style == PaintingStyle.fill)
        draw.positionalArguments[0] as Offset,
  ];
  expect(bolts, hasLength(2));
  final midpoint = (bolts.first + bolts.last) / 2;
  expect((midpoint - center).distance, lessThan(1e-8));
}
