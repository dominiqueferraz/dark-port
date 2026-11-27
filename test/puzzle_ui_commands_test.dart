import 'package:dark_port/assembly.dart';
import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/signal_room.dart';
import 'package:dark_port/workbench_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';
import 'support/puzzle_ui.dart';
import 'support/signal_cable.dart';

const _link = (from: 'source', to: 'lamp', output: 0, input: 0);
const _source = SignalDevice(
  'source',
  'Source',
  SignalDeviceKind.transmitter,
  SignalPoint(1.5, 2.5),
  strength: 100,
  cableRange: 6,
  fixed: true,
);
const _lamp = SignalDevice(
  'lamp',
  'Lamp',
  SignalDeviceKind.receiver,
  SignalPoint(4.5, 3.5),
  minimumStrength: 100,
  fixed: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadPuzzleFonts);

  for (final look in puzzleAppearances) {
    testWidgets('connect, inspect, disconnect and edit history while zoomed, '
        '${appearanceName(look)}', (tester) async {
      usePuzzleScreen(tester, const Size(667, 375));
      await _exerciseCable(tester, look);
    });

    testWidgets('lesson, placement, rotation, guide and advancement, '
        '${appearanceName(look)}', (tester) async {
      usePuzzleScreen(tester, const Size(568, 320));
      await _exerciseLesson(tester, look);
    });
    testWidgets('Workbench wiring and history, ${appearanceName(look)}', (
      tester,
    ) async {
      usePuzzleScreen(tester, const Size(874, 402));
      await _exerciseWorkbench(tester, look);
    });
  }
}

Future<void> _exerciseCable(WidgetTester tester, SheetLookChoice look) async {
  final board = SignalBoard(
    size: 6,
    height: 6,
    goals: [_lamp],
    placementNodes: const [],
    previewCables: true,
    devices: [_source, _lamp],
  );
  var state = SignalBoardState.starting(board);
  await tester.pumpWidget(
    puzzleTestApp(
      look,
      StatefulBuilder(
        builder: (context, setState) => SignalRoom(
          boardState: state,
          brief: const PuzzleBrief(
            title: 'Patch lead',
            goal: 'Power the lamp.',
          ),
          navigation: PuzzleNavigation(backLabel: 'Back', onBack: () {}),
          onChange: (next) => setState(() => state = next),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final initialFrame = tester.getRect(boardViewport);
  final geometry = SignalBoardGeometry(board, tester.getSize(signalField));
  final initialPlane = tester.getRect(signalField);
  Offset global(Offset local) =>
      tester.renderObject<RenderBox>(signalField).localToGlobal(local);
  Offset jack(SignalDevice device, {required bool output}) => global(
    geometry.project(device.initialPosition) +
        geometry.socketOffset((
          id: device.id,
          output: output,
          index: 0,
        ), flipped: false),
  );
  SignalPlayfield playfield() => tester.widget(find.byType(SignalPlayfield));

  Future<void> command(String name) => tapPuzzle(tester, puzzleCommand(name));
  void enabled(String name, bool value) {
    expect(
      tester.widget<IconButton>(puzzleCommand(name)).onPressed,
      value ? isNotNull : isNull,
      reason: name,
    );
  }

  enabled('Undo', false);
  enabled('Redo', false);

  // The two fingers start over the instruments. The camera must claim the
  // gesture without selecting a socket or mutating the circuit.
  final focus = initialFrame.center;
  final left = await tester.startGesture(focus - const Offset(32, 0));
  final right = await tester.startGesture(focus + const Offset(32, 0));
  await left.moveBy(const Offset(-120, 0));
  await right.moveBy(const Offset(120, 0));
  await left.up();
  await right.up();
  await tester.pumpAndSettle();
  expect(
    tester.getRect(signalField).width,
    closeTo(initialPlane.width * 3, .01),
  );
  expect(
    tester.getRect(signalField).height,
    closeTo(initialPlane.height * 3, .01),
  );
  expect(playfield().selectedOutput, isNull);
  expect(state.links, isEmpty);

  // Pan until both axes clamp at the near edge, then refit before connecting.
  final openSpace = initialFrame.center + const Offset(0, 52);
  final pan = await tester.startGesture(openSpace);
  await pan.moveBy(const Offset(80, 80));
  await pan.moveBy(const Offset(900, 900));
  await pan.up();
  await tester.pumpAndSettle();
  final pannedPlane = tester.getRect(signalField);
  expect(pannedPlane.left, closeTo(initialFrame.left + 24 * 3, .01));
  expect(pannedPlane.top, closeTo(initialFrame.top + 22 * 3, .01));
  expect(state.links, isEmpty);

  await command('Fit board');
  await command('Zoom in');

  final source = jack(_source, output: true);
  final lamp = jack(_lamp, output: false);
  final zoomedPlane = tester.getRect(signalField);
  expect(initialFrame.contains(source) && initialFrame.contains(lamp), isTrue);
  await tester.tapAt(source);
  await tester.pumpAndSettle();
  expect(playfield().selectedOutput, (id: 'source', port: 0));
  await tester.tapAt(lamp);
  await tester.pumpAndSettle();
  expect(playfield().preview, _link);
  expect(state.links, isEmpty);
  await tester.tapAt(lamp);
  await tester.pumpAndSettle();

  void expectConnection(bool connected) {
    expect(state.links, connected ? [_link] : isEmpty);
    expect(state.deliveries[_link]?.strength, connected ? 100 : isNull);
    expect(state.solved, connected);
    expect(
      find.byKey(const ValueKey(_link)),
      connected ? findsOneWidget : findsNothing,
    );
  }

  expectConnection(true);
  await selectPuzzleTab(tester, 'State');
  final reading = find.byKey(const ValueKey('signal-goal-lamp'));
  expect(reading, findsOneWidget);
  expect(
    find.descendant(of: reading, matching: find.textContaining('100')),
    findsWidgets,
  );
  expectPuzzleRect(tester.getRect(signalField), zoomedPlane, 'State kept zoom');

  await doubleTapSignalCable(tester, _link);

  expectConnection(false);
  await command('Undo');
  expectConnection(true);
  await command('Redo');
  expectConnection(false);
  await command('Undo');
  expectConnection(true);
  await command('Reset room');
  expectConnection(false);
  enabled('Undo', true);
  enabled('Redo', false);
  await command('Undo');
  expectConnection(true);
  await command('Redo');
  expectConnection(false);
  expectPuzzleRect(
    tester.getRect(boardViewport),
    initialFrame,
    'editing kept frame',
  );
  expectPuzzleRect(
    tester.getRect(signalField),
    zoomedPlane,
    'editing kept zoom',
  );
  await command('Fit board');
  expectPuzzleRect(
    tester.getRect(signalField),
    initialPlane,
    'fitted playing plane',
  );
}

Future<void> _exerciseLesson(WidgetTester tester, SheetLookChoice look) async {
  final store = MemoryStore();
  await pumpSilentGame(
    tester,
    store,
    style: look.style,
    symbols: look.standardSymbols,
  );
  await tester.pumpAndSettle();

  await tapPuzzle(tester, find.text('Play'));
  await tapPuzzle(tester, find.byKey(const ValueKey('endless-group-light')));
  await tapPuzzle(tester, find.byKey(const ValueKey('endless-1.1')));
  final start = find.text('Start lesson');
  expect(start, findsOneWidget);
  expect(puzzleCommand('Zoom in').hitTestable(), findsNothing);
  await tapPuzzle(tester, start);

  OpticalDeck deck() => tester.widget(find.byType(OpticalDeck));
  final frame = PuzzleTestScreen.compact.boardFor(look.style);
  expectPuzzleRect(tester.getRect(boardViewport), frame, 'live puzzle frame');
  final next = find.byKey(const ValueKey('lesson-advance'));
  expect(tester.widget<IconButton>(next).onPressed, isNull);
  await tapPuzzle(tester, puzzleCommand('Parts guide'));
  expect(find.text('This puzzle'), findsOneWidget);
  await tapPuzzle(tester, find.text('Close'));
  await tapPuzzle(tester, find.byKey(const ValueKey('puzzle-solution-stars')));
  await tapPuzzle(tester, find.text('Show hint'));
  expect(find.text(lightFirstReflection.lesson.hints.first), findsOneWidget);
  await tapPuzzle(tester, puzzleCommand('Close hint'));
  await tapPuzzle(tester, puzzleCommand('Settings'));
  await tapPuzzle(tester, find.text('Appearance'));
  expect(find.text('STYLE'), findsOneWidget);
  await tapPuzzle(tester, puzzleCommand('Back'));
  expectPuzzleRect(tester.getRect(boardViewport), frame, 'Settings kept frame');

  final optic = deck().layout.single;
  final stock = find.byKey(ValueKey('tray-part-${optic.id}'));
  const target = FloorPoint(1.05, -2.37);
  Offset aim() => tester
      .renderObject<RenderBox>(opticalCanvas)
      .localToGlobal(deck().geometry.project(target));

  Future<void> drag({required bool cancel}) async {
    final point = tester.getCenter(stock);
    final gesture = await tester.startGesture(point);
    await gesture.moveTo(Offset.lerp(point, aim(), .5)!);
    await gesture.moveTo(aim());
    if (cancel) {
      await gesture.cancel();
    } else {
      await gesture.up();
    }
    await tester.pumpAndSettle();
  }

  await drag(cancel: true);
  expect(deck().layout.single.inTray, isTrue);
  await drag(cancel: false);
  expect(deck().layout.single.position.distanceTo(target), lessThan(1e-8));
  expect(deck().layout.single.inTray, isFalse);
  expect(deck().opened, isFalse);
  await tapPuzzle(tester, puzzleCommand('Undo'));
  expect(deck().layout.single.inTray, isTrue);
  await tapPuzzle(tester, puzzleCommand('Redo'));
  expect(deck().layout.single.inTray, isFalse);
  await tester.tapAt(aim());
  await tester.pumpAndSettle();
  expect(deck().opened, isTrue);
  await dismissPuzzleAnnouncement(tester);
  expect(tester.widget<IconButton>(next).onPressed, isNotNull);
  expectPuzzleRect(tester.getRect(boardViewport), frame, 'solving kept frame');

  await tapPuzzle(tester, next);
  expect(deck().geometry.level, isNot(firstReflectionBoard));
  expectPuzzleRect(tester.getRect(boardViewport), frame, 'Next kept frame');
  expect(puzzleCommand('Zoom in'), findsOneWidget);
  final progress = await store.load();
  expect(progress?.isEndlessComplete(lightFirstReflection), isTrue);
  await tapPuzzle(tester, puzzleCommand('Back to puzzles'));
  expect(find.byKey(const ValueKey('endless-1.2')), findsOneWidget);
}

Future<void> _exerciseWorkbench(
  WidgetTester tester,
  SheetLookChoice look,
) async {
  final design = AssemblyBlueprint.blank
      .withJacks(1, 1)
      .place(4, AssemblyModule.pad);
  await tester.pumpWidget(
    puzzleTestApp(
      look,
      WorkbenchScreen(
        blueprints: const {},
        assembly: design,
        onSaveAssembly: (_) async => true,
      ),
    ),
  );
  await tester.pumpAndSettle();

  final frame = tester.getRect(boardViewport);
  final grid = find.byKey(const ValueKey('assembly-grid'));
  final fitted = tester.getRect(grid);
  final reading = find.byKey(const ValueKey('assembly-output-0'));
  String output() => tester.widget<DraftingPartRow>(reading).state;
  Finder socket(String key) => find.byKey(ValueKey('assembly-$key'));

  expect(output(), '0 u');
  await tapPuzzle(tester, socket('out-${AssemblyBlueprint.inputs}-0'));
  await tapPuzzle(tester, socket('in-4-0'));
  expect(output(), '0 u');
  await tapPuzzle(tester, socket('out-4-0'));
  await tapPuzzle(tester, socket('in-${AssemblyBlueprint.outputs}-0'));
  expect(output(), '75 u');
  await tapPuzzle(tester, puzzleCommand('Undo'));
  expect(output(), '0 u');
  await tapPuzzle(tester, puzzleCommand('Redo'));
  expect(output(), '75 u');

  await tapPuzzle(tester, puzzleCommand('Zoom in'));
  expect(tester.getRect(grid).width, closeTo(fitted.width * 2, .01));
  expect(tester.getRect(grid).height, closeTo(fitted.height * 2, .01));
  expect(output(), '75 u');
  expectPuzzleRect(tester.getRect(boardViewport), frame, 'Workbench clip');
  await tapPuzzle(tester, puzzleCommand('Fit board'));
  expectPuzzleRect(tester.getRect(grid), fitted, 'Workbench fitted grid');
}
