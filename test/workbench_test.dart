import 'dart:math' as math;

import 'package:dark_port/assembly.dart';
import 'package:dark_port/drafting_parts.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/socket_aim.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:dark_port/workbench_boards.dart';
import 'package:dark_port/workbench_part_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/endless_progress.dart';
import 'support/memory_store.dart';
import 'support/pump_silent_game.dart';
import 'support/puzzle_announcement.dart';

final _straightAndRight = SplitterBlueprint(
  SplitterPort.straight,
  SplitterPort.right45,
);
final _twin = SplitterBlueprint(SplitterPort.left45, SplitterPort.right45);
final _offset = SplitterBlueprint(SplitterPort.left45, SplitterPort.right90);
final _filtered = SplitterBlueprint(
  SplitterPort.straight,
  SplitterPort.right45,
  filteredPort: SplitterPort.right45,
);
final _designs = [
  for (final a in SplitterPort.values)
    for (final b in SplitterPort.values.skip(a.index + 1))
      for (final filter in [null, a, b])
        SplitterBlueprint(a, b, filteredPort: filter),
];

Iterable<List<Optic>> _layouts(
  OpticalLevel board,
  SplitterBlueprint? design, [
  List<Optic> placed = const [],
]) sync* {
  if (placed.length == board.initial.length) {
    yield placed;
    return;
  }
  final template = board.initial[placed.length];
  final part = template.kind == OpticKind.workbenchSplitter && design != null
      ? template.fit(design)
      : template;
  for (final mount in board.mounts[part.id]!) {
    final optic = part.at(mount.position);
    if (board.canPlace(optic, placed)) {
      yield* _layouts(board, design, [...placed, optic]);
      yield* _layouts(board, design, [...placed, optic.rotate()]);
    }
  }
}

void main() {
  test(
    'an optical fabrication socket must be filled to complete the level',
    () {
      final board = workbenchTestBoard;
      expect(board.goal, isEmpty);
      expect(traceOptics(board, [workbenchSocket]).solves(board), isFalse);
      expect(traceOptics(board, []).solves(board), isFalse);
      expect(
        traceOptics(board, [
          workbenchSocket.fit(_straightAndRight),
        ]).solves(board),
        isTrue,
      );
    },
  );

  test('an optical impulse needs a matching open sightline', () {
    final aimed = SplitterBlueprint(
      SplitterPort.straight,
      SplitterPort.right45,
      inputAim: SocketAim.right,
    );
    final rotated = SplitterBlueprint(
      SplitterPort.straight,
      SplitterPort.right45,
      inputAim: SocketAim.left,
      turns: 1,
    );
    OpticalTrace testPulse(
      SplitterBlueprint design,
      BeamDirection direction, {
      bool blocked = false,
    }) => traceOptics(
      aimedWorkbenchBench(
        workbenchTestBoard,
        direction,
        blocks: [
          if (blocked) const math.Rectangle<double>(-1.5, -1.5, .45, .45),
        ],
      ),
      [workbenchSocket.fit(design)],
    );

    expect(testPulse(aimed, BeamDirection.north).segments, hasLength(1));
    expect(
      testPulse(aimed, BeamDirection.northEast, blocked: true).segments,
      hasLength(1),
    );
    final straight = testPulse(
      aimed,
      BeamDirection.northEast,
    ).segments.skip(1).first;
    expect(straight.to.x, closeTo(straight.from.x, 1e-9));
    final east = testPulse(
      rotated,
      BeamDirection.northEast,
    ).segments.skip(1).first;
    expect(east.to.y, closeTo(east.from.y, 1e-9));
    expect(east.to.x, greaterThan(east.from.x));
    expect(SplitterBlueprint.fromJson(rotated.toJson()), rotated);
    expect(
      () => SplitterBlueprint.fromJson({
        'ports': ['straight', 'right45'],
        'inputAim': 2,
        'turns': 0,
      }),
      throwsFormatException,
    );
  });

  test(
    'six sheets require a custom splitter and have one effective route each',
    () async {
      var progress = TutorialProgress(tutorialStarted: false);
      for (final (level, expected) in [
        (EndlessLevel.diagonalLatch, _straightAndRight),
        (EndlessLevel.twinLatches, _twin),
        (EndlessLevel.offsetLatch, _offset),
        (EndlessLevel.returnFold, _offset),
        (EndlessLevel.splitTheSplit, _straightAndRight),
        (EndlessLevel.splitAndDim, _filtered),
      ]) {
        final lesson = level.lesson! as OpticalLesson;
        final board = lesson.board;
        expect(GameSave(lesson).solved, isFalse);
        final empty = traceOptics(board, board.initial);
        expect(empty.lit, isEmpty, reason: level.title);
        final incoming = empty.segments.single;
        expect(incoming.toOptic, workbenchSocket.id, reason: level.title);
        expect(incoming.blocked, isTrue, reason: level.title);
        expect(incoming.fromOptic, isNull, reason: level.title);
        final wins = [
          for (final design in [null, ..._designs])
            for (final layout in _layouts(board, design))
              if (traceOptics(board, layout).solves(board)) layout,
        ];
        // Mirroring a mirrored recipe (or the symmetric twin) gives the same ray path.
        expect(wins, hasLength(2), reason: level.title);
        for (final layout in wins) {
          final socket = layout.first;
          expect(
            socket.turned ? socket.blueprint?.mirrored : socket.blueprint,
            expected,
            reason: level.title,
          );
          expect(socket.position, const FloorPoint(0, 0));
          expect(
            traceOptics(board, layout).segments,
            unorderedEquals(traceOptics(board, wins.first).segments),
          );
        }
        final winningLayout = wins.singleWhere(
          (layout) => !layout.first.turned,
        );
        progress = progress
            .saveBlueprint(expected)
            .recordEndless(GameSave(lesson, layout: winningLayout));
        expect(progress.resultFor(level)?.stars, level.solutionIds.toSet());
      }
      final store = MemoryStore();
      await store.write(progress);
      final loaded = (await store.load())!;
      expect(loaded.blueprints, {_straightAndRight, _twin, _offset, _filtered});
      expect(loaded.endlessBoards, hasLength(6));
      for (final saved in loaded.endlessBoards.values) {
        expect(saved.solved, isTrue);
        expect(loaded.blueprints, contains(saved.layout.first.blueprint));
      }
    },
  );

  test('diagonal rays respect both the wall and the receiver approach', () {
    OpticalLevel board({bool blocked = false, bool wrongApproach = false}) =>
        OpticalLevel(
          title: 'Diagonal ray',
          laser: const FloorPoint(0, 0),
          laserFoot: const FloorPoint(0, 0),
          direction: BeamDirection.northEast,
          floor: const math.Rectangle<double>(-1, -1, 5, 3),
          receivers: [
            if (wrongApproach)
              const OpticalReceiver(
                'Wrong approach',
                FloorPoint(1, 1),
                BeamDirection.north,
              ),
            const OpticalReceiver(
              'Latch',
              FloorPoint(2, 2),
              BeamDirection.northEast,
            ),
          ],
          goal: {wrongApproach ? 1 : 0},
          initial: const [],
          blocks: [if (blocked) const math.Rectangle<double>(1, .7, .3, .6)],
        );
    final clear = traceOptics(board(), const []);
    expect(clear.lit, {0});
    expect(
      clear.segments.single.to.distanceTo(const FloorPoint(2, 2)),
      lessThan(1e-9),
    );
    final rejected = traceOptics(board(wrongApproach: true), const []);
    expect(rejected.lit, isEmpty);
    expect(rejected.segments.single.blocked, isTrue);
    expect(
      rejected.segments.single.to.distanceTo(const FloorPoint(1, 1)),
      lessThan(1e-9),
    );
    final blocked = traceOptics(board(blocked: true), const []);
    expect(blocked.lit, isEmpty);
    expect(
      blocked.segments.single.to.distanceTo(const FloorPoint(1, 1)),
      lessThan(1e-9),
    );
  });

  test('blueprints canonicalize port order and reject invalid assemblies', () {
    expect(
      SplitterBlueprint(SplitterPort.right45, SplitterPort.straight),
      _straightAndRight,
    );
    expect(
      () => SplitterBlueprint.fromJson(['straight', 'straight']),
      throwsFormatException,
    );
    expect(
      () => SplitterBlueprint.fromJson(['straight', 'right22']),
      throwsFormatException,
    );
    expect(
      SplitterBlueprint.fromJson(['straight', 'right45']),
      _straightAndRight,
    );
    expect(SplitterBlueprint.fromJson(_filtered.toJson()), _filtered);
    expect(
      () => SplitterBlueprint.fromJson(['straight', 'right45', 'right90']),
      throwsFormatException,
    );
  });

  test('legacy optical designs import as mounted and wired assemblies', () {
    for (final legacy in [
      ..._designs,
      SplitterBlueprint(
        SplitterPort.left90,
        SplitterPort.right45,
        filteredPort: SplitterPort.left90,
        inputAim: SocketAim.left,
        turns: 3,
      ),
    ]) {
      final assembly = legacy.toAssembly();
      final fitted = SplitterBlueprint.fromAssembly(assembly)!;
      expect(assembly.modules[4], AssemblyModule.opticalSplitter);
      expect(assembly.wires.every(assembly.isFiber), isTrue);
      expect(fitted.inputDirection(), legacy.inputDirection());
      expect(fitted.emit(.5).toList(), legacy.emit(.5).toList());
      expect(SplitterBlueprint.fromJson(fitted.toJson()), fitted);
      expect(fitted.mirrored.mirrored, fitted);
    }
  });

  test(
    'optical fixtures read the connected assembly at actual input power',
    () {
      final original = _straightAndRight.toAssembly();
      const secondOutput = (cell: AssemblyBlueprint.outputs, port: 1);
      final disconnected = original.disconnect(secondOutput);
      expect(SplitterBlueprint.fromAssembly(disconnected), isNull);
      final wired = original
          .place(4, AssemblyModule.fanout)
          .connect(
            (cell: AssemblyBlueprint.inputs, port: 0),
            (cell: 4, port: 0),
          )!
          .connect(
            (cell: 4, port: 0),
            (cell: AssemblyBlueprint.outputs, port: 0),
          )!
          .connect((cell: 4, port: 1), secondOutput)!;
      expect(
        SplitterBlueprint.fromAssembly(wired)!
            .emit(1)
            .map((branch) => branch.$2),
        [.5, .5],
      );
      final withPad = original
          .place(5, AssemblyModule.pad)
          .connect((cell: 4, port: 1), (cell: 5, port: 0))!
          .connect((cell: 5, port: 0), secondOutput)!;
      final mounted = SplitterBlueprint.fromAssembly(withPad)!;
      expect(mounted.emit(1).map((branch) => branch.$2), [.5, .25]);
      expect(mounted.emit(.5).map((branch) => branch.$2), [.25]);
    },
  );

  testWidgets(
    'learns, tests, saves, fits and reuses a blueprint across app runs',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(874, 402);
      tester.view.padding = const FakeViewPadding(
        left: 62,
        right: 62,
        bottom: 21,
      );
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      final store = MemoryStore();

      await playWorkbench(
        tester,
        store,
        failNextWrite: () => store.failNextWrite = true,
      );
    },
  );
}

Future<void> playWorkbench(
  WidgetTester tester,
  GameStore store, {
  VoidCallback? failNextWrite,
  Future<void> Function(String)? capture,
}) async {
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> turnOutput(int port, String side) async {
    await tap(key('assembly-aim--2-$port'));
    await tap(find.byTooltip('Turn output ${port + 1} $side'));
  }

  Future<void> place(int cell, AssemblyModule module) async {
    await tap(key('assembly-cell-$cell'));
    await tap(key('assembly-module-${module.name}'));
  }

  Future<void> wire(int from, int port, int to, int input) async {
    await tap(key('assembly-out-$from-$port'));
    await tap(key('assembly-in-$to-$input'));
  }

  void expectOutput(int port, String reading) {
    expect(
      tester.widget<DraftingPartRow>(key('assembly-output-$port')).state,
      reading,
    );
  }

  await unlockEndless(store, EndlessLevel.diagonalLatch);
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  await tap(find.byKey(const ValueKey('endless-group-1')));
  await tap(find.text('Workbench sheets'));
  await tap(find.byKey(const ValueKey('endless-1.21')));
  expect(find.text('Fabrication required'), findsOneWidget);
  await capture?.call('fabrication-empty-optical');
  await tap(find.text('Insert part'));
  expect(find.textContaining('No compatible parts saved'), findsOneWidget);
  await tap(find.text('Build'));
  expect(find.text('WORKBENCH TUTORIAL'), findsOneWidget);
  expect(
    find.textContaining('Tap a mount inside the case').hitTestable(),
    findsOneWidget,
  );
  final save = find.widgetWithText(OutlinedButton, 'Save blueprint');
  final test = find.widgetWithText(OutlinedButton, 'Test');
  Future<void> savePart() async {
    await tap(save);
    await tap(find.text('Save part'));
  }

  expect(tester.widget<OutlinedButton>(save).onPressed, isNull);
  expect(tester.widget<OutlinedButton>(test).onPressed, isNull);
  await capture?.call('workbench-tutorial-empty-case');

  await place(4, AssemblyModule.opticalSplitter);
  expectOutput(0, '0 u');
  expectOutput(1, '0 u');
  expect(tester.widget<OutlinedButton>(test).onPressed, isNull);
  await wire(-1, 0, 4, 0);
  await wire(4, 0, -2, 0);
  await turnOutput(1, 'left');
  expectOutput(0, '50 u');
  expectOutput(1, '0 u');
  expect(tester.widget<OutlinedButton>(test).onPressed, isNull);
  await wire(4, 1, -2, 1);
  await tap(test);
  expect(find.textContaining('The latches need 50 u each'), findsOneWidget);
  expect(tester.widget<OutlinedButton>(save).onPressed, isNull);
  await turnOutput(1, 'right');
  expect(tester.widget<OutlinedButton>(test).onPressed, isNull);
  await turnOutput(1, 'right');
  await tap(test);
  expect(find.textContaining('Both latches lit').hitTestable(), findsOneWidget);
  await capture?.call('workbench-tutorial-connected');

  await tap(key('assembly-in--2-1'));
  expectOutput(1, '0 u');
  expect(tester.widget<OutlinedButton>(save).onPressed, isNull);
  await wire(4, 1, -2, 1);
  await tap(test);
  if (failNextWrite != null) {
    failNextWrite();
    await savePart();
    expect(
      find.text('The blueprint could not be saved. Try again.'),
      findsOneWidget,
    );
  }
  await savePart();
  expect(find.text('Tutorial complete. Blueprint saved.'), findsOneWidget);
  final fit = find.text('Fit to puzzle');
  await tap(fit);
  expect(find.byKey(const ValueKey('lesson-complete')), findsOneWidget);
  await dismissPuzzleAnnouncement(tester);
  final straight = _straightAndRight.toAssembly();
  expect((await store.load())?.assemblies, {straight});

  await tester.pumpWidget(const SizedBox.shrink());
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Workbench'));
  expect(find.text('WORKBENCH'), findsOneWidget);
  await tap(find.text('Blueprints'));
  await tap(find.byKey(ValueKey(straight)));
  await tap(find.text('Load blueprint'));
  expectOutput(0, '50 u');
  expectOutput(1, '50 u');
  await turnOutput(0, 'left');
  await savePart();
  final twin = _twin.toAssembly();
  expect(find.byKey(ValueKey(twin)), findsOneWidget);
  await tap(find.text('Build'));
  await tap(find.text('Tutorial'));
  expect(find.text('WORKBENCH TUTORIAL'), findsOneWidget);
  expectOutput(0, '0 u');
  await tap(find.byTooltip('Return to workbench'));
  expectOutput(0, '50 u');
  await tap(find.byTooltip('Return to title'));
  await tap(find.text('Play'));
  await tap(find.byKey(const ValueKey('endless-group-1')));
  await tap(find.text('Workbench sheets'));
  await tap(find.byKey(const ValueKey('endless-1.21')));
  expect(find.byKey(const ValueKey('lesson-complete')), findsNothing);
  await tap(find.text('Insert part'));
  await tap(fit);
  expect(find.byKey(const ValueKey('lesson-complete')), findsOneWidget);
  await dismissPuzzleAnnouncement(tester);
  await tap(find.byTooltip('Back to puzzles'));
  final progressBeforeMoreSheets = (await store.load())!;
  await store.write(
    completeEndless([
      EndlessLevel.twinLatches,
      EndlessLevel.offsetLatch,
      EndlessLevel.returnFold,
    ], progress: progressBeforeMoreSheets),
  );
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  await tap(find.byKey(const ValueKey('endless-group-1')));
  await tap(find.text('Workbench sheets'));
  await tap(find.byKey(const ValueKey('endless-1.25')));
  await tap(find.text('Insert part'));
  await tap(fit);
  expect(find.byKey(const ValueKey('lesson-complete')), findsNothing);
  final deck = find.byType(OpticalDeck);
  final geometry = tester.widget<OpticalDeck>(deck).geometry;
  final origin = tester.getTopLeft(deck);
  final from = geometry.project(const FloorPoint(0, 2.1));
  final to = geometry.project(const FloorPoint(0, 1.05));
  await tester.dragFrom(origin + from, to - from);
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('lesson-complete')), findsOneWidget);
  await dismissPuzzleAnnouncement(tester);

  await tap(find.byTooltip('Back to puzzles'));
  await tap(find.byKey(const ValueKey('endless-1.26')));
  await tap(find.text('Insert part'));
  await tap(find.byKey(ValueKey(straight)));
  await tap(fit);
  expect(find.byKey(const ValueKey('lesson-complete')), findsNothing);
  expect(find.text('50 U / 25'), findsOneWidget);
  await tap(find.text('Workbench'));
  await tap(find.text('Build'));
  await place(4, AssemblyModule.opticalSplitter);
  await place(5, AssemblyModule.opticalFilter);
  await wire(-1, 0, 4, 0);
  await wire(4, 0, -2, 0);
  await wire(4, 1, 5, 0);
  await wire(5, 0, -2, 1);
  await turnOutput(1, 'right');
  expectOutput(0, '50 u');
  expectOutput(1, '25 u');
  await tap(save);
  await tap(find.byTooltip('Prism'));
  await tester.enterText(find.byType(TextField), 'Prism Relay');
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  await tap(find.text('Save part'));
  final named = _filtered.toAssembly().withMark((
    name: 'Prism Relay',
    icon: WorkbenchIcon.prism,
  ));
  expect(find.byKey(ValueKey(named)), findsOneWidget);
  await tap(fit);
  expect(find.byKey(const ValueKey('lesson-complete')), findsOneWidget);
  await dismissPuzzleAnnouncement(tester);
  expect(find.text('Prism Relay'), findsOneWidget);
  expect(
    tester
        .widgetList<OpticalPartSymbol>(find.byType(OpticalPartSymbol))
        .where((symbol) => symbol.mark == WorkbenchIcon.prism),
    hasLength(1),
  );
  final fitted =
      (await store.load())!.endlessBoards[EndlessLevel.splitAndDim.lesson!.id]!;
  expect(fitted.layout.single.blueprint?.assembly, named);
  await capture?.call('named-optical-part');

  final progress = (await store.load())!;
  expect(progress.assemblies, {straight, twin, named});
  expect(progress.resultFor(EndlessLevel.diagonalLatch)?.stars, {
    'custom-split',
  });
  expect(progress.resultFor(EndlessLevel.splitTheSplit)?.stars, {
    'custom-split',
  });
  expect(progress.resultFor(EndlessLevel.splitAndDim)?.stars, {
    'filtered-branch',
  });
  expect(tester.takeException(), isNull);
}
