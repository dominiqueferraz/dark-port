import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:dark_port/watercolour_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart';
import 'support/maze_replay.dart' show reverseClock;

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
  setUpAll(WatercolourArt.load);

  test('every CLK mount cycles through both arrows on each available target', () {
    for (final sheet in {...allMazeSheets, doubleSpiral}) {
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
            for (final heading in [firstHeading, (firstHeading + 2) % 4]) {
              expect(run.readerAt(cell)!.heading, heading);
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
          expect(run.fit(cell, BuildTool.clock, clockEdit: ClockEdit.reverseArrow), isTrue);
          expect(run.readerAt(cell)!.heading, (firstHeading + 2) % 4);
          expect(run.clockTargetAt(cell), firstTarget);
          expect(run.dropFitting(cell, null), isTrue);
        }
      }
    }
  });

  test('a clock keeps its chosen target when moved, rewound and fired', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(6));
    const cell = Cell(6, 2), neighbor = Cell(6, 1);
    expect(run.sheet.initialClockTargetAt(neighbor), 0);
    for (var i = 0; i < 4; i++) {
      expect(run.fit(cell, BuildTool.clock), isTrue);
    }
    expect(run.dropFitting(cell, neighbor), isTrue);
    final launch = JunctionMaze.fromBuild(run.build);
    expect(launch.readerAt(neighbor)!.heading, 3);
    expect(launch.clockTargetAt(neighbor), 1);
    while (launch.ending == null && launch.clockReads.isEmpty && launch.beat < 40) {
      launch.step();
    }
    expect(launch.clockReads, [(at: neighbor, target: 1, input: 1, turn: 1)]);
    expect(launch.rotations, [0, 1]);
  });

  test('moving a Twin Needles clock keeps its arrow setting and adopts the new mount target', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(19));
    const left = Cell(1, 3), lower = Cell(6, 6);
    expect(run.fit(left, BuildTool.clock), isTrue);
    reverseClock(run, left);
    expect(run.readerAt(left)!.heading, 2);
    expect(run.dropFitting(left, lower), isTrue);
    expect(run.readerAt(lower)!.heading, 2);
    expect(run.clockTargetAt(lower), 3);
    expect(run.fit(lower, BuildTool.clock), isTrue);
    expect(run.clockTargetAt(lower), 3);
  });

  for (final style in SheetStyle.playerThemes) {
    testWidgets('${style.name} changes CLK targets on the board and keeps the tray for stock', (t) async {
      await openSheet(t, MazeSheet.atSlot(6), style);
      final tray = find.byKey(const ValueKey('tray-frame'));
      final clock = find.byKey(const ValueKey('tool-clock'));
      final mount = find.byKey(const ValueKey('fit-6-2'));

      await t.tap(clock);
      await t.pump();
      await t.tap(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 turns W clockwise with the arrow and counterclockwise against it');
      expect(t.getSemantics(mount).value, 'Clockwise for southbound 1');
      expect(find.descendant(of: tray, matching: find.text('Clock targets')), findsNothing);

      await t.tap(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 turns E clockwise with the arrow and counterclockwise against it');
      expect(t.getSemantics(mount).value, 'Clockwise for southbound 1');
      await t.longPress(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 turns E clockwise with the arrow and counterclockwise against it');
      expect(t.getSemantics(mount).value, 'Clockwise for northbound 1');
      await t.tap(mount);
      await t.pump();
      expect(t.getSemantics(mount).hint, 'A 1 turns W clockwise with the arrow and counterclockwise against it');
      expect(t.getSemantics(mount).value, 'Clockwise for northbound 1');

      await t.tap(find.byTooltip('Play'));
      await t.pump();
      final trayButtons = find.descendant(of: tray, matching: find.byType(TextButton));
      expect(trayButtons, findsNWidgets(2));
      expect(t.widget<TextButton>(clock).onPressed, isNull);
      await t.tap(find.byTooltip('Pause'));
      await t.pump();
      expect(trayButtons, findsNWidgets(2));
      expect(t.widget<TextButton>(clock).onPressed, isNull);
      await t.tap(find.byTooltip('Rewind'));
      await t.pump();
      expect(t.widget<TextButton>(clock).onPressed, isNotNull);
      expect(t.getSemantics(mount).hint, 'A 1 turns W clockwise with the arrow and counterclockwise against it');
      expect(t.getSemantics(mount).value, 'Clockwise for northbound 1');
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

  testWidgets('player themes preserve each symbol silhouette', (t) async {
    // Compare occupied pixels so changes of ink and paper texture are allowed.
    Future<void> compare(Widget symbol, String name, double minimum) async {
      Set<int>? reference;
      for (final style in SheetStyle.playerThemes) {
        await t.pumpWidget(
          MaterialApp(
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: Center(child: symbol),
            ),
          ),
        );
        final face = find.descendant(
          of: find.byWidget(symbol),
          matching: find.byType(CustomPaint),
        );
        final drawing = t.widget<CustomPaint>(face).painter!;
        final size = t.getSize(face);
        final mask = (await t.runAsync(() async {
          final image = await pixels((canvas) {
            canvas.translate(48, 48);
            canvas.scale(96 / size.longestSide);
            canvas.translate(-size.width / 2, -size.height / 2);
            drawing.paint(canvas, size);
          });
          return {
            for (int i = 0; i < image.lengthInBytes; i += 4)
              if (image.getUint8(i + 3) > 24) i ~/ 4,
          };
        }))!;
        expect(mask.length, greaterThan(100), reason: name);
        if (reference != null) {
          final overlap =
              reference.intersection(mask).length /
              reference.union(mask).length;
          expect(
            overlap,
            greaterThan(minimum),
            reason: '$name in ${style.name}',
          );
        }
        reference ??= mask;
      }
    }

    for (final glyph in SheetGlyph.values) {
      await compare(SheetIcon(glyph), glyph.name, .97);
    }
    for (final tool in BuildTool.values) {
      final settings = tool == BuildTool.junction ? junctionPassages.length : 1;
      for (var setting = 0; setting < settings; setting++) {
        await compare(
          MazeToolIcon(tool, junctionSetting: setting),
          '${tool.name} $setting',
          tool.part != null || tool == BuildTool.junction ? .94 : .7,
        );
      }
    }
    await compare(const TerminalBadge.source(), 'source', .88);
    for (final part in FiberPart.values.where(
      (part) => part.clipTool == null,
    )) {
      await compare(TerminalBadge(part), part.label, .85);
    }
  });

  testWidgets('the marked CLK face keeps its lettering and logo apart', (
    t,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      final ink = style.usesWatercolourPaper ? style.ink : Colors.white;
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

  testWidgets('installed clips show the tray face and arrow at each heading', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(9);
    for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
      for (final tool in [BuildTool.clock, BuildTool.invert]) {
        for (final (cell, axis) in [
          (const Cell(6, 0), 0),
          (const Cell(5, 1), 1),
        ]) {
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
          final tray = find.byKey(ValueKey('tool-${tool.name}'));
          final icon = t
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
          final side = pitch * MazeBoardLayout.deviceScale(pitch);
          for (final facing in [axis, axis + 2]) {
            await t.tap(target);
            await t.pump();
            final drawing = t.widget<CustomPaint>(board).painter!;
            final size = t.getSize(board);
            final match = await t.runAsync(() async {
              final reference = await pixels((canvas) {
                canvas.translate(48, 48);
                canvas.rotate(facing * math.pi / 2);
                canvas.translate(-48, -48);
                icon.paint(canvas, const Size.square(96));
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
