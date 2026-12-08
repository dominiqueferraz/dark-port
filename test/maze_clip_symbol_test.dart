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

  test('every CLK mount cycles through both inputs on every moving target', () {
    for (final sheet in {...puzzleSet.sheets, ...branchingPassages.sheets, doubleSpiral}) {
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
          final firstTarget = run.clockTargetAt(cell);
          final firstHeading = run.readerAt(cell)!.heading;
          final start = targets.indexOf(firstTarget);
          expect(start, isNonNegative);
          for (var i = 0; i < targets.length; i++) {
            for (final heading in [firstHeading, (firstHeading + 2) % 4]) {
              expect(run.readerAt(cell)!.heading, heading);
              expect(run.clockTargetAt(cell), targets[(start + i) % targets.length]);
              expect(run.fit(cell, BuildTool.clock), isTrue);
            }
          }
          expect(run.clockTargetAt(cell), firstTarget);
          expect(run.readerAt(cell)!.heading, firstHeading);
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
    expect(launch.clockReads, [(target: 1, input: 1)]);
    expect(launch.rotations, [0, 1]);
  });

  testWidgets('the tray identifies each installed clock and clears its entry on Erase', (t) async {
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: MazeSheet.atSlot(6))));
    expect(find.text('Clock targets'), findsNothing);
    await t.tap(find.byKey(const ValueKey('tool-clock')));
    await t.pump();
    for (final position in ['6-2', '15-3']) {
      await t.tap(find.byKey(ValueKey('fit-$position')));
      await t.pump();
    }
    final west = find.widgetWithText(TextButton, 'West plate');
    final east = find.widgetWithText(TextButton, 'East plate');
    expect(find.descendant(of: west, matching: find.text('G3')), findsOneWidget);
    expect(find.descendant(of: east, matching: find.text('P4')), findsOneWidget);
    await t.tap(east);
    await t.pump();
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const ValueKey('fit-15-3')));
      await t.pump();
    }
    expect(east, findsNothing);
    expect(find.descendant(of: west, matching: find.text('P4')), findsOneWidget);
    await t.tap(find.byTooltip('Erase'));
    await t.pump();
    expect(find.text('Clock targets'), findsNothing);
  });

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
