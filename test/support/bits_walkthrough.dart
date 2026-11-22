import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/groups/bits_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/optical_deck.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bits_fixtures.dart';
import 'pump_silent_game.dart';
import 'puzzle_announcement.dart';

Future<void> playBitsPath(
  WidgetTester tester,
  GameStore store, {
  Future<void> Function(String)? capture,
}) async {
  final deck = find.byKey(const ValueKey('optical-deck'));
  final guide = find.byKey(const ValueKey('lesson-guide'));
  final send = find.byKey(const ValueKey('optical-send'));
  final selector = find.byKey(const ValueKey('optical-selector'));
  OpticalDeck board() => tester.widget<OpticalDeck>(find.byType(OpticalDeck));
  Offset at(FloorPoint p) =>
      tester.getTopLeft(deck) + board().geometry.project(p);

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Iterable<MatcherState> matcherStates() => tester
      .widgetList<OpticalPartSymbol>(
        find.descendant(
          of: find.byType(OpticalDeck),
          matching: find.byType(OpticalPartSymbol),
        ),
      )
      .map((symbol) => symbol.matcher)
      .nonNulls;

  OpticalRegisterSymbol register() => tester.widget<OpticalRegisterSymbol>(
    find.descendant(
      of: find.byType(OpticalDeck),
      matching: find.byType(OpticalRegisterSymbol),
    ),
  );

  Future<void> dragPart(Optic optic, Offset end) async {
    final start = optic.inTray
        ? tester.getCenter(find.byKey(ValueKey('tray-part-${optic.id}')))
        : at(optic.position);
    final drag = await tester.startGesture(start);
    await drag.moveTo(Offset.lerp(start, end, .5)!);
    await drag.moveTo(end);
    await drag.up();
    await tester.pumpAndSettle();
  }

  Future<void> move(Optic optic, FloorPoint to) => dragPart(optic, at(to));

  final tray = find.byKey(const ValueKey('parts-tray'));

  Future<void> stow(Optic optic) => dragPart(optic, tester.getCenter(tray));

  Future<void> rotate(Optic optic) async {
    await tester.tapAt(at(optic.position));
    await tester.pumpAndSettle();
  }

  await tester.runAsync(() => store.write(readyForBits()));
  await pumpSilentGame(tester, store);
  await tester.pumpAndSettle();
  await tap(find.text('Play'));
  await tap(find.byKey(const ValueKey('endless-group-bits')));
  await tap(find.byKey(const ValueKey('endless-2.1')));
  final mainPath = bitsGroup.where((level) => level.parent == null);
  for (final level in mainPath) {
    if (level.role == EndlessRole.intro || level.teachingBoard) {
      expect(guide, findsOneWidget);
      await tap(find.text('Start lesson'));
    }
    expect(board().opened, isFalse, reason: level.title);
    if (level != bitsSendAgain && level != bitsCopyLight) {
      await capture?.call('2.${level.number}');
    }

    switch (level.number) {
      case 1:
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(matcherStates(), [MatcherState.rejected]);
        await tester.tap(find.byKey(const ValueKey('optical-source-bit')));
        await tester.pump();
        if (MediaQuery.disableAnimationsOf(
          tester.element(find.byType(OpticalDeck)),
        )) {
          expect(board().travel, isNull);
          expect(matcherStates(), [MatcherState.accepted]);
        } else {
          final travel = board().travel!;
          expect(travel.legs.values.single.payload, OpticalBit.zero);
          expect(matcherStates(), [MatcherState.rejected]);
          expect(find.text('APPROVED'), findsNothing);
          await tester.pump(const Duration(milliseconds: 220));
          expect(matcherStates(), [MatcherState.rejected]);
          expect(
            find.byKey(const ValueKey('puzzle-announcement')),
            findsNothing,
          );
          await capture?.call('2.1-travel');
        }
        await tester.pumpAndSettle();
      case 2:
        expect(board().trace.receivedPower(0), 1);
        expect(board().trace.receivedBit(0), isNull);
        expect(matcherStates(), [MatcherState.waiting]);
        await move(board().layout.single, const FloorPoint(7, 6));
      case 3:
        final send = find.byKey(const ValueKey('optical-send'));
        final awards = find.byKey(const ValueKey('blueprint-awards'));
        void expectClearPowerLane() {
          final marks = tester.getRect(awards);
          final powerBeams = board().trace.segments.where(
            (beam) => beam.source == 1,
          );
          expect(powerBeams, isNotEmpty);
          for (final beam in powerBeams) {
            final span = Rect.fromPoints(at(beam.from), at(beam.to)).inflate(1);
            expect(marks.overlaps(span), isFalse);
          }
        }

        expectClearPowerLane();
        expect(register().inputBit, OpticalBit.zero);
        expect(register().ready, isFalse);
        await capture?.call('2.3-unpowered');
        await tap(send);
        expect(find.text('Power the register to store a bit.'), findsOneWidget);
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        expect(board().data.storedBit, isNull);
        await rotate(board().layout[1]);
        expect(board().data.storedBit, OpticalBit.zero);
        expect(board().trace.receivedBit(2), isNull);
        await capture?.call('2.3-powered');
        await tap(find.byTooltip('Undo'));
        expect(board().data.storedBit, isNull);
        await tap(find.byTooltip('Redo'));
        expect(board().data.storedBit, OpticalBit.zero);
        await rotate(board().layout[0]);
        expect(board().trace.receivedBit(0), isNull);
        expect(board().data.storedBit, OpticalBit.zero);
        await tap(find.byTooltip('Undo'));
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        await tap(find.byTooltip('Redo'));
        expect(board().trace.receivedBit(0), isNull);
        await tap(find.byTooltip('Collapse tray'));
        await stow(board().layout[0]);
        expect(find.text('Tray (1)'), findsOneWidget);
        await tap(find.byTooltip('Expand tray'));
        await stow(board().layout[1]);
        expect(board().trace.receivedPower(1), 0);
        await tap(find.byTooltip('Undo'));
        expect(board().layout[1].inTray, isFalse);
        expect(board().trace.receivedPower(1), 1);
        await tap(find.byTooltip('Redo'));
        expect(board().layout.every((optic) => optic.inTray), isTrue);
        await tap(find.text('State'));
        expect(find.byKey(const ValueKey('optic-reading-M1')), findsNothing);
        expect(find.byKey(const ValueKey('optic-reading-M2')), findsNothing);
        expect(find.text('Register'), findsOneWidget);
        expectClearPowerLane();
        await capture?.call('2.3-tray-parts');
        await tap(find.text('Puzzle'));
        final saved = await tester.runAsync(store.load);
        final sendSave = saved!.endlessBoards[level.lesson.id]!;
        expect(sendSave.opticalData.storedBit, OpticalBit.zero);
        expect(sendSave.layout.every((optic) => optic.inTray), isTrue);
        expect(register().inputBit, isNull);
        expect(register().ready, isTrue);
        await capture?.call('2.3');
        await tester.tap(send);
        await tester.pump();
        if (board().travel != null) {
          expect(matcherStates(), [MatcherState.waiting]);
          await tester.pump(const Duration(milliseconds: 200));
          await capture?.call('2.3-travel');
        }
        await tester.pumpAndSettle();
      case 4:
        await move(board().layout[0], const FloorPoint(3, 2));
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        expect(board().trace.receivedPower(0), .5);
        await capture?.call('2.4');
        await move(board().layout[1], const FloorPoint(3, 5));
      case 5:
        expect(board().trace.receivedPower(0), 1);
        expect(matcherStates(), [MatcherState.rejected]);
        await move(board().layout.single, const FloorPoint(4.5, 3.5));
        expect(board().layout.single.position, const FloorPoint(4.5, 3.5));
        await move(board().layout.single, const FloorPoint(4, 4.5));
        expect(board().layout.single.position, const FloorPoint(4, 4.5));
        await rotate(board().layout.single);
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedPower(0), 2);
      case 6:
        expect(matcherStates(), [MatcherState.conflict]);
        expect(board().trace.receivedPower(0), 2);
        await move(board().layout.single, const FloorPoint(6.5, 4.5));
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        expect(board().trace.receivedPower(0), 2);
      case 7:
        expect(board().trace.receivedPower(1), 1);
        await move(board().layout.single, const FloorPoint(5, 3));
        await rotate(board().layout.single);
        expect(board().trace.receivedPower(0), 1.5);
        expect(board().trace.receivedPower(1), 1.5);
      case 8:
        expect(board().trace.receivedBit(1), isNull);
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedBit(2), OpticalBit.one);
        await rotate(board().layout.last);
        expect(board().trace.receivedBit(1), OpticalBit.one);
      case 9:
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedPower(0), 1);
        await tap(find.text('State'));
        expect(find.textContaining('Wrong bit'), findsOneWidget);
        await tap(find.text('Puzzle'));
        await move(board().layout[0], const FloorPoint(4, 5));
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedPower(1), .5);
        await move(board().layout[1], const FloorPoint(4, 3));
        expect(board().trace.receivedBit(0), OpticalBit.zero);
      case 10:
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        expect(board().trace.receivedBit(1), OpticalBit.one);
        await rotate(board().layout.last);
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedBit(1), OpticalBit.zero);
      case 11:
        expect(board().trace.receivedBit(0), isNull);
        await move(board().layout.last, const FloorPoint(4, 2));
      case 12:
        await move(board().layout[1], const FloorPoint(4, 5));
        expect(board().trace.receivedBit(0), OpticalBit.one);
        expect(board().trace.receivedBit(1), OpticalBit.one);
        await move(board().layout.last, const FloorPoint(6, 5));
      case 13:
        expect(board().trace.receivedBit(0), isNull);
        await move(board().layout.first, const FloorPoint(6, 3));
        await rotate(board().layout.first);
        await move(board().layout.last, const FloorPoint(6, 5));
      case 14:
        await move(board().layout.last, const FloorPoint(3, 2));
        expect(board().trace.interruptsAlarm(board().geometry.level), isTrue);
        await dismissPuzzleAnnouncement(tester, title: 'Puzzle failed');
        await tap(find.byTooltip('Undo'));
        expect(board().trace.interruptsAlarm(board().geometry.level), isFalse);
        for (final index in [0, 1, 2]) {
          final optic = board().layout[index];
          await move(optic, optic.position);
          expect(
            board().trace.interruptsAlarm(board().geometry.level),
            isFalse,
          );
        }
      case 15:
        final matcher = board().geometry.level.wordMatcher!;
        final traySplitter = find.byKey(const ValueKey('tray-part-S3'));
        final splitterReading = find.byKey(const ValueKey('optic-reading-S3'));
        expect(board().trace.receivedWord(matcher), isNull);
        expect(traySplitter, findsOneWidget);
        final grid = tester.getRect(deck);
        final trayBounds = tester.getRect(tray);
        final details = find.byKey(const ValueKey('landscape-lesson-details'));
        expect(trayBounds.left, greaterThan(grid.right));
        expect(
          trayBounds.top,
          greaterThanOrEqualTo(tester.getRect(details).bottom),
        );
        final openHeader = tester.getRect(find.byTooltip('Collapse tray'));
        await tester.tapAt(openHeader.centerRight - const Offset(5, 0));
        await tester.pumpAndSettle();
        expect(tester.getRect(deck), grid);
        expect(tester.getSize(tray).height, lessThan(trayBounds.height));
        expect(traySplitter, findsNothing);
        expect(board().layout[2].inTray, isTrue);
        await capture?.call('2.${level.number}-collapsed');
        final collapsedHeader = tester.getRect(find.byTooltip('Expand tray'));
        await tester.tapAt(collapsedHeader.centerLeft + const Offset(5, 0));
        await tester.pumpAndSettle();
        expect(tester.getRect(deck), grid);
        expect(traySplitter, findsOneWidget);
        await tap(find.text('State'));
        expect(tester.getRect(tray), trayBounds);
        expect(splitterReading, findsNothing);
        await move(board().layout[2], const FloorPoint(3, 5));
        expect(splitterReading, findsOneWidget);
        await capture?.call('2.${level.number}-deployed-parts');
        await tap(find.text('Puzzle'));
        expect(board().trace.receivedWord(matcher), const OpticalWord(15));
        await capture?.call('2.${level.number}-all-ones');
        await move(board().layout.last, const FloorPoint(6, 4));
        expect(board().trace.receivedWord(matcher), const OpticalWord(2));
        expect(
          [
            for (final input in matcher.inputs)
              board().trace.receivedBit(input)?.voltage,
          ],
          [0, 0, 5, 0],
        );
      case 16:
        final matcher = board().geometry.level.wordMatcher!;
        expect(board().trace.receivedWord(matcher), isNull);
        await move(board().layout[3], const FloorPoint(4, 6));
        await move(board().layout[4], const FloorPoint(7, 4));
        expect(board().trace.receivedWord(matcher), const OpticalWord(0));
        await move(board().layout.last, const FloorPoint(4, 3));
        await rotate(board().layout.last);
        expect(board().trace.receivedWord(matcher), const OpticalWord(12));
      case 17:
        final matcher = board().geometry.level.wordMatcher!;
        expect(board().trace.receivedWord(matcher), isNull);
        await move(board().layout[1], const FloorPoint(3, 4));
        await move(board().layout[2], const FloorPoint(3, 6));
        await move(board().layout[3], const FloorPoint(8, 5));
        await move(board().layout[4], const FloorPoint(8, 2));
        expect(board().trace.receivedWord(matcher), const OpticalWord(0));
        await capture?.call('2.10-all-zeros');
        await move(board().layout[5], const FloorPoint(5, 2));
        expect(board().trace.receivedWord(matcher), const OpticalWord(5));
      case 18:
        expect(board().trace.receivedPower(0), .5);
        expect(board().trace.receivedPower(1), .5);
        await stow(board().layout.first);
        await move(board().layout.last, const FloorPoint(4, 2));
        expect(board().trace.receivedPower(0), 1);
        expect(board().trace.receivedPower(1), 1);
      case 19:
        expect(board().trace.receivedPower(0), 1);
        await move(board().layout[2], const FloorPoint(7, 2));
        await move(board().layout[3], const FloorPoint(7, 5.5));
        expect(board().trace.receivedPower(0), 2);
      case 20:
        expect(board().trace.receivedPower(0), .5);
        expect(board().trace.receivedPower(1), .5);
        await move(board().layout.last, const FloorPoint(4, 4));
        await rotate(board().layout.last);
        expect(board().trace.receivedPower(0), .5);
        expect(board().trace.receivedPower(1), 1);
      case 21:
        expect(board().trace.lit, contains(2));
        await move(board().layout.first, const FloorPoint(3, 2));
        await move(board().layout.last, const FloorPoint(3, 5));
        expect(board().trace.lit, isNot(contains(2)));
      case 22:
        expect(board().trace.gateOutputs, isEmpty);
        await move(board().layout.single, const FloorPoint(3.5, 2.5));
        expect(board().trace.gateOutputs[0], OpticalBit.one);
      case 23:
        expect(board().trace.gateOutputs, isEmpty);
        await move(board().layout.single, const FloorPoint(3.5, 2.5));
        expect(board().trace.gateOutputs[0], OpticalBit.zero);
      case 24 || 26 || 27:
        expect(
          board().trace.gateOutputs,
          hasLength(level.number == 24 ? 1 : 0),
        );
        for (final index in [0, 1]) {
          final optic = board().layout[index];
          await move(optic, optic.position);
        }
        expect(
          board().trace.gateOutputs[0],
          level.number == 24 ? OpticalBit.one : OpticalBit.zero,
        );
        expect(board().trace.caseResults, everyElement(isTrue));
      case 25:
        expect(board().trace.gateOutputs, isEmpty);
        await move(board().layout.single, const FloorPoint(3.5, 3.5));
        expect(board().trace.gateOutputs[0], OpticalBit.one);
      case 28:
        await tap(selector);
        await tap(send);
        expect(board().trace.acceptedSends, 0);
        await tap(selector);
        await tap(send);
        expect(board().trace.acceptedSends, 1);
        await tap(selector);
        expect(board().trace.sentToB, isFalse);
        await tap(send);
        expect(board().trace.acceptedSends, 2);
      case 29:
        await tap(send);
        expect(board().trace.acceptedSends, 1);
        await tap(selector);
        await tap(send);
        expect(board().trace.acceptedSends, 1);
        final first = board().layout.first;
        await move(first, first.position);
        expect(board().trace.acceptedSends, 0);
        expect(
          find.text('The circuit changed. Restart the send sequence.'),
          findsOneWidget,
        );
        await tap(find.byTooltip('Undo'));
        expect(board().trace.acceptedSends, 1);
        await tap(find.byTooltip('Redo'));
        expect(board().trace.acceptedSends, 0);
        final second = board().layout.last;
        await move(second, second.position);
        await tap(send);
        expect(board().trace.acceptedSends, 0);
        await tap(selector);
        await tap(send);
        expect(board().trace.acceptedSends, 1);
        await tap(selector);
        await tap(send);
      case 30:
        expect(board().data.memory, {0: OpticalBit.zero});
        for (final index in [1, 2]) {
          final optic = board().layout[index];
          await move(optic, optic.position);
        }
        expect(board().data.memory, {0: OpticalBit.zero, 2: OpticalBit.zero});
        for (final index in [0, 1, 2]) {
          await stow(board().layout[index]);
        }
        await tap(send);
        expect(board().trace.receivedBit(4), OpticalBit.zero);
        expect(board().trace.receivedBit(5), OpticalBit.zero);
      case 31:
        final source = find.byKey(const ValueKey('optical-source-bit'));
        await rotate(board().layout.first);
        expect(board().data.memory[0], OpticalBit.one);
        await stow(board().layout.first);
        await tap(source);
        expect(board().trace.receivedBit(0), OpticalBit.zero);
        expect(board().data.memory[0], OpticalBit.one);
        for (final index in [1, 2]) {
          final optic = board().layout[index];
          await move(optic, optic.position);
        }
        await tap(send);
        expect(board().trace.acceptedSends, 1);
        await tap(selector);
        await tap(send);
        expect(board().trace.acceptedSends, 2);
    }

    expect(board().opened, isTrue, reason: level.title);
    if (board().geometry.level.sendSteps.isEmpty) {
      expect(matcherStates(), everyElement(MatcherState.accepted));
    }
    expect(board().travel, isNull);
    await dismissPuzzleAnnouncement(tester);
    await capture?.call('2.${level.number}-solved');
    await tap(
      find.byTooltip(
        level.role == EndlessRole.capstone
            ? 'Finish group'
            : level == mainPath.last
            ? 'Finish puzzle'
            : 'Next',
      ),
    );
  }

  for (final level in bitsGroup.where((level) => level.parent != null)) {
    final sheet = level.group.sheetNumber(level);
    await tap(find.byKey(ValueKey('endless-$sheet')));
    expect(board().opened, isFalse, reason: level.title);
    await capture?.call(sheet);
    for (final (index, target) in bitsWinningSave(level).layout.indexed) {
      final current = board().layout[index];
      if (current.inTray || current.position != target.position) {
        await move(current, target.position);
      }
      if (current.turned != target.turned) {
        await rotate(board().layout[index]);
      }
    }
    expect(board().opened, isTrue, reason: level.title);
    await dismissPuzzleAnnouncement(tester);
    await capture?.call('$sheet-solved');
    await tap(find.byTooltip('Finish puzzle'));
  }

  final progress = await tester.runAsync(store.load);
  expect(progress!.isEndlessGroupUnlocked(EndlessGroup.wire), isTrue);
  expect(bitsGroup.every(progress.isEndlessComplete), isTrue);
}
