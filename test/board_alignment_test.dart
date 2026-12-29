import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_gestures.dart';
import 'support/board_paint.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final style in SheetStyle.playerPalettes) {
    for (final sheet in allMazeSheets) {
      testWidgets('${sheet.number} ${sheet.title} holds Fit in ${style.id}', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(874, 402));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final fits = standardReferenceFits(sheet).first;
        final reference = fitPieces(sheet, fits);
        play(reference);
        expect(reference.ending?.won, isTrue);

        await openSheet(tester, sheet, style, waitForFit: false);
        Offset anchor() => _boardAnchor(tester);
        final opening = await _checkOpeningPosition(
          tester,
          '${sheet.number} ${sheet.title} in ${style.name}',
        );

        for (final action in fits) {
          final (tool, cell, taps) = action;
          if (tool == BuildTool.junction && sheet.junctions.containsKey(cell)) {
            final junction = find.byKey(
              ValueKey('junction-${cell.x}-${cell.y}'),
            );
            for (var turn = 0; turn < taps; turn++) {
              await tester.tap(junction);
              await tester.pump();
            }
          } else {
            await replayFit(tester, action);
          }
          await settleArtworkFit(tester);
          expect(
            anchor(),
            opening,
            reason: 'after editing ${tool.name} at $cell',
          );
        }

        final playTarget = tester.getRect(find.byTooltip('Play'));
        final toolbar = tester.getRect(find.byKey(const ValueKey('edit-toolbar-frame')));
        expect(playTarget.top - toolbar.top, 8);
        expect(playTarget.width, greaterThanOrEqualTo(56));
        await tester.tapAt(playTarget.centerRight - const Offset(1, 0));
        await tester.pump();
        expect(find.byTooltip('Playback speed 1×'), findsOneWidget);
        final beat = JunctionMazeRoom.beatDurationFor(sheet);
        await tester.pump(beat);
        expect(anchor(), opening, reason: 'during playback');

        await tester.pump(beat * reference.beat);
        final result = find.byKey(const ValueKey('maze-delivery-result'));
        expect(
          tester.widget<Semantics>(result).properties.label,
          reference.ending!.message,
        );
        await tester.pumpAndSettle();
        await settleArtworkFit(tester);
        expect(anchor(), opening, reason: 'at delivery');

        await tester.tap(find.byTooltip('Rewind'));
        await tester.pumpAndSettle();
        await settleArtworkFit(tester);
        expect(anchor(), opening, reason: 'after rewind');
      });
    }

    for (final slot in [2, 3]) {
      final sheet = MazeSheet.atSlot(slot);
      testWidgets('${sheet.title} keeps its position on both routes in ${style.id}', (
        tester,
      ) async {
        await openSheet(tester, sheet, style);
        await settleArtworkFit(tester);
        final board = find.byKey(const ValueKey('maze-fibers'));

        // Use a stationary board point in screen coordinates to include the camera.
        Offset anchor() => tester.renderObject<RenderBox>(board).localToGlobal(
          boardPaintProjection(tester)(Offset.zero),
        );
        final opening = anchor();
        for (final route in routes[slot]!) {
          final cell = route.fits.single.$2;
          final socket = find.byKey(ValueKey('fit-${cell.x}-${cell.y}'));
          final openingSocket = tester.getCenter(socket);
          for (final action in route.fits) {
            await replayFit(tester, action);
          }
          await settleArtworkFit(tester);
          expect(anchor(), opening, reason: 'after fitting the route');
          expect(tester.getCenter(socket), openingSocket);

          await tester.tap(find.byTooltip('Play'));
          await tester.pump();
          await tester.pump(JunctionMazeRoom.beatDurationFor(sheet));
          expect(anchor(), opening, reason: 'during playback');
          await tester.pump(JunctionMazeRoom.beatDurationFor(sheet) * route.beats);
          expect(find.byKey(const ValueKey('maze-delivery-result')), findsOneWidget);
          await tester.pumpAndSettle();
          await settleArtworkFit(tester);
          expect(anchor(), opening, reason: 'at delivery on the ${route.beats}-beat route');

          await tester.tap(find.byTooltip('Rewind'));
          await tester.pump();
          await settleArtworkFit(tester);
          expect(anchor(), opening, reason: 'on rewind');
          await tester.tap(find.byTooltip('Erase'));
          await tester.pump();
          await settleArtworkFit(tester);
          expect(anchor(), opening, reason: 'after erasing');
        }
      });
    }
  }

  testWidgets('A zoomed edit keeps its position and pinching back restores Fit', (
    tester,
  ) async {
    final sheet = MazeSheet.atSlot(2);
    await openSheet(tester, sheet, SheetStyle.fiberConsole);
    await settleArtworkFit(tester);
    final viewport = tester.getRect(find.byKey(const ValueKey('playing-area')));
    final socket = find.byKey(const ValueKey('fit-0-1'));
    final opening = tester.getCenter(socket);
    await pinchBoard(tester, viewport.center, fromRadius: 40, toRadius: 48);
    final zoomed = tester.getCenter(socket);
    expect(zoomed, isNot(opening));
    await replayFit(tester, routes[2]!.first.fits.single);
    await settleArtworkFit(tester);
    expect(tester.getCenter(socket), zoomed);
    await pinchBoard(tester, viewport.center, fromRadius: 64, toRadius: 20);
    await settleArtworkFit(tester);
    expect(tester.getCenter(socket), opening);
  });

  testWidgets('Resizing at delivery uses the opening board at the new size', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sheet = MazeSheet.atSlot(2);
    final route = routes[2]!.first;
    const resized = Size(844, 390);
    await tester.binding.setSurfaceSize(resized);
    await openSheet(tester, sheet, SheetStyle.fiberConsole);
    await settleArtworkFit(tester);
    final opening = boardPaintProjection(tester)(Offset.zero);

    await tester.binding.setSurfaceSize(const Size(568, 320));
    await tester.pump();
    await settleArtworkFit(tester);
    expect(boardPaintProjection(tester)(Offset.zero), isNot(opening));
    await replayFit(tester, route.fits.single);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    await tester.pump(JunctionMazeRoom.beatDurationFor(sheet) * route.beats);
    expect(find.byKey(const ValueKey('maze-delivery-result')), findsOneWidget);

    await tester.binding.setSurfaceSize(resized);
    await tester.pump();
    await settleArtworkFit(tester);
    expect(boardPaintProjection(tester)(Offset.zero), opening);
  });

  const viewports = [
    (Size(568, 320), EdgeInsets.zero, 3.0),
    (Size(874, 402), EdgeInsets.fromLTRB(62, 0, 62, 21), 8.0),
    (Size(950, 430), EdgeInsets.fromLTRB(22, 0, 58, 18), 8.0),
    (Size(1024, 768), EdgeInsets.fromLTRB(0, 24, 58, 0), 8.0),
    (Size(678, 466), EdgeInsets.fromLTRB(62, 0, 62, 21), 8.0),
    (Size(951, 669), EdgeInsets.fromLTRB(55, 0, 55, 21), 8.0),
  ];

  Future<void> checkScreenSizes(
    WidgetTester tester,
    Iterable<MazeSheet> sheets,
    List<(Size, EdgeInsets, double)> sizes,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const tolerance = 2.0;
    final flagged = <String, List<String>>{};
    final infoWidths = <Size, double>{};
    for (final style in SheetStyle.playerPalettes) {
      for (final sheet in sheets) {
        for (final (size, insets, enamelInset) in sizes) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(padding: insets, disableAnimations: true),
                child: child!,
              ),
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(
                  key: ValueKey((sheet, style, size)),
                  sheet: sheet,
                ),
              ),
            ),
          );
          await _checkOpeningPosition(
            tester,
            '${sheet.number} ${sheet.title} in ${style.name} at $size',
          );
          // Measure the pane the player sees, including space reserved for hardware.
          final screen = tester.getRect(find.byType(Scaffold));
          final console = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
          final pane = tester.getRect(find.byKey(const ValueKey('board-pane')));
          expect(pane.left, screen.left + insets.left);
          final frameInset = style.usesEnamel ? enamelInset : 0.0;
          final below = console.top >= pane.bottom;
          if (below) {
            expect(size.height, greaterThanOrEqualTo(450));
            expect(pane.top, screen.top + math.max(insets.top, frameInset));
            expect(console.bottom, screen.bottom - math.max(insets.bottom, frameInset));
            expect(console.top - pane.bottom, closeTo(8, .01));
            expect(console.left, pane.left);
            expect(console.right, pane.right);
            final tray = tester.getRect(find.byKey(const ValueKey('tray-frame')));
            final toolbar = tester.getRect(find.byKey(const ValueKey('edit-toolbar-frame')));
            expect(tray.bottom, lessThanOrEqualTo(toolbar.top));
            for (final tool in sheet.stock.keys) {
              final tile = tester.getRect(find.byKey(ValueKey('tool-${tool.name}')));
              final reason = '${sheet.number} ${tool.name} at $size in ${style.id}';
              expect(tray.intersect(tile), tile, reason: reason);
              expect(tile.shortestSide, greaterThanOrEqualTo(44), reason: reason);
            }
          } else {
            expect(pane.top, screen.top + frameInset);
            expect(pane.bottom, screen.bottom - frameInset);
            expect(console.top, pane.top);
            expect(console.bottom, pane.bottom);
            expect(console.left - pane.right, closeTo(8, .01));
            expect(
              console.width,
              infoWidths.putIfAbsent(size, () => console.width),
              reason: 'Side console width should be stable across puzzles.',
            );
          }
          expect(
            tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
            style.boardPaper,
          );
          if (size == viewports.first.$1) {
            final board = find.byKey(const ValueKey('maze-fibers'));
            final canvas = TestRecordingCanvas();
            tester.widget<CustomPaint>(board).painter!.paint(
              canvas,
              tester.getSize(board),
            );
            final background = canvas.invocations.firstWhere(
              (entry) => entry.invocation.memberName == #drawColor,
            );
            expect(
              background.invocation.positionalArguments.first,
              style.boardPaper,
            );
          }
          expect(console.right, screen.right - insets.right);
          final artwork = await paintedBoardBounds(tester);
          final offset = artwork.center - pane.center;
          final safe = insets.deflateRect(screen).intersect(pane);
          expect(artwork.intersect(safe), artwork,
              reason: '${sheet.title} in ${style.id} extends beyond the safe board pane');
          if (size == viewports.first.$1) {
            final origin = boardPaintProjection(tester)(Offset.zero);
            await tester.tap(find.byTooltip('Play'));
            await tester.pump();
            await settleArtworkFit(tester);
            expect(find.byTooltip('Play'), findsNothing);
            expect(boardPaintProjection(tester)(Offset.zero), origin,
                reason: '${sheet.number} shifted on launch in ${style.id}');
            await tester.tap(find.byTooltip('Rewind'));
            await tester.pump();
            await settleArtworkFit(tester);
            expect(find.byTooltip('Play'), findsOneWidget);
            expect(boardPaintProjection(tester)(Offset.zero), origin,
                reason: '${sheet.number} shifted on rewind in ${style.id}');
          }
          if (offset.dx.abs() > tolerance || offset.dy.abs() > tolerance) {
            final label = '${sheet.number} ${sheet.title}';
            flagged
                .putIfAbsent(label, () => [])
                .add(
                  '${style.name} ${size.width.toInt()}×${size.height.toInt()} '
                  'x=${offset.dx.toStringAsFixed(1)}, y=${offset.dy.toStringAsFixed(1)}',
                );
          }
        }
      }
    }
    expect(
      flagged.length,
      0,
      reason:
          '${flagged.length} puzzles exceed the $tolerance pt center tolerance. '
          'Positive x is right and positive y is down.\n'
          '${flagged.entries.map((entry) => '${entry.key}: ${entry.value.join(', ')}').join('\n')}',
    );
  }

  // Keep every palette and sheet in each width comparison, with a separate
  // test timeout for each viewport.
  for (final viewport in viewports) {
    testWidgets(
      'Visible puzzle bounds start centered and stay at Fit on ${viewport.$1}',
      (tester) => checkScreenSizes(tester, allMazeSheets, [viewport]),
    );
  }

  testWidgets(
    'Every group finale fits across screen sizes',
    (tester) => checkScreenSizes(tester, mazeGroups.map((group) => group.finale), viewports),
    tags: 'archive',
  );
}

Offset _boardAnchor(WidgetTester tester) => tester
    .renderObject<RenderBox>(find.byKey(const ValueKey('maze-fibers')))
    .localToGlobal(boardPaintProjection(tester)(Offset.zero));

Future<Offset> _checkOpeningPosition(WidgetTester tester, String sheet) async {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final initial = board.evaluate().isEmpty ? null : _boardAnchor(tester);
  final fit = tester.widget<FutureBuilder<Offset>>(
    find.byKey(const ValueKey('board-artwork-fit')),
  ).future!;
  await tester.runAsync(() => fit);
  await tester.pump();
  final opening = initial ?? _boardAnchor(tester);
  expect(
    _boardAnchor(tester),
    opening,
    reason: '$sheet shifted after measuring opening artwork',
  );
  await tester.pump();
  expect(
    _boardAnchor(tester),
    opening,
    reason: '$sheet shifted after enabling board controls',
  );
  return opening;
}
