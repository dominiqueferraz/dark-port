import 'package:dark_port/assembly.dart';
import 'package:dark_port/board_viewport.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/workbench_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/signal_fixtures.dart';

void main() {
  final viewport = find.byType(BoardViewport);
  final navigation = PuzzleNavigation(backLabel: 'Back', onBack: () {});

  testWidgets('pinch over an optic zooms without editing it', (tester) async {
    var layout = firstReflectionBoard.initial;
    await tester.pumpWidget(
      MaterialApp(
        home: OpticalRoom(
          level: firstReflectionBoard,
          layout: layout,
          brief: const PuzzleBrief(title: 'First reflection'),
          navigation: navigation,
          onChange: (next, _, {afterTravel}) => layout = next,
        ),
      ),
    );

    final deck = find.byKey(const ValueKey('optical-deck'));
    final original = tester.getRect(deck);
    final controls = find.byKey(const ValueKey('lesson-toolbar'));
    final toolbar = tester.getRect(controls);
    final geometry = tester
        .widget<OpticalDeck>(find.byType(OpticalDeck))
        .geometry;
    Offset at(FloorPoint point) => tester
        .renderObject<RenderBox>(deck)
        .localToGlobal(geometry.project(point));

    final mirror = at(layout.last.position);
    final first = await tester.startGesture(mirror);
    final second = await tester.startGesture(mirror - const Offset(110, 0));
    await first.moveBy(const Offset(33, 0));
    await second.moveBy(const Offset(-33, 0));
    await first.up();
    await second.up();
    await tester.pump();

    expect(tester.getRect(deck).width, closeTo(original.width * 1.6, .01));
    expect(tester.getRect(controls), toolbar);
    expect(layout, firstReflectionBoard.initial);
    expect(find.byTooltip('Fit board'), findsOneWidget);

    final movedDeck = tester.getRect(deck);
    final space = tester.getRect(viewport).center - const Offset(30, 50);
    final pan = await tester.startGesture(space);
    await pan.moveBy(const Offset(-36, 0));
    await pan.moveBy(const Offset(-18, 0));
    await pan.up();
    await tester.pump();
    expect(tester.getRect(deck).left, lessThan(movedDeck.left));
    expect(layout, firstReflectionBoard.initial);

    const target = FloorPoint(1.05, -2.37);
    final drag = await tester.startGesture(at(layout.last.position));
    await drag.moveTo(at(target));
    await drag.up();
    await tester.pump();
    expect(layout.last.position.distanceTo(target), lessThan(1e-9));

    await tester.tap(find.byTooltip('Fit board'));
    await tester.pump();
    expect(tester.getRect(deck), original);
    expect(layout.last.position.distanceTo(target), lessThan(1e-9));

    final trackpad = await tester.createGesture(
      kind: PointerDeviceKind.trackpad,
    );
    final focus = at(layout.last.position);
    await trackpad.panZoomStart(focus);
    await trackpad.panZoomUpdate(focus, scale: 1.5);
    await trackpad.panZoomEnd();
    await tester.pump();
    expect(tester.getRect(deck).width, closeTo(original.width * 1.5, .01));
    expect(layout.last.position.distanceTo(target), lessThan(1e-9));
  });

  testWidgets(
    'a zoomed wired board scrolls and accepts drops only on the visible grid or tray',
    (tester) async {
      final board = cableTestBoard;
      const start = SignalPoint(2.5, 2.5);
      const target = SignalPoint(3.5, 2.5);
      var state = SignalBoardState(
        board,
        positions: {...board.initialPositions, 'feed': start},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => SignalRoom(
              boardState: state,
              brief: const PuzzleBrief(title: 'Patch Lead'),
              navigation: navigation,
              onChange: (next) => setState(() => state = next),
            ),
          ),
        ),
      );

      final field = find.byKey(const ValueKey('signal-playfield'));
      final geometry = SignalBoardGeometry(board, tester.getSize(field));
      Offset at(SignalPoint point) => tester
          .renderObject<RenderBox>(field)
          .localToGlobal(geometry.project(point));

      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      final beforeScroll = tester.getRect(field);
      final center = tester.getCenter(viewport);
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: center,
          kind: PointerDeviceKind.mouse,
          scrollDelta: const Offset(0, 35),
        ),
      );
      await tester.pump();
      expect(tester.getRect(field).top, beforeScroll.top - 35);
      expect(state.positions['feed'], start);

      final drag = await tester.startGesture(at(start));
      await drag.moveTo(Offset.lerp(at(start), at(target), .5)!);
      await drag.moveTo(at(target));
      await drag.up();
      await tester.pumpAndSettle();
      expect(state.positions['feed'], target);

      Future<void> move(Offset from, Offset to) async {
        final gesture = await tester.startGesture(from);
        await gesture.moveTo(Offset.lerp(from, to, .5)!);
        await gesture.moveTo(to);
        await gesture.up();
        await tester.pumpAndSettle();
      }

      final tray = find.byKey(const ValueKey('parts-tray'));
      final stock = find.byKey(const ValueKey('tray-part-feed'));
      await move(at(target), tester.getCenter(tray));
      expect(state.stowed, {'feed'});

      // This point projects onto the zoomed grid but is clipped by its viewport.
      final outside =
          tester.getRect(viewport).centerRight + const Offset(24, 0);
      expect(tester.getRect(field).contains(outside), isTrue);
      expect(tester.getRect(tray).contains(outside), isFalse);
      await move(tester.getCenter(stock), outside);
      expect(state.stowed, {'feed'});

      await move(tester.getCenter(stock), at(target));
      expect(state.stowed, isEmpty);
      expect(state.positions['feed'], target);
    },
  );

  testWidgets('Workbench modules can be moved while zoomed', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: WorkbenchScreen(
          blueprints: const {},
          assembly: AssemblyBlueprint.blank.place(4, AssemblyModule.pad),
          onSaveAssembly: (_) async => true,
        ),
      ),
    );
    final from = find.byKey(const ValueKey('assembly-cell-4'));
    final to = find.byKey(const ValueKey('assembly-cell-5'));
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();

    final start = tester.getCenter(from);
    final end = tester.getCenter(to);
    final drag = await tester.startGesture(start);
    await drag.moveTo(Offset.lerp(start, end, .5)!);
    await drag.moveTo(end);
    await drag.up();
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: from, matching: find.byIcon(Icons.add)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: to, matching: find.byIcon(Icons.add)),
      findsNothing,
    );
  });
}
