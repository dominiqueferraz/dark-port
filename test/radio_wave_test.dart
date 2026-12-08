import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/radio_builds.dart';
import 'support/maze_replay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  final sheet = radioLinks.sheets[23];
  final route = radioBuilds[23].first;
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
    for (final reduceMotion in [false, true]) {
      testWidgets(
        '${style.name} captures on the receiving beat (Reduce Motion $reduceMotion)',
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
          Future<void> tap(Finder control) async {
            await t.tap(control);
            await t.pump();
          }

          for (final (tool, cell, taps) in route.fits) {
            await tap(find.byKey(ValueKey('tool-${tool.name}')));
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('fit-${cell.x}-${cell.y}')));
            }
          }
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            }
          }
          await tap(find.byTooltip('Play'));
          const beat = Duration(milliseconds: 115);
          for (var n = 2; n <= 14; n++) {
            await t.pump(beat);
          }
          expect(find.text('Beat 14'), findsOneWidget);
          const captured = 'Interference at K6 · 2 RX decoded';
          if (!reduceMotion) {
            expect(find.text('Radio bit in flight'), findsOneWidget);
            await t.pump(const Duration(milliseconds: 49));
            final nearOnly = find.text('Interference at K6 · 0 RX decoded');
            expect(nearOnly, findsOneWidget);
            await tap(find.byTooltip('Pause'));
            await t.pump(const Duration(seconds: 1));
            expect(nearOnly, findsOneWidget);
            await tap(find.byTooltip('Play'));
            expect(find.text('Beat 14'), findsOneWidget);
            await t.pump(const Duration(milliseconds: 45));
          }
          expect(find.text(captured), findsOneWidget);
          await tap(find.byTooltip('Rewind'));
          expect(find.text(captured), findsNothing);
        },
      );
    }
  }
}
