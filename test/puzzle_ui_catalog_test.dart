import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/wire_group.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/optical_room.dart';
import 'package:dark_port/part_guide.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/puzzle_result.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/signal_wiring.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/workbench_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bits_fixtures.dart';
import 'support/light_fixtures.dart';
import 'support/puzzle_ui.dart';
import 'support/radio_fixtures.dart';
import 'support/wire_fixtures.dart';

final _starts = [
  for (final level in endlessLevelsByLessonId.values)
    GameSave.starting(level.lesson),
];

final _solutions = [
  for (final level in endlessLevelsByLessonId.values)
    switch (level.group) {
      EndlessGroup.light => lightWinningSave(level),
      EndlessGroup.bits => bitsWinningSave(level),
      EndlessGroup.wire => wireWinningSave(level),
      EndlessGroup.radio => radioWinningSave(level),
    },
];

final _alternateSolutions = [
  lightServiceGapSave(),
  wirePowerWin(wireNightLights, cascade: true),
  coverageGolfOneMastSolve(),
  relayMastTrunkSolve(),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadPuzzleFonts);

  for (final look in puzzleAppearances) {
    testWidgets('catalog at compact phone size, ${appearanceName(look)}', (
      tester,
    ) async {
      const screen = PuzzleTestScreen.compact;
      usePuzzleScreen(tester, screen.size);
      for (final opening in _starts) {
        await _checkPuzzle(
          tester,
          screen,
          look,
          opening,
          exerciseControls: true,
        );
      }
      for (final solution in [..._solutions, ..._alternateSolutions]) {
        expect(solution.solved, isTrue, reason: solution.lesson.id);
        await _checkPuzzle(tester, screen, look, solution);
      }
    });

    for (final screen in [PuzzleTestScreen.notched, PuzzleTestScreen.tablet]) {
      testWidgets('${screen.name} controls and zoom, ${appearanceName(look)}', (
        tester,
      ) async {
        usePuzzleScreen(tester, screen.size, padding: screen.padding);
        for (final group in EndlessGroup.values) {
          await _checkPuzzle(
            tester,
            screen,
            look,
            GameSave.starting(group.levels.first.lesson),
            exerciseControls: true,
          );
          final capstone = _solutions.firstWhere(
            (save) => save.lesson == group.levels.last.lesson,
          );
          await _checkPuzzle(
            tester,
            screen,
            look,
            capstone,
            exerciseControls: true,
          );
        }
      });
    }
  }
}

Future<void> _checkPuzzle(
  WidgetTester tester,
  PuzzleTestScreen screen,
  SheetLookChoice look,
  GameSave save, {
  bool exerciseControls = false,
}) async {
  for (final optical in [
    if (save.opticalBoard != null) true,
    if (save.signal != null || save.lesson is AssemblyLesson) false,
  ]) {
    await _checkBoard(
      tester,
      screen,
      look,
      save,
      optical: optical,
      exerciseControls: exerciseControls,
    );
  }
}

Future<void> _checkBoard(
  WidgetTester tester,
  PuzzleTestScreen screen,
  SheetLookChoice look,
  GameSave save, {
  required bool optical,
  bool exerciseControls = false,
}) async {
  final level = endlessLevelsByLessonId[save.lesson.id]!;
  final reason =
      '${level.group.sheetNumber(level)} ${level.title} '
      '${save.solved ? 'solved' : 'opening'}, ${optical ? 'optical' : 'wired'}';
  await tester.pumpWidget(
    puzzleTestApp(
      look,
      KeyedSubtree(
        key: UniqueKey(),
        child: _room(save, level, optical: optical),
      ),
      textScale: screen.textScale,
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: reason);
  if (save.lesson is AssemblyLesson) {
    final board = tester.getRect(boardViewport);
    expectInside(
      tester.getRect(find.byKey(const ValueKey('assembly-grid'))),
      board,
      reason,
    );
    return;
  }

  final canvas = optical ? opticalCanvas : signalCanvas;
  final expectedBoard = screen.boardFor(look.style);
  final toolbar = tester.getRect(puzzleToolbar);
  final tabs = tester.getRect(puzzleTabs);
  final zoom = puzzleCommand('Zoom in');
  final expectedZoom = Rect.fromLTWH(
    expectedBoard.right - 46,
    expectedBoard.top + 2,
    44,
    44,
  );
  expectPuzzleRect(
    tester.getRect(boardViewport),
    expectedBoard,
    '$reason board',
  );
  expectPuzzleRect(tester.getRect(canvas), expectedBoard, '$reason canvas');
  expectPuzzleRect(tester.getRect(zoom), expectedZoom, '$reason zoom');
  expect(toolbar.left, greaterThan(expectedBoard.right), reason: reason);
  if (look.style == SheetStyle.nightSurvey) {
    expect(tabs.bottom, lessThanOrEqualTo(toolbar.top), reason: reason);
  } else {
    expect(tabs.top, greaterThanOrEqualTo(toolbar.bottom), reason: reason);
  }
  expect(
    tester.widget<IconButton>(puzzleCommand('Next')).onPressed,
    save.solved ? isNotNull : isNull,
    reason: reason,
  );

  if (optical) {
    final hasFabrication = save.opticalBoard!.initial.any(
      (optic) => optic.fabricationSocket != null,
    );
    _checkOptics(
      tester,
      reason,
      fillsBoard: !hasFabrication || look.style.playfield != null,
    );
  } else {
    _checkWiring(tester, reason);
  }

  final tray = tester.widgetList<CustomPaint>(partsTray).isEmpty
      ? null
      : tester.getRect(partsTray);
  if (tray != null) {
    expect(tray.left, greaterThan(expectedBoard.right), reason: reason);
    final notebookInset = look.style == SheetStyle.nightSurvey ? 18 : 0;
    expect(
      tray.bottom,
      closeTo(expectedBoard.bottom - notebookInset, .01),
      reason: reason,
    );
    expect(tray.height, greaterThan(27), reason: reason);
  }

  // Check control hit tests on the small screen too. Loose parts, readings and
  // lead stock must never change the board frame or move the toolbar.
  await selectPuzzleTab(tester, 'State');
  expectPuzzleRect(
    tester.getRect(boardViewport),
    expectedBoard,
    '$reason State',
  );
  expectPuzzleRect(
    tester.getRect(canvas),
    expectedBoard,
    '$reason State canvas',
  );
  expectPuzzleRect(tester.getRect(puzzleToolbar), toolbar, '$reason toolbar');
  if (tray != null) {
    expectPuzzleRect(tester.getRect(partsTray), tray, '$reason State tray');
  }

  if (!exerciseControls) return;
  await tapPuzzle(tester, zoom);
  final zoomedCanvas = Rect.fromCenter(
    center: expectedBoard.center,
    width: expectedBoard.width * 2,
    height: expectedBoard.height * 2,
  );
  void checkZoomed() {
    expectPuzzleRect(tester.getRect(canvas), zoomedCanvas, '$reason 2× canvas');
    expectPuzzleRect(
      tester.getRect(boardViewport),
      expectedBoard,
      '$reason clip',
    );
    expectPuzzleRect(
      tester.getRect(puzzleCommand('Fit board')),
      expectedZoom,
      '$reason fit',
    );
    expectPuzzleRect(tester.getRect(puzzleToolbar), toolbar, '$reason toolbar');
    expectPuzzleRect(tester.getRect(puzzleTabs), tabs, '$reason tabs');
  }

  checkZoomed();
  if (tray != null) await _toggleTray(tester, tray, expanded: true);
  await selectPuzzleTab(tester, 'Puzzle');
  checkZoomed();
  if (tray != null) await _toggleTray(tester, tray, expanded: false);
  checkZoomed();
  await tapPuzzle(tester, puzzleCommand('Fit board'));
  expectPuzzleRect(tester.getRect(canvas), expectedBoard, '$reason refit');
}

Future<void> _toggleTray(
  WidgetTester tester,
  Rect expandedBounds, {
  required bool expanded,
}) async {
  final before = tester.getRect(partsTray);
  // The far end of the header must work, away from the label and chevron.
  await tester.tapAt(before.topRight + const Offset(-8, 13));
  await tester.pumpAndSettle();
  final collapsed = Rect.fromLTRB(
    expandedBounds.left,
    expandedBounds.bottom - 27,
    expandedBounds.right,
    expandedBounds.bottom,
  );
  expectPuzzleRect(
    tester.getRect(partsTray),
    expanded ? collapsed : expandedBounds,
    'tray toggled from far edge',
  );
}

void _checkOptics(
  WidgetTester tester,
  String reason, {
  required bool fillsBoard,
}) {
  final deck = tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  final geometry = deck.geometry;
  final bounds = Offset.zero & geometry.size;
  final gridPaper = const EdgeInsets.fromLTRB(24, 22, 1, 8).deflateRect(bounds);
  expect(geometry.fill, fillsBoard, reason: '$reason optical projection');
  expectInside(geometry.floorRect, gridPaper, '$reason grid');
  if (fillsBoard) {
    expectPuzzleRect(
      geometry.floorRect,
      gridPaper,
      '$reason optical playing area',
    );
  } else {
    expect(
      geometry.tile.width,
      closeTo(geometry.tile.height, .01),
      reason: reason,
    );
    expect(
      geometry.floorRect.center,
      within(distance: .01, from: gridPaper.center),
      reason: reason,
    );
  }
  expect(geometry.glyphSize * 2, greaterThanOrEqualTo(14), reason: reason);

  for (final optic in deck.layout.where((optic) => !optic.inTray)) {
    expectInside(
      Rect.fromCircle(
        center: geometry.project(optic.position),
        radius: geometry.glyphSize,
      ),
      bounds,
      '$reason ${optic.id}',
    );
  }
  for (final register in geometry.level.registers) {
    expectInside(geometry.registerBounds(register), bounds, '$reason register');
  }
  if (geometry.level.wordMatcher case final matcher?) {
    expectInside(
      geometry.wordMatcherBounds(matcher),
      bounds,
      '$reason matcher',
    );
  }
}

void _checkWiring(WidgetTester tester, String reason) {
  final field = tester.widget<SignalPlayfield>(find.byType(SignalPlayfield));
  final state = field.state;
  final bounds = tester.getRect(signalField);
  final geometry = SignalBoardGeometry(state.board, bounds.size);

  // This is the margin of the playable plane inside the full painted frame.
  expectPuzzleRect(
    bounds,
    const EdgeInsets.fromLTRB(
      24,
      22,
      1,
      8,
    ).deflateRect(tester.getRect(signalCanvas)),
    '$reason playing area',
  );
  final playingPlane = Offset.zero & bounds.size;
  if (state.board.devices.any((device) => device.radioRange > 0)) {
    expectInside(geometry.bounds, playingPlane, '$reason radio grid');
    expect(
      geometry.tile.width,
      closeTo(geometry.tile.height, .01),
      reason: reason,
    );
    expect(
      geometry.bounds.center,
      within(distance: .01, from: playingPlane.center),
      reason: reason,
    );
    final ratio = playingPlane.width / playingPlane.height;
    final gridRatio = state.board.size / state.board.height;
    expect(
      ratio < gridRatio ? geometry.size.width : geometry.size.height,
      closeTo(
        ratio < gridRatio ? playingPlane.width : playingPlane.height,
        .01,
      ),
      reason: '$reason radio grid fills its limiting axis',
    );
  } else {
    expectPuzzleRect(geometry.bounds, playingPlane, '$reason wired grid');
  }

  for (final device in state.board.devices) {
    final part = find.byKey(ValueKey('signal-device-${device.id}'));
    final at = field.positions[device.id];
    if (at == null) {
      expect(part, findsNothing, reason: reason);
      continue;
    }
    final body = tester.getRect(part);
    expectPuzzleRect(
      body,
      geometry.partBounds(at).shift(bounds.topLeft),
      '$reason ${device.id} placement',
    );
    expectInside(body, bounds, '$reason ${device.id}');
    expect(body.shortestSide, greaterThanOrEqualTo(12), reason: reason);
  }

  final wiring = tester
      .widgetList<CustomPaint>(
        find.descendant(of: signalField, matching: find.byType(CustomPaint)),
      )
      .map((paint) => paint.painter)
      .whereType<SignalWiring>()
      .single;
  expect(
    wiring.routes.map((route) => route.link),
    unorderedEquals(state.links),
    reason: reason,
  );
  for (final route in wiring.routes) {
    final ports = state.board.linkPorts(
      route.link,
      field.positions,
      flipped: state.flipped,
    );
    expect(
      route.points.first,
      within(distance: .01, from: geometry.project(ports.from)),
      reason: '$reason source jack ${route.link}',
    );
    expect(
      route.points.last,
      within(distance: .01, from: geometry.project(ports.to)),
      reason: '$reason destination jack ${route.link}',
    );
    expect(
      route.path.computeMetrics().single.length,
      greaterThan(0),
      reason: '$reason cable ${route.link}',
    );
  }
}

Widget _room(GameSave save, EndlessLevel level, {required bool optical}) {
  final lesson = save.lesson;
  final brief = PuzzleBrief(
    title: lesson.title,
    sheet: level.group.sheetNumber(level),
    goal: lesson.goal,
    notes: lesson.notes,
    hints: lesson.hints,
    stars: [
      (
        kind: SolutionStarKind.completion,
        condition: EndlessLevel.completionStarCondition,
        earned: save.solved,
      ),
      if (level.hasParChallenge)
        (
          kind: SolutionStarKind.par,
          condition: EndlessLevel.parStarCondition,
          earned: save.solved,
        ),
      for (final condition in level.bonusStarConditions.values)
        (
          kind: SolutionStarKind.bonusRoute,
          condition: condition,
          earned: false,
        ),
    ],
  );
  final navigation = PuzzleNavigation(
    backLabel: 'Back to puzzles',
    onBack: () {},
    onOpenSettings: () {},
    result: save.solved ? PuzzleResult.passed : null,
    advance: (label: 'Next', icon: Icons.arrow_forward, proceed: () {}),
    circuits: save.signal != null && save.opticalBoard != null
        ? (opticalSelected: optical, selectOptical: (_) {})
        : null,
  );
  if (lesson is AssemblyLesson) {
    return WorkbenchScreen(
      fixture: lesson.fixture,
      assembly: save.assembly,
      assemblyInstalled: save.assemblyInstalled,
      blueprints: const {},
      onSaveAssembly: (_) async => true,
      brief: brief,
      onBack: navigation.onBack,
      result: navigation.result,
      advance: navigation.advance,
    );
  }
  if (optical) {
    final board = save.opticalBoard!;
    return OpticalRoom(
      level: board,
      layout: save.layout,
      data: save.opticalData,
      brief: brief,
      navigation: navigation,
      otherSectionSolved: save.signal?.solved ?? true,
      openWorkbench:
          board.initial.any((optic) => optic.fabricationSocket != null)
          ? (_, {required insert}) async => null
          : null,
      onChange: (_, _, {afterTravel}) {},
    );
  }
  final state = save.signal!;
  return SignalRoom(
    boardState: state,
    brief: brief,
    navigation: navigation,
    otherSectionSolved: save.opticsSolved,
    otherSectionParts: lesson is OpticalLesson
        ? opticalGuideParts(
            lesson.board,
            wiredPickup: lesson.wiredFeeds.isNotEmpty,
          )
        : const {},
    openAssembly: state.board.fabrication == null
        ? null
        : ({required insert}) async => null,
    onChange: (_) {},
  );
}
