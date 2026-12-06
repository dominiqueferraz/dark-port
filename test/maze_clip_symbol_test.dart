import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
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

  testWidgets('installed clips show the tray face and arrow at each heading', (
    t,
  ) async {
    final sheet = MazeSheet.atSlot(3);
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
          final side = t.getSize(target).width * MazeBoardLayout.deviceScale;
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
