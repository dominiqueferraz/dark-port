import 'dart:math' as math;
import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/rail_builds.dart';

void main() {
  for (final (index, sheet) in slidingPlates.sheets.indexed) {
    test(
      '${sheet.number} keeps the fitted hardware clear at both rail stops',
      () {
        for (final size in [const Size(350, 240), const Size(540, 310)]) {
          final layout = MazeBoardLayout(sheet).fittedTo(size);
          final pitch = math.min(
            size.width / layout.field.width,
            size.height / layout.field.height,
          );
          final scale = MazeBoardLayout.deviceScale(pitch);
          final numbered = {
            for (final launch in sheet.dispatches) ...[
              launch.source,
              launch.sink,
            ],
          };
          for (final route in railBuilds[index]) {
            final fittings = {
              sheet.source,
              ...numbered,
              ...sheet.fixedReaders.keys,
              ...sheet.radioMounts.keys,
              for (final (_, cell, _) in route.fits) cell,
            };
            final rails = sheet.plates
                .where((p) => p.railOffset != null)
                .toList();
            for (var mask = 0; mask < 1 << rails.length; mask++) {
              final faces = <Cell, Rect>{};
              final rims = <Rect>[];
              Offset center(Cell cell) {
                for (final (i, plate) in rails.indexed) {
                  if (plate.contains(cell) && mask & (1 << i) != 0) {
                    return layout.point(cell) +
                        layout.forPlate(plate).railTravel;
                  }
                }
                return layout.point(cell);
              }

              for (final cell in fittings) {
                final face = sheet.radioMounts.containsKey(cell)
                    ? MazeBoardLayout.radioBadgeSize
                    : numbered.contains(cell)
                    ? const Size(1.48, 1.02) * scale
                    : const Size(.91, .82) * scale;
                faces[cell] = Rect.fromCenter(
                  center: center(cell),
                  width: face.width,
                  height: face.height,
                );
              }
              for (final (i, plate) in rails.indexed) {
                final drawing = layout.forPlate(plate);
                final moved = mask & (1 << i) != 0;
                final origin =
                    drawing.plateOrigin +
                    (moved ? drawing.railTravel : Offset.zero);
                final rim = drawing.rim.outerRect.shift(origin);
                for (final other in rims) {
                  expect(
                    rim.overlaps(other),
                    isFalse,
                    reason: 'rail rims at stops $mask',
                  );
                }
                rims.add(rim);
                expect(
                  layout.field.contains(rim.topLeft) &&
                      layout.field.contains(rim.bottomRight),
                  isTrue,
                );
                for (final f in faces.entries.where(
                  (e) => !plate.contains(e.key),
                )) {
                  expect(
                    rim.overlaps(f.value),
                    isFalse,
                    reason: 'rim crosses fitting at ${f.key}, stops $mask',
                  );
                }
                for (var x = 0; x < plate.side; x++) {
                  for (var y = 0; y < plate.side; y++) {
                    final local = Cell(x, y);
                    final expected = layout.point(
                      plate.origin +
                          local +
                          (moved ? plate.railOffset! : const Cell(0, 0)),
                    );
                    expect(
                      (origin + drawing.localPoint(local) - expected).distance,
                      lessThan(.001),
                    );
                  }
                }
              }
              final hardware = faces.entries.toList();
              for (var i = 0; i < hardware.length; i++) {
                final a = hardware[i];
                for (final b in hardware.skip(i + 1)) {
                  expect(
                    a.value.overlaps(b.value),
                    isFalse,
                    reason: '${a.key} overlaps ${b.key} at stops $mask',
                  );
                }
              }
            }
          }
        }
      },
    );
  }
}
