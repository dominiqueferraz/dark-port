import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/final_state_builds.dart';
import 'support/group_builds.dart';
import 'support/material_builds.dart';
import 'support/maze_replay.dart';
import 'support/rail_builds.dart';

Offset paintedBitPosition(WidgetTester tester, {bool carriesToken = false}) {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(board).painter!.paint(canvas, tester.getSize(board));
  final calls = canvas.invocations.map((entry) => entry.invocation);
  if (carriesToken) {
    final face = calls.lastWhere((call) =>
        call.memberName == #drawRRect &&
        ((call.positionalArguments.first as RRect).outerRect.width - .52).abs() < .001);
    return (face.positionalArguments.first as RRect).center;
  }
  final badge = calls.lastWhere((call) =>
      call.memberName == #drawCircle && call.positionalArguments[1] == .2);
  return badge.positionalArguments.first as Offset;
}

double paintedPlateBearing(WidgetTester tester) {
  final board = find.byKey(const ValueKey('maze-fibers'));
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(board).painter!.paint(canvas, tester.getSize(board));
  return canvas.invocations
      .firstWhere((call) => call.invocation.memberName == #rotate)
      .invocation.positionalArguments.single as double;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('published puzzles use their route length to set the beat', () {
    for (final sheet in allMazeSheets) {
      expect(
        sheet.parBeats ?? sheet.routeGoal.beatLimit ?? sheet.referenceBeats,
        isNotNull,
        reason: sheet.title,
      );
    }
    for (final sheet in puzzleSet.sheets.where(
      (s) => s.referenceBeats != null,
    )) {
      final beats = routes[sheet.slot]!.map((route) => route.beats).toList()
        ..sort();
      expect(sheet.referenceBeats, beats.first, reason: sheet.title);
    }
    for (final (slot, milliseconds) in [(1, 180), (6, 139), (11, 132)]) {
      expect(
        JunctionMazeRoom.beatDurationFor(MazeSheet.atSlot(slot)),
        Duration(milliseconds: milliseconds),
      );
    }
  });

  test('T1 signals a pickup only on the first aligned 1', () {
    const token = Cell(1, 0);
    final run = assemble(2, routes[2]!.first);
    void enter(Cell from, int heading, int digit) {
      run.position = from;
      run.heading = heading;
      run.digit = digit;
      run.step();
    }

    enter(const Cell(2, 0), 2, 1);
    expect(run.activatedFittings, isNot(contains(token)));
    enter(const Cell(0, 0), 0, 0);
    expect(run.activatedFittings, isNot(contains(token)));
    enter(const Cell(0, 0), 0, 1);
    expect(run.activatedFittings, contains(token));
    enter(const Cell(0, 0), 0, 1);
    expect(run.activatedFittings, isNot(contains(token)));
    expect(run.collectedTokens, {token});
  });

  testWidgets('a laser advances the same distance per world step at 1×, 2× and 4×', (t) async {
    final sheet = materialsLab.sheets.first;
    final route = materialBuilds.first.first;
    final run = assembleRoute(sheet, route);
    while (run.beamFlights.isEmpty && run.ending == null) {
      run.step();
    }
    expect(run.beamFlights, hasLength(1));
    final distances = <double>[];
    for (final speed in [1, 2, 4]) {
      await t.pumpWidget(const SizedBox.shrink());
      await openSheet(t, sheet, SheetStyle.fiberConsole, reduceMotion: false);
      await replayFit(t, route.fits.single);
      await settleArtworkFit(t);
      await setPlaybackSpeed(t, speed);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      await pumpToBeat(t, run.beat, speed: speed);
      final start = paintedBitPosition(t);
      await t.pump(JunctionMazeRoom.beatDurationFor(sheet) ~/ (4 * speed));
      distances.add((paintedBitPosition(t) - start).distance);
    }
    expect(distances.first, greaterThan(.1));
    for (final distance in distances.skip(1)) {
      expect(distance, closeTo(distances.first, .002));
    }
  });

  for (final style in SheetStyle.playerThemes) {
    for (final route in routes[1]!) {
      final withToken = route == routes[1]!.first;
      testWidgets(
        '${style.name} carries the bit through the fitted Straight at fiber speed '
        'on the ${route.beats}-beat First Fiber route',
        (t) async {
          final sheet = MazeSheet.atSlot(1);
          await openSheet(t, sheet, style, reduceMotion: false);
          await replayFit(t, route.fits.single);
          for (final (cell, taps) in route.junctions) {
            for (var i = 0; i < taps; i++) {
              await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
              await t.pump();
            }
          }
          await settleArtworkFit(t);
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          final throughSocket = withToken ? 5 : 3;
          await pumpToBeat(t, throughSocket);
          final start = paintedBitPosition(t, carriesToken: withToken);
          const frame = Duration(milliseconds: 18);
          final frames = withToken ? 5 : 8;
          for (var i = 1; i <= frames; i++) {
            await t.pump(frame);
            final delta = paintedBitPosition(t, carriesToken: withToken) - start;
            // This sheet travels one drawing unit in 180 ms.
            final expected = withToken ? Offset(0, .1 * i) : Offset(-.1 * i, 0);
            expect((delta - expected).distance, lessThan(.002),
                reason: 'Frame $i crossing the fitted Straight');
          }
          await t.pump(const Duration(seconds: 2));
          expect(find.byKey(const ValueKey('maze-delivery-result')), findsOneWidget);
        },
      );
    }

    for (final filled in [false, true]) {
      testWidgets('${style.name} keeps the bit continuous around the upper First Fiber route (filled: $filled)', (t) async {
        final sheet = MazeSheet.atSlot(1);
        final route = routes[1]!.first;
        await openSheet(t, sheet, style, reduceMotion: false);
        if (filled) await replayFit(t, route.fits.single);
        for (final (cell, turns) in route.junctions) {
          for (var n = 0; n < turns; n++) {
            await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
            await t.pump();
          }
        }
        await settleArtworkFit(t);
        final layout = MazeBoardLayout(sheet);
        await t.tap(find.byTooltip('Play'));
        await t.pump();
        var last = paintedBitPosition(t);
        expect((last - layout.point(sheet.source)).distance, lessThan(.002));
        var reachedToken = false;
        var finished = false;
        for (var frame = 1; frame < 200; frame++) {
          await t.pump(const Duration(milliseconds: 12));
          if (!reachedToken) {
            final board = find.byKey(const ValueKey('maze-fibers'));
            final canvas = TestRecordingCanvas();
            t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
            reachedToken = canvas.invocations.any((entry) =>
                entry.invocation.memberName == #drawRRect &&
                ((entry.invocation.positionalArguments.first as RRect)
                        .outerRect.width - .52).abs() < .001);
          }
          if (filled && find.byKey(const ValueKey('maze-delivery-result')).evaluate().isNotEmpty) {
            finished = true;
            break;
          }
          final pos = paintedBitPosition(t, carriesToken: reachedToken);
          final distance = (pos - last).distance;
          expect(distance, lessThan(.071), reason: 'Frame $frame: $last to $pos');
          if (find.byTooltip('Play Again').evaluate().isNotEmpty) {
            final tip = layout.joint(const Cell(2, 0), const Cell(2, 1));
            expect((pos - tip).distance, lessThan(.002));
            await t.pump(const Duration(milliseconds: 200));
            expect(paintedBitPosition(t, carriesToken: true), pos);
            finished = true;
            break;
          }
          expect(distance, greaterThan(.054), reason: 'Stopped at frame $frame');
          last = pos;
        }
        expect(finished, isTrue);
      });
    }

    testWidgets('${style.name} marks the incoming fiber at the Two Sources token', (t) async {
      final sheet = MazeSheet.atSlot(21);
      await openSheet(t, sheet, style);
      await settleArtworkFit(t);
      final size = t.getSize(find.byKey(const ValueKey('maze-fibers')));
      final layout = MazeBoardLayout(sheet).fittedTo(size);
      final project = boardPaintProjection(t);
      final pitch = (project(const Offset(1, 0)) - project(Offset.zero)).distance;
      final token = sheet.fixtures.singleWhere((f) => f.part == FiberPart.token);
      final scale = layout.fittingScale(token.at, pitch, FiberPart.token);
      final inlet = layout.localPoint(headings[(token.heading + 2) % 4]);
      final insideArrow = layout.point(token.at) + inlet * (.49 * scale);
      expect(await sampleBoard(t, layout, insideArrow), style.ink);
    });

    final quarterTurn = MazeSheet.atSlot(3);
    for (final route in routes[3]!.where(
      (route) => !quarterTurn.onPlate(route.fits.single.$2),
    )) {
      testWidgets(
        '${style.name} turns Quarter Turn only when the bit reaches CLK '
        'on the ${route.beats}-beat route',
        (t) async {
          final sheet = MazeSheet.atSlot(3);
          final layout = MazeBoardLayout(sheet);
          final (_, mount, _) = route.fits.single;
          final run = assemble(3, route);
          final readings =
              <int, ({Offset direction, bool token, double before, int turn})>{};
          while (run.ending == null) {
            final before = run.turns * math.pi / 2;
            run.step();
            if (run.clockReads.isNotEmpty) {
              readings[run.beat] = (
                direction: layout.localPoint(headings[run.heading]),
                token: run.token,
                before: before,
                turn: run.clockReads.single.turn,
              );
            }
          }
          expect(run.beat, route.beats);
          expect(run.solutionStars, route.stars);
          final turn = run.turns * math.pi / 2;
          final center = layout.point(mount);
          await openSheet(t, sheet, style, reduceMotion: false);
          await replayFit(t, route.fits.single);
          await settleArtworkFit(t);
          final board = find.byKey(const ValueKey('maze-fibers'));
          bool counterclockwiseFace() {
            final canvas = TestRecordingCanvas();
            t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
            return canvas.invocations.any(
              (call) =>
                  call.invocation.memberName == #scale &&
                  call.invocation.positionalArguments.first == -1,
            );
          }

          final fitLayout = layout.fittedTo(t.getSize(board));
          final project = boardPaintProjection(t);
          final pitch =
              (project(const Offset(1, 0)) - project(Offset.zero)).distance;
          final scale = fitLayout.fittingScale(mount, pitch, FiberPart.clock);
          final clockwise = run.build.readers[mount]!.clockwise;
          final axis = layout.localPoint(headings[run.build.readers[mount]!.heading]);
          for (final side in [-1, 1]) {
            expect(
              await sampleBoard(t, layout, center + axis * (side * .34 * scale)),
              style.fittingFaceInk,
            );
          }
          expect(counterclockwiseFace(), !clockwise);
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          await pumpToBeat(t, readings.keys.first);

          final approached = <int>{};
          final turned = <int>{};
          var bearing = 0.0;
          final readStatus = find.textContaining('CLK read');
          final result = find.byKey(const ValueKey('maze-delivery-result'));
          for (var frame = 0; frame < 2000; frame++) {
            expect(readStatus, findsNothing);
            final next = paintedPlateBearing(t);
            expect(
              next * turn.sign,
              greaterThanOrEqualTo(bearing * turn.sign - .0001),
              reason: 'The plate returned toward its old bearing at frame $frame',
            );
            bearing = next;
            for (final entry in readings.entries) {
              if (find.text('Beat ${entry.key}').evaluate().isEmpty) continue;
              final read = entry.value;
              final delta = paintedBitPosition(t, carriesToken: read.token) - center;
              final approach = delta.dx * read.direction.dx + delta.dy * read.direction.dy;
              if (approach < -.015) {
                approached.add(entry.key);
                expect(
                  bearing,
                  closeTo(read.before, .0001),
                  reason: 'The bit is still approaching CLK',
                );
              } else if (approach > .08) {
                if ((bearing - read.before).abs() > .01 && turned.add(entry.key)) {
                  expect(counterclockwiseFace(), read.turn < 0);
                }
              }
            }
            if (result.evaluate().isNotEmpty) break;
            await t.pump(const Duration(milliseconds: 4));
          }
          expect(result, findsOneWidget);
          expect(approached, readings.keys.toSet());
          expect(turned, readings.keys.toSet());
          expect(bearing, closeTo(turn, .0001));
          expect(counterclockwiseFace(), turn < 0);
          await t.tap(find.byTooltip('Rewind'));
          await t.pump();
          expect(counterclockwiseFace(), !clockwise);
        },
      );
    }

    testWidgets('${style.name} carries the moving bit along West at every speed', (t) async {
      final sheet = MazeSheet.atSlot(6);
      final layout = MazeBoardLayout(sheet);
      final clock = layout.point(const Cell(3, 3));
      final axis = layout.plateOrigin + layout.rim.center;
      final build = finalStateBuilds[sheet.progressId]!;
      final deliveryFrames = <int>[];
      for (final speed in [1, 2, 4]) {
        await t.pumpWidget(const SizedBox.shrink());
        await openSheet(t, sheet, style, reduceMotion: false);
        for (final fit in build.fits) {
          await replayFit(t, fit);
        }
        await settleArtworkFit(t);
        await setPlaybackSpeed(t, speed);
        await t.tap(find.byTooltip('Play'));
        await t.pump();
        final frameDuration = Duration(milliseconds: 4 ~/ speed);
        final replay = find.byTooltip('Play Again');
        var movedDuringTurn = false;
        var sawClockApproach = false;
        var frames = 0;
        for (; frames < 1800 && replay.evaluate().isEmpty; frames++) {
          if (find.text('Beat 3').evaluate().isNotEmpty) {
            final position = paintedBitPosition(t);
            final angle = paintedPlateBearing(t);
            final relative = position - axis;
            final unturned = axis + Offset.fromDirection(relative.direction - angle, relative.distance);
            if (angle == 0 && position.dx < clock.dx - .015) {
              sawClockApproach = true;
            }
            if (angle > .025) {
              expect(unturned.dy, closeTo(clock.dy, .01));
              expect(unturned.dx, greaterThan(clock.dx));
              movedDuringTurn = true;
            }
          }
          await t.pump(frameDuration);
        }
        expect(replay, findsOneWidget);
        expect(sawClockApproach, isTrue);
        expect(movedDuringTurn, isTrue);
        expect(find.byKey(const ValueKey('maze-delivery-result')), findsOneWidget);
        deliveryFrames.add(frames);
      }
      expect(deliveryFrames.reduce(math.max) - deliveryFrames.reduce(math.min), lessThanOrEqualTo(1));
    });

    testWidgets('${style.name} keeps the held bit on the turning coil', (t) async {
      final sheet = timedPassages.sheets[2];
      final layout = MazeBoardLayout(sheet);
      const coil = Cell(8, 3);
      final run = fitPieces(sheet, [(BuildTool.delayCoil, coil, 1)]);
      for (var beat = 0; beat < 7; beat++) {
        run.step();
      }
      expect(run.pulses.first.heldInCoil, isTrue);

      await openSheet(t, sheet, style, reduceMotion: false);
      await replayFit(t, (BuildTool.delayCoil, coil, 1));
      await settleArtworkFit(t);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      await pumpToBeat(t, 8);
      await t.pump(JunctionMazeRoom.beatDurationFor(sheet) * .2);
      expect(find.text('Beat 8'), findsOneWidget);
      final bearing = paintedPlateBearing(t);
      expect(bearing, inExclusiveRange(0, math.pi / 2));
      // The held bit is still one cell east of the axle in the plate's frame.
      final axis = layout.point(const Cell(7, 3));
      final badge = axis + Offset.fromDirection(bearing);
      final board = find.byKey(const ValueKey('maze-fibers'));
      final canvas = TestRecordingCanvas();
      t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
      final projection = boardPaintProjection(t);
      final expected = projection(badge);
      var transform = Matrix4.identity();
      final stack = <Matrix4>[];
      final centers = <Offset>[];
      for (final entry in canvas.invocations) {
        final call = entry.invocation;
        final args = call.positionalArguments;
        switch (call.memberName) {
          case #save:
          case #saveLayer:
            stack.add(transform.clone());
          case #restore:
            transform = stack.removeLast();
          case #translate:
            transform.translateByDouble(args[0] as double, args[1] as double, 0, 1);
          case #rotate:
            transform.rotateZ(args[0] as double);
          case #scale:
            final x = args[0] as double;
            transform.scaleByDouble(x, args[1] as double? ?? x, 1, 1);
          case #drawCircle:
            if (args[1] == .20) {
              centers.add(MatrixUtils.transformPoint(transform, args[0] as Offset));
            }
        }
      }
      expect(centers, contains(predicate<Offset>((point) => (point - expected).distance < 1)));
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
    });

    testWidgets('${style.name} briefly outlines T1 at pickup', (t) async {
      final sheet = MazeSheet.atSlot(2);
      final layout = MazeBoardLayout(sheet);
      await openSheet(t, sheet, style, reduceMotion: false);
      await replayFit(t, routes[2]!.first.fits.single);
      await settleArtworkFit(t);
      const token = Cell(1, 0);
      expect(hasHalo(t, style, layout, token), isFalse);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final beat = JunctionMazeRoom.beatDurationFor(sheet);
      await pumpToBeat(t, 3);
      await t.pump(beat * .25);
      expect(hasHalo(t, style, layout, token), isFalse);
      await t.pump(beat * .55);
      expect(hasHalo(t, style, layout, token), isTrue);
      await t.pump(beat * 2);
      expect(hasHalo(t, style, layout, token), isFalse);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
    });

    final ferry = railBuilds.first.first;
    for (final (sheet, fits, junctions, beats) in [
      for (final slot in [1, 3, 6, 11])
        (
          MazeSheet.atSlot(slot),
          routes[slot]!.first.fits,
          routes[slot]!.first.junctions,
          routes[slot]!.first.beats,
        ),
      (slidingPlates.sheets.first, ferry.fits, ferry.junctions, ferry.beats),
    ]) {
      testWidgets(
        '${style.name} plays ${sheet.title} at one beat per interval with Reduce Motion',
        (t) async {
          await openSheet(t, sheet, style);
          for (final action in fits) {
            await replayFit(t, action);
          }
          for (final (cell, taps) in junctions) {
            for (var i = 0; i < taps; i++) {
              await t.tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
              await t.pump();
            }
          }

          final beat = JunctionMazeRoom.beatDurationFor(sheet);
          await t.tap(find.byTooltip('Play'));
          await t.pump();
          const lastMillisecond = Duration(milliseconds: 1);
          await t.pump(beat - lastMillisecond);
          expect(find.text('Beat 1'), findsOneWidget);
          await t.pump(lastMillisecond);
          for (var n = 2; n < beats; n++) {
            expect(find.text('Beat $n'), findsOneWidget);
            await t.pump(beat);
          }
          expect(
            find.byKey(const ValueKey('maze-delivery-result')),
            findsOneWidget,
          );
          expect(find.byTooltip('Play Again'), findsOneWidget);
        },
      );
    }

    testWidgets('${style.name} keeps side taps on Play away from speed', (t) async {
      addTearDown(() => t.binding.setSurfaceSize(null));
      for (final size in [const Size(568, 320), const Size(950, 430)]) {
        await t.binding.setSurfaceSize(size);
        await t.pumpWidget(const SizedBox.shrink());
        await openSheet(t, MazeSheet.atSlot(1), style);
        await replayFit(t, routes[1]!.first.fits.single);
        final play = t.getRect(find.byTooltip('Play'));
        final speed = t.getRect(find.byTooltip('Playback speed 1×'));
        final edge = play.centerRight - const Offset(1, 0);

        Future<void> tapPlay(Offset point, String next) async {
          await t.tapAt(point);
          await t.pump();
          expect(find.byTooltip('Playback speed 1×'), findsOneWidget);
          expect(t.getRect(find.byTooltip(next)), play);
        }

        // This spot used to be inside the multiplier's tap target.
        await tapPlay(play.centerLeft + const Offset(50, 0), 'Pause');
        await tapPlay(edge, 'Play');
        await tapPlay(play.centerLeft + const Offset(1, 0), 'Pause');
        await t.pump(const Duration(seconds: 10));
        expect(t.getRect(find.byTooltip('Play Again')), play);
        await tapPlay(edge, 'Pause');

        await t.tapAt(speed.centerLeft + const Offset(1, 0));
        await t.pump();
        expect(t.getRect(find.byTooltip('Playback speed 2×')), speed);
        expect(t.getRect(find.byTooltip('Pause')), play);
        await t.tap(find.byTooltip('Rewind'));
        await t.pump();
      }
    });

    testWidgets(
      '${style.name} applies every speed to the current playback beat',
      (t) async {
        final sheet = MazeSheet.atSlot(1);
        await openSheet(t, sheet, style, reduceMotion: false);
        await replayFit(t, routes[1]!.last.fits.single);

        Finder speedButton(String label) =>
            find.widgetWithText(IconButton, label);
        final play = find.byTooltip('Play');
        await t.tap(speedButton('1×'));
        await t.pump();
        expect(speedButton('2×'), findsOneWidget);
        expect(play, findsOneWidget);
        await t.tap(play);
        await t.pump();

        await pumpToBeat(t, 3);
        const frame = Duration(milliseconds: 18);
        Future<void> expectTravel(num speed) async {
          final start = paintedBitPosition(t);
          await t.pump(frame);
          final delta = paintedBitPosition(t) - start;
          expect(delta.dx, closeTo(-.1 * speed, .002));
          expect(delta.dy, closeTo(0, .002));
        }

        await expectTravel(2);
        for (final (nextLabel, nextSpeed) in [
          ('4×', 4),
          ('¼×', 0.25),
          ('½×', 0.5),
          ('1×', 1),
        ]) {
          final before = paintedBitPosition(t);
          await t.tap(find.byTooltip(RegExp('^Playback speed ')));
          await t.pump();
          expect(speedButton(nextLabel), findsOneWidget);
          expect(paintedBitPosition(t), before);
          await expectTravel(nextSpeed);
        }
        await t.tap(find.byTooltip('Rewind'));
        await t.pump();
      },
    );

    testWidgets('${style.name} pause preserves the rest of a fiber beat', (
      t,
    ) async {
      final sheet = MazeSheet.atSlot(1);
      await openSheet(t, sheet, style, reduceMotion: false);
      await replayFit(t, routes[1]!.first.fits.single);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      const lastMillisecond = Duration(milliseconds: 1);
      final layout = MazeBoardLayout(sheet);
      final exit = layout.joint(const Cell(4, 1), const Cell(3, 1));
      final halfBeat = JunctionMazeRoom.beatDurationFor(sheet) *
          ((exit - layout.point(sheet.source)).distance / 2);
      await t.pump(halfBeat);
      expect(find.text('Beat 1'), findsOneWidget);

      await t.tap(find.byTooltip('Pause'));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      await t.pump(halfBeat - lastMillisecond);
      expect(find.text('Beat 1'), findsOneWidget);
      await t.pump(lastMillisecond * 2);
      expect(find.text('Beat 2'), findsOneWidget);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
    });

    testWidgets(
      '${style.name} keeps both socket outlines and the installed fiber visible until rewind',
      (t) async {
        final sheet = MazeSheet.atSlot(5);
        final layout = MazeBoardLayout(sheet);
        await openSheet(t, sheet, style);
        final center = layout.point(const Cell(8, 3));
        final empty = layout.point(const Cell(7, 7));
        const edge = Offset(-.17, -MazeBoardLayout.socketWidth / 2);
        Future<Color> sample(Offset point) => sampleBoard(t, layout, point);
        final background = await sample(empty);
        await t.tap(find.byKey(const ValueKey('fit-8-3')));
        await t.pump();
        final editingFiber = await sample(center);
        final emptyOutline = await sample(empty + edge);
        final filledOutline = await sample(center + edge);
        expect(emptyOutline, isNot(background));
        expect(filledOutline, isNot(background));

        await t.tap(find.byTooltip('Play'));
        await t.pump();
        final runningFiber = await sample(center);
        expect(runningFiber, isNot(editingFiber));
        expect(runningFiber, isNot(background));
        if (style.usesEnamel) {
          expect(runningFiber, style.routeInk);
        } else {
          expect(runningFiber.r, greaterThan(runningFiber.g));
        }
        expect(runningFiber, await sample(layout.point(const Cell(7, 3))));
        expect(await sample(empty), background);
        final ghost = await sample(empty + edge);
        expectFaintOutline(ghost, emptyOutline, background);
        expectFaintOutline(await sample(center + edge), filledOutline, background);

        await t.tap(find.byTooltip('Pause'));
        await t.pump();
        expect(await sample(center), runningFiber);
        expect(await sample(empty + edge), ghost);
        expectFaintOutline(await sample(center + edge), filledOutline, background);
        await t.tap(find.byTooltip('Play'));
        await t.pump();
        await t.pump(JunctionMazeRoom.beatDurationFor(sheet) * 60);
        expect(find.byTooltip('Play Again'), findsOneWidget);
        expect(await sample(empty + edge), ghost);
        expectFaintOutline(await sample(center + edge), filledOutline, background);
        await t.tap(find.byTooltip('Rewind'));
        await t.pump();
        expect(await sample(center), editingFiber);
        expect(await sample(empty + edge), emptyOutline);
        expect(await sample(center + edge), filledOutline);
      },
    );
    final crossingSheet = allMazeSheets.firstWhere((s) => s.crossingMounts.isNotEmpty);
    for (final (sheet, cell, pathSocket) in [
      (crossingSheet, crossingSheet.crossingMounts.first, true),
      (materialsLab.sheets.first, const Cell(3, 1), false),
      (MazeSheet.atSlot(11), const Cell(4, 2), true),
    ]) {
      testWidgets('${style.name} uses playback outlines only for path sockets on ${sheet.title}', (t) async {
        final layout = MazeBoardLayout(sheet);
        await openSheet(t, sheet, style);
        final half = MazeBoardLayout.socketWidth * layout.faceScale(cell, .36, 1) / 2;
        final edge = layout.point(cell) - Offset(.14, half);
        final editing = await sampleBoard(t, layout, edge);
        await t.tap(find.byTooltip('Play'));
        await t.pump();
        final ghost = await sampleBoard(t, layout, edge);
        final background = await sampleBoard(t, layout, edge - const Offset(0, .09));
        if (pathSocket) {
          expectFaintOutline(ghost, editing, background);
        } else {
          expect(editing, isNot(background));
          expect(ghost, background);
        }
        await t.tap(find.byTooltip('Rewind'));
        await t.pump();
        expect(await sampleBoard(t, layout, edge), editing);
      });
    }
    testWidgets('${style.name} keeps the clock face clear of a socket outline', (t) async {
      final sheet = MazeSheet.atSlot(3);
      final fit = routes[3]!.last.fits.single;
      await openSheet(t, sheet, style);
      await replayFit(t, fit);
      await settleArtworkFit(t);
      final size = t.getSize(find.byKey(const ValueKey('maze-fibers')));
      final layout = MazeBoardLayout(sheet).fittedTo(size);
      final project = boardPaintProjection(t);
      final pitch = (project(const Offset(1, 0)) - project(Offset.zero)).distance;
      final scale = layout.fittingScale(fit.$2, pitch, FiberPart.clock);
      final edge = layout.point(fit.$2) + const Offset(-.51, -.25) * scale;
      final editing = await sampleBoard(t, layout, edge);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      expect(await sampleBoard(t, layout, edge), editing);
    });

    testWidgets('${style.name} drops the socket outline when NOT fills a shared socket', (t) async {
      final sheet = MazeSheet.atSlot(11);
      final layout = MazeBoardLayout(sheet);
      const cell = Cell(4, 2);
      final width = MazeBoardLayout.socketWidth * layout.faceScale(cell, .36, 1);
      final socket = RRect.fromRectAndRadius(
        Rect.fromCenter(center: layout.localPoint(cell - sheet.west.origin), width: width, height: width),
        const Radius.circular(.13),
      );
      bool paintsSocket() {
        final board = find.byKey(const ValueKey('maze-fibers'));
        final canvas = TestRecordingCanvas();
        t.widget<CustomPaint>(board).painter!.paint(canvas, t.getSize(board));
        return canvas.invocations.any((call) =>
            call.invocation.memberName == #drawRRect &&
            call.invocation.positionalArguments.first == socket);
      }

      await openSheet(t, sheet, style);
      await replayFit(t, (BuildTool.invert, cell, 1));
      expect(paintsSocket(), isTrue);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      expect(paintsSocket(), isFalse);
    });
    testWidgets('${style.name} shows equipped radio stations and clears their empty mounts during playback', (
      t,
    ) async {
      final sheet = allMazeSheets.firstWhere((s) => s.number == '3.1');
      final layout = MazeBoardLayout(sheet);
      await openSheet(t, sheet, style);
      Future<Color> border(Cell cell) => sampleBoard(
        t,
        layout,
        layout.point(cell) -
            Offset(0, MazeBoardLayout.radioBadgeSize.height / 2),
      );
      const tx = Cell(4, 2), rx = Cell(8, 2), vacant = Cell(8, 0);
      final socket = await border(vacant);
      await t.tap(find.byKey(const ValueKey('fit-8-2')));
      await t.pump();
      final transmitter = await border(tx);
      final receiver = await border(rx);
      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final background = await sampleBoard(
        t,
        layout,
        layout.point(const Cell(5, 0)),
      );
      expect(socket, isNot(background));
      expect(await border(tx), transmitter);
      expect(await border(rx), receiver);
      expect(await border(vacant), background);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
      expect(await border(vacant), socket);
    });
  }
}

void expectFaintOutline(Color ghost, Color editing, Color background) {
  double difference(Color color) => [
    (color.r - background.r).abs(),
    (color.g - background.g).abs(),
    (color.b - background.b).abs(),
  ].reduce(math.max);
  expect(difference(ghost), greaterThan(.12));
  expect(difference(ghost), lessThan(difference(editing)));
}
