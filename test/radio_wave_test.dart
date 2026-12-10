import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart' show pumpToBeat, setPlaybackSpeed, settleArtworkFit;
import 'support/radio_builds.dart';
import 'support/maze_replay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sheet = radioLinks.sheets[24];
  final route = radioBuilds[24].first;
  const shared = Cell(10, 5), outer = Cell(14, 2);

  test(
    'a broadcast has one continuous front from dispatch through reception',
    () {
      final run = fitPieces(sheet, route.fits);
      for (var i = 0; i < 2; i++) {
        run.turnJunction(const Cell(6, 8));
      }
      while (!run.radioInFlight && run.ending == null) {
        run.step();
      }
      expect(run.beat, 13);
      final wave = run.outgoingRadio.firstWhere(
        (w) => w.from == const Cell(10, 2),
      );
      expect(wave.receivers, unorderedEquals([shared, outer]));
      final layout = MazeBoardLayout(sheet);
      final front = layout.wavefront(wave);
      expect(front.radiusAt(0, receiving: false), 0);
      final near = (layout.point(shared) - layout.point(wave.from)).distance;
      final far = (layout.point(outer) - layout.point(wave.from)).distance;
      final boundary = front.radiusAt(1, receiving: false);
      expect(boundary, lessThan(near));
      expect(front.radiusAt(0, receiving: true), boundary);
      run.step();
      expect(run.beat, 14);
      expect(run.arrivingRadio, contains(wave));
      expect(run.activatedFittings, contains(outer));
      expect(run.activatedFittings, isNot(contains(shared)));
      expect(layout.radioArrivedAt(run, shared, 0), isFalse);
      expect(layout.radioArrivedAt(run, shared, .45), isTrue);
      expect(layout.radioArrivedAt(run, outer, .45), isFalse);
      expect(layout.radioArrivedAt(run, outer, .8), isTrue);
      expect(front.radiusAt(.45, receiving: true), inExclusiveRange(near, far));
      run.step();
      expect(run.arrivingRadio, isEmpty);
      expect(run.clockReads.single.input, 1);
    },
  );

  for (final style in SheetStyle.playerThemes) {
    for (final (reduceMotion, speed) in [(false, 1), (false, 2), (false, 4), (true, 1)]) {
      testWidgets(
        '${style.name} captures on the receiving beat (Reduce Motion $reduceMotion, $speed×)',
        (t) async {
          await t.binding.setSurfaceSize(const Size(874, 402));
          addTearDown(() => t.binding.setSurfaceSize(null));
          await t.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: const Size(874, 402),
                  disableAnimations: reduceMotion,
                ),
                child: SheetLook(
                  choice: SheetLookChoice(style: style),
                  child: JunctionMazeRoom(sheet: sheet),
                ),
              ),
            ),
          );
          await settleArtworkFit(t);
          Future<void> tap(Finder control) async {
            await t.tap(control);
            await t.pump();
          }

          for (final action in route.fits) {
            await replayFit(t, action);
          }
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            }
          }
          await setPlaybackSpeed(t, speed);
          await tap(find.byTooltip('Play'));
          final beat = JunctionMazeRoom.beatDurationFor(sheet) ~/ speed;
          await pumpToBeat(t, 14, speed: speed);
          final board = find.byKey(const ValueKey('maze-fibers'));
          final layout = MazeBoardLayout(sheet).fittedTo(t.getSize(board));
          Color radioOutline(Cell cell) {
            final canvas = TestRecordingCanvas();
            t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
            final outlines = canvas.invocations
                .where((call) => call.invocation.memberName == #drawRRect)
                .map((call) => call.invocation.positionalArguments)
                .where((args) {
                  final bounds = (args.first as RRect).outerRect;
                  return (bounds.center - layout.point(cell)).distance < .001 &&
                      (bounds.width - MazeBoardLayout.radioBadgeSize.width).abs() < .001 &&
                      (args[1] as Paint).style == PaintingStyle.stroke;
                });
            return (outlines.single[1] as Paint).color;
          }

          final idleInk = style.usesEnamel ? style.ink : Colors.black;
          if (!reduceMotion) {
            expect(radioOutline(shared), isSameColorAs(idleInk));
            expect(radioOutline(outer), isSameColorAs(idleInk));
            await t.pump(beat * .43);
            expect(radioOutline(shared), isSameColorAs(SheetStyle.faultInk));
            expect(radioOutline(outer), isSameColorAs(idleInk));
            await tap(find.byTooltip('Pause'));
            await t.pump(const Duration(seconds: 1));
            expect(radioOutline(shared), isSameColorAs(SheetStyle.faultInk));
            expect(radioOutline(outer), isSameColorAs(idleInk));
            await tap(find.byTooltip('Play'));
            expect(find.text('Beat 14'), findsOneWidget);
            await t.pump(beat * .39);
          }
          expect(radioOutline(shared), isSameColorAs(SheetStyle.faultInk));
          expect(radioOutline(outer), isSameColorAs(style.signalInk));
          expect(find.text('Radio bit in flight'), findsNothing);
          expect(find.textContaining('RX decoded'), findsNothing);
          await tap(find.byTooltip('Rewind'));
          expect(radioOutline(shared), isSameColorAs(idleInk));
          expect(radioOutline(outer), isSameColorAs(idleInk));
        },
      );
    }
  }
}
