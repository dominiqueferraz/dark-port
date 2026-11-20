import 'dart:math' as math;

import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/drafting_grid.dart';
import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/drafting_theme.dart';
import 'package:dark_port/game_audio.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_wiring.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:dark_port/wired_boards.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_silent_game.dart';
import 'puzzle_announcement.dart';
import 'puzzle_panel.dart';
import 'signal_cable.dart';

Future<void> playTutorial(
  WidgetTester tester, {
  required GameStore Function() makeStore,
  required Future<void> Function(String name) capture,
}) async {
  var store = makeStore();
  Future<void> tap(Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> press(String text) => tap(find.text(text));
  Future<void> pressIcon(String label) async {
    if (label == 'Hint') await showPuzzleInfo(tester);
    await tap(find.byTooltip(label));
  }

  final panelAdvance = find.byKey(const ValueKey('lesson-advance'));
  final guide = find.byKey(const ValueKey('lesson-guide'));

  Finder row(TutorialLesson lesson) =>
      find.byKey(ValueKey('lesson-${lesson.id}'));

  Future<void> open(TutorialLesson lesson) async {
    await tester.ensureVisible(row(lesson));
    await tester.pumpAndSettle();
    await tester.tap(row(lesson));
    await tester.pumpAndSettle();
  }

  Future<void> relaunch() async {
    await tester.pumpWidget(const SizedBox.shrink());
    store = makeStore();
    await pumpSilentGame(tester, store);
    await tester.pumpAndSettle();
  }

  Future<void> back() async {
    await tester.tap(find.byTooltip('Back to tutorial'));
    await tester.pumpAndSettle();
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  final screen = tester.getRect(find.byType(Scaffold));
  final insets = MediaQuery.paddingOf(tester.element(find.byType(Scaffold)));
  final viewport = find.byKey(const ValueKey('landscape-viewport'));
  expect(screen.width, greaterThan(screen.height));
  expect(find.text('Play').hitTestable(), findsOneWidget);
  expect(find.text('Tutorial').hitTestable(), findsOneWidget);

  final details = find.byKey(const ValueKey('puzzle-objective'));
  void expectFits(Finder finder, Rect bounds) {
    final rect = tester.getRect(finder);
    expect(rect.left, greaterThanOrEqualTo(bounds.left - .01));
    expect(rect.top, greaterThanOrEqualTo(bounds.top - .01));
    expect(rect.right, lessThanOrEqualTo(bounds.right + .01));
    expect(rect.bottom, lessThanOrEqualTo(bounds.bottom + .01));
  }

  final toolbarGroup = find.byKey(const ValueKey('lesson-toolbar'));
  final readings = find.byKey(const ValueKey('landscape-lesson-readings'));
  final puzzle = find.byKey(const ValueKey('landscape-lesson-details'));

  void expectPartsAlignment() {
    final viewportBounds = tester.getRect(viewport);
    expect(viewportBounds.center.dy, closeTo(screen.center.dy, .51));
    expect(
      tester.getRect(toolbarGroup).top,
      closeTo(viewportBounds.top + draftingGridMargins.top, .51),
    );
    expect(
      tester.getRect(puzzlePanelTabs).bottom,
      lessThan(tester.getRect(readings).top),
    );
    expect(
      tester.getRect(toolbarGroup).bottom,
      lessThan(tester.getRect(puzzlePanelTabs).top),
    );
  }

  void expectPuzzleAlignment() {
    final toolbarBounds = tester.getRect(toolbarGroup);
    if (panelAdvance.evaluate().isNotEmpty) {
      expect(
        find.descendant(of: toolbarGroup, matching: panelAdvance),
        findsOneWidget,
      );
      expect(
        tester.getRect(panelAdvance).right,
        closeTo(toolbarBounds.right, .01),
      );
    }
    final titleBlock = find.byType(DraftingTitleBlock);
    expect(find.ancestor(of: details, matching: titleBlock), findsOneWidget);
    expectFits(details, tester.getRect(titleBlock));
    expect(
      tester.getRect(details).bottom,
      closeTo(tester.getRect(titleBlock).bottom, .01),
    );

    final buttons = find.descendant(
      of: toolbarGroup,
      matching: find.byType(IconButton),
    );
    expect(buttons, findsNWidgets(panelAdvance.evaluate().isEmpty ? 6 : 7));
    expect(
      find.descendant(of: toolbarGroup, matching: find.byTooltip('Settings')),
      findsOneWidget,
    );
    for (var i = 0; i < buttons.evaluate().length; i++) {
      final button = buttons.at(i);
      final bounds = tester.getRect(button);
      final glyph = find.descendant(of: button, matching: find.byType(Icon));
      expect(bounds.height, closeTo(consoleButtonSize.height, .01));
      expect(bounds.width, greaterThanOrEqualTo(32));
      expect(bounds.center.dy, closeTo(toolbarBounds.center.dy, .01));
      expect(tester.getSize(glyph), const Size.square(20));
      final glyphCenter = tester.getRect(glyph).center;
      expect(glyphCenter.dx, closeTo(bounds.center.dx, .01));
      expect(glyphCenter.dy, closeTo(bounds.center.dy, .01));
    }
  }

  Future<void> capturePhase(TutorialLesson lesson) async {
    expect(guide, findsOneWidget);
    final bounds = tester.getRect(guide);
    final frame = find.ancestor(
      of: guide,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is DraftingSheetFrame,
      ),
    );
    expectFits(
      guide,
      tester.getRect(frame).deflate(DraftingSheetFrame.frameEdge + 7),
    );
    final boardBounds = tester.getRect(viewport);
    final puzzleBounds = tester.getRect(puzzle);
    expect(bounds.overlaps(boardBounds), isTrue);
    expect(bounds.overlaps(puzzleBounds), isTrue);
    expect(bounds.right, lessThan(puzzleBounds.right));
    final goal = find.descendant(of: guide, matching: find.text(lesson.goal));
    final title = find.descendant(of: guide, matching: find.text(lesson.title));
    expect(goal.hitTestable(at: const Alignment(0, -.85)), findsOneWidget);
    final goalSize = tester.widget<Text>(goal).style!.fontSize!;
    expect(goalSize, greaterThan(tester.widget<Text>(title).style!.fontSize!));
    final dividers = find.descendant(of: guide, matching: find.byType(Divider));
    expect(dividers, findsNWidgets(lesson.notes.length));
    final goalRule = tester.getRect(dividers.first);
    expect(goalRule.left, closeTo(bounds.left, .01));
    expect(goalRule.right, closeTo(bounds.right, .01));
    final goalBounds = tester.getRect(goal);
    final ruleThickness = tester.widget<Divider>(dividers.first).thickness!;
    expect(
      goalBounds.top - tester.getRect(title).bottom,
      closeTo(goalRule.center.dy - ruleThickness / 2 - goalBounds.bottom, .01),
    );
    for (var index = 1; index < lesson.notes.length; index++) {
      expect(
        tester.getSize(dividers.at(index)).width,
        lessThan(bounds.width / 4),
      );
    }
    for (final note in lesson.notes) {
      final phrase = find.descendant(of: guide, matching: find.text(note));
      expect(phrase, findsOneWidget);
      expect(
        goalSize,
        greaterThan(tester.widget<Text>(phrase).style!.fontSize!),
      );
      await tester.ensureVisible(phrase);
      expect(phrase.hitTestable(at: const Alignment(0, .85)), findsOneWidget);
    }
    expect(puzzleAnnouncement, findsNothing);
    expect((await store.load())!.opened, contains(lesson.id));
    await press('Start lesson');
    expect(find.byType(GameAudio), findsNothing);
    expect(guide, findsNothing);
    expect(tester.getRect(viewport), boardBounds);
    expect(tester.getRect(puzzle), puzzleBounds);
    final board = find.byKey(
      ValueKey(lesson is OpticalLesson ? 'optical-deck' : 'signal-playfield'),
    );
    expect(
      tester.widget<PuzzleConsole>(find.byType(PuzzleConsole)).brief.title,
      lesson.title,
    );
    expectPuzzleAlignment();
    final pane = tester.getRect(puzzle);
    final window = tester.getRect(viewport);
    final columnsWidth = window.width + pane.width;
    expect(pane.width, closeTo(math.max(columnsWidth * .3, 232), .5));
    final verticalMargin =
        math.max(insets.top, insets.bottom) +
        7 +
        DraftingSheetFrame.contentPadding.top;
    expect(window.top, closeTo(screen.top + verticalMargin, .51));
    expect(window.bottom, closeTo(screen.bottom - verticalMargin, .51));
    expectFits(board, window);
    final grid = lesson is OpticalLesson
        ? tester
              .widget<OpticalDeck>(find.byType(OpticalDeck))
              .geometry
              .floorRect
              .shift(tester.getTopLeft(board))
        : tester.getRect(board);
    final expectedGrid = draftingGridMargins.deflateRect(window);
    expect(grid.topLeft, within(distance: .51, from: expectedGrid.topLeft));
    if (lesson is WiredLesson &&
        lesson.board.devices.any((device) => device.radioRange > 0)) {
      final step = math.min(
        expectedGrid.width / lesson.board.size,
        expectedGrid.height / lesson.board.height,
      );
      expect(grid.width, closeTo(lesson.board.size * step, .51));
      expect(grid.height, closeTo(lesson.board.height * step, .51));
    } else {
      expect(
        grid.bottomRight,
        within(distance: .51, from: expectedGrid.bottomRight),
      );
    }
    expect(tester.getRect(board).right, lessThan(pane.left));
    expectFits(find.byTooltip('Reset room'), screen);
    expectFits(find.text(lesson.objective), tester.getRect(details));
    expectFits(find.byTooltip('Hint'), screen);
    expect(find.text(lesson.goal), findsOneWidget);
    await capture(lesson.id);
    await showPuzzleParts(tester);
    expectPartsAlignment();
    expectFits(find.byType(DraftingPartRow).first, tester.getRect(readings));
  }

  Future<void> advance(TutorialLesson lesson, {String label = 'Next'}) async {
    final console = find.byType(PuzzleConsole);
    await dismissPuzzleAnnouncement(tester);
    expect(tester.widget<PuzzleConsole>(console).brief.title, lesson.title);
    expect(tester.widget<IconButton>(panelAdvance).tooltip, label);
    expect(tester.widget<IconButton>(panelAdvance).onPressed, isNotNull);
    expectFits(panelAdvance, screen);
    await tap(panelAdvance);
  }

  await capture('qa-title');
  await press('Tutorial');
  expect(find.text('TUTORIAL'), findsOneWidget);
  await capture('qa-tutorial-start');
  await open(firstReflection);
  await capturePhase(firstReflection);
  expect((await store.load())!.boards, isEmpty);
  await relaunch();
  await press('Tutorial');
  await open(firstReflection);
  expect(guide, findsNothing);
  await pressIcon('Hint');
  expect(find.text(firstReflection.goal).hitTestable(), findsOneWidget);
  await pressIcon('Close hint');
  await pressIcon('Parts guide');
  expect(find.text('Mirror'), findsOneWidget);
  expect(find.text('Beam splitter'), findsNothing);
  expect(find.text('Wired'), findsNothing);
  await press('Controls');
  expect(find.text('Placement'), findsOneWidget);
  expect(find.text('Rotation'), findsOneWidget);
  expect(find.text('Wiring'), findsNothing);
  await press('Close');

  final deck = find.byKey(const ValueKey('optical-deck'));
  OpticalDeck board() => tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  Offset at(FloorPoint p) =>
      tester.getTopLeft(deck) + board().geometry.project(p);
  Optic optic(String id) => board().layout.singleWhere((o) => o.id == id);
  Future<void> move(String id, FloorPoint to) async {
    final from = at(optic(id).position);
    await tester.dragFrom(from, at(to) - from);
    await tester.pump();
  }

  Future<void> rotate(String id) async {
    await tester.tapAt(at(optic(id).position));
    await tester.pump();
  }

  await move('M1', const FloorPoint(1.05, -.27));
  await rotate('M1');
  await tester.pumpAndSettle();
  await capture('qa-reflection-solved');
  await advance(firstReflection);
  await capturePhase(dividedBeam);

  await move('S1', const FloorPoint(-3.15, -.27));
  await tester.pumpAndSettle();
  await advance(dividedBeam);
  await capturePhase(opticalInterlock);
  expect(board().trace.lit, {0});
  expect(puzzleAnnouncement, findsNothing);
  const alarmLine = FloorPoint(-3.15, .78);
  await move('M2', alarmLine);
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  await showPuzzleInfo(tester);
  expect(puzzleFailureWithMessage('Alarm line interrupted.'), findsOneWidget);
  expect(puzzleAnnouncement, findsNothing);
  expect((await store.load())!.boards[opticalInterlock.id]!.solved, isFalse);
  await relaunch();
  await press('Tutorial');
  await open(opticalInterlock);
  expect(guide, findsNothing);
  expect(puzzleAnnouncement, findsNothing);
  expect(
    puzzleFailureWithMessage(
      'Alarm line interrupted. Reset the room to try again.',
    ),
    findsOneWidget,
  );
  await tester.tap(find.byTooltip('Reset room'));
  await tester.pumpAndSettle();
  expect(board().trace.lit, {0});
  await move('S2', alarmLine);
  await rotate('S2');
  await move('S1', const FloorPoint(-1.05, .78));
  await move('M2', const FloorPoint(3.15, .78));
  await rotate('M2');
  expect(board().trace.lit, {0, 1, 2});
  expect(board().opened, isTrue);
  await tester.pumpAndSettle();
  await capture('qa-interlock-solved');
  await advance(opticalInterlock);
  await capturePhase(patchLead);
  WiredLesson active = patchLead;
  Future<GameSave> currentSave() async =>
      (await store.load())!.boards[active.id] ?? GameSave(active);

  Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));

  Future<void> tapPart(String id) async {
    final target = part(id);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
  }

  final signalBoard = find.byKey(const ValueKey('signal-playfield'));
  Offset boardOffset(double x, double y) {
    final size = tester.getSize(signalBoard);
    return Offset(
      x * size.width / active.board.size,
      y * size.height / active.board.height,
    );
  }

  Offset boardPoint(double x, double y) =>
      tester.getTopLeft(signalBoard) + boardOffset(x, y);

  Future<void> tapPort(
    String id, {
    required bool output,
    int input = 0,
    int port = 0,
  }) async {
    await tester.ensureVisible(part(id));
    await tester.pumpAndSettle();
    final flipped = (await currentSave()).flipped.contains(id);
    final offset = output
        ? SignalBoard.outputPort(port, flipped: flipped)
        : SignalBoard.inputPort(input, flipped: flipped);
    await tester.tapAt(
      tester.getCenter(part(id)) + boardOffset(offset.x, offset.y),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dragPart(String id, double x, double y) async {
    await tester.ensureVisible(signalBoard);
    await tester.pumpAndSettle();
    final from = tester.getCenter(part(id));
    await tester.dragFrom(from, boardPoint(x, y) - from);
    await tester.pumpAndSettle();
  }

  Future<void> holdPart(String id) async {
    await tester.ensureVisible(part(id));
    await tester.pumpAndSettle();
    await tester.longPress(part(id));
    await tester.pumpAndSettle();
  }

  Future<void> flip(String id) async {
    await tester.ensureVisible(part(id));
    await tester.pumpAndSettle();
    await tester.tap(part(id));
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(part(id));
    await tester.pumpAndSettle();
  }

  Finder lossOption(int loss) => find.byKey(ValueKey('signal-loss-$loss'));

  Future<void> chooseLoss(String id, int loss) async {
    await holdPart(id);
    await tap(lossOption(loss));
  }

  void expectGoal(String id, String reading, String status) {
    final indicator = find.byKey(ValueKey('signal-goal-$id'));
    expect(
      find.descendant(of: indicator, matching: find.byTooltip(status)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: indicator,
        matching: find.textContaining(
          RegExp(
            '^${RegExp.escape(reading.replaceAll('/', ' / '))}'
            r' (?:u|units)$',
          ),
        ),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<Semantics>(indicator).properties.label,
      contains(status),
    );
  }

  Future<void> setLoss(String id, int loss, String total) async {
    await chooseLoss(id, loss);
    final saved = await currentSave();
    expect(saved.losses[id], loss);
    expect(saved.alarmFailed, isFalse);
    expectGoal('alarmBlocker', '$total/25–35', 'Holding on Pilot and Beacon');
  }

  Future<void> pressHistory(String action) async {
    final button = find.byKey(ValueKey('signal-${action.toLowerCase()}'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> wire(
    String from,
    String to, {
    int port = 0,
    int input = 0,
  }) async {
    await tapPort(from, output: true, port: port);
    await tapPort(to, output: false, input: input);
  }

  Set<SignalLink> beyondReach() =>
      tester.widget<SignalPlayfield>(find.byType(SignalPlayfield)).beyondReach;

  final lamps = {
    for (final row in tester.widgetList<DraftingPartRow>(
      find.byType(DraftingPartRow),
    ))
      if (row.name.startsWith('LAMP ')) row.name: row.reference,
  };
  expect(lamps, {'LAMP A': 'A', 'LAMP B': 'B'});
  expect(patchLeadBoard.partLabel('lampOne'), 'A');
  expect(patchLeadBoard.partLabel('lampTwo'), 'B');
  expect(patchLeadBoard.partLabel('feed'), 'C');

  expect(beyondReach(), contains(patchLeadBoard.initialLinks.single));
  expect(find.text('Dashed cables are out of reach.'), findsNothing);
  await tapPart('lampOne');
  expect(find.textContaining('Output reaches 3'), findsOneWidget);
  expect(find.text('← Feed'), findsNothing);
  await dragPart('feed', 3.5, 2.5);
  expect(beyondReach(), isEmpty);
  await doubleTapSignalCable(tester, patchLeadBoard.initialLinks.single);
  await wire('feed', 'lampTwo');
  expect(find.byKey(const ValueKey('signal-cable-preview')), findsOneWidget);
  expect(
    find.textContaining('Tap the input again to install.'),
    findsOneWidget,
  );
  expect((await currentSave()).solved, isFalse);
  await tapPort('lampTwo', output: false);
  expect(find.byKey(const ValueKey('signal-cable-preview')), findsNothing);
  expect((await currentSave()).solved, isTrue);
  await tester.pumpAndSettle();
  await capture('qa-patch-lead');
  await advance(patchLead);
  active = splitRatings;
  await capturePhase(splitRatings);

  await wire('beacon', 'threeWay');
  await wire('threeWay', 'loadA', port: 1);
  expectGoal('loadA', '100/90–110', 'Online');
  await wire('threeWay', 'twoWay');
  await wire('twoWay', 'loadB');
  expectGoal('loadB', '50/45–60', 'Online');
  expect((await currentSave()).solved, isTrue);
  await dismissPuzzleAnnouncement(tester);
  await back();
  await capture('qa-tutorial-branch');
  expect(row(splitRatings).hitTestable(), findsOneWidget);
  expect(row(benchPad).hitTestable(), findsOneWidget);
  expect(tester.widget<InkWell>(row(benchPad)).onTap, isNotNull);
  expect(
    tester.getCenter(row(fanOut)).dy,
    greaterThan(tester.getCenter(row(splitRatings)).dy),
  );
  expect(
    tester.getCenter(row(fanOut)).dx,
    greaterThan(tester.getCenter(row(splitRatings)).dx),
  );
  expect(
    tester.getCenter(row(fanOut)).dx,
    lessThan(tester.getCenter(row(benchPad)).dx),
  );
  expect((await store.load())!.isComplete(fanOut), isFalse);

  await open(fanOut);
  active = fanOut;
  await capturePhase(fanOut);
  await wire('beacon', 'fourWay');
  await wire('fourWay', 'east');
  expectGoal('east', '75/75', 'Online');
  await wire('fourWay', 'north', port: 1);
  await wire('fourWay', 'south', port: 2);
  await wire('fourWay', 'west', port: 3);
  expect((await currentSave()).solved, isTrue);
  expectGoal('east', '75/75', 'Online');
  await dismissPuzzleAnnouncement(tester);
  await back();

  await open(benchPad);
  active = benchPad;
  await capturePhase(benchPad);
  await dragPart('attenuator', 2.5, 2.5);
  await wire('attenuator', 'meter');
  expect(find.textContaining('Output reaches 2'), findsOneWidget);
  expect((await currentSave()).links, isEmpty);
  await flip('attenuator');
  await wire('feed', 'attenuator');
  expect(
    find.descendant(of: part('attenuator'), matching: find.text('−10 u')),
    findsOneWidget,
  );
  await tapPart('attenuator');
  await tapPart('attenuator');
  expect(find.textContaining('Loss 10 u · Output 30 u'), findsNothing);
  expect(lossOption(10), findsNothing);
  await chooseLoss('attenuator', 20);
  expect((await currentSave()).losses['attenuator'], 20);
  await wire('attenuator', 'meter');
  final weak = await currentSave();
  expect(weak.positions['attenuator'], const SignalPoint(2.5, 2.5));
  expect(
    weak.links,
    contains((from: 'attenuator', to: 'meter', input: 0, output: 0)),
  );
  expectGoal('meter', '20/30', 'Too weak');
  expect((await currentSave()).solved, isFalse);
  await chooseLoss('attenuator', 10);
  expectGoal('meter', '30/30', 'Online');
  expect((await currentSave()).solved, isTrue);
  await tester.pumpAndSettle();
  await advance(benchPad);
  active = keepalive;
  await capturePhase(keepalive);

  await wire('attenuator', 'alarmBlocker', input: 1);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  final beforeBypass = await currentSave();
  await holdPart('attenuator');
  for (final loss in signalLossSteps) {
    expect(tester.widget<PopupMenuItem<int>>(lossOption(loss)).enabled, isTrue);
  }
  expect(
    find.descendant(of: lossOption(10), matching: find.byIcon(Icons.check)),
    findsOneWidget,
  );
  await tap(lossOption(0));
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  final overloaded = await currentSave();
  expect(overloaded.losses, {...beforeBypass.losses, 'attenuator': 0});
  expect(keepaliveBoard.alarmPower(overloaded.deliveries)!.strength, 45);
  expect(overloaded.alarmFailed, isTrue);
  await pressHistory('Undo');
  expect((await currentSave()).losses, beforeBypass.losses);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await wire('secondAttenuator', 'alarmBlocker', input: 1);
  expect(
    find.textContaining('This bypass would take the alarm blocker'),
    findsOneWidget,
  );
  expect((await currentSave()).links, beforeBypass.links);
  expect((await currentSave()).alarmFailed, isFalse);
  await setLoss('pilot', 10, '25');
  await chooseLoss('secondAttenuator', 20);
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  final underpowered = await currentSave();
  expect(underpowered.losses, {'pilot': 10, 'secondAttenuator': 20});
  expect(keepaliveBoard.alarmPower(underpowered.deliveries)!.strength, 20);
  expect(underpowered.alarmFailed, isTrue);
  await pressHistory('Undo');
  expect((await currentSave()).losses, {'pilot': 10});
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Pilot and Beacon');
  await wire('secondAttenuator', 'alarmBlocker', input: 1);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await pressHistory('Undo');
  expect((await currentSave()).links, beforeBypass.links);
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Pilot and Beacon');
  await pressHistory('Redo');
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await setLoss('pilot', 20, '25');
  await wire('beacon', 'alarmBlocker', input: 1);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await doubleTapSignalCable(tester, testLineBoard.initialLinks.single);
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Beacon');
  await wire('aux', 'service');
  expectGoal('service', '30/30', 'Needs Pilot');
  await wire('pilot', 'service');
  await chooseLoss('pilot', 0);
  expect((await currentSave()).solved, isTrue);
  await tester.pumpAndSettle();
  await capture('qa-keepalive');
  await advance(keepalive);
  active = testLine;
  await capturePhase(testLine);

  final hud = find.byKey(const ValueKey('signal-goals'));
  final boardBounds = tester.getRect(signalBoard);
  expect(boardBounds.bottom, lessThan(screen.bottom));
  expect(boardBounds.top, greaterThanOrEqualTo(screen.top));
  expect(tester.getRect(hud).left, greaterThan(boardBounds.right));
  final beaconCenter = tester.getCenter(part('beacon')).dy;
  expect(
    find.descendant(of: signalBoard, matching: find.text('Beacon')),
    findsNothing,
  );
  final beaconReading = find.descendant(
    of: signalBoard,
    matching: find.text('300 u'),
  );
  expect(tester.getTopLeft(beaconReading).dy, greaterThan(beaconCenter));

  expectGoal('terminal', '0/45–60', 'No signal');
  expectGoal('recorder', '0/90–110', 'No signal');
  expectGoal('service', '0/30', 'No signal');
  final marks = find.byKey(const ValueKey('signal-placement-marks'));
  expect(marks, findsNothing);
  expectGoal('alarmBlocker', '30/25–35', 'Holding on Pilot');
  expect(find.text('Send signal'), findsNothing);

  final blockerDrag = await tester.startGesture(
    tester.getCenter(part('alarmBlocker')),
  );
  await blockerDrag.moveTo(boardPoint(5.5, 6.5));
  await tester.pump();
  expect(
    find.text('This placement would interrupt the alarm blocker.'),
    findsOneWidget,
  );
  expect((await currentSave()).alarmFailed, isFalse);
  await blockerDrag.cancel();
  await tester.pumpAndSettle();

  await dragPart('alarmBlocker', 5.5, 6.5);
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  await showPuzzleInfo(tester);
  final failureNotice = find.byKey(const ValueKey('puzzle-failure-notice'));
  expect(
    puzzleFailureWithMessage(
      'The alarm blocker’s signal no longer meets its target. Undo or reset the room.',
    ),
    findsOneWidget,
  );
  expect(find.ancestor(of: failureNotice, matching: viewport), findsNothing);
  await showPuzzleParts(tester);
  expect((await currentSave()).alarmFailed, isTrue);
  await dragPart('alarmBlocker', 2.5, 5.5);
  expect((await currentSave()).alarmFailed, isTrue);
  await pressHistory('Undo');
  expectGoal('alarmBlocker', '30/25–35', 'Holding on Pilot');
  expect((await currentSave()).alarmFailed, isFalse);
  expect(failureNotice, findsNothing);
  expect(puzzleResultStamp, findsNothing);

  await pressHistory('Redo');
  expect((await currentSave()).alarmFailed, isTrue);
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  await pressHistory('Undo');
  expect((await currentSave()).alarmFailed, isFalse);

  await doubleTapSignalCable(tester, testLineBoard.initialLinks.single);
  expect(
    find.text('Disconnecting this feed would interrupt the alarm blocker.'),
    findsOneWidget,
  );
  expect((await currentSave()).links, testLineBoard.initialLinks);

  await tapPart('beacon');
  await tapPort('alarmBlocker', output: false);
  expect(
    find.text('That alarm input is wired. Use the other input.'),
    findsOneWidget,
  );
  await tapPort('alarmBlocker', output: false, input: 1);
  final redo = find.byKey(const ValueKey('signal-redo'));
  expectGoal('alarmBlocker', '330/25–35', 'Too strong');
  expect((await currentSave()).alarmFailed, isTrue);
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  expect(tester.widget<IconButton>(redo).onPressed, isNull);
  await pressHistory('Undo');
  expect((await currentSave()).alarmFailed, isFalse);

  await tapPart('beacon');
  await tapPart('fourWay');
  await tapPart('fourWay');
  await tapPart('terminal');
  expectGoal('terminal', '75/45–60', 'Too strong');
  await doubleTapSignalCable(tester, (
    from: 'beacon',
    to: 'fourWay',
    input: 0,
    output: 0,
  ));

  await tapPart('threeWay');
  await tapPart('fourWay');
  expect(
    find.text('Needs 5.26 length units. Output reaches 4.'),
    findsOneWidget,
  );

  final initialBeacon = (await currentSave()).positions['beacon'];
  await dragPart('beacon', 2.5, 2.5);
  expect((await currentSave()).positions['beacon'], initialBeacon);
  await dragPart('fourWay', .5, 6.5);
  expect(beyondReach(), isNotEmpty);
  await dragPart('fourWay', 2.5, 4.5);
  await dragPart('attenuator', 2.5, 6.5);

  await tapPart('beacon');
  await tapPart('threeWay');
  await tapPart('threeWay');
  await tapPart('twoWay');
  await tapPart('twoWay');
  await tapPart('terminal');
  await tapPort('threeWay', output: true, port: 1);
  await tapPort('recorder', output: false);

  expectGoal('terminal', '50/45–60', 'Online');
  expectGoal('recorder', '100/90–110', 'Online');
  expect((await currentSave()).solved, isFalse);
  expectGoal('alarmBlocker', '30/25–35', 'Holding on Pilot');
  await tapPort('threeWay', output: true, port: 2);
  await tapPort('fourWay', output: false);
  expect((await currentSave()).alarmFailed, isFalse);

  final padPosition = (await currentSave()).positions['attenuator'];
  await flip('attenuator');
  expect((await currentSave()).flipped, {'attenuator'});
  expect((await currentSave()).positions['attenuator'], padPosition);
  await pressHistory('Undo');
  expect((await currentSave()).flipped, isEmpty);
  await pressHistory('Redo');
  expect((await currentSave()).flipped, {'attenuator'});
  await flip('secondAttenuator');

  await wire('fourWay', 'secondAttenuator', port: 2);
  await wire('secondAttenuator', 'attenuator');
  await wire('attenuator', 'alarmBlocker', input: 1);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  expect((await currentSave()).alarmFailed, isFalse);

  await setLoss('pilot', 10, '25');
  await setLoss('attenuator', 0, '35');
  await holdPart('pilot');
  for (final loss in signalLossSteps) {
    expect(tester.widget<PopupMenuItem<int>>(lossOption(loss)).enabled, isTrue);
  }
  expect(find.text('30 u output'), findsOneWidget);
  expect(find.text('20 u output'), findsOneWidget);
  expect(find.text('10 u output'), findsOneWidget);
  expectPartsAlignment();
  expect(find.text('Alarm 15 u'), findsNothing);
  await capture('qa-alarm-controls');
  await tap(lossOption(0));
  await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
  final pilotOverload = await currentSave();
  expect(pilotOverload.losses, {'pilot': 0, 'attenuator': 0});
  expect(testLineBoard.alarmPower(pilotOverload.deliveries)!.strength, 45);
  expect(pilotOverload.alarmFailed, isTrue);
  await pressHistory('Undo');
  expect((await currentSave()).losses, {'pilot': 10, 'attenuator': 0});
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await pressHistory('Undo');
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Pilot and Beacon');
  await wire('secondAttenuator', 'alarmBlocker', input: 1);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  await setLoss('pilot', 20, '25');
  await tapPort('alarmBlocker', output: false, input: 1);
  await tapPort('fourWay', output: true, port: 2);
  expectGoal('alarmBlocker', '35/25–35', 'Holding on Pilot and Beacon');
  expect((await currentSave()).solved, isFalse);
  expect(find.byType(Slider), findsNothing);

  await doubleTapSignalCable(tester, testLineBoard.initialLinks.single);
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Beacon');

  await tapPort('pilot', output: true);
  await tapPort('service', output: false);
  expectGoal('service', '10/30', 'Too weak');
  expect(puzzleAnnouncement, findsNothing);
  await chooseLoss('pilot', 0);
  await dismissPuzzleAnnouncement(tester);
  expectGoal('service', '30/30', 'Online');
  expect(lossOption(0), findsNothing);
  expect(puzzleAnnouncement, findsNothing);
  await pressIcon('Parts guide');
  final puzzleParts = find.byKey(const PageStorageKey('puzzle'));
  final splitterEntry = find.descendant(
    of: puzzleParts,
    matching: find.text('4-way splitter'),
  );
  await tester.scrollUntilVisible(
    splitterEntry,
    100,
    scrollable: find.descendant(
      of: puzzleParts,
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  expect(splitterEntry.hitTestable(), findsOneWidget);
  await press('Close');
  await showPuzzleParts(tester);

  final solved = await currentSave();
  expectGoal('alarmBlocker', '25/25–35', 'Holding on Beacon');
  expect(solved.losses, {'pilot': 0});
  expect(solved.flipped, {'attenuator', 'secondAttenuator'});
  expect(solved.links.where((link) => link.to == 'alarmBlocker'), [
    (from: 'fourWay', to: 'alarmBlocker', input: 1, output: 2),
  ]);
  expect(solved.alarmFailed, isFalse);
  expect(solved.solved, isTrue);
  final wiring = tester
      .widgetList<CustomPaint>(
        find.descendant(of: signalBoard, matching: find.byType(CustomPaint)),
      )
      .map((paint) => paint.painter)
      .whereType<SignalWiring>()
      .single;
  expect(wiring.routes.expand((route) => route.overpasses), isEmpty);
  expect(solved.links.where((link) => link.from == 'pilot'), [
    (from: 'pilot', to: 'service', input: 0, output: 0),
  ]);
  await tester.ensureVisible(hud);
  await tester.pumpAndSettle();
  await capture('qa-test-line-solved');
  final tabBounds = tester.getRect(puzzlePanelTabs);
  await tester.drag(readings, const Offset(0, -240));
  await tester.pumpAndSettle();
  expectPartsAlignment();
  expect(tester.getRect(signalBoard), boardBounds);
  expect(tester.getRect(puzzlePanelTabs), tabBounds);
  await showPuzzleInfo(tester);
  expectPuzzleAlignment();
  expect(tester.widget<IconButton>(panelAdvance).onPressed, isNotNull);
  await showPuzzleParts(tester);

  await tester.ensureVisible(signalBoard);
  await tester.pumpAndSettle();
  final drag = await tester.startGesture(tester.getCenter(part('beacon')));
  await drag.moveTo(boardPoint(1.08, 1.06));
  await tester.pump();
  expect(marks, findsOneWidget);
  expect(
    (tester.getCenter(part('beacon')) - boardPoint(1, 1)).distance,
    lessThan(1),
  );
  expect((await currentSave()).positions, solved.positions);
  await drag.cancel();
  await tester.pumpAndSettle();
  expect(marks, findsNothing);
  expect((await currentSave()).positions, solved.positions);
  expectGoal('recorder', '100/90–110', 'Online');

  await dragPart('recorder', 5.5, 5.5);
  expect(beyondReach(), isNotEmpty);
  expect((await currentSave()).links, solved.links);
  expectGoal('recorder', '0/90–110', 'No signal');
  expect((await currentSave()).solved, isFalse);
  expect(puzzleAnnouncement, findsNothing);
  await pressHistory('Undo');
  expectGoal('recorder', '100/90–110', 'Online');
  expect((await currentSave()).positions, solved.positions);
  await tester.pumpAndSettle();
  await advance(testLine);
  expect(guide, findsOneWidget);
  await press('Start lesson');
  await showPuzzleParts(tester);
  await tapPart('feed');
  await tapPart('broadcaster');
  expectGoal('testAntenna', '0/≥\u00a030', 'Out of coverage');
  final antennaBoard = tutorialAntennaTest.board;
  final area = tester.getRect(signalBoard);
  final target = antennaBoard.placementNodes.last.position;
  final from = tester.getCenter(part('broadcaster'));
  await tester.dragFrom(
    from,
    area.topLeft +
        Offset(
          target.x * area.width / antennaBoard.size,
          target.y * area.height / antennaBoard.height,
        ) -
        from,
  );
  await tester.pumpAndSettle();
  await tester.pumpAndSettle();
  expect(find.text('40 / ≥ 30 u'), findsOneWidget);
  await advance(tutorialAntennaTest, label: 'Finish tutorial');
  expect(find.text('ALL SHEETS APPROVED'), findsOneWidget);
  await capture('qa-tutorial-complete');
  await relaunch();
  await press('Tutorial');
  expect(find.text('Want to run the tutorial again?'), findsOneWidget);
  await press('View lessons');
  expect(find.text('ALL SHEETS APPROVED'), findsOneWidget);
  await open(testLine);
  expect(guide, findsNothing);
  await showPuzzleParts(tester);
  expectGoal('recorder', '0/90–110', 'No signal');
  expect((await currentSave()).solved, isTrue);
  expect(puzzleAnnouncement, findsNothing);
  await dragPart('beacon', 1, 1);
  expect((await currentSave()).positions, solved.positions);

  await back();
  await pressIcon('Return to title');
  await press('Play');
  expect(find.text('ENDLESS'), findsOneWidget);
  await pressIcon('Return to title');
  await press('Tutorial');
  await press('Cancel');
  expect(find.text('DARK PORT'), findsOneWidget);
  await press('Tutorial');
  await press('Run again');
  expect(find.text('0 OF 9 APPROVED'), findsOneWidget);
  expect((await store.load())!.completed, isEmpty);
  await open(firstReflection);
  expect(guide, findsOneWidget);
}
