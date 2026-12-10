import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/maze_playback.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Semantics, SizedBox, ValueKey;

import 'support/board_paint.dart';
import 'support/reference_builds.dart';

const _positionTolerance = .002;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final sheet in allMazeSheets) {
    test(
      '${sheet.number} ${sheet.title} synchronizes CLK on every reference build',
      () {
        final layout = MazeBoardLayout(sheet).fittedTo(const Size(600, 340));
        var clockReads = 0;
        for (final (index, run) in referenceBuilds(sheet).indexed) {
          final bearings = run.rotations
              .map((turns) => turns.toDouble())
              .toList();
          while (run.ending == null && run.beat < 2500) {
            final beat = MazePlaybackBeat.advance(
              run,
              layout,
              reduceMotion: false,
            );
            final reason =
                '${sheet.number}, build ${index + 1}, beat ${run.beat}';
            final reads = run.clockReads;
            clockReads += reads.length;
            for (final target in sheet.clockTargets) {
              final before = bearings[target];
              final targetBearing = run.rotations[target].toDouble();
              expect(
                beat.bearing(target, 0),
                closeTo(before, .0001),
                reason: reason,
              );
              final intervals = run.clockTurns.where(
                (turn) => turn.target == target,
              );
              if (intervals.isEmpty) {
                for (final progress in [.25, .5, .75, 1.0]) {
                  expect(
                    beat.bearing(target, progress),
                    targetBearing,
                    reason: reason,
                  );
                }
                continue;
              }
              final clockIsStarting = before == beat.before[target];
              var previous = before;
              final after = beat.bearing(target, 1);
              for (var frame = 1; frame <= 32; frame++) {
                final progress = frame / 32;
                final bearing = beat.bearing(target, progress);
                if (clockIsStarting &&
                    reads.any((read) {
                      if (read.target != target || read.turn == 0) return false;
                      final direction = layout.localPoint(
                        headings[read.pulse.incoming!],
                      );
                      final offset = _fromClock(beat, layout, read, progress);
                      return offset.dx * direction.dx +
                              offset.dy * direction.dy <
                          -_positionTolerance;
                    })) {
                  expect(bearing, before, reason: '$reason before CLK contact');
                }
                expect(
                  bearing,
                  inInclusiveRange(
                    before < after ? previous : after,
                    before < after ? after : previous,
                  ),
                  reason: '$reason bearing reversed or overshot',
                );
                previous = bearing;
              }
              bearings[target] = after;
            }

            if (reads.isEmpty) {
              expect(beat.clockPulses, isEmpty, reason: reason);
              continue;
            }
            final active = reads.where((read) => read.input == 1);
            expect(
              beat.clockPulses.keys.toSet(),
              active.map((read) => read.at).toSet(),
              reason: reason,
            );
            for (final entry in beat.clockPulses.entries) {
              expect(
                active
                    .where((read) => read.at == entry.key)
                    .any(
                      (read) =>
                          _fromClock(beat, layout, read, entry.value).distance <
                          _positionTolerance,
                    ),
                isTrue,
                reason:
                    '$reason CLK at ${cellLabel(entry.key)} lit away from the bit',
              );
            }
            final lastRead = reads.last;
            expect(
              reads
                  .where((read) => read.target == lastRead.target)
                  .any(
                    (read) =>
                        _fromClock(
                          beat,
                          layout,
                          read,
                          beat.clockReadAt,
                        ).distance <
                        _positionTolerance,
                  ),
              isTrue,
              reason: '$reason CLK readout appeared away from contact',
            );
          }
          expect(
            run.ending?.won,
            isTrue,
            reason: '${sheet.number}, build ${index + 1}',
          );
        }
        if (sheet.has(FiberPart.clock) ||
            sheet.stock.containsKey(BuildTool.clock)) {
          expect(
            clockReads,
            isPositive,
            reason: '${sheet.number} needs a reference that reaches CLK',
          );
        }
      },
    );
  }

  testWidgets('short outside crossings stall at the same beat at every speed', (
    t,
  ) async {
    final arrivals = <int>[];
    for (final speed in [1, 2, 4]) {
      final sheet = _shortExit();
      final run = JunctionMaze(sheet: sheet);
      while (run.ending == null && run.beat < 10) {
        run.step();
      }
      expect(run.ending, MazeEnding.openEnd);
      expect(run.beat, 2);
      expect(run.openJoint, const Cell(3, 1));
      expect(run.worldTime, greaterThan(run.clockTurns.single.ends));

      await t.pumpWidget(const SizedBox.shrink());
      await openSheet(t, sheet, SheetStyle.fiberConsole, reduceMotion: false);
      await setPlaybackSpeed(t, speed);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final marker = find.byKey(const ValueKey('maze-board-result'));
      var frames = 0;
      for (; frames < 200 && marker.evaluate().isEmpty; frames++) {
        await t.pump(Duration(milliseconds: 4 ~/ speed));
      }
      expect(marker, findsOneWidget);
      expect(t.widget<Semantics>(marker).properties.label, 'Open joint at D2.');
      expect(find.byTooltip('Replay'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      expect(
        marker,
        findsOneWidget,
        reason: 'A finished turn does not release a stalled bit',
      );
      expect(find.byKey(const ValueKey('maze-delivery-result')), findsNothing);
      arrivals.add(frames);
    }
    expect(arrivals.toSet(), hasLength(1));
  });

  test('two aligned clocks extend one turn across the beat boundary', () {
    final run = JunctionMaze(sheet: doubleSpiral);
    final target = run.sheet.clockTargets.last;
    const first = Cell(4, 3);
    const second = Cell(1, 1);
    final secondHeading = (run.lanesAt(second)!.single.a + 2) % 4;
    for (final (cell, heading) in [(first, 0), (second, secondHeading)]) {
      run.build.readers[cell] = FiberReceiver(
        cell,
        heading,
        FiberPart.clock,
        clockTarget: target,
      );
    }
    run.pulses = [
      MazePulse(first - headings[0], 0, 1)..incoming = 0,
      MazePulse(second - headings[secondHeading], secondHeading, 1),
    ];
    final layout = MazeBoardLayout(run.sheet);
    final beat = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
    expect(beat.clockPulses, {first: .5, second: .5});
    expect(beat.bearing(target, .5), beat.before[target]);
    final boundary = beat.bearing(target, 1);
    expect(
      boundary,
      inExclusiveRange(beat.before[target], beat.before[target] + 2),
    );
    final next = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
    expect(next.bearing(target, 0), boundary);
    expect(next.bearing(target, 1), lessThan(beat.before[target] + 2));
    final settled = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
    expect(settled.bearing(target, 0), next.bearing(target, 1));
    expect(settled.bearing(target, 1), beat.before[target] + 2);
  });

  test(
    'opposite CLK reads in the same beat leave the target still throughout',
    () {
      const clock = Cell(4, 3);
      final run = JunctionMaze(sheet: doubleSpiral);
      run.build.readers[clock] = const FiberReceiver(clock, 0, FiberPart.clock);
      run.pulses = [
        for (final heading in [0, 2])
          MazePulse(clock - headings[heading], heading, 1),
      ];
      final layout = MazeBoardLayout(run.sheet);
      final beat = MazePlaybackBeat.advance(run, layout, reduceMotion: false);
      expect(run.clockReads.map((read) => read.turn), [1, -1]);
      expect(beat.clockPulses.keys, [clock]);
      final target = run.clockTarget;
      for (var frame = 0; frame <= 32; frame++) {
        expect(beat.bearing(target, frame / 32), beat.before[target]);
      }
    },
  );
}

Offset _fromClock(
  MazePlaybackBeat beat,
  MazeBoardLayout layout,
  ClockRead read,
  double progress,
) {
  final strand = beat.strands[read.pulse]!;
  return strand.pointAt(strand.distanceAt(beat.elapsed(progress))) -
      layout.point(read.pulse.position);
}

MazeSheet _shortExit() => MazeSheet(
  slot: 1,
  parBeats: 3,
  progressId: 'short-clock-exit',
  title: 'Short Clock Exit',
  objective: 'Deliver the 1 to R1.',
  routeGoal: MazeRouteGoal.shortPassage,
  initialTool: BuildTool.clock,
  width: 4,
  height: 3,
  source: const Cell(0, 1),
  outside: {
    Cell(0, 1): [(a: 0, b: -1)],
    Cell(1, 1): [(a: 0, b: 2)],
    Cell(3, 1): [(a: 2, b: -1)],
  },
  west: MazePlate(
    origin: Cell(2, 1),
    side: 1,
    rotates: true,
    fixedPlate: {
      Cell(0, 0): [(a: 0, b: 2)],
    },
    sockets: {},
  ),
  fixtures: const [
    FiberReceiver(Cell(2, 1), 0, FiberPart.clock, clockTarget: 0),
    FiberReceiver(Cell(3, 1), 0, FiberPart.receiver),
  ],
  stock: const {},
);
