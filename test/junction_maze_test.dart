import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerScrollEvent;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/output_readout.dart';
import 'package:dark_port/puzzle_objective.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart' show Cell;
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/game_shell.dart';
import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/fitting_face.dart';
import 'package:dark_port/sheet_icons.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_gestures.dart';
import 'support/board_paint.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('campaign objectives and star descriptions use bare bit values', () {
    final article = RegExp(r'\b(?:a|the) [01]\b', caseSensitive: false);
    for (final sheet in allMazeSheets) {
      for (final text in [
        sheet.objective,
        sheet.routeGoal.description,
        sheet.bonusGoal?.description ?? sheet.tokenGoal,
        if (sheet.finalStateGoal case final goal?) goal.description,
      ]) {
        expect(text, isNot(matches(article)), reason: sheet.number);
      }
    }
  });

  testWidgets('optics guidance names part setup in the Parts guide', (tester) async {
    final sheet = materialsLab.finale;
    await openSheet(tester, sheet, SheetStyle.fiberConsole);
    await tester.tap(find.byTooltip('Parts guide'));
    await tester.pumpAndSettle();
    expect(find.text('Part setup'), findsOneWidget);
    expect(find.text(sheet.clipMountRule!), findsOneWidget);
    expect(find.text('Clock targets'), findsNothing);
  });

  final nextPuzzle = find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == 'Next puzzle',
  );

  Future<void> openCampaign(WidgetTester t, MazeStore store) async {
    await t.runAsync(() async {
      await t.pumpWidget(
        MaterialApp(
          home: GameShell(
            store: store,
            settingsLoaded: true,
            audioEnabled: false,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
    });
    await t.pumpAndSettle();
  }

  testWidgets('Second Pass shows only goals while the bit moves', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(5);
    await openSheet(t, sheet, SheetStyle.harbourEnamel);
    final panel = find.byKey(const ValueKey('puzzle-objective-scroll'));
    Finder inPanel(String text) =>
        find.descendant(of: panel, matching: find.text(text));
    expect(inPanel('Deliver 1 to R1.'), findsOneWidget);
    expect(inPanel('Optional token'), findsOneWidget);
    expect(inPanel('Receiver'), findsOneWidget);
    final sockets = find.descendant(
      of: panel,
      matching: find.byType(PuzzleDigitSocket),
    );
    List<bool> filled() =>
        t.widgetList<PuzzleDigitSocket>(sockets).map((s) => s.filled).toList();
    expect(filled(), [false, false]);
    final route = routes[5]!.first;
    for (final fit in route.fits) {
      await replayFit(t, fit);
    }
    await t.tap(find.byTooltip('Play'));
    await t.pump();
    await pumpToBeat(t, 1);
    expect(inPanel('Deliver 1 to R1.'), findsOneWidget);
    expect(inPanel('Bit 1'), findsNothing);
    expect(filled(), [false, false]);
    await t.pump(JunctionMazeRoom.beatDurationFor(sheet) * (route.beats - 1));
    expect(filled().last, isTrue);
    await t.tap(find.byTooltip('Rewind'));
    await t.pump();
    expect(filled(), [false, false]);
  });

  testWidgets('numbered source and receiver circles fill on separate beats', (
    t,
  ) async {
    const slot = 21;
    for (final style in SheetStyle.playerThemes) {
      final run = assemble(slot, routes[slot]!.first);
      Future<List<bool>> readings() async {
        await t.pumpWidget(
          MaterialApp(
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 220, child: PuzzleObjective(run)),
              ),
            ),
          ),
        );
        // Two Sources lists its token first, then each source/receiver pair.
        final dispatchBits = t
            .widgetList<PuzzleDigitSocket>(find.byType(PuzzleDigitSocket))
            .skip(run.sheet.tokenStations)
            .toList();
        expect(dispatchBits.map((s) => s.digit), [1, 1, 0, 0]);
        for (final (i, _) in run.sheet.dispatches.indexed) {
          final receiver = find.byWidgetPredicate(
            (w) =>
                w is TerminalBadge &&
                w.part != null &&
                w.dispatchNumber == i + 1,
          );
          expect(
            t.getCenter(receiver).dy,
            closeTo(t.getCenter(find.byWidget(dispatchBits[2 * i])).dy, .01),
            reason: 'R${i + 1} wraps below the starting bit in ${style.name}',
          );
        }
        return dispatchBits.map((s) => s.filled).toList();
      }

      expect(await readings(), [false, false, false, false]);
      run.step();
      expect(await readings(), [true, false, false, false]);
      while (run.litSinks.isEmpty && run.ending == null) {
        run.step();
      }
      expect(await readings(), [true, true, false, false]);
      run.step();
      expect(await readings(), [true, true, true, false]);
      play(run);
      expect(await readings(), [true, true, true, true]);
    }
  });

  testWidgets('numbered playback uses the source reading in the goal row', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(21);
    await openSheet(t, sheet, SheetStyle.harbourEnamel);
    for (final fit in routes[21]!.first.fits) {
      await replayFit(t, fit);
    }
    await t.tap(find.byTooltip('Play'));
    await t.pump();
    await t.pump(JunctionMazeRoom.beatDurationFor(sheet));
    final readouts = t.widgetList<PuzzleDigitSocket>(
      find.byType(PuzzleDigitSocket),
    );
    expect(readouts.any((bit) => bit.filled), isTrue);
    expect(find.text('S1 · Bit 1'), findsNothing);
    await t.tap(find.byTooltip('Pause'));
    await t.pumpAndSettle();
    expect(find.text('S1 · Bit 1'), findsNothing);
  });

  for (final (slot, digits) in [(11, [0, 1, 1]), (21, [1, 0, 1, 1, 0, 0])]) {
    testWidgets('Delivery star shows bit sockets for sheet $slot', (t) async {
      final sheet = MazeSheet.atSlot(slot);
      await openSheet(t, sheet, SheetStyle.fiberConsole);
      if (slot == 11) {
        expect(find.text('Fill OUT with these bits.'), findsOneWidget);
        expect(find.text('Pattern'), findsNothing);
        final row = find.byKey(const ValueKey('puzzle-output-readout'));
        final sockets = find.descendant(of: row, matching: find.byType(PuzzleDigitSocket));
        expect(t.widgetList<PuzzleDigitSocket>(sockets).map((s) => s.digit), digits);
      }
      await t.tap(find.byKey(const ValueKey('solution-stars')));
      await t.pumpAndSettle();
      final delivery = find.descendant(
        of: find.byType(DraftingAlertDialog),
        matching: find.byType(StarObjective),
      ).first;
      final sockets = find.descendant(of: delivery, matching: find.byType(PuzzleDigitSocket));
      expect(t.widgetList<PuzzleDigitSocket>(sockets).map((s) => s.digit), digits);
    });
  }

  test(
    'fitting faces retain their proportions around the shared slot center',
    () {
      for (final side in [20.0, 33.0, 64.0]) {
        final slot = Rect.fromCenter(
          center: const Offset(61, 37),
          width: side,
          height: side,
        );
        for (final (part, ratio) in [
          (FittingFace.round, 1.0),
          (FittingFace.capsule, 241 / 102),
          (FittingFace.inverter, 241 / 116),
          (FittingFace.clock, 238 / 240),
        ]) {
          final face = part.faceIn(slot);
          expect(face.center.dx, closeTo(slot.center.dx, 1e-8));
          expect(face.center.dy, closeTo(slot.center.dy, 1e-8));
          expect(face.width / face.height, closeTo(ratio, 1e-8));
          expect(face.longestSide, closeTo(side, 1e-8));
        }
      }
    },
  );
  test('dispatch numbers use the standard round source and receiver outlines', () {
    for (final part in [null, FiberPart.receiver, FiberPart.zeroReceiver]) {
      RRect? standard;
      for (final numbered in [false, true]) {
        final canvas = TestRecordingCanvas();
        final face = paintTerminalBadge(
          canvas,
          part,
          SheetStyle.fiberConsole,
          32,
          fill: Colors.white,
          ink: Colors.black,
          dispatchNumber: numbered ? 2 : null,
        );
        final body = canvas.invocations
            .firstWhere((call) => call.invocation.memberName == #drawRRect)
            .invocation.positionalArguments.first as RRect;
        expect(body.isCircle, isTrue);
        expect(body.center, Offset.zero);
        expect(body.outerRect, face);
        standard ??= body;
        expect(body, standard);
      }
    }
  });
  testWidgets('Undo and Redo track build edits, including Erase during playback', (t) async {
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: MazeSheet.atSlot(5))));
    await settleArtworkFit(t);
    final straight = find.byKey(const ValueKey('tool-straight'));
    final socket = find.byKey(const ValueKey('fit-8-3'));
    bool enabled(String label) => t.widget<IconButton>(
      find.byWidgetPredicate((w) => w is IconButton && w.tooltip == label),
    ).onPressed != null;
    Future<void> tap(Finder target) async {
      await t.tap(target);
      await t.pump();
    }

    expect(enabled('Undo'), isFalse);
    expect(enabled('Redo'), isFalse);
    expect(enabled('Erase'), isFalse);
    await tap(socket);
    await tap(find.byTooltip('Undo'));
    expect(straight, findsOneWidget);
    await tap(find.byTooltip('Redo'));
    expect(straight, findsNothing);
    await tap(find.byTooltip('Play'));
    expect(enabled('Undo'), isFalse);
    await tap(find.byTooltip('Rewind'));
    expect(straight, findsNothing);
    await tap(find.byTooltip('Play'));
    expect(enabled('Erase'), isTrue);
    await tap(find.byTooltip('Erase'));
    await t.pump(const Duration(seconds: 1));
    expect(straight, findsOneWidget);
    expect(enabled('Erase'), isFalse);
    await tap(find.byTooltip('Undo'));
    expect(straight, findsNothing);
    await tap(find.byTooltip('Redo'));
    expect(straight, findsOneWidget);
    await tap(find.byTooltip('Undo'));
    await tap(socket);
    expect(enabled('Redo'), isFalse);
    await tap(find.byTooltip('Undo'));
    expect(straight, findsNothing);
  });

  testWidgets('Undo and Redo restore a printed junction pairing', (t) async {
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: MazeSheet.atSlot(1))));
    await settleArtworkFit(t);
    final junction = find.byKey(const ValueKey('junction-4-1'));
    final opening = t.getSemantics(junction).value;
    await t.tap(junction);
    await t.pump();
    final turned = t.getSemantics(junction).value;
    expect(turned, isNot(opening));
    await t.tap(find.byTooltip('Undo'));
    await t.pump();
    expect(t.getSemantics(junction).value, opening);
    await t.tap(find.byTooltip('Redo'));
    await t.pump();
    expect(t.getSemantics(junction).value, turned);
  });

  testWidgets('tray drops use the dragged tool and consume stock only on placement', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(6);
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: sheet)));
    await settleArtworkFit(t);
    final clock = find.byKey(const ValueKey('tool-clock'));
    final crossing = find.byKey(const ValueKey('tool-junction'));
    final mount = find.byKey(const ValueKey('fit-6-2'));
    int count(Finder tile) => t.widget<TrayPartFace>(
      find.descendant(of: tile, matching: find.byType(TrayPartFace)),
    ).count!;

    Future<TestGesture> dragClock() async {
      final gesture = await t.startGesture(t.getCenter(clock));
      await gesture.moveBy(const Offset(-30, 0));
      await t.pump();
      return gesture;
    }

    final initialCount = count(clock);
    expect(mount, findsNothing);
    final canceled = await dragClock();
    await canceled.moveTo(t.getCenter(mount) + const Offset(0, 36));
    await canceled.cancel();
    await t.pumpAndSettle();
    expect(count(clock), initialCount);
    expect(mount, findsNothing);

    final invalid = await dragClock();
    await invalid.moveTo(t.getCenter(crossing));
    await invalid.up();
    await t.pumpAndSettle();
    expect(count(clock), initialCount);

    final valid = await dragClock();
    final finger = t.getCenter(mount) + const Offset(0, 36);
    await valid.moveTo(finger);
    await t.pump();
    final preview = find.byKey(const ValueKey('part-drag-preview'));
    expect(t.widget(preview), isA<CustomPaint>());
    expect((t.getCenter(preview) - t.getCenter(mount)).distance, lessThan(.001));
    expect(t.getRect(mount).contains(finger), isFalse);
    await valid.up();
    await t.pumpAndSettle();
    expect(count(clock), initialCount - 1);
    final heading = t.getSemantics(mount).value;
    final occupied = await dragClock();
    await occupied.moveTo(t.getCenter(mount) + const Offset(0, 36));
    await occupied.up();
    await t.pumpAndSettle();
    expect(count(clock), initialCount - 1);
    expect(t.getSemantics(mount).value, heading);
    await t.longPress(mount);
    await t.pump();
    final turned = t.getSemantics(mount).value;
    expect(turned, isNot(heading));
    await t.tap(find.byTooltip('Undo'));
    await t.pump();
    expect(t.getSemantics(mount).value, heading);
    await t.tap(find.byTooltip('Redo'));
    await t.pump();
    expect(t.getSemantics(mount).value, turned);
  });

  testWidgets('drag fitted pieces between sockets or off the line', (t) async {
    final sheet = MazeSheet.atSlot(5);
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: sheet)));
    await settleArtworkFit(t);
    Finder target(int x, int y) => find.byKey(ValueKey('fit-$x-$y'));
    final straight = find.byKey(const ValueKey('tool-straight'));
    final board = t.getRect(find.byKey(const ValueKey('playing-area')));
    await pinchBoard(t, board.center, fromRadius: 30, toRadius: 60);
    final midpoint = (t.getCenter(target(8, 3)) + t.getCenter(target(7, 7))) / 2;
    await t.dragFrom(board.center, board.center - midpoint);
    await t.pumpAndSettle();
    final from = t.getCenter(target(8, 3));
    final to = t.getCenter(target(7, 7));
    await t.drag(straight, from + const Offset(0, 36) - t.getCenter(straight));
    await t.pump();
    expect(straight, findsNothing);

    final cancel = await t.startGesture(from);
    await cancel.moveBy(const Offset(24, 0));
    await cancel.moveTo(board.center);
    await t.pump();
    final preview = find.byKey(const ValueKey('part-drag-preview'));
    final layout = MazeBoardLayout(sheet);
    final pitch = math.min(
      board.width / layout.field.width,
      board.height / layout.field.height,
    );
    expect(t.getSize(preview).width, closeTo(pitch * 2, .01));
    final aim = t.getCenter(preview);
    expect(aim.dx, closeTo(board.center.dx, .01));
    expect(aim.dy, closeTo(board.center.dy - 36, .01));
    await cancel.cancel();
    await t.pumpAndSettle();
    expect(preview, findsNothing);
    expect(target(8, 3), findsOneWidget);
    expect(straight, findsNothing);

    await t.dragFrom(from, to + const Offset(0, 36) - from);
    await t.pumpAndSettle();
    expect(target(8, 3), findsNothing);
    expect(target(7, 7), findsOneWidget);
    expect(straight, findsNothing);

    await t.dragFrom(to, board.bottomLeft + const Offset(8, -8) - to);
    await t.pumpAndSettle();
    expect(straight, findsOneWidget);
    await t.tap(target(8, 3));
    await t.pump();
    expect(straight, findsNothing);
  });

  testWidgets(
    'a board can be zoomed at a socket, panned, edited and fitted',
    (t) async {
      final sheet = MazeSheet.atSlot(6);
      await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: sheet)));
      await settleArtworkFit(t);
      final board = find.byKey(const ValueKey('playing-area'));
      final center = t.getCenter(board);
      final points = [
        for (final p in sheet.outsideSockets)
          find.byKey(ValueKey('fit-${p.x}-${p.y}')),
      ];
      points.sort(
        (a, b) => (t.getCenter(a) - center).distance.compareTo(
          (t.getCenter(b) - center).distance,
        ),
      );
      final target = points.first;
      final at = t.getCenter(target);
      final fibers = find.byKey(const ValueKey('maze-fibers'));
      final fitted = t.getRect(fibers);
      await t.sendEventToBinding(
        PointerScrollEvent(position: at, scrollDelta: const Offset(0, -300)),
      );
      await t.pump();
      expect(t.getRect(fibers), fitted);

      await pinchBoard(t, at, fromRadius: 22, toRadius: 44);
      expect(t.getRect(fibers).width, closeTo(fitted.width * 2, .01));
      expect((t.getCenter(target) - at).distance, lessThan(.01));

      const pan = Offset(42, -56);
      await t.dragFrom(center, pan);
      await t.pump();
      expect((t.getCenter(target) - at - pan).distance, lessThan(.01));
      final fittedPiece = find.ancestor(
        of: target,
        matching: find.byWidgetPredicate((widget) => widget is Draggable<Object>),
      );
      await t.tap(target);
      await t.pump();
      expect(fittedPiece, findsOneWidget);

      // Start on the fitted part. The second finger should pan the board
      // without picking up or turning the part.
      final before = t.getCenter(target);
      const slide = Offset(-20, 16);
      await panWithTwoFingers(t, before, slide);
      expect((t.getCenter(target) - before - slide).distance, lessThan(.01));
      expect(fittedPiece, findsOneWidget);

      await pinchBoard(t, center, fromRadius: 12, toRadius: 96);
      expect(t.getRect(fibers).width, closeTo(fitted.width * 10, .01));
      await pinchBoard(t, center, fromRadius: 110, toRadius: 9);
      expect(t.getRect(fibers), fitted);
      await t.dragFrom(center, pan);
      await t.pump();
      expect(t.getRect(fibers), fitted);
    },
  );
  testWidgets('Fit keeps the board viewport and drag previews in the safe area', (
    t,
  ) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    const viewports = [
      (Size(950, 430), EdgeInsets.fromLTRB(58, 0, 22, 18)),
      (Size(950, 430), EdgeInsets.fromLTRB(22, 0, 58, 18)),
      (Size(1024, 768), EdgeInsets.fromLTRB(0, 24, 58, 0)),
    ];
    for (final style in SheetStyle.playerThemes) {
      for (final sheet in allMazeSheets) {
        final run = JunctionMaze(sheet: sheet);
        final mounts = [
          for (var y = 0; y < sheet.height; y++)
            for (var x = 0; x < sheet.width; x++)
              if (run.canFit(Cell(x, y), sheet.initialTool)) Cell(x, y),
        ];
        for (final (size, insets) in viewports) {
          await t.binding.setSurfaceSize(size);
          await t.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(padding: insets),
                child: child!,
              ),
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(
                  key: ValueKey((sheet, style)),
                  sheet: sheet,
                ),
              ),
            ),
          );
          await settleArtworkFit(t);
          await t.pumpAndSettle();
          final reason = '${sheet.title}, ${style.name}, $size';
          final pane = t.getRect(find.byKey(const ValueKey('board-pane')));
          final view = t.getRect(find.byKey(const ValueKey('playing-area')));
          final safe = insets.deflateRect(Offset.zero & size);
          expect(view.intersect(safe), view, reason: reason);
          expect(view.center, pane.center, reason: reason);
          final layout = MazeBoardLayout(sheet).fittedTo(
            view.size,
            limitSpacing: size.height >= 450,
          );
          final first = mounts.first;
          final last = mounts.last;
          Offset target(Cell cell) => t.getCenter(
            find.byKey(ValueKey('fit-${cell.x}-${cell.y}')),
          );
          final pitch = first == last
              ? math.min(
                  view.width / layout.field.width,
                  view.height / layout.field.height,
                )
              : (target(last) - target(first)).distance /
                    (layout.point(last) - layout.point(first)).distance;

          final footer = t.getRect(
            find.byKey(const ValueKey('edit-toolbar-frame')),
          );
          final header = t.getRect(find.byType(PuzzleNavigation));
          final info = t.getRect(find.byKey(const ValueKey('puzzle-info')));
          if (info.top >= pane.bottom) {
            expect(footer.left, greaterThan(header.right), reason: reason);
            expect(footer.right, info.right - 6, reason: reason);
            expect(footer.bottom, info.bottom - 6, reason: reason);
            expect(header.left, info.left + 6, reason: reason);
            expect(header.top, info.top + 6, reason: reason);
          } else {
            expect(
              footer.bottom,
              closeTo(size.height - insets.bottom - header.top + insets.top, .01),
              reason: reason,
            );
            expect(footer.left, header.left);
            expect(footer.right, header.right);
          }

          if (size == viewports.first.$1) {
            final tile = find.byKey(ValueKey('tool-${sheet.initialTool.name}'));
            await t.ensureVisible(tile);
            await t.pumpAndSettle();
            final heading = find.descendant(
              of: find.byKey(const ValueKey('tray-frame')),
              matching: find.byType(SheetSectionLabel),
            );
            final inventory = find.ancestor(
              of: tile,
              matching: find.byType(SingleChildScrollView),
            );
            expect(
              t.getTopLeft(inventory).dy - t.getBottomLeft(heading).dy,
              closeTo(8, .01),
              reason: reason,
            );
            final drag = await t.startGesture(t.getCenter(tile));
            await drag.moveBy(const Offset(-30, 0));
            final at = target(first);
            await drag.moveTo(at + const Offset(0, 36));
            await t.pump();
            final preview = find.byKey(const ValueKey('part-drag-preview'));
            final scale = sheet.initialTool.part == null
                ? 1.0
                : MazeBoardLayout.deviceScale(pitch);
            expect(
              t.getSize(preview).width,
              closeTo(math.max(18, pitch * scale), .01),
              reason: reason,
            );

            final nearTop = safe.topLeft + const Offset(4, 4);
            await drag.moveTo(nearTop);
            await t.pump();
            final part = t.getRect(preview);
            expect(safe.contains(part.topLeft), isTrue, reason: reason);
            expect(safe.contains(part.bottomRight), isTrue, reason: reason);
            expect(part.center.dy, lessThan(safe.top + 18), reason: reason);

            final nearBottom = safe.bottomCenter - const Offset(0, 8);
            await drag.moveTo(nearBottom);
            await t.pump();
            final aim = t.getCenter(preview);
            expect(aim.dy, lessThan(nearBottom.dy), reason: reason);
            expect(nearBottom.dy - aim.dy, lessThan(12), reason: reason);
            await drag.cancel();
            await t.pumpAndSettle();
            expect(preview, findsNothing, reason: reason);
          }
        }
      }
    }
  });

  testWidgets('Double Spiral adapts its pane and limits extra lead spacing at Fit', (
    t,
  ) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    const insets = EdgeInsets.fromLTRB(58, 0, 22, 18);
    for (final size in [
      const Size(950, 430),
      const Size(1024, 768),
      const Size(678, 466),
      const Size(951, 669),
      const Size(1200, 350),
    ]) {
      await t.binding.setSurfaceSize(size);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(padding: insets),
            child: child!,
          ),
          home: JunctionMazeRoom(sheet: doubleSpiral),
        ),
      );
      await settleArtworkFit(t);
      await t.pumpAndSettle();
      final pane = t.getRect(find.byKey(const ValueKey('board-pane')));
      final view = t.getRect(find.byKey(const ValueKey('playing-area')));
      expect(view.center, pane.center);
      final info = t.getRect(find.byKey(const ValueKey('puzzle-info')));
      final adaptive = size.height >= 450;
      expect(info.top >= pane.bottom, adaptive);
      if (adaptive) {
        expect(view, pane.deflate(3));
        expect(info.width, pane.width);
      } else {
        expect(view.width, closeTo(pane.width, .01));
        expect(view.height, closeTo(pane.height - 2 * insets.bottom, .01));
      }
      final disc = t.getRect(find.byKey(const ValueKey('rotor-A')));
      expect(disc.width, closeTo(disc.height, .01));
      final pitch = disc.width / 3;
      final layout = MazeBoardLayout(doubleSpiral).fittedTo(
        view.size,
        limitSpacing: adaptive,
      );
      if (adaptive) {
        expect(layout.leadSpacing.longestSide, lessThanOrEqualTo(.4));
        expect(layout.field.width * pitch, lessThanOrEqualTo(view.width + .01));
        expect(layout.field.height * pitch, closeTo(view.height, .01));
      } else {
        expect(layout.field.width * pitch, closeTo(view.width, .01));
        expect(layout.field.height * pitch, closeTo(view.height, .01));
      }

      final project = boardPaintProjection(t);
      for (final cell in doubleSpiral.crossingMounts) {
        final target = t.getCenter(
          find.byKey(ValueKey('fit-${cell.x}-${cell.y}')),
        );
        final expected = view.topLeft + project(layout.point(cell));
        expect((target - expected).distance, lessThan(.01));
      }
    }
  });

  testWidgets(
    'short landscape fits the maze and keeps the tray and OUT readout reachable',
    (t) async {
      await t.binding.setSurfaceSize(const Size(568, 320));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final tileSizes = <(MazeSheet, BuildTool), Size>{};
      double? targetColumn;
      for (final style in SheetStyle.playerThemes) {
        for (final sheet in allMazeSheets) {
          await t.pumpWidget(
            MaterialApp(
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(
                  key: ValueKey(sheet),
                  sheet: sheet,
                  marks: 1,
                ),
              ),
            ),
          );
          await settleArtworkFit(t);
          await t.pumpAndSettle();
          final board = t.getRect(find.byKey(const ValueKey('playing-area')));
          final info = t.getRect(find.byKey(const ValueKey('puzzle-info')));
          final title = t.getRect(find.text(sheet.title));
          final tick = t.getRect(find.byType(SheetCompletionTick));
          final stars = t.getRect(find.byKey(const ValueKey('solution-stars')));
          expect(tick.left, closeTo(title.right + 4, .01), reason: sheet.number);
          expect(tick.right, lessThanOrEqualTo(stars.left), reason: sheet.number);
          final pane = t.getRect(find.byKey(const ValueKey('board-pane')));
          final footer = t.getRect(
            find.byKey(const ValueKey('edit-toolbar-frame')),
          );
          expect(board.center, pane.center);
          final navigation = find.byType(PuzzleNavigation);
          final header = t.getRect(navigation);
          expect(footer.left, header.left);
          expect(footer.right, header.right);
          final topRules = find.descendant(
            of: navigation,
            matching: find.byType(DraftingCellDivider),
          );
          final bottomRules = find.descendant(
            of: find.byKey(const ValueKey('edit-toolbar-frame')),
            matching: find.byType(DraftingCellDivider),
          );
          expect(topRules, findsNWidgets(4));
          expect(bottomRules, findsNWidgets(5));
          for (final rules in [topRules, bottomRules]) {
            for (var i = 0; i < rules.evaluate().length; i++) {
              final rule = rules.at(i);
              final indent = t.widget<DraftingCellDivider>(rule).indent;
              expect(indent, greaterThan(0));
              expect(t.getSize(rule).height, greaterThan(2 * indent));
            }
          }
          var previousRight = footer.left;
          final speed = t.getRect(find.byTooltip('Playback speed 1×'));
          expect(speed.width, greaterThanOrEqualTo(35));
          expect(speed.top - footer.top, 4);
          expect(speed.bottom, footer.bottom);
          for (var i = 0; i < 5; i++) {
            expect(t.getCenter(bottomRules.at(i)).dy, speed.center.dy);
          }
          for (final label in [
            'Play',
            'Playback speed 1×',
            'Rewind',
            'Undo',
            'Redo',
            'Erase',
          ]) {
            final button = t.getRect(find.byWidgetPredicate(
              (w) => w is IconButton && w.tooltip == label,
            ));
            expect(button.left, greaterThanOrEqualTo(previousRight - .01));
            if (label == 'Play') {
              expect(button.width, greaterThanOrEqualTo(56));
              expect(button.right, lessThan(speed.left));
            } else {
              expect(button.width, closeTo(speed.width, .01));
            }
            expect(button.center.dy, speed.center.dy);
            expect(button.height, consoleButtonSize.height);
            previousRight = button.right;
          }
          expect(previousRight, closeTo(footer.right, .01));
          final next = t.getRect(find.byTooltip('Next puzzle'));
          expect(header.contains(next.center), isTrue);
          expect(next.width, greaterThanOrEqualTo(40));
          expect(next.height, consoleButtonSize.height);
          expect(
            t.getCenter(
              find.descendant(
                of: navigation,
                matching: find.text(sheet.number),
              ),
            ).dx,
            closeTo(header.center.dx, .01),
          );
          expect(
            find.descendant(
              of: navigation,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is SheetIcon && widget.glyph == SheetGlyph.puzzleGroup,
              ),
            ),
            findsOneWidget,
          );
          expect(find.byTooltip('Home'), findsNothing);
          expect(info.bottom - footer.bottom, header.top - info.top);
          expect(footer.top, greaterThan(header.bottom));
          final objective = find.text(
            sheet.objective
                .replaceAll('{pattern}', 'these bits')
                .replaceAll(
                  '{digit}',
                  sheet.hexTargets.length == 1
                      ? hexDigit(sheet.hexTargets.values.single)
                      : '',
                ),
          );
          expect(objective, findsOneWidget);
          final badges = find.descendant(
            of: find.byType(PuzzleObjective),
            matching: find.byType(TerminalBadge),
          );
          for (var i = 0; i < badges.evaluate().length; i++) {
            final badge = badges.at(i);
            expect(
              t.getSize(badge).height,
              closeTo(PuzzleDigitSocket.diameter, .01),
              reason: '${sheet.number} ${style.name} ${t.widget<TerminalBadge>(badge).part}',
            );
          }
          final readings = find.descendant(
            of: find.byType(PuzzleObjective),
            matching: find.byWidgetPredicate((w) => w is GoalBits || w is DisplayGoalDigit),
          );
          expect(readings, findsWidgets, reason: sheet.number);
          for (final reading in readings.evaluate()) {
            final value = find.byWidget(reading.widget);
            final rect = t.getRect(value);
            final table = find.ancestor(
              of: value,
              matching: find.byType(Table),
            );
            if (table.evaluate().isNotEmpty) {
              final offset = rect.left - t.getTopLeft(objective).dx;
              targetColumn ??= offset;
              expect(
                offset,
                closeTo(targetColumn, .01),
                reason: '${sheet.number} ${style.name}',
              );
            }
            if (reading.widget is DisplayGoalDigit) {
              expect(rect.size, const Size.square(PuzzleDigitSocket.diameter));
            }
          }
          for (final entry in sheet.hexTargets.entries) {
            final mark = sheet.displayMark(entry.key);
            final target = entry.value;
            final goal = find.byKey(ValueKey(
              mark == null ? 'puzzle-display-goal' : 'puzzle-display-goal-$mark',
            ));
            expect(goal, findsOneWidget);
            final readings = find.ancestor(of: goal, matching: find.byType(Table));
            expect(readings, findsOneWidget);
            final displayIcon = find.descendant(
              of: readings,
              matching: find.byWidgetPredicate(
                (w) => w is SheetIcon && w.glyph == SheetGlyph.display,
              ),
            );
            expect(displayIcon, findsNWidgets(sheet.hexTargets.length));
            expect(t.getSize(displayIcon.first).aspectRatio, closeTo(1, .01));
            final digit = find.descendant(
              of: goal,
              matching: find.byType(DisplayGoalDigit),
            );
            expect(t.widget<DisplayGoalDigit>(digit).digit, target);
            final tile = find.descendant(of: digit, matching: find.byType(DecoratedBox));
            final decoration = t.widget<DecoratedBox>(tile).decoration as BoxDecoration;
            expect(decoration.color, Colors.black);
            expect(decoration.border, isA<Border>());
            expect(
              find.descendant(of: readings, matching: find.text('Optional token')),
              findsOneWidget,
            );
            expect(info.contains(t.getCenter(goal)), isTrue);
            expect(t.getTopLeft(goal).dy, greaterThan(t.getBottomLeft(objective).dy));
            expect(
              t.widget<Semantics>(goal).properties.label,
              mark == null
                  ? 'Display goal ${hexDigit(target)}'
                  : 'Display $mark goal ${hexDigit(target)}',
            );
          }
          final trayFrame = find.byKey(const ValueKey('tray-frame'));
          final tray = t.getRect(trayFrame);
          expect(tray.left, header.left);
          expect(tray.right, header.right);
          expect(info.right - tray.right, tray.left - info.left);
          final fibers = find.byKey(const ValueKey('maze-fibers'));
          final fitted = t.getRect(fibers);
          expect(find.byTooltip('Board zoom'), findsNothing);
          await pinchBoard(t, board.center, fromRadius: 24, toRadius: 48);
          expect(t.getRect(fibers).width, closeTo(fitted.width * 2, .01));
          final drag = await t.startGesture(board.center);
          await drag.moveBy(const Offset(-32, 24));
          await t.pump();
          final beforePan = t.getTopLeft(fibers);
          const pan = Offset(-32, 24);
          await drag.moveBy(pan);
          await drag.up();
          await t.pump();
          expect(
            (t.getTopLeft(fibers) - beforePan - pan).distance,
            lessThan(.01),
            reason: '${sheet.title} in ${style.name}',
          );
          await pinchBoard(t, board.center, fromRadius: 64, toRadius: 20);
          expect(t.getRect(fibers), fitted);
          final layout = MazeBoardLayout(sheet).fittedTo(board.size);
          final build = JunctionMaze(sheet: sheet);
          final socket = sheet.cells.firstWhere(
            (cell) => build.canFit(cell, sheet.initialTool),
          );
          final target = t.getCenter(
            find.byKey(ValueKey('fit-${socket.x}-${socket.y}')),
          );
          final project = boardPaintProjection(t);
          final expected = board.topLeft + project(layout.point(socket));
          expect((target - expected).distance, lessThan(.01), reason: sheet.title);
          for (final cell in sheet.outside.keys) {
            expect(
              board.contains(board.topLeft + project(layout.point(cell))),
              isTrue,
              reason: '${sheet.title} $cell',
            );
          }
          Future<void> checkVisible(Finder child) async {
            await t.ensureVisible(child);
            await t.pumpAndSettle();
            final content = t.getRect(child);
            final viewport = t.getRect(
              find.ancestor(
                of: child,
                matching: find.byType(SingleChildScrollView),
              ),
            );
            expect(viewport.inflate(.01).contains(content.topLeft), isTrue);
            expect(
              viewport.inflate(.01).contains(content.bottomRight),
              isTrue,
              reason: '${sheet.title} ${style.name}: $content in $viewport',
            );
            expect(info.contains(content.center), isTrue);
          }

          final tiles = [
            for (final tool in sheet.stock.keys) find.byKey(ValueKey('tool-${tool.name}')),
          ];
          const columns = 4;
          final centers = tiles.map(t.getCenter).toList();
          // Even a short inventory uses the same four-column grid.
          final firstTileRect = t.getRect(tiles.first);
          final trayHeading = find.descendant(
            of: trayFrame,
            matching: find.byType(SheetSectionLabel),
          );
          final headingRect = t.getRect(trayHeading);
          final inventoryViewport = find.ancestor(
            of: tiles.first,
            matching: find.byType(SingleChildScrollView),
          );
          expect(t.getRect(inventoryViewport).top - headingRect.bottom, closeTo(4, .01));
          expect(firstTileRect.top - headingRect.bottom, closeTo(4, .01));
          final titleHeading = find.byKey(const ValueKey('puzzle-title'));
          final trayText = find.descendant(of: trayHeading, matching: find.text('Tray'));
          final trayGap = t.getRect(trayHeading).bottom - t.getRect(trayText).bottom;
          expect(trayGap, closeTo(3, .01), reason: sheet.number);
          expect(
            t.getRect(titleHeading).bottom - title.bottom,
            closeTo(trayGap, .01),
            reason: '${sheet.number} ${style.name}',
          );
          expect(firstTileRect.width, closeTo((tray.width - 12) / columns, .01));
          expect(firstTileRect.width, greaterThanOrEqualTo(44));
          expect(centers.take(columns).map((p) => p.dy).toSet(), hasLength(1));
          for (var i = columns; i < centers.length; i++) {
            expect(centers[i].dx, centers[i - columns].dx);
            expect(centers[i].dy, greaterThan(centers[i - columns].dy));
          }
          final firstTile = tiles.first;
          expect(find.descendant(of: firstTile, matching: find.text(sheet.initialTool.label)), findsNothing);
          await t.longPress(firstTile);
          await t.pumpAndSettle();
          expect(find.text(sheet.initialTool.label), findsOneWidget);
          await t.tap(find.byTooltip('Close'));
          await t.pumpAndSettle();

          await t.tap(find.byKey(ValueKey('fit-${socket.x}-${socket.y}')));
          await t.pumpAndSettle();
          final selected = sheet.initialTool;
          for (final tool in sheet.stock.keys) {
            if (tool == selected && sheet.stock[tool] == 1) {
              expect(find.byKey(ValueKey('tool-${tool.name}')), findsNothing);
              continue;
            }
            final tile = find.byKey(ValueKey('tool-${tool.name}'));
            await checkVisible(tile);
            expect(t.getRect(trayHeading), headingRect);
            expect(t.getRect(tile).top - headingRect.bottom, greaterThanOrEqualTo(3.99));
            final shape = t.widget<TextButton>(tile).style!.shape!.resolve({});
            expect(shape!.side.style, BorderStyle.none);
            final size = t.getSize(tile);
            expect(size.height, greaterThanOrEqualTo(PartsTray.tileHeight));
            final previous = tileSizes.putIfAbsent((sheet, tool), () => size);
            expect(size, previous);
          }
          final digits = find.byType(PuzzleDigitSocket);
          final outputDigits = find.descendant(
            of: find.byType(OutputReadout),
            matching: digits,
          );
          expect(
            t.widgetList<PuzzleDigitSocket>(outputDigits).map((digit) => digit.digit),
            sheet.outputTarget,
          );
          for (var i = 0; i < digits.evaluate().length; i++) {
            expect(
              t.getSize(digits.at(i)),
              const Size.square(PuzzleDigitSocket.diameter),
            );
            await checkVisible(digits.at(i));
          }
          final faces = find.byType(TrayPartFace);
          final stock = t
              .widgetList<TrayPartFace>(faces)
              .map((face) => (face.name, face.count))
              .toList();
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          expect(t.getRect(find.byKey(const ValueKey('playing-area'))), board);
          expect(
            t.widgetList<TrayPartFace>(faces)
                .map((face) => (face.name, face.count)),
            stock,
            reason: '${sheet.title} in ${style.name}',
          );
          final pause = find.byTooltip('Pause');
          if (pause.evaluate().isNotEmpty) {
            await t.tap(pause);
            await t.pump();
          }
          for (final tile in tiles.where((tile) => tile.evaluate().isNotEmpty)) {
            await checkVisible(tile);
            expect(t.getTopLeft(trayHeading), t.getTopLeft(trayFrame));
            final button = t.widget<TextButton>(tile);
            expect(button.onPressed, isNull);
            expect(button.onLongPress, isNull);
            final face = find.descendant(of: tile, matching: faces);
            expect(t.widget<TrayPartFace>(face).enabled, isFalse);
          }
          await t.tap(find.byTooltip('Rewind'));
          await t.pumpAndSettle();
          expect(
            t.widgetList<TrayPartFace>(faces).every((face) => face.enabled),
            isTrue,
          );
          expect(t.takeException(), isNull);
        }
      }
    },
  );
  testWidgets(
    'large picker cards expose progress and locked goals to accessibility',
    (t) async {
      await t.binding.setSurfaceSize(const Size(568, 320));
      addTearDown(() => t.binding.setSurfaceSize(null));
      Future<void> picker(bool inGroup, Map<String, int> stars) async {
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.8)),
              child: child!,
            ),
            home: SheetPicker(
              key: ValueKey(inGroup),
              inGroup: inGroup,
              stars: stars,
              onOpen: (_) {},
              onGroup: (_) {},
              onBack: () {},
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }

      await picker(false, {'second-pass': 7, 'return-crossing': 7});
      final group = find.bySemanticsLabel('Group 1. Fiber Foundations');
      expect(t.getSemantics(group).value, contains('6 of 93 Solution Stars'));
      expect(find.text('GROUP 1'), findsNothing);
      final groupHint = find.byTooltip('Complete 1.29 Last Collection to unlock');
      final lockedGroup = find.bySemanticsLabel('Group 2. Branching Passages');
      expect(
        t.getSemantics(lockedGroup).value,
        'Locked. Complete 1.29 Last Collection to unlock',
      );
      expect(find.text('Complete 1.29'), findsNothing);
      expect(groupHint, findsOneWidget);
      await t.ensureVisible(groupHint);
      await t.longPress(groupHint);
      await t.pumpAndSettle();
      expect(find.text('Complete 1.29 Last Collection to unlock'), findsOneWidget);
      await picker(true, {});
      final locked = find.bySemanticsLabel('1.6. Return Crossing');
      expect(
        t.getSemantics(locked).value,
        'Locked. Complete 1.5 Second Pass to unlock',
      );
      expect(find.text('SHEET'), findsNothing);
      expect(find.text('Complete 1.5'), findsNothing);
      expect(find.byTooltip('Complete 1.5 Second Pass to unlock'), findsOneWidget);
      await picker(true, {'second-pass': 3});
      expect(t.getSemantics(locked).value, contains('Start'));
      expect(find.byTooltip('Complete 1.5 Second Pass to unlock'), findsNothing);
      expect(
        t.getSemantics(find.bySemanticsLabel('1.5. Second Pass')).value,
        contains('2 of 3 Solution Stars'),
      );
      final switchback = find.byKey(const ValueKey('open-1.8'));
      expect(t.widget<InkWell>(switchback).onTap, isNull);
      await picker(true, {'second-pass': 3, 'dock-receipt': 1});
      expect(t.widget<InkWell>(switchback).onTap, isNotNull);
      await picker(true, {'1.8': 1});
      expect(t.widget<InkWell>(switchback).onTap, isNotNull);
    },
  );

  testWidgets('Next enables on delivery and opens the following puzzle', (
    t,
  ) async {
    final store = _MemoryMazeStore();
    await openCampaign(t, store);

    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tap(find.text('Play'));
    await tap(find.byKey(const ValueKey('group-1')));
    await tap(find.byKey(const ValueKey('open-first-fiber')));
    await waitForPuzzleOpening(t);
    final lesson = find.byKey(const ValueKey('puzzle-lesson'));
    while (lesson.evaluate().isNotEmpty) {
      await tap(lesson);
    }
    expect(t.widget<IconButton>(nextPuzzle).onPressed, isNull);

    await tap(find.byKey(const ValueKey('tool-straight')));
    final route = routes[1]!.first;
    for (final (_, cell, taps) in route.fits) {
      for (var i = 0; i < taps; i++) {
        await tap(find.byKey(ValueKey('fit-${cell.x}-${cell.y}')));
      }
    }
    for (final (cell, taps) in route.junctions) {
      for (var i = 0; i < taps; i++) {
        await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
      }
    }
    await t.tap(find.byTooltip('Play'));
    await t.pump();
    for (var i = 0; i < 120 && !store.stars.containsKey('first-fiber'); i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(store.stars['first-fiber'], route.stars);
    expect(t.widget<IconButton>(nextPuzzle).onPressed, isNotNull);
    await tap(nextPuzzle);
    await waitForPuzzleOpening(t);
    expect(find.text('1.2'), findsOneWidget);
    expect(lesson, findsOneWidget);
    expect(store.opened, contains('token-bend'));
  });

  testWidgets('Next uses the destination group and stops at the final sheet', (
    t,
  ) async {
    final store = _MemoryMazeStore()
      ..stars = {
        for (final sheet in mazeGroups.take(4).map((group) => group.finale))
          sheet.progressId: 1,
        allMazeSheets.last.progressId: 1,
      };
    await openCampaign(t, store);

    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tap(find.text('Play'));
    await tap(find.byKey(const ValueKey('group-1')));
    final lesson = find.byKey(const ValueKey('puzzle-lesson'));
    await tap(find.byKey(const ValueKey('open-last-collection')));
    await waitForPuzzleOpening(t);
    while (lesson.evaluate().isNotEmpty) {
      await tap(lesson);
    }
    await tap(nextPuzzle);
    await waitForPuzzleOpening(t);
    expect(find.text('2.1'), findsOneWidget);
    while (lesson.evaluate().isNotEmpty) {
      await tap(lesson);
    }
    await tap(find.byTooltip('Back to group'));
    expect(find.text('BRANCHING PASSAGES'), findsOneWidget);
    await tap(find.byTooltip('Back to Endless Mode'));
    await tap(find.byKey(ValueKey('group-${mazeGroups.last.number}')));
    await tap(find.byKey(ValueKey('open-${allMazeSheets.last.progressId}')));
    await waitForPuzzleOpening(t);
    expect(t.widget<IconButton>(nextPuzzle).onPressed, isNull);
  });

  testWidgets(
    'construct, test an open joint, edit and deliver through the console',
    (t) async {
      await t.binding.setSurfaceSize(const Size(667, 375));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final store = _MemoryMazeStore()
        ..stars = {'1.1': 1, 'four-ends': 1, 'return-crossing': 1};
      await openCampaign(t, store);
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      final beat = JunctionMazeRoom.beatDurationFor(MazeSheet.atSlot(5));
      Future<void> until(Finder f) async {
        for (var i = 0; i < 350 && f.evaluate().isEmpty; i++) {
          await t.pump(beat);
        }
        expect(f, findsOneWidget);
      }

      Future<void> fit(String tool, int x, int y, int count) async {
        await tap(find.byKey(ValueKey('tool-$tool')));
        for (var i = 0; i < count; i++) {
          await tap(find.byKey(ValueKey('fit-$x-$y')));
        }
      }

      await tap(find.text('Play'));
      await tap(find.byKey(const ValueKey('group-1')));
      final first = find.byKey(const ValueKey('open-second-pass'));
      final second = find.byKey(const ValueKey('open-return-crossing'));
      expect(t.widget<InkWell>(second).onTap, isNotNull);
      expect(find.descendant(of: first, matching: find.text('DONE')), findsNothing);
      final titleCheck = find.descendant(
        of: find.byType(SheetSectionLabel),
        matching: find.byIcon(Icons.check),
      );
      await tap(first);
      await waitForPuzzleOpening(t);
      expect(titleCheck, findsNothing);
      final bubble = find.byKey(const ValueKey('puzzle-lesson'));
      while (bubble.evaluate().isNotEmpty) {
        await tap(bubble);
      }
      final writesBeforePlaying = store.writes;
      await tap(find.byKey(const ValueKey('solution-stars')));
      expect(find.text('Short Route'), findsOneWidget);
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Parts guide'));
      expect(find.textContaining(BuildTool.clock.rule), findsOneWidget);
      await tap(find.byTooltip('Close'));
      expect(find.byTooltip('Maze help'), findsNothing);
      final loosePart = find.byKey(const ValueKey('tool-straight'));
      expect(t.widget<TextButton>(loosePart).onPressed, isNotNull);
      final face = find.descendant(
        of: loosePart,
        matching: find.byType(TrayPartFace),
      );
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      expect(t.widget<TrayPartFace>(face).enabled, isFalse);
      await tap(find.byTooltip('Pause'));
      expect(t.widget<TrayPartFace>(face).enabled, isFalse);
      await t.ensureVisible(loosePart);
      await t.longPress(loosePart);
      expect(find.byType(DraftingAlertDialog), findsNothing);
      final drag = await t.startGesture(t.getCenter(loosePart));
      await drag.moveBy(const Offset(-38, 0));
      await t.pump();
      expect(find.byKey(const ValueKey('part-drag-preview')), findsNothing);
      await drag.up();
      await t.tap(find.byTooltip('Play'));
      final playAgain = find.byTooltip('Play Again');
      final playAgainGlyph = find.descendant(
        of: playAgain,
        matching: find.byWidgetPredicate(
          (widget) => widget is SheetIcon && widget.glyph == SheetGlyph.play,
        ),
      );
      await until(playAgain);
      expect(playAgainGlyph, findsOneWidget);
      expect(t.widget<TrayPartFace>(face).enabled, isFalse);
      await tap(find.byTooltip('Rewind'));
      expect(t.widget<TrayPartFace>(face).enabled, isTrue);
      final route = routes[5]!.first;
      final (firstTool, firstCell, firstTaps) = route.fits.first;
      await fit(firstTool.name, firstCell.x, firstCell.y, firstTaps);
      await t.tap(find.byTooltip('Play'));
      final mark = find.byKey(const ValueKey('maze-board-result'));
      await until(mark);
      expect(
        find.descendant(of: mark, matching: find.byIcon(Icons.close)),
        findsOneWidget,
      );
      await tap(mark);
      expect(mark, findsNothing);
      expect(find.byTooltip('Play'), findsOneWidget);
      for (final (tool, cell, taps) in route.fits.skip(1)) {
        await fit(tool.name, cell.x, cell.y, taps);
      }
      for (final (cell, taps) in route.junctions) {
        for (var i = 0; i < taps; i++) {
          await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
        }
      }
      final clockCell = route.fits
          .firstWhere((a) => a.$1 == BuildTool.clock)
          .$2;
      final fitting = find.byKey(
        ValueKey('fit-${clockCell.x}-${clockCell.y}'),
      );
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      expect(find.text('Beat 1'), findsOneWidget);
      expect(find.byKey(const ValueKey('solution-stars')), findsNothing);
      await t.tap(find.byTooltip('Pause'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('solution-stars')), findsOneWidget);
      expect(fitting, findsNothing);
      await t.tap(find.byTooltip('Play'));
      final delivery = find.byKey(const ValueKey('maze-delivery-result'));
      await until(delivery);
      expect(mark, findsNothing);
      expect(find.descendant(
        of: find.byKey(const ValueKey('playing-area')),
        matching: find.byIcon(Icons.check),
      ), findsNothing);
      expect(
        t.widget<Semantics>(delivery).properties.label,
        MazeEnding.lit.message,
      );
      expect(find.text(MazeEnding.lit.message), findsNothing);
      expect(find.descendant(
        of: find.byKey(const ValueKey('playing-area')),
        matching: find.byType(SolutionStar),
      ), findsNothing);
      expect(store.writes, writesBeforePlaying + 1);
      expect(titleCheck, findsOneWidget);
      expect(t.widget<Icon>(titleCheck).color, Colors.white);
      final circle = find.descendant(
        of: find.byType(SheetCompletionTick),
        matching: find.byType(DecoratedBox),
      );
      final decoration =
          t.widget<DecoratedBox>(circle).decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, const Color(0xff276339));
      expect(playAgainGlyph, findsOneWidget);
      await t.tap(playAgain);
      await t.pump();
      expect(find.text('Beat 1'), findsOneWidget);
      expect(mark, findsNothing);
      await until(delivery);
      expect(store.writes, writesBeforePlaying + 1);
      expect(store.stars['second-pass'], 3);
      await tap(find.byTooltip('Rewind'));
      expect(find.byKey(const ValueKey('solution-stars')), findsOneWidget);
      expect(titleCheck, findsOneWidget);
      final clock = find.byKey(const ValueKey('tool-clock'));
      expect(clock, findsNothing);
      final panel = t.getRect(find.byKey(const ValueKey('puzzle-info')));
      await t.drag(fitting, panel.center - t.getCenter(fitting));
      await t.pumpAndSettle();
      expect(
        find.descendant(of: clock, matching: find.text('×1')),
        findsOneWidget,
      );
      await tap(find.byTooltip('Back to group'));
      await tap(find.byTooltip('Back to Endless Mode'));
      await tap(find.byTooltip('Return to title'));
      await tap(find.text('Play'));
      expect(store.stars['second-pass'], 3);
      expect(store.stars['return-crossing'], 1);
      expect(find.text(' 4 / 93'), findsOneWidget);
      await tap(find.byKey(const ValueKey('group-1')));
      final cardTick = find.descendant(
        of: first,
        matching: find.byType(SheetCompletionTick),
      );
      expect(cardTick, findsOneWidget);
      expect(find.byTooltip('Second Pass · Play Again'), findsOneWidget);
      expect(
        find.descendant(
          of: first,
          matching: find.byWidgetPredicate(
            (widget) => widget is SheetIcon && widget.glyph == SheetGlyph.play,
          ),
        ),
        findsOneWidget,
      );
      final cardBox = find.descendant(of: first, matching: find.byType(Ink));
      expect(
        t.getTopLeft(cardTick),
        t.getTopLeft(cardBox) + const Offset(6, 6),
      );
      await tap(first);
      await waitForPuzzleOpening(t);
      expect(delivery, findsNothing);
      expect(titleCheck, findsOneWidget);
      expect(
        t.getRect(titleCheck).left,
        greaterThan(t.getRect(find.text('Second Pass')).right),
      );
      expect(find.byTooltip('Play'), findsOneWidget);
    },
  );
}

class _MemoryMazeStore extends MazeStore {
  int writes = 0;
  Map<String, int> stars = {};
  Set<String> opened = {};
  @override
  Future<MazeProgress> loadProgress() async =>
      (stars: Map.of(stars), opened: Set.of(opened), unlocked: <String>{}, acknowledged: <String>{});
  @override
  Future<void> write(
    Map<String, int> values, {
    Set<String> opened = const {},
    Set<String> acknowledged = const {},
    Set<String> unlocked = const {},
  }) async {
    writes++;
    stars = Map.of(values);
    this.opened = Set.of(opened);
  }
}
