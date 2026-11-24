import 'package:dark_port/achievements.dart';
import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/drafting_grid.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_component.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/radio_fixtures.dart';
import 'support/signal_cable.dart';
import 'support/signal_fixtures.dart';

void main() {
  testWidgets('the Radio background and coverage span the full board', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(874, 402));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = radioWinningSave(radioCellPlan).signal!;
    final board = find.byKey(const ValueKey('signal-grid'));
    final playfield = find.byKey(const ValueKey('signal-playfield'));

    for (final style in SheetStyle.all) {
      SignalBoardState? edit;
      await tester.pumpWidget(
        SheetLook(
          choice: SheetLookChoice(style: style),
          child: MaterialApp(
            home: SignalRoom(
              boardState: state,
              brief: const PuzzleBrief(title: 'Cell Plan'),
              navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
              onChange: (next) => edit = next,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boardBounds = tester.getRect(board);
      final surface = tester.getRect(playfield);
      final geometry = SignalBoardGeometry(state.board, surface.size);
      expect(surface, draftingGridMargins.deflateRect(boardBounds));
      expect(
        geometry.bounds.center,
        within<Offset>(distance: .01, from: surface.size.center(Offset.zero)),
      );
      expect(
        geometry.size.height,
        lessThan(surface.height),
        reason: style.name,
      );
      final background = find.ancestor(
        of: board,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SheetBackground &&
              widget.style == (style.playfield ?? style),
        ),
      );
      expect(
        tester.getRect(background).intersect(boardBounds),
        boardBounds,
        reason: style.name,
      );
      if (style == SheetStyle.nightSurvey) {
        final map = find.byKey(const ValueKey('night-survey-map'));
        expect(tester.getRect(map), boardBounds);
      }
      final painter = tester.widget<CustomPaint>(board).painter!;
      final frame = draftingGridMargins.deflateRect(
        Offset.zero & boardBounds.size,
      );
      final labelledGrid = geometry.bounds.shift(frame.topLeft);
      if (style == SheetStyle.harborWorkshop) {
        expect(
          (Canvas canvas) => painter.paint(canvas, boardBounds.size),
          paints
            ..rect(rect: frame, color: style.paper, style: PaintingStyle.fill)
            ..line(
              p1: frame.topLeft.translate(geometry.tile.width, 0),
              p2: frame.bottomLeft.translate(geometry.tile.width, 0),
            ),
        );
      } else if (style == SheetStyle.light || style == SheetStyle.nightSurvey) {
        final canvas = TestRecordingCanvas();
        painter.paint(canvas, boardBounds.size);
        final points =
            canvas.invocations
                    .singleWhere(
                      (entry) => entry.invocation.memberName == #drawPoints,
                    )
                    .invocation
                    .positionalArguments[1]
                as List<Offset>;
        expect(points.any((point) => point.dy < labelledGrid.top), isTrue);
        expect(points.any((point) => point.dy > labelledGrid.bottom), isTrue);
      }
      if (style == SheetStyle.light) {
        final wall = geometry
            .wallBounds(state.board.radioWalls.single)
            .shift(frame.topLeft);
        expect(
          (Canvas canvas) => painter.paint(canvas, boardBounds.size),
          paints
            ..rect(rect: frame, style: PaintingStyle.stroke)
            ..rect(rect: wall, style: PaintingStyle.fill)
            ..rect(rect: wall, style: PaintingStyle.stroke),
        );
      }

      await tester.tap(find.byKey(const ValueKey('signal-device-mastMiddle')));
      await tester.pumpAndSettle();
      final coverage = find.byKey(const ValueKey('signal-radio-coverage'));
      expect(tester.getRect(coverage), surface, reason: style.name);
      await tester.tapAt(surface.bottomCenter - const Offset(0, 10));
      await tester.pumpAndSettle();
      expect(coverage, findsNothing);
      if (style == SheetStyle.light) {
        final mast = find.byKey(const ValueKey('signal-device-mastMiddle'));
        final start = tester.getCenter(mast);
        final extraSpace = surface.bottomCenter - const Offset(0, 10);
        final gesture = await tester.startGesture(start);
        await gesture.moveTo(Offset.lerp(start, extraSpace, .5)!);
        await gesture.moveTo(extraSpace);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(edit, isNull);
      }
    }
  });

  testWidgets('puzzle dialog close buttons are square in every appearance', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(568, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final style in SheetStyle.all) {
      await tester.pumpWidget(
        SheetLook(
          choice: SheetLookChoice(style: style),
          child: MaterialApp(
            home: SignalRoom(
              boardState: SignalBoardState(cableTestBoard),
              brief: const PuzzleBrief(
                title: 'Patch Lead',
                objective: 'Power the lamp.',
                goal: 'Use a patch lead.',
                achievements: [
                  (achievement: Achievement.firstSignal, earned: false),
                ],
              ),
              navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
              onChange: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final (open, close) in [
        ('Hint', 'Close hint'),
        ('First Signal', 'Close achievement'),
      ]) {
        await tester.tap(find.byTooltip(open));
        await tester.pumpAndSettle();
        final button = find.byTooltip(close);
        expect(
          tester.getSize(button),
          consoleButtonSize,
          reason: '$open in ${style.name}',
        );
        expect(
          tester.getCenter(find.byIcon(Icons.close)),
          tester.getCenter(button),
        );
        await tester.tapAt(tester.getCenter(button) - const Offset(17, 0));
        await tester.pumpAndSettle();
        expect(button, findsNothing);
      }
    }
  });

  testWidgets('Glass parts cool when an installed cable is disconnected', (
    tester,
  ) async {
    var state = SignalBoardState(
      cableTestBoard,
      positions: {
        ...cableTestBoard.initialPositions,
        'feed': const SignalPoint(.5, 1.5),
      },
    );
    await tester.pumpWidget(
      SheetLook(
        choice: const SheetLookChoice(style: SheetStyle.glass),
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => SignalRoom(
              boardState: state,
              brief: const PuzzleBrief(title: 'Patch Lead'),
              navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
              onChange: (next) => setState(() => state = next),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    double power(String id) => tester
        .widget<SignalComponent>(
          find.descendant(
            of: find.byKey(ValueKey('signal-device-$id')),
            matching: find.byType(SignalComponent),
          ),
        )
        .power;

    expect(power('feed'), 100);
    expect(power('lampOne'), 100);
    expect(power('lampTwo'), 0);
    await doubleTapSignalCable(tester, cableTestBoard.initialLinks.single);
    expect(state.links, isEmpty);
    expect(power('feed'), 100);
    expect(power('lampOne'), 0);
  });

  testWidgets(
    'puzzle rooms accept standalone mode controls and emit snapshots',
    (tester) async {
      var leaves = 0;
      final navigation = PuzzleNavigation(
        backLabel: 'Practice menu',
        onBack: () => leaves++,
      );
      List<Optic>? opticalLayout;
      SignalBoardState? signalState;

      for (final (title, room) in [
        (
          'Optical practice',
          OpticalRoom(
            level: firstReflectionBoard,
            layout: firstReflectionBoard.initial.toList(),
            brief: const PuzzleBrief(title: 'Optical practice'),
            navigation: navigation,
            onChange: (layout, _, {afterTravel}) => opticalLayout = layout,
          ),
        ),
        (
          'Wiring practice',
          SignalRoom(
            boardState: SignalBoardState(cableTestBoard),
            brief: const PuzzleBrief(title: 'Wiring practice'),
            navigation: navigation,
            onChange: (state) => signalState = state,
          ),
        ),
      ]) {
        await tester.pumpWidget(MaterialApp(home: room));
        await tester.pumpAndSettle();
        final console = tester.widget<PuzzleConsole>(
          find.byType(PuzzleConsole),
        );
        expect(console.brief.title, title);
        expect(
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (widget) => widget is IconButton && widget.tooltip == 'Hint',
                ),
              )
              .onPressed,
          isNull,
        );

        await tester.tap(find.byTooltip('Reset room'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Practice menu'));
      }

      expect(leaves, 2);
      expect(opticalLayout!.single.id, firstReflectionBoard.initial.single.id);
      expect(opticalLayout!.single.inTray, isTrue);
      expect(() => opticalLayout!.clear(), throwsUnsupportedError);
      expect(signalState!.board, same(cableTestBoard));
      expect(signalState!.links, isEmpty);
      expect(signalState!.stowed, {'feed', 'lampOne', 'lampTwo'});
    },
  );

  testWidgets('a radio drag previews open grid positions and their coverage', (
    tester,
  ) async {
    final board = radioTestBoard;
    var state = SignalBoardState(board);
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Antenna Test'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (next) => setState(() => state = next),
          ),
        ),
      ),
    );
    final surface = find.byKey(const ValueKey('signal-playfield'));
    final field = find.byType(SignalPlayfield);
    final ring = find.byKey(const ValueKey('signal-placement-marks'));
    final coverage = find.byKey(const ValueKey('signal-radio-coverage'));
    const mast = 'broadcaster';
    Offset project(SignalPoint point) {
      final bounds = tester.getRect(surface);
      return bounds.topLeft +
          SignalBoardGeometry(board, bounds.size).project(point);
    }

    expect(ring, findsNothing);
    expect(coverage, findsNothing);
    await tester.tap(find.byKey(const ValueKey('signal-device-feed')));
    await tester.pumpAndSettle();
    expect(find.text('Cable reach 2 units'), findsOneWidget);

    const start = SignalPoint(1.5, 1.5);
    final gesture = await tester.startGesture(project(start));
    await gesture.moveTo(project(const SignalPoint(1.5, .5)));
    await tester.pump();
    expect(ring, findsOneWidget);
    expect(coverage, findsOneWidget);
    expect(find.text('Radio coverage 4 grid steps'), findsOneWidget);
    expect(tester.widget<SignalPlayfield>(field).selectedOutput, isNull);
    expect(state.positions[mast], start);

    const mount = SignalPoint(2.5, 1.5);
    await gesture.moveTo(project(mount));
    await tester.pump();
    expect(ring, findsOneWidget);
    expect(tester.widget<SignalPlayfield>(field).positions[mast], mount);
    expect(state.positions[mast], start);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(state.positions[mast], mount);
    expect(ring, findsNothing);
    expect(coverage, findsNothing);
  });
}
