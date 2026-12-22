import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/group_builds.dart';
import 'support/maze_replay.dart' show assemble, reverseClock;

Future<ByteData> pixels(void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(96, 96);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every CLK mount cycles through both turn directions on each available target', () {
    for (final sheet in allMazeSheets) {
      final run = JunctionMaze(sheet: sheet);
      final targets = [
        for (var i = 0; i < run.rotations.length; i++)
          if (i >= sheet.plates.length || sheet.plates[i].rotates) i,
      ];
      expect(targets.map(sheet.targetMark).toSet(), hasLength(targets.length));
      for (var y = 0; y < sheet.height; y++) {
        for (var x = 0; x < sheet.width; x++) {
          final cell = Cell(x, y);
          if (run.readerAt(cell)?.part == FiberPart.clock) {
            expect(run.fit(cell, BuildTool.clock), isFalse);
            expect(targets, contains(run.clockTargetAt(cell)));
            continue;
          }
          if (!run.fit(cell, BuildTool.clock)) continue;
          final allowed = sheet.clockTargetsAt(cell);
          final firstTarget = run.clockTargetAt(cell);
          final firstHeading = run.readerAt(cell)!.heading;
          final start = allowed.indexOf(firstTarget);
          expect(start, isNonNegative);
          for (var i = 0; i < allowed.length; i++) {
            for (final clockwise in [true, false]) {
              expect(run.readerAt(cell)!.heading, firstHeading);
              expect(run.readerAt(cell)!.clockwise, clockwise);
              expect(run.clockTargetAt(cell), allowed[(start + i) % allowed.length]);
              expect(run.fit(cell, BuildTool.clock), isTrue);
            }
          }
          expect(run.clockTargetAt(cell), firstTarget);
          expect(run.readerAt(cell)!.heading, firstHeading);
          if (allowed.length > 1) {
            for (var i = 1; i <= allowed.length; i++) {
              final target = allowed[(start + i) % allowed.length];
              expect(run.fit(cell, BuildTool.clock, clockEdit: ClockEdit.changeTarget), isTrue);
              expect(run.clockMarkAt(cell), sheet.targetMark(target));
              expect(run.readerAt(cell)!.heading, firstHeading);
            }
          } else {
            expect(
              run.clockMarkAt(cell),
              targets.length == 1 ? isNull : sheet.targetMark(firstTarget),
            );
          }
          expect(run.fit(cell, BuildTool.clock, clockEdit: ClockEdit.reverseTurn), isTrue);
          expect(run.readerAt(cell)!.clockwise, isFalse);
          expect(run.clockTargetAt(cell), firstTarget);
          expect(run.dropFitting(cell, null), isTrue);
        }
      }
    }
  });

  test('a clock keeps its chosen target when moved, rewound and fired', () {
    final run = assemble(12, routes[12]!.first);
    for (final (tool, at, _) in routes[12]!.first.fits) {
      if (tool == BuildTool.clock) run.dropFitting(at, null);
    }
    const cell = Cell(7, 3), neighbor = Cell(6, 3);
    expect(run.sheet.initialClockTargetAt(neighbor), 0);
    for (var i = 0; i < 4; i++) {
      expect(run.fit(cell, BuildTool.clock), isTrue);
    }
    expect(run.dropFitting(cell, neighbor), isTrue);
    final launch = JunctionMaze.fromBuild(run.build);
    expect(launch.readerAt(neighbor)!.heading, 0);
    expect(launch.readerAt(neighbor)!.clockwise, isFalse);
    expect(launch.clockTargetAt(neighbor), 1);
    while (launch.ending == null && launch.clockReads.isEmpty && launch.beat < 40) {
      launch.step();
    }
    final read = launch.clockReads.single;
    expect((read.at, read.target, read.input, read.turn), (neighbor, 1, 1, -1));
    expect(launch.rotations, [0, -1]);
  });

  test('moving a clock between ordinary and wired sites preserves its turn', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(19));
    const left = Cell(1, 3), lower = Cell(6, 6), upperLead = Cell(4, 0);
    expect(run.fit(left, BuildTool.clock), isTrue);
    reverseClock(run, left);
    expect(run.dropFitting(left, lower), isTrue);
    expect(run.readerAt(lower)!.clockwise, isFalse);
    expect(run.clockTargetAt(lower), 3);
    expect(run.dropFitting(lower, upperLead), isTrue);
    expect(run.readerAt(upperLead)!.clockwise, isFalse);
    expect(run.clockTargetAt(upperLead), 3);
    expect(run.sheet.clockTargetsAt(upperLead), [2, 3]);
    expect(
      run.fit(upperLead, BuildTool.clock, clockEdit: ClockEdit.changeTarget),
      isTrue,
    );
    expect(run.clockTargetAt(upperLead), 2);
  });

  for (final style in SheetStyle.playerThemes) {
    testWidgets(
      '${style.name} fits and aims a clock on an ordinary Twin Needles lead',
      (t) async {
        await openSheet(t, MazeSheet.atSlot(19), style);
        final clock = find.byKey(const ValueKey('tool-clock'));
        final site = find.byKey(const ValueKey('fit-4-0'));
        await t.ensureVisible(clock);
        await t.tap(clock);
        await t.pump();
        await t.tap(site);
        await t.pump();
        expect(t.getSemantics(site).hint, 'A 1 from either side turns A in the selected direction');
        expect(t.getSemantics(site).value, 'Clockwise');
        await t.tap(site);
        await t.pump();
        await t.tap(site);
        await t.pump();
        expect(t.getSemantics(site).hint, 'A 1 from either side turns B in the selected direction');
        expect(t.getSemantics(site).value, 'Clockwise');
      },
    );

    testWidgets('${style.name} changes CLK targets on the board and keeps the tray for stock', (t) async {
      final sheet = MazeSheet.atSlot(24);
      await openSheet(t, sheet, style);
      final tray = find.byKey(const ValueKey('tray-frame'));
      final clock = find.byKey(const ValueKey('tool-clock'));
      final mount = find.byKey(const ValueKey('fit-14-1'));

      await t.tap(clock);
      await t.pump();
      await t.tap(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 from either side turns W in the selected direction');
      expect(t.getSemantics(mount).value, 'Clockwise');
      expect(find.descendant(of: tray, matching: find.text('Clock targets')), findsNothing);

      for (final (mark, direction) in [
        ('W', 'Counterclockwise'),
        ('E', 'Clockwise'),
        ('E', 'Counterclockwise'),
        ('W', 'Clockwise'),
      ]) {
        await t.tap(mount);
        await t.pump();
        expect(t.getSemantics(mount).hint, 'A 1 from either side turns $mark in the selected direction');
        expect(t.getSemantics(mount).value, direction);
      }
      await t.longPress(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 from either side turns W in the selected direction');
      expect(t.getSemantics(mount).value, 'Counterclockwise');

      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final trayButtons = find.descendant(of: tray, matching: find.byType(TextButton));
      expect(trayButtons, findsNWidgets(sheet.stock.length));
      expect(t.widget<TextButton>(clock).onPressed, isNull);
      await t.tap(find.byTooltip('Pause'));
      await t.pump();
      expect(trayButtons, findsNWidgets(sheet.stock.length));
      expect(t.widget<TextButton>(clock).onPressed, isNull);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
      expect(t.widget<TextButton>(clock).onPressed, isNotNull);
      expect(t.getSemantics(mount).hint, 'A 1 from either side turns W in the selected direction');
      expect(t.getSemantics(mount).value, 'Counterclockwise');
    });
  }

  testWidgets('T1 uses the receiver badge height at each text scale', (t) async {
    const token = TerminalBadge(FiberPart.token);
    const receiver = TerminalBadge(FiberPart.receiver);
    for (final scale in [1.0, 2.0]) {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const Center(child: Row(children: [token, receiver])),
          ),
        ),
      );
      expect(t.getSize(find.byWidget(token)), t.getSize(find.byWidget(receiver)));
    }
  });

  testWidgets('logic parts share a square face and have distinct circuit marks', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      final upright = <BuildTool, Set<int>>{};
      for (var heading = 0; heading < 4; heading++) {
        final marks = <Set<int>>[];
        for (final tool in BuildTool.values.where(
          (tool) => tool.gate || tool.memoryClip || tool == BuildTool.invert,
        )) {
          final icon = MazeToolIcon(tool, heading: heading, style: style);
          await t.pumpWidget(MaterialApp(home: Center(child: icon)));
          final drawing = t.widget<CustomPaint>(
            find.descendant(of: find.byWidget(icon), matching: find.byType(CustomPaint)),
          ).painter!;
          final bitmap = (await t.runAsync(() => pixels(
            (canvas) => drawing.paint(canvas, const Size.square(96)),
          )))!;
          int pixel(int x, int y) => bitmap.getUint32(4 * (96 * y + x));
          for (final x in [17, 79]) {
            for (final y in [17, 79]) {
              expect(pixel(x, y), (style.fittingFaceInk.toARGB32() << 8 & 0xffffffff) | 255);
            }
          }
          final mark = {
            for (var y = 18; y < 78; y++)
              for (var x = 18; x < 78; x++)
                if (pixel(x, y) == 0xffffffff) 96 * y + x,
          };
          expect(mark.length, greaterThan(200));
          for (final previous in marks) {
            expect(mark.union(previous).difference(mark.intersection(previous)).length,
                greaterThan(80), reason: '$tool facing $heading');
          }
          if (tool.memoryClip) {
            expect(mark, upright.putIfAbsent(tool, () => mark));
          }
          marks.add(mark);
        }
      }
    }
  });

  testWidgets('the marked CLK face keeps its lettering and logo apart', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      final ink = Colors.white;
      final argb = ink.toARGB32();
      final rgb = [(argb >> 16) & 255, (argb >> 8) & 255, argb & 255];
      Set<int>? upright;
      for (var heading = 0; heading < 4; heading++) {
        final icon = MazeToolIcon(
          BuildTool.clock,
          style: style,
          heading: heading,
          clockMark: 'W',
        );
        await t.pumpWidget(MaterialApp(home: Center(child: icon)));
        final drawing = t
            .widget<CustomPaint>(
              find.descendant(
                of: find.byWidget(icon),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!;
        final mask = (await t.runAsync(() async {
          final bitmap = await pixels(
            (canvas) => drawing.paint(canvas, const Size.square(96)),
          );
          return {
            for (var i = 0; i < 96 * 96; i++)
              if ((Offset(i % 96 + .5, i ~/ 96 + .5) - const Offset(48, 48))
                          .distance <
                      42 &&
                  // Exclude the white outlines on the two fiber arrows.
                  (heading.isEven ? (i % 96 - 47.5).abs() : (i ~/ 96 - 47.5).abs()) < 37 &&
                  bitmap.getUint8(4 * i + 3) == 255 &&
                  [0, 1, 2].every((c) => bitmap.getUint8(4 * i + c) == rgb[c]))
                i,
          };
        }))!;
        // The shared face is 84 pixels across at this scale.
        expect(mask.where((i) => i % 96 < 49), hasLength(greaterThan(50)));
        expect(mask.where((i) => i % 96 > 52), hasLength(greaterThan(50)));
        expect(mask.where((i) => i % 96 >= 49 && i % 96 <= 52), isEmpty);
        expect(
          mask.every(
            (i) =>
                (Offset(i % 96 + .5, i ~/ 96 + .5) - const Offset(48, 48))
                    .distance <
                37,
          ),
          isTrue,
        );
        if (upright != null) expect(mask, upright);
        upright = mask;
      }
    }
  });

  testWidgets('installed clips show the tray face and direction mark at each heading', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      for (final tool in [BuildTool.clock, BuildTool.invert, BuildTool.xor]) {
        final sheet = tool.gate
            ? allMazeSheets.singleWhere((s) => s.progressId == 'memory-change-detector')
            : MazeSheet.atSlot(9);
        final mounts = tool.gate
            ? const [(Cell(6, 2), 0)]
            : const [(Cell(6, 0), 0), (Cell(5, 1), 1)];
        for (final (cell, axis) in mounts) {
          // The face stays upright on vertical fiber. Only its tips turn.
          CustomPainter? verticalClock;
          if (tool == BuildTool.clock && axis == 1) {
            final icon = MazeToolIcon(tool, heading: axis, style: style);
            await t.pumpWidget(MaterialApp(home: Center(child: icon)));
            verticalClock = t.widget<CustomPaint>(find.descendant(
              of: find.byWidget(icon), matching: find.byType(CustomPaint),
            )).painter!;
          }
          await t.pumpWidget(
            MaterialApp(
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(
                  key: ValueKey((style, tool, axis)),
                  sheet: sheet,
                ),
              ),
            ),
          );
          await settleArtworkFit(t);
          final tray = find.byKey(ValueKey('tool-${tool.name}'));
          final trayPainter = t
              .widget<CustomPaint>(
                find
                    .descendant(of: tray, matching: find.byType(CustomPaint))
                    .last,
              )
              .painter!;
          await t.ensureVisible(tray);
          await t.tap(tray);
          await t.pump();
          final target = find.byKey(ValueKey('fit-${cell.x}-${cell.y}'));
          final board = find.byKey(const ValueKey('maze-fibers'));
          final center = t.getCenter(target) - t.getTopLeft(board);
          final pitch = t.getSize(target).width;
          final side = pitch * MazeBoardLayout(sheet).fittingScale(cell, pitch, tool.part);
          final headings = tool.gate ? [0, 1, 2, 3] : [axis, axis + 2];
          for (final facing in headings) {
            await t.tap(target);
            await t.pump();
            final drawing = t.widget<CustomPaint>(board).painter!;
            final size = t.getSize(board);
            final match = await t.runAsync(() async {
              final reference = await pixels((canvas) {
                canvas.translate(48, 48);
                if (tool == BuildTool.clock) {
                  if (facing >= 2) canvas.scale(-1, 1);
                } else {
                  canvas.rotate(facing * math.pi / 2);
                }
                canvas.translate(-48, -48);
                (verticalClock ?? trayPainter).paint(canvas, const Size.square(96));
              });
              final installed = await pixels((canvas) {
                canvas.translate(48, 48);
                canvas.scale(96 / side);
                canvas.translate(-center.dx, -center.dy);
                drawing.paint(canvas, size);
              });
              var compared = 0, matched = 0;
              for (var i = 0; i < reference.lengthInBytes; i += 4) {
                // Outside the opaque symbol the board shows the underlying fiber.
                if (reference.getUint8(i + 3) < 250) continue;
                compared++;
                if ([0, 1, 2].every(
                  (c) =>
                      (reference.getUint8(i + c) - installed.getUint8(i + c))
                          .abs() <
                      16,
                )) {
                  matched++;
                }
              }
              expect(compared, greaterThan(1000));
              return matched / compared;
            });
            expect(
              match,
              greaterThan(.98),
              reason: '${style.name} $tool facing $facing',
            );
          }
        }
      }
    }
  });
}
