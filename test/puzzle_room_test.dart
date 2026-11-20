import 'package:dark_port/achievements.dart';
import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/endless_boards.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/routing_challenge_boards.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_component.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/tutorial.dart' show benchPad;
import 'package:dark_port/wired_boards.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/puzzle_panel.dart';
import 'support/signal_cable.dart';

void main() {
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
              boardState: SignalBoardState(patchLeadBoard),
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
      patchLeadBoard,
      positions: {
        ...patchLeadBoard.initialPositions,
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
    await doubleTapSignalCable(tester, patchLeadBoard.initialLinks.single);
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
            level: reflectionLesson,
            layout: reflectionLesson.initial.toList(),
            brief: const PuzzleBrief(title: 'Optical practice'),
            navigation: navigation,
            onChange: (layout) => opticalLayout = layout,
          ),
        ),
        (
          'Wiring practice',
          SignalRoom(
            boardState: SignalBoardState(patchLeadBoard),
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
      expect(opticalLayout, reflectionLesson.initial);
      expect(() => opticalLayout!.clear(), throwsUnsupportedError);
      expect(signalState!.board, same(patchLeadBoard));
      expect(signalState!.links, patchLeadBoard.initialLinks);
    },
  );

  testWidgets('compact splitter specs clear the jacks when powered', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(568, 320));
    final board = testLineBoard;
    final field = find.byKey(const ValueKey('signal-playfield'));
    Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
    Finder marking(String id, String text) =>
        find.descendant(of: part(id), matching: find.text(text));

    for (final powered in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: SignalRoom(
            key: ValueKey(powered),
            boardState: SignalBoardState(
              board,
              flipped: {if (powered) 'fourWay'},
              links: [
                ...board.initialLinks,
                if (powered)
                  (from: 'beacon', to: 'fourWay', output: 0, input: 0),
              ],
            ),
            brief: const PuzzleBrief(title: 'Test Line'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final geometry = SignalBoardGeometry(board, tester.getSize(field));
      for (final (id, ratio) in [
        ('twoWay', '1/2'),
        ('threeWay', '1/3'),
        ('fourWay', '1/4'),
      ]) {
        final label = marking(id, ratio);
        expect(tester.widget<Text>(label).style!.fontFeatures, [
          const FontFeature.enable('frac'),
        ]);

        final center = tester.getCenter(part(id));
        final flipped = powered && id == 'fourWay';
        for (var port = 0; port < board.device(id)!.outputs; port++) {
          final jack =
              center +
              geometry.project(SignalBoard.outputPort(port, flipped: flipped));
          expect(
            tester
                .getRect(label)
                .overlaps(Rect.fromCircle(center: jack, radius: 2)),
            isFalse,
            reason: '$ratio overlaps output ${port + 1}',
          );
        }
      }
      expect(marking('fourWay', '75 u'), findsNothing);
    }

    await showPuzzleParts(tester);
    final reading = find.widgetWithText(DraftingPartRow, '4-WAY SPLITTER');
    expect(tester.widget<DraftingPartRow>(reading).state, '75 u');
    final idleReading = find.widgetWithText(DraftingPartRow, '3-WAY SPLITTER');
    expect(tester.widget<DraftingPartRow>(idleReading).state, '0 u');
  });

  testWidgets('quiet wired loads show zero units beneath the part', (
    tester,
  ) async {
    const board = fadingSplitBoard;
    const feed = (from: 'feed', to: 'splitter', output: 0, input: 0);
    const branch = (from: 'splitter', to: 'localLoad', output: 1, input: 0);

    Finder reading(String id, String text) => find.descendant(
      of: find.byKey(ValueKey('signal-device-$id')),
      matching: find.text(text),
    );

    for (final powered in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: SignalRoom(
            key: ValueKey(powered),
            boardState: SignalBoardState(
              board,
              links: [
                if (powered) ...[feed, branch],
              ],
            ),
            brief: const PuzzleBrief(title: 'Fading Split'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(reading('feed', '120 u'), findsOneWidget);
      expect(reading('broadcaster', '0 u'), findsOneWidget);
      expect(reading('serviceAntenna', '0 u'), findsOneWidget);
      expect(reading('localLoad', powered ? '60 u' : '0 u'), findsOneWidget);
      await showPuzzleParts(tester);
      expect(find.text(powered ? '60 / 60 u' : '0 / 60 u'), findsOneWidget);
    }
  });

  testWidgets('Night Lights previews a player-selected pair of sockets', (
    tester,
  ) async {
    final board = corridorLightsLesson.board;
    var state = SignalBoardState(board);
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Night Lights'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (next) => setState(() => state = next),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('signal-cable-preview'));
    final field = find.byKey(const ValueKey('signal-playfield'));
    final geometry = SignalBoardGeometry(board, tester.getSize(field));
    final origin = tester.getTopLeft(field);
    const link = (from: 'threeWay', to: 'light1', output: 0, input: 0);
    final ports = board.linkPorts(link, state.positions);

    expect(preview, findsNothing);
    await tester.tapAt(origin + geometry.project(ports.from));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);

    final input = origin + geometry.project(ports.to);
    await tester.tapAt(input);
    await tester.pumpAndSettle();
    expect(preview, findsOneWidget);
    expect(state.links, isEmpty);

    await tester.tapAt(input);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(state.links, [link]);
  });

  testWidgets('wiring in either tap order clears both selections', (
    tester,
  ) async {
    final board = splitRatingsBoard;
    var state = SignalBoardState(board);
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Wiring practice'),
            navigation: PuzzleNavigation(
              backLabel: 'Practice menu',
              onBack: () {},
            ),
            onChange: (next) => setState(() {
              state = next;
              edits++;
            }),
          ),
        ),
      ),
    );

    Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
    Future<void> tapPart(String id) async {
      await tester.tap(part(id));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
    }

    void expectDeselected(String id) {
      final semantics = find.ancestor(
        of: part(id),
        matching: find.byType(Semantics),
      );
      expect(
        tester.widget<Semantics>(semantics.first).properties.selected,
        isFalse,
      );
    }

    const link = (from: 'beacon', to: 'threeWay', input: 0, output: 0);
    await tapPart(link.to);
    await tapPart(link.from);
    expect(state.links, [link]);
    expect(edits, 1);
    expectDeselected(link.from);
    expectDeselected(link.to);
    expect(
      tester
          .widget<SignalPlayfield>(find.byType(SignalPlayfield))
          .selectedOutput,
      isNull,
    );
    expect(find.byIcon(Icons.link_off), findsNothing);
    final source = find.ancestor(
      of: part(link.from),
      matching: find.byType(Semantics),
    );
    expect(
      tester
          .widget<Semantics>(source.first)
          .properties
          .customSemanticsActions!
          .keys
          .map((action) => action.label),
      contains('Disconnect cable'),
    );

    await tester.tapAt(signalCablePoint(tester, link));
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.links, [link]);
    expect(edits, 1);
    await doubleTapSignalCable(tester, link);
    expect(state.links, isEmpty);
    expect(edits, 2);

    await tapPart(link.from);
    await tapPart(link.to);
    expect(state.links, [link]);
    expect(edits, 3);
    expectDeselected(link.from);
    expectDeselected(link.to);

    // Explicitly select the input of a component that has outputs too.
    final bounds = tester.getRect(
      find.byKey(const ValueKey('signal-playfield')),
    );
    final input = SignalBoard.inputPort(0);
    await tester.tapAt(
      tester.getCenter(part('twoWay')) +
          Offset(
            input.x * bounds.width / board.size,
            input.y * bounds.height / board.height,
          ),
    );
    await tester.pumpAndSettle();
    await tapPart('threeWay');
    expect(state.links.last, (
      from: 'threeWay',
      to: 'twoWay',
      input: 0,
      output: 0,
    ));
    expectDeselected('threeWay');
    expectDeselected('twoWay');
  });

  testWidgets('Two Masts marks selections and accepts taps near sockets', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(568, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final board = twoMastsRoutingBoard;
    var state = SignalBoardState(board);
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Two Masts'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (next) => setState(() => state = next),
          ),
        ),
      ),
    );

    final field = find.byKey(const ValueKey('signal-playfield'));
    SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));
    Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
    Offset socketPoint(SignalSocket socket) =>
        tester.getCenter(part(socket.id)) +
        SignalBoardGeometry(
          board,
          tester.getSize(field),
        ).socketOffset(socket, flipped: false);
    Future<void> tap(Offset point) async {
      await tester.tapAt(point);
      await tester.pumpAndSettle();
    }

    const splitterIn = (id: 'splitter', output: false, index: 0);
    const trunkOut = (id: 'splitter', output: true, index: 0);
    const localOut = (id: 'splitter', output: true, index: 1);
    const localIn = (id: 'localMast', output: false, index: 0);
    const remoteIn = (id: 'remoteMast', output: false, index: 0);
    const local = (from: 'splitter', to: 'localMast', input: 0, output: 1);
    const remote = (from: 'splitter', to: 'remoteMast', input: 0, output: 0);

    final localSocketFringe = socketPoint(localIn) - const Offset(12, 0);
    expect(
      tester.getRect(part(localIn.id)).contains(localSocketFringe),
      isFalse,
    );
    await tap(localSocketFringe);
    expect(playfield().socketMarks, {localIn: SignalSocketMark.selected});
    expect(find.text('Tap an output to connect a cable.'), findsOneWidget);
    expect(playfield().selectedOutput, isNull);

    // Use the upper branch so the side socket stays free for the trunk lead.
    await tap(socketPoint(localOut));
    expect(playfield().preview, local);
    expect(playfield().socketMarks[localOut], SignalSocketMark.confirm);
    expect(state.links, isEmpty);

    // Tap the previewed socket to commit. The marker is also a tap target
    // just above the component bounds.
    final upperFringe = socketPoint(localOut) - const Offset(0, 12);
    expect(tester.getRect(part('splitter')).contains(upperFringe), isFalse);
    await tap(upperFringe);
    expect(state.links, [local]);
    expect(playfield().socketMarks, isEmpty);

    final geometry = SignalBoardGeometry(board, tester.getSize(field));
    await tester.drag(
      part('remoteMast'),
      geometry.project(const SignalPoint(0, 1)),
    );
    await tester.pumpAndSettle();
    expect(state.positions['remoteMast'], const SignalPoint(8.74, 2.5));

    await tap(socketPoint(splitterIn));
    expect(playfield().socketMarks, {splitterIn: SignalSocketMark.selected});
    await tap(socketPoint(trunkOut));
    expect(playfield().socketMarks, {trunkOut: SignalSocketMark.selected});
    expect(find.text('Cable reach 6 units'), findsOneWidget);

    // Switching the selected end updates both the preview and the actual link.
    await tap(socketPoint(remoteIn));
    expect(playfield().preview, remote);
    expect(playfield().socketMarks[remoteIn], SignalSocketMark.confirm);
    expect(state.links, [local]);
    await tap(socketPoint(splitterIn));
    expect(playfield().preview, isNull);
    expect(playfield().socketMarks, {splitterIn: SignalSocketMark.selected});
    await tap(socketPoint(trunkOut));
    await tap(socketPoint(remoteIn));
    await tap(socketPoint(remoteIn));
    expect(state.links, [local, remote]);
    expect(state.leadType(remote), LeadType.trunk);
    expect(playfield().socketMarks, isEmpty);
  });

  testWidgets('double-tapping a part body mirrors its sockets once', (
    tester,
  ) async {
    final board = benchPadBoard;
    var state = SignalBoardState(board);
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Bench Pad'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (next) => setState(() {
              state = next;
              edits++;
            }),
          ),
        ),
      ),
    );
    final pad = find.byKey(const ValueKey('signal-device-attenuator'));
    final field = find.byType(SignalPlayfield);

    await tester.longPress(pad);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('signal-loss-10')), findsOneWidget);
    expect(state.flipped, isEmpty);
    expect(edits, 0);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();

    final bounds = tester.getRect(
      find.byKey(const ValueKey('signal-playfield')),
    );
    final geometry = SignalBoardGeometry(board, bounds.size);
    final socket =
        tester.getCenter(pad) + geometry.project(SignalBoard.outputPort(0));
    await tester.tapAt(socket);
    await tester.pump();
    expect(
      tester.widget<SignalPlayfield>(field).selectedOutput?.id,
      'attenuator',
    );
    await tester.pump(kDoubleTapMinTime);
    await tester.tapAt(socket);
    await tester.pump();
    expect(state.flipped, isEmpty);

    await tester.tap(find.byKey(const ValueKey('signal-device-feed')));
    await tester.pumpAndSettle();
    await tester.tap(pad);
    await tester.pump(kDoubleTapMinTime);
    expect(edits, 0);
    await tester.tap(pad);
    await tester.pumpAndSettle();
    expect(edits, 1);
    expect(state.links, isEmpty);
    expect(state.flipped, {'attenuator'});
    expect(state.positions, board.initialPositions);
    expect(tester.widget<SignalPlayfield>(field).selectedOutput, isNull);

    final feed = find.byKey(const ValueKey('signal-device-feed'));
    await tester.drag(feed, geometry.project(const SignalPoint(-1, 0)));
    await tester.pumpAndSettle();
    expect(edits, 1);

    await tester.tap(feed);
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(feed);
    await tester.pumpAndSettle();
    expect(edits, 2);
    expect(state.flipped, {'attenuator', 'feed'});
    expect(state.positions, board.initialPositions);

    final saved = GameSave.fromSignal(benchPad, state);
    final restored = GameSave.fromJson(saved.toJson());
    expect(restored.flipped, state.flipped);
    expect(restored.positions, board.initialPositions);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(state.flipped, {'attenuator'});
    await tester.tap(find.byTooltip('Redo'));
    await tester.pumpAndSettle();
    expect(state.flipped, {'attenuator', 'feed'});
  });

  testWidgets('Fading Signal previews weakening rings without a route line', (
    tester,
  ) async {
    final board = fadingSplitBoard;
    const mast = 'broadcaster';
    var state = SignalBoardState(
      board,
      links: const [
        (from: 'feed', to: 'splitter', input: 0, output: 0),
        (from: 'splitter', to: mast, input: 0, output: 1),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SignalRoom(
            boardState: state,
            brief: const PuzzleBrief(title: 'Fading Signal'),
            navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
            onChange: (next) => setState(() => state = next),
          ),
        ),
      ),
    );

    final field = find.byType(SignalPlayfield);
    final coverage = find.byKey(const ValueKey('signal-radio-coverage'));
    const hop = (
      from: mast,
      to: 'serviceAntenna',
      input: 0,
      output: SignalBoard.radioOutput,
    );
    final bounds = tester.getRect(
      find.byKey(const ValueKey('signal-playfield')),
    );
    final geometry = SignalBoardGeometry(board, bounds.size);
    final start = state.positions[mast]!;
    const closer = SignalPoint(5.5, 3.5);
    final closerCenter = geometry.project(closer);
    expect(tester.widget<SignalPlayfield>(field).deliveries[hop]?.strength, 35);
    expect(coverage, findsNothing);

    final drag = await tester.startGesture(
      bounds.topLeft + geometry.project(start),
    );
    await drag.moveTo(bounds.topLeft + closerCenter);
    await tester.pump();
    expect(tester.widget<SignalPlayfield>(field).deliveries[hop]?.strength, 40);
    expect(state.positions[mast], start);
    final canvas = TestRecordingCanvas();
    tester.widget<CustomPaint>(coverage).painter!.paint(canvas, bounds.size);
    final calls = canvas.invocations.map((record) => record.invocation);
    expect(calls.where((call) => call.memberName == #drawLine), isEmpty);
    final rings = calls
        .where((call) => call.memberName == #drawCircle)
        .toList();
    expect(rings, hasLength(6));
    expect(geometry.tile.width, closeTo(geometry.tile.height, 1e-6));
    var lastOpacity = 1.0;
    for (final (index, ring) in rings.indexed) {
      final [center as Offset, radius as double, stroke as Paint] =
          ring.positionalArguments;
      expect((center - closerCenter).distance, lessThan(1e-6));
      expect(radius, closeTo(geometry.tile.width * (index + 1), 1e-6));
      expect(stroke.color.a, lessThan(lastOpacity));
      lastOpacity = stroke.color.a;
    }

    await drag.up();
    await tester.pumpAndSettle();
    expect(state.positions[mast], closer);
    expect(state.deliveries[hop]?.strength, 40);
    expect(coverage, findsNothing);
  });

  testWidgets('a radio drag previews open grid positions and their coverage', (
    tester,
  ) async {
    final board = antennaTestBoard;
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
