import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_silent_game.dart';
import 'puzzle_announcement.dart';

Future<void> playFirstReflection(WidgetTester tester, GameStore store) async {
  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openLight() async {
    await tap(find.text('Play'));
    expect(
      find.byKey(const ValueKey('endless-group-signalRouting')),
      findsOneWidget,
    );
    await tap(find.byKey(const ValueKey('endless-group-light')));
    await tap(find.byKey(const ValueKey('endless-1.1')));
  }

  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await openLight();

  final guide = find.byKey(const ValueKey('lesson-guide'));
  final lesson = lightFirstReflection.lesson!;
  expect(guide, findsOneWidget);
  expect(find.text(lesson.notes.first), findsOneWidget);
  expect(find.text(lesson.hints.last), findsNothing);
  await tap(find.text('Start lesson'));
  expect(guide, findsNothing);

  final parButton = find.byKey(const ValueKey('puzzle-par'));
  await tap(parButton);
  expect(find.text('Parts · Best — · Par 1'), findsOneWidget);
  expect(find.text(lesson.hints.first), findsOneWidget);
  expect(find.text(lesson.hints.last), findsNothing);
  await tap(find.text('Next hint'));
  expect(find.text(lesson.hints[1]), findsOneWidget);
  await tap(find.byTooltip('Close hint'));

  final deck = find.byKey(const ValueKey('optical-deck'));
  OpticalDeck board() => tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  Offset at(FloorPoint point) =>
      tester.getTopLeft(deck) + board().geometry.project(point);

  final start = at(board().layout.single.position);
  const turn = FloorPoint(1.05, -2.37);
  final drag = await tester.startGesture(start);
  await drag.moveTo(Offset.lerp(start, at(turn), .5)!);
  await drag.moveTo(at(turn));
  await drag.up();
  await tester.pumpAndSettle();
  expect(board().layout.single.position.distanceTo(turn), lessThan(1e-8));
  expect(board().opened, isFalse);

  await tester.pumpWidget(const SizedBox.shrink());
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await openLight();
  expect(guide, findsNothing);
  expect(board().layout.single.position.distanceTo(turn), lessThan(1e-8));
  await tap(parButton);
  expect(find.text(lesson.hints[1]), findsOneWidget);
  await tap(find.text('Next hint'));
  expect(find.text(lesson.hints.last), findsOneWidget);
  await tap(find.byTooltip('Close hint'));
  await tester.tapAt(at(turn));
  await tester.pumpAndSettle();

  expect(board().opened, isTrue);
  await dismissPuzzleAnnouncement(tester);
  await tap(parButton);
  expect(find.text('Parts · Best 1 · Par 1'), findsOneWidget);
  await tap(find.byTooltip('Close hint'));

  final saved = (await tester.runAsync(store.load))!;
  expect(saved.isEndlessComplete(lightFirstReflection), isTrue);
  expect(saved.resultFor(lightFirstReflection)?.bestPar, {ParMeasure.parts: 1});
  expect(saved.hintLevels[lesson.id], 3);
  await tap(find.byTooltip('Finish group'));
  expect(find.text('APPROVED'), findsOneWidget);
  await tap(find.byKey(const ValueKey('endless-1.1')));
  expect(guide, findsNothing);
  expect(board().opened, isFalse);
  expect(
    board().layout.single.position,
    firstReflectionBoard.initial.single.position,
  );
}
