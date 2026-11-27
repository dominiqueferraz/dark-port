import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dark_port/assembly.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/part_guide.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/workbench_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/puzzle_ui.dart';
import 'support/signal_fixtures.dart';

const _screen = Size(568, 320);
const _captureKey = ValueKey('puzzle-ui-capture');
const _guideKey = ValueKey('open-all-parts');
const _columns = 6;
const _rowHeight = 58.0;

// Keep the visual reference independent of the editable level catalog.
const _optics = OpticalLevel(
  title: 'Optical reference',
  floor: math.Rectangle(0, 0, 9, 7),
  laser: FloorPoint(1, 3),
  laserFoot: FloorPoint(.75, 3),
  direction: BeamDirection.east,
  laserPayload: OpticalBit.one,
  initial: [
    Optic('mirror', OpticKind.mirror, FloorPoint(2, 5), fixed: true),
    Optic('splitter', OpticKind.splitter, FloorPoint(4, 3)),
    Optic('inverter', OpticKind.inverter, FloorPoint(6, 3)),
    Optic('spare', OpticKind.mirror, FloorPoint(1, 1), inTray: true),
  ],
  receivers: [
    OpticalReceiver(
      'Latch',
      FloorPoint(8, 3),
      BeamDirection.east,
      requiredPower: 50,
      requiredPayload: OpticalBit.zero,
    ),
    OpticalReceiver('Guard', FloorPoint(4, 6), BeamDirection.north),
  ],
  goal: {0},
  dark: {1},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadPuzzleFonts);

  for (final look in puzzleAppearances) {
    final name = appearanceName(look);
    testWidgets('board and part artwork, $name', (tester) async {
      usePuzzleScreen(tester, _screen);
      final navigation = PuzzleNavigation(
        backLabel: 'Back',
        onBack: () {},
        onOpenSettings: () {},
      );
      final assembly = AssemblyBlueprint.blank
          .withJacks(1, 2)
          .place(4, AssemblyModule.fanout)
          .connect(
            (cell: AssemblyBlueprint.inputs, port: 0),
            (cell: 4, port: 0),
          )!
          .connect(
            (cell: 4, port: 0),
            (cell: AssemblyBlueprint.outputs, port: 0),
          )!;

      final recorder = ui.PictureRecorder();
      final sheet = Canvas(recorder);
      final galleryTop = _screen.height * 3;
      final galleryHeight =
          (_rowHeight * (GuidePart.values.length / _columns).ceil());
      final gallerySize = Size(_screen.width, galleryHeight);
      sheet.drawRect(
        Offset(0, galleryTop) & gallerySize,
        Paint()..color = look.style.paper,
      );

      final referenceScreens = <Widget>[
        OpticalRoom(
          level: _optics,
          layout: _optics.initial,
          brief: const PuzzleBrief(
            title: 'Optical reference',
            goal: 'Send 50 u and [0] to the latch.',
          ),
          navigation: navigation,
          onChange: (_, _, {afterTravel}) {},
        ),
        SignalRoom(
          boardState: SignalBoardState(
            cableTestBoard,
            stowed: const {'lampTwo'},
          ),
          brief: const PuzzleBrief(
            title: 'Wired reference',
            goal: 'Power the lamp.',
          ),
          navigation: navigation,
          onChange: (_) {},
        ),
        WorkbenchScreen(
          blueprints: const {},
          assembly: assembly,
          onSaveAssembly: (_) async => true,
        ),
      ];
      for (final (index, screen) in referenceScreens.indexed) {
        await _pump(tester, look, screen);
        if (screen is SignalRoom) await selectPuzzleTab(tester, 'State');
        final image = await _capture(tester, Offset.zero & _screen);
        sheet.drawImage(image, Offset(0, index * _screen.height), Paint());
        image.dispose();
      }

      await _pump(
        tester,
        look,
        Builder(
          builder: (context) => Center(
            child: TextButton(
              key: _guideKey,
              onPressed: () => showPartGuide(
                context,
                puzzleParts: GuidePart.values.toSet(),
                revealedParts: const {},
              ),
              child: const Text('Parts guide'),
            ),
          ),
        ),
      );
      await tapPuzzle(tester, find.byKey(_guideKey));
      final list = find.byKey(const PageStorageKey('puzzle'));
      final scrollable = find.descendant(
        of: list,
        matching: find.byType(Scrollable),
      );
      final columnWidth = _screen.width / _columns;
      for (final (index, part) in GuidePart.values.indexed) {
        final row = find.byKey(ValueKey(part));
        await tester.scrollUntilVisible(row, 118, scrollable: scrollable);
        await tester.pumpAndSettle();
        final glyph = find.descendant(
          of: row,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox && widget.width == 40 && widget.height == 40,
            description: 'part symbol in the guide',
          ),
        );
        final art = tester.getRect(glyph);
        expectInside(art, tester.getRect(list), part.label);
        final image = await _capture(tester, art);
        await _expectVisibleInk(tester, image, look.style.paper, part.label);
        final x = (index % _columns + .5) * columnWidth;
        final y = galleryTop + (index ~/ _columns) * _rowHeight;
        sheet.drawImage(image, Offset(x - 20, y), Paint());
        image.dispose();

        final label = TextPainter(
          text: TextSpan(
            text: part.label,
            style: TextStyle(
              fontFamily: 'DINish Condensed',
              fontSize: 10,
              color: look.style.ink,
            ),
          ),
          maxLines: 1,
          ellipsis: '…',
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: columnWidth - 4);
        label.paint(sheet, Offset(x - label.width / 2, y + 41));
        label.dispose();
      }
      final picture = recorder.endRecording();
      final image = (await tester.runAsync(
        () => picture.toImage(
          _screen.width.ceil(),
          (galleryTop + galleryHeight).ceil(),
        ),
      ))!;
      addTearDown(picture.dispose);
      addTearDown(image.dispose);
      await expectLater(
        image,
        matchesGoldenFile('goldens/puzzle_ui/$name.png'),
      );
    });
  }
}

Future<void> _pump(
  WidgetTester tester,
  SheetLookChoice look,
  Widget screen,
) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: puzzleTestApp(look, KeyedSubtree(key: UniqueKey(), child: screen)),
    ),
  );
  final context = tester.element(find.byWidget(screen));
  final style = look.style;
  final assets = <String>{
    ?style.surfaceAsset,
    ?style.inkWearAsset,
    ?style.playfield?.surfaceAsset,
    ?style.playfield?.inkWearAsset,
    if (style == SheetStyle.brass) ...[
      SheetStyle.brassDriveAsset,
      for (final atlas in BrassAtlas.values) atlas.asset,
    ],
  };
  await tester.runAsync(
    () => Future.wait([
      for (final asset in assets) precacheImage(AssetImage(asset), context),
      if (style == SheetStyle.harborWorkshop)
        precacheImage(HarborWorkshopArtwork.asset, context),
    ]),
  );
  await tester.pumpAndSettle();
}

Future<ui.Image> _capture(WidgetTester tester, Rect bounds) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  final layer = boundary.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() => layer.toImage(bounds)))!;
}

// Catch blank or nearly invisible symbols even when generating new references.
Future<void> _expectVisibleInk(
  WidgetTester tester,
  ui.Image image,
  Color paper,
  String label,
) async {
  final rgba = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final rgb = paper.toARGB32();
  final backgroundRed = (rgb >> 16) & 255;
  final backgroundGreen = (rgb >> 8) & 255;
  final backgroundBlue = rgb & 255;
  var ink = 0;
  for (var pixel = 0; pixel < rgba.lengthInBytes; pixel += 4) {
    final distance =
        (rgba.getUint8(pixel) - backgroundRed).abs() +
        (rgba.getUint8(pixel + 1) - backgroundGreen).abs() +
        (rgba.getUint8(pixel + 2) - backgroundBlue).abs();
    if (distance >= 78) ink++;
  }
  expect(ink, greaterThanOrEqualTo(12), reason: '$label must have visible ink');
}
