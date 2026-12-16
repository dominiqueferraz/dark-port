import 'dart:math' as math;
import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fit_viewports.dart';

typedef _Site = ({
  Cell cell,
  int plate,
  int? rotor,
  Offset center,
  double radius,
  Rect sweep,
  double sweepRadius,
});

// A rounded sweep consists of a center rectangle expanded by a radius. A
// rail extends the rectangle along the track; a turning carrier sweeps a disk.
bool _overlaps(Rect a, double radiusA, Rect b, double radiusB) {
  final ar = a.deflate(radiusA);
  final br = b.deflate(radiusB);
  final dx = math.max(0.0, math.max(ar.left - br.right, br.left - ar.right));
  final dy = math.max(0.0, math.max(ar.top - br.bottom, br.top - ar.bottom));
  return ar.overlaps(br) ||
      Offset(dx, dy).distance < radiusA + radiusB - .00001;
}

// Bound the ink, including outlines, arrowheads and the extra display label.
// All orientations which a player can fit on the same mount share one envelope.
double _radius(
  MazeBoardLayout layout,
  Cell cell,
  FiberPart? part,
  double pitch,
) {
  final sheet = layout.sheet;
  final extent = sheet.displayMark(cell) != null
      ? 1.043
      : part == FiberPart.hexDisplay
      ? .74
      : part?.clipTool == null
      ? .644
      : part == FiberPart.clock
      ? .64
      : part == FiberPart.delayCoil || part == FiberPart.shutter
      ? .455
      : .54;
  return extent * layout.fittingScale(cell, pitch, part);
}

void main() {
  test('fixed components and sources occupy distinct mounts', () {
    for (final sheet in allMazeSheets) {
      final cells = [
        if (sheet.dispatches.isEmpty) sheet.source,
        ...sheet.dispatches.map((d) => d.source),
        ...sheet.fixtures.map((f) => f.at),
        ...sheet.radioMounts.keys,
        ...sheet.materialMounts.keys,
      ];
      expect(cells.toSet(), hasLength(cells.length), reason: sheet.title);
      final run = JunctionMaze(sheet: sheet);
      for (final cell in cells.where(
        (c) => !sheet.radioMounts.containsKey(c),
      )) {
        expect(
          sheet.stock.keys.where(
            (tool) => tool.part != null && run.canFit(cell, tool),
          ),
          isEmpty,
          reason: '${sheet.title}: occupied mount $cell',
        );
      }
    }
  });

  test('component faces clear each other across their complete travel', () {
    final problems = <String>{};
    for (final sheet in allMazeSheets) {
      final run = JunctionMaze(sheet: sheet);
      for (final (viewport, limitSpacing) in fitViewports) {
        final layout = MazeBoardLayout(sheet).fittedTo(
          viewport,
          limitSpacing: limitSpacing,
        );
        final pitch = math.min(
          viewport.width / layout.field.width,
          viewport.height / layout.field.height,
        );
        final sites = <_Site>[];
        for (final cell in sheet.cells) {
          var radius = -1.0;
          if (sheet.socketAt(cell) != null ||
              sheet.routingSites.contains(cell)) {
            radius = .358 * layout.faceScale(cell, .36, 1);
          }
          if (sheet.junctions.containsKey(cell) ||
              sheet.crossingMounts.contains(cell) ||
              sheet.stock.containsKey(BuildTool.junction) &&
                  sheet.socketAt(cell) != null) {
            radius = .503 * layout.faceScale(cell, .505, 1);
          }
          if (sheet.radioMounts.containsKey(cell)) {
            radius = .80 * layout.faceScale(cell, .81, 1);
          }
          if (cell == sheet.source ||
              sheet.dispatches.any((d) => d.source == cell)) {
            radius = _radius(layout, cell, null, pitch);
          }
          for (final fitting in [
            if (sheet.fixedReaders[cell] case final reader?) reader.part,
            for (final tool in sheet.stock.keys)
              if (tool.part != null && run.canFit(cell, tool)) tool.part!,
          ]) {
            radius = math.max(radius, _radius(layout, cell, fitting, pitch));
          }
          if (radius < 0) continue;
          if (radius < .14) {
            problems.add(
              '${sheet.number} illegible fitting at $cell ($radius)',
            );
          }

          final owner = sheet.plateIndex(cell);
          final center = layout.point(cell);
          int? rotor;
          var sweepRadius = 0.0;
          var sweep = Rect.fromCircle(center: center, radius: radius);
          if (owner >= 0) {
            final plate = sheet.plates[owner];
            final drawing = layout.forPlate(plate);
            rotor =
                sheet.rotorCells[(plate: owner, local: cell - plate.origin)];
            var axis = center;
            var reach = radius * math.sqrt2;
            if (rotor != null) {
              axis =
                  drawing.plateOrigin +
                  drawing.localPoint(sheet.rotors[rotor].center);
              reach += (center - axis).distance;
              sweep = Rect.fromCircle(center: axis, radius: reach);
              sweepRadius = reach;
            }
            if (plate.rotates) {
              final pivot = drawing.plateOrigin + drawing.rim.center;
              sweepRadius = reach + (axis - pivot).distance;
              sweep = Rect.fromCircle(center: pivot, radius: sweepRadius);
            }
            if (plate.railOffset != null) {
              sweep = sweep.expandToInclude(sweep.shift(drawing.railTravel));
            }
          }
          sites.add((
            cell: cell,
            center: center,
            radius: radius,
            sweepRadius: sweepRadius,
            plate: owner,
            rotor: rotor,
            sweep: sweep,
          ));
        }
        final rims = <(Rect, double)>[];
        for (final (i, plate) in sheet.plates.indexed) {
          final drawing = layout.forPlate(plate);
          final rim = drawing.rim.shift(drawing.plateOrigin);
          final radius = plate.rotates
              ? math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX
              : rim.tlRadiusX;
          var swept = plate.rotates
              ? Rect.fromCircle(center: rim.center, radius: radius)
              : rim.outerRect;
          if (plate.railOffset != null) {
            swept = swept.expandToInclude(swept.shift(drawing.railTravel));
          }
          for (final (previous, round) in rims) {
            if (_overlaps(swept, radius, previous, round)) {
              problems.add('${sheet.number} plate $i crosses another rim');
            }
          }
          rims.add((swept, radius));
          if (plate.rotates && sheet.clockTargets.length > 1) {
            final tab = drawing.clockMark;
            final corners = [
              tab.topLeft, tab.topRight, tab.bottomLeft, tab.bottomRight,
            ];
            if (corners.any((corner) => (corner - drawing.rim.center).distance > radius)) {
              problems.add('${sheet.number} clock tab $i extends beyond the plate sweep');
            }
          }
          if (drawing.railMark case final mark?) {
            final label = mark.shift(drawing.plateOrigin).inflate(.02);
            final labelSweep = label.expandToInclude(
              label.shift(drawing.railTravel),
            );
            for (final site in sites) {
              // Hardware carried by the same rigid deck shares its travel.
              final collides = site.plate == i
                  ? label.overlaps(
                      Rect.fromCircle(center: site.center, radius: site.radius),
                    )
                  : _overlaps(labelSweep, 0, site.sweep, site.sweepRadius);
              if (collides) {
                problems.add(
                  '${sheet.number} rail label $i touches ${site.cell}',
                );
              }
            }
          }
          for (final site in sites.where((s) => s.plate != i)) {
            if (_overlaps(swept, radius, site.sweep, site.sweepRadius)) {
              problems.add('${sheet.number} plate $i crosses ${site.cell}');
            }
          }
        }
        for (final (i, a) in sites.indexed) {
          for (final b in sites.skip(i + 1)) {
            bool overlaps;
            if (a.plate != b.plate) {
              overlaps = _overlaps(
                a.sweep,
                a.sweepRadius,
                b.sweep,
                b.sweepRadius,
              );
            } else if (a.rotor == b.rotor) {
              final delta = a.center - b.center;
              overlaps =
                  math.max(delta.dx.abs(), delta.dy.abs()) <
                  a.radius + b.radius;
            } else if (a.rotor == null || b.rotor == null) {
              final rotor = sheet.rotors[(a.rotor ?? b.rotor)!];
              final axis = layout.point(
                sheet.plates[rotor.plate].origin + rotor.center,
              );
              final gap =
                  ((a.center - axis).distance - (b.center - axis).distance)
                      .abs();
              overlaps = gap < math.sqrt2 * (a.radius + b.radius);
            } else {
              overlaps = _overlaps(
                a.sweep,
                a.sweepRadius,
                b.sweep,
                b.sweepRadius,
              );
            }
            if (overlaps) {
              problems.add(
                '${sheet.number} ${sheet.title}: ${a.cell} and ${b.cell}',
              );
            }
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
