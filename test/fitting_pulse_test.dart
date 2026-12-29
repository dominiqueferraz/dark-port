import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/maze_playback.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/group_builds.dart';
import 'support/material_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';
import 'support/reference_builds.dart';

void main() {
  for (final style in SheetStyle.playerPalettes) {
    testWidgets('launch arrows sit on the join in ${style.id}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(874, 402));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final sheet in allMazeSheets.where((s) => s.launchJoin != null)) {
        await openSheet(tester, sheet, style);
        final board = find.byKey(const ValueKey('maze-fibers'));
        final size = tester.getSize(board);
        final join = MazeBoardLayout(sheet).fittedTo(size).point(sheet.launchCell);
        final canvas = TestRecordingCanvas();
        tester.widget<CustomPaint>(board).painter!.paint(canvas, size);
        // The launch arrow is drawn directly in board coordinates.
        final heads = canvas.invocations
            .map((entry) => entry.invocation)
            .where((call) => call.memberName == #drawPath)
            .map((call) => (call.positionalArguments.first as Path).getBounds())
            .where((box) => (box.longestSide - .23).abs() < .001 &&
                (box.shortestSide - .18).abs() < .001);
        expect(heads.any((box) => (box.center - join).distance < .001),
            isTrue, reason: sheet.number);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }

  test('loop launches start at the source and follow the lead to the join', () {
    for (final sheet in allMazeSheets.where((s) => s.launchJoin != null)) {
      final layout = MazeBoardLayout(sheet);
      final run = referenceBuilds(sheet).first;
      final pulse = run.pulses.single;
      final beat = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
      final strand = beat.strands[pulse]!;
      final start = layout.point(sheet.source);
      final join = layout.point(sheet.launchCell);
      expect(sheet.leadHeading.isEven ? start.dy : start.dx,
          closeTo(sheet.leadHeading.isEven ? join.dy : join.dx, .001),
          reason: sheet.title);
      expect((strand.pointAt(0) - start).distance, lessThan(.001), reason: sheet.title);
      expect((strand.pointAt((join - start).distance) - join).distance,
          lessThan(.001), reason: sheet.title);
    }
  });

  test(
    'every active fitting is scheduled on its reference route’s contact beat',
    () {
      final parts = <FiberPart>{};
      final stations = <String>{};
      var builds = 0;
      for (final sheet in allMazeSheets) {
        final layout = MazeBoardLayout(sheet);
        for (final run in referenceBuilds(sheet)) {
          builds++;
          while (run.ending == null) {
            final startingBeat = run.beat;
            final inputs = {for (final pulse in run.pulses) pulse: pulse.digit};
            final playback = MazePlaybackBeat.advance(
              run,
              layout,
              reduceMotion: false,
            );
            final reason = '${sheet.number} ${sheet.title}, beat ${run.beat}';
            expect(
              playback.fittingPulses.map((event) => event.at).toSet(),
              run.activatedFittings,
              reason: reason,
            );
            for (final event in playback.fittingPulses) {
              expect(event.phase, inInclusiveRange(0, 1), reason: reason);
            }
            for (final read in run.clockReads) {
              final events = playback.fittingPulses.where(
                (event) => event.at == read.at,
              );
              if (read.input == 0 &&
                  !run.clockReads.any(
                    (other) => other.at == read.at && other.input == 1,
                  )) {
                expect(events, isEmpty, reason: reason);
              }
            }
            for (final contact in run.fittingContacts) {
              final events = playback.fittingPulses.where(
                (event) => event.at == contact.at,
              );
              final cell = contact.at;
              final part =
                  (run.build.readers[cell] ?? sheet.fixedReaders[cell])?.part;
              if (part != null) parts.add(part);
              switch (contact.kind) {
                case FittingContactKind.source:
                  expect(
                    startingBeat == 0 || run.justLaunched,
                    isTrue,
                    reason: reason,
                  );
                  expect(events.single.phase, 0, reason: reason);
                  stations.add('source');
                case FittingContactKind.radio:
                  final wave = run.arrivingRadio.singleWhere(
                    (w) => w.receivers.contains(cell),
                  );
                  final front = layout.wavefront(wave);
                  final phase = playback.opticalPhase(events.single.phase);
                  expect(
                    front.radiusAt(phase, receiving: true),
                    closeTo(front.distances[cell]!, .0001),
                    reason: reason,
                  );
                  expect(
                    run.radioCollisions,
                    isNot(contains(cell)),
                    reason: reason,
                  );
                  stations.add('RX');
                case FittingContactKind.beam:
                  expect(
                    run.beamFlights.any(
                      (flight) => flight.trace.detector == cell,
                    ),
                    isTrue,
                  );
                  expect(
                    playback.elapsed(events.first.phase),
                    closeTo(1, 1e-9),
                    reason: reason,
                  );
                  stations.add('DET');
                case FittingContactKind.fiber:
                  final pulse = contact.pulse!;
                  final strand =
                      playback.strands[pulse] ?? playback.approaches[pulse]!;
                  expect(events.first.phase, greaterThan(0), reason: reason);
                  if (part == FiberPart.clock) {
                    expect(inputs[pulse], 1, reason: reason);
                    expect(
                      playback.elapsed(events.first.phase),
                      closeTo(.5, 1e-9),
                      reason: reason,
                    );
                  }
                  if (part == FiberPart.invert) {
                    expect(pulse.digit, 1 - inputs[pulse]!, reason: reason);
                    expect(
                      playback.departingSignals[pulse]!.digit,
                      inputs[pulse],
                    );
                  }
                  // A surviving bit's strand uses the final bearing as its
                  // drawing frame, then animates back to the contact bearing.
                  final finalFrame = playback.strands.containsKey(pulse);
                  final center = layout.point(
                    finalFrame ? run.fittingPosition(contact.at) : contact.position,
                  );
                  final closest = events
                      .map(
                        (e) =>
                            (strand.pointAt(
                                      strand.distanceAt(
                                        playback.elapsed(e.phase),
                                      ),
                                    ) -
                                    center)
                                .distance,
                      )
                      .reduce((a, b) => a < b ? a : b);
                  // A rounded routing outlet can cross the fitting face off-center.
                  expect(
                    closest,
                    lessThan(.3),
                    reason: '$reason ${part?.label} at $cell',
                  );
                  if (sheet.radioMounts[cell]?.transmits == true) {
                    expect(
                      run.outgoingRadio.any((wave) => wave.from == cell),
                      isTrue,
                    );
                    expect(
                      playback.outgoingRadioPhase(
                        cell,
                        events.first.phase - .01,
                      ),
                      0,
                    );
                    stations.add('TX');
                  }
                  if (sheet.materialMounts[cell]?.tool == BuildTool.laser) {
                    stations.add('laser');
                  }
              }
            }
          }
        }
      }
      expect(builds, greaterThan(allMazeSheets.length));
      expect(parts, FiberPart.values.toSet());
      expect(stations, {'source', 'TX', 'RX', 'laser', 'DET'});
    },
  );

  test('T1 pulses once even if its plate carries it to another stop', () {
    final sheet = slidingPlates.sheets[17]; // Double Transfer
    final layout = MazeBoardLayout(sheet);
    const token = Cell(3, 2);
    final run = JunctionMaze(sheet: sheet);
    void visit({required bool first}) {
      final at = run.fittingPosition(token);
      run.pulses = [MazePulse(at - headings[0], 0, 1)];
      final beat = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
      expect(beat.fittingPulses.any((event) => event.at == token), first);
      expect(run.pulses.single.tokens, first ? 1 : 0);
      expect(run.collectedTokens, {token});
    }

    visit(first: true);
    run.shiftedPlates.add(0);
    expect(run.fittingPosition(token), const Cell(3, 5));
    visit(first: false);
  });

  test('Change Bit pulses NOT, B0 and R0 only on the beats that act', () {
    final sheet = MazeSheet.atSlot(7);
    final layout = MazeBoardLayout(sheet);
    const not = Cell(3, 1), dock = Cell(7, 1), receiver = Cell(8, 2);
    for (final aligned in [true, false]) {
      final run = fitPieces(sheet, [
        (BuildTool.invert, not, aligned ? 1 : 2),
      ]);
      final pulses = <(int, Cell)>[];
      while (run.ending == null) {
        final beat = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
        pulses.addAll([
          for (final event in beat.fittingPulses)
            if ({not, dock, receiver}.contains(event.at)) (run.beat, event.at),
        ]);
      }
      expect(pulses, aligned ? [(3, not), (7, dock), (9, receiver)] : isEmpty);
      expect(run.ending, aligned ? MazeEnding.lit : MazeEnding.blockedPort);
    }
  });

  test('a radio collision has no reception pulse in either motion setting', () {
    final sheet = radioLinks.sheets[4];
    const receiver = Cell(6, 3);
    final layout = MazeBoardLayout(sheet);
    for (final reduceMotion in [false, true]) {
      final run = fitPieces(sheet, [
        (BuildTool.transceiver, const Cell(3, 5), 1),
      ]);
      while (run.ending == null) {
        final frame = MazePlaybackBeat.advance(
          run,
          layout,
          reduceMotion: reduceMotion,
        );
        expect(
          frame.fittingPulses.map((event) => event.at),
          isNot(contains(receiver)),
        );
      }
      expect(run.ending, MazeEnding.radioCollision);
      expect(run.radioCollisions, {receiver});
    }
  });

  for (final style in [
    ...SheetStyle.playerThemes,
    SheetStyle.fiberConsoleDark,
    SheetStyle.harbourEnamelDark,
  ]) {
    final appearance = style.isDark ? 'dark' : 'light';
    final theme = '${style.name} $appearance';
    for (final (slot, tool) in [(7, BuildTool.invert), (3, BuildTool.clock)]) {
      testWidgets(
        '$theme pulses ${tool.label} at contact, including a skipped frame',
        (t) async {
          final sheet = MazeSheet.atSlot(slot);
          final route = routes[slot]!.first;
          final (_, mount, _) = route.fits.single;
          final run = assemble(slot, route);
          while (run.ending == null && !run.activatedFittings.contains(mount)) {
            run.step();
          }
          expect(run.ending, isNull);
          final layout = MazeBoardLayout(sheet);
          await openSheet(t, sheet, style, reduceMotion: false);
          await replayFit(t, route.fits.single);
          for (final (cell, turns) in route.junctions) {
            for (var turn = 0; turn < turns; turn++) {
              await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
              await t.pump();
            }
          }
          await setPlaybackSpeed(t, 4);
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          await pumpToBeat(t, run.beat, speed: 4);
          final beat = JunctionMazeRoom.beatDurationFor(sheet) ~/ 4;
          await t.pump(beat * .22);
          expect(hasHalo(t, style, layout, mount), isFalse);
          await t.pump(beat * .58);
          expect(hasHalo(t, style, layout, mount), isTrue);
          await t.tap(find.byTooltip('Rewind'));
          await t.pump();
          expect(hasHalo(t, style, layout, mount), isFalse);
        },
      );
    }

    testWidgets('$theme pulses TX before successful RX', (t) async {
      final sheet = radioLinks.sheets.first;
      const tx = Cell(4, 2), rx = Cell(8, 2);
      final route = radioBuilds.first.first;
      final run = assembleRoute(sheet, route);
      while (!run.radioInFlight && run.ending == null) {
        run.step();
      }
      expect(run.outgoingRadio.single.from, tx);
      final layout = MazeBoardLayout(sheet);
      await openSheet(t, sheet, style, reduceMotion: false);
      for (final fit in route.fits) {
        await replayFit(t, fit);
      }
      for (final (cell, turns) in route.junctions) {
        for (var turn = 0; turn < turns; turn++) {
          await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
          await t.pump();
        }
      }
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final beat = JunctionMazeRoom.beatDurationFor(sheet);
      await pumpToBeat(t, run.beat);
      expect(hasHalo(t, style, layout, tx), isFalse);
      await t.pump(beat * .75);
      expect(hasHalo(t, style, layout, tx), isTrue);
      expect(hasHalo(t, style, layout, rx), isFalse);
      await pumpToBeat(t, run.beat + 1);
      expect(hasHalo(t, style, layout, rx), isFalse);
      await t.pump(beat * .8);
      expect(hasHalo(t, style, layout, rx), isTrue);
    });
    testWidgets('$theme pulses DET only when the beam reaches it', (
      t,
    ) async {
      final sheet = materialsLab.sheets.first;
      final route = materialBuilds.first.first;
      final run = assembleRoute(sheet, route);
      while (run.beamFlights.isEmpty && run.ending == null) {
        run.step();
      }
      final detector = run.beamFlights.single.trace.detector!;
      final layout = MazeBoardLayout(sheet);
      await openSheet(t, sheet, style, reduceMotion: false);
      await replayFit(t, route.fits.single);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final beat = JunctionMazeRoom.beatDurationFor(sheet);
      await pumpToBeat(t, run.beat);
      await t.pump(beat * .8);
      expect(hasHalo(t, style, layout, detector), isFalse);
      await t.pump(beat * .3);
      expect(hasHalo(t, style, layout, detector), isTrue);
    });
  }
}
