import 'dart:math' as math;
import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('outside hardware clears the entire plate sweep on every sheet', () {
    final problems = <String>[];
    for (final sheet in [...allMazeSheets, doubleSpiral]) {
      final run = JunctionMaze(sheet: sheet);
      final numbered = {
        for (final d in sheet.dispatches) ...[d.source, d.sink],
      };
      final cells = {
        sheet.source,
        ...numbered,
        ...sheet.fixedReaders.keys,
        ...sheet.radioMounts.keys,
        ...sheet.materialMounts.keys,
        ...sheet.opticalPosts,
        ...sheet.switchSites.keys,
        ...sheet.outsideSockets,
        ...sheet.junctions.keys,
        ...sheet.crossingMounts,
        ...sheet.routingSites,
        for (final p in sheet.outside.keys)
          if (sheet.stock.keys.any((tool) => run.canFit(p, tool))) p,
      };
      for (final viewport in [const Size(350, 240), const Size(540, 310)]) {
        final layout = MazeBoardLayout(sheet).fittedTo(viewport);
        final pitch = math.min(
          viewport.width / layout.field.width,
          viewport.height / layout.field.height,
        );
        final scale = MazeBoardLayout.deviceScale(pitch);
        for (final plate in sheet.plates) {
          final drawing = layout.forPlate(plate);
          final rim = drawing.rim.shift(drawing.plateOrigin);
          final bounds = plate.railOffset == null
              ? rim.outerRect
              : rim.outerRect.expandToInclude(
                  rim.outerRect.shift(drawing.railTravel),
                );
          for (final cell in cells.where((p) => !plate.contains(p))) {
            final at = layout.point(cell);
            // Conservative face envelopes include the arrow, even if the
            // player reverses the fitting after the board is laid out.
            final size = sheet.radioMounts.containsKey(cell)
                ? const Size(1.58, 1.12)
                : numbered.contains(cell)
                ? const Size(1.86, 1.40) * scale
                : const Size(1.28, 1.28) * scale;
            var face = Rect.fromCenter(
              center: at,
              width: size.width,
              height: size.height,
            );
            final material = sheet.materialMounts[cell];
            if (material != null) {
              final pitch = layout.materialPoint(const Offset(1, 0)).dx;
              final vertices = [
                for (final tilt in [0, 1]) ...materialFace(material.tool, tilt),
              ];
              final mark = vertices.isEmpty
                  ? Rect.fromCenter(
                      center: Offset.zero,
                      width: material.heading.isEven ? 1.0 : .70,
                      height: material.heading.isEven ? .70 : 1.0,
                    )
                  : (Path()..addPolygon(vertices, true)).getBounds().inflate(.04);
              final bounds = material.opticalOffset == Offset.zero
                  ? mark
                  : mark.expandToInclude(Rect.fromCircle(
                      center: material.opticalOffset, radius: material.apertureRadius));
              face = Rect.fromPoints(at + bounds.topLeft * pitch, at + bounds.bottomRight * pitch);
            }
            final dx = math.max(
              0.0,
              math.max(bounds.left - face.right, face.left - bounds.right),
            );
            final dy = math.max(
              0.0,
              math.max(bounds.top - face.bottom, face.top - bounds.bottom),
            );
            var clearance = Offset(dx, dy).distance;
            if (plate.rotates) {
              final axis = rim.center;
              final x = axis.dx.clamp(face.left, face.right),
                  y = axis.dy.clamp(face.top, face.bottom);
              final sweep =
                  math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;
              clearance = (axis - Offset(x, y)).distance - sweep;
            }
            if (clearance < MazeBoardLayout.fittingRimClearance - .001) {
              problems.add(
                '${sheet.number} ${plate.origin} to $cell, gap ${clearance.toStringAsFixed(2)}',
              );
            }
          }
        }
      }
    }
    expect(problems.toSet(), isEmpty);
  });
}
