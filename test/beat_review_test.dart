import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_objective.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/material_builds.dart';
import 'support/maze_replay.dart';
import 'support/rail_builds.dart';

Future<void> fitRoute(WidgetTester t, ReplayRoute route) async {
  for (final action in route.fits) {
    await replayFit(t, action);
  }
  for (final (cell, taps) in route.junctions) {
    for (var i = 0; i < taps; i++) {
      await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
      await t.pump();
    }
  }
}

void main() {
  for (final style in SheetStyle.playerThemes) {
    testWidgets(
      'Review restores both launches and awards once in ${style.name}',
      (t) async {
        final awards = <int>[];
        await t.pumpWidget(
          MaterialApp(
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: JunctionMazeRoom(
                sheet: materialsLab.sheets[19],
                onCompleted: awards.add,
              ),
            ),
          ),
        );
        await waitForPuzzleOpening(t);
        final route = materialBuilds[19].last;
        await fitRoute(t, route);
        JunctionMaze run() =>
            t.widget<PuzzleObjective>(find.byType(PuzzleObjective)).run;
        Future<void> tap(String label) async {
          await t.tap(find.byTooltip(label));
          await t.pump();
        }

        await tap('Play');
        await pumpToBeat(t, 19);
        await tap('Pause');
        expect(run().litSinks, hasLength(1));
        await tap('Previous beat');
        expect(run().beat, 18);
        expect(run().litSinks, isEmpty);
        await tap('Next beat');
        expect(run().litSinks, hasLength(1));
        await tap('Next beat');
        expect(run().beat, 20);
        await tap('Play');
        await t.pumpAndSettle();
        expect(awards, [route.stars]);
        final slider = find.byKey(const ValueKey('beat-timeline'));
        await t.tapAt(t.getTopLeft(slider) + const Offset(13, 12));
        await t.pumpAndSettle();
        expect(run().beat, 1);
        expect(run().registerBit, 0);
        expect(run().litSinks, isEmpty);
        await tap('Play');
        await t.pumpAndSettle();
        expect(run().beat, route.beats);
        expect(run().registerBit, 1);
        expect(awards, [route.stars]);
        await tap('Rewind');
        expect(slider, findsNothing);
        expect(run().canBuild, isTrue);
        await tap('Undo');
        expect(find.byTooltip('Redo'), findsOneWidget);
        await tap('Redo');
        expect(run().build.hasEdits, isTrue);
      },
    );
  }

  testWidgets('Review restores plate stops and the dock receipt', (t) async {
    await openSheet(t, slidingPlates.sheets[6], SheetStyle.playerThemes.last);
    final route = railBuilds[6].last;
    await fitRoute(t, route);
    JunctionMaze run() =>
        t.widget<PuzzleObjective>(find.byType(PuzzleObjective)).run;
    Future<void> tap(String label) async {
      await t.tap(find.byTooltip(label));
      await t.pump();
    }

    await tap('Play');
    await pumpToBeat(t, 20);
    await tap('Pause');
    expect(run().dockReceipt?.beat, 20);
    await tap('Previous beat');
    expect(run().dockReceipt, isNull);
    expect(run().shiftedPlates, {0, 1});
    await tap('Previous beat');
    expect(run().shiftedPlates, {1});
    await tap('Next beat');
    expect(run().trippedPlates, {0});
    await tap('Next beat');
    expect(run().dockReceipt?.beat, 20);
    for (var i = 20; i < route.beats; i++) {
      await tap('Next beat');
    }
    expect(run().solutionStars, route.stars);
  });

  testWidgets('Review can step back out of failure and reproduce it', (
    t,
  ) async {
    await openSheet(t, timedPassages.sheets[11], SheetStyle.playerThemes.first);
    await t.tap(find.byTooltip('Play'));
    await t.pumpAndSettle();
    JunctionMaze run() =>
        t.widget<PuzzleObjective>(find.byType(PuzzleObjective)).run;
    final end = run().ending;
    final beat = run().beat;
    expect(end?.won, false);
    await t.tap(find.byTooltip('Previous beat'));
    await t.pump();
    expect(run().ending, isNull);
    expect(run().beat, beat - 1);
    await t.tap(find.byTooltip('Next beat'));
    await t.pump();
    expect((run().ending, run().beat), (end, beat));
  });
}
