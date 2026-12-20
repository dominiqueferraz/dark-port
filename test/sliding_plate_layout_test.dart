import 'dart:math' as math;
import 'dart:ui';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import 'support/board_paint.dart';
import 'support/fit_viewports.dart';
import 'support/maze_replay.dart';
import 'support/rail_builds.dart';
import 'support/timed_builds.dart';

void main() {
  test('Switch Timing keeps a full cell between the bend and the crossing', () {
    final layout = MazeBoardLayout(slidingPlates.sheets[6]);
    for (var y = 3; y < 6; y++) {
      final pitch = layout.point(Cell(7, y + 1)).dy - layout.point(Cell(7, y)).dy;
      expect(pitch, greaterThanOrEqualTo(1 - .001));
    }
  });

  for (final style in SheetStyle.playerPalettes) {
    testWidgets(
      'the token rides the first Double Transfer deck in ${style.id}',
      (tester) async {
        final sheet = slidingPlates.sheets[17];
        final route = railBuilds[17].first;
        const token = Cell(3, 2);
        final model = assembleRoute(sheet, route);
        await openSheet(tester, sheet, style);
        for (final action in route.fits) {
          await replayFit(tester, action);
        }
        for (final (cell, taps) in route.junctions) {
          for (var i = 0; i < taps; i++) {
            await tester.tap(
              find.byKey(ValueKey('junction-${cell.x}-${cell.y}')),
            );
            await tester.pump();
          }
        }
        final layout = MazeBoardLayout(sheet);
        const inside = Offset(.17, .23);
        final paper = await sampleBoard(
          tester,
          layout,
          layout.point(token) + inside,
        );
        await tester.tap(find.byTooltip('Play'));
        await tester.pump();
        while (model.fittingPosition(token) == token && model.ending == null) {
          model.step();
          await tester.pump(JunctionMazeRoom.beatDurationFor(sheet));
        }
        final stop = model.fittingPosition(token);
        expect(stop, isNot(token));
        expect(
          await sampleBoard(tester, layout, layout.point(stop) + inside),
          paper,
        );
        await tester.tap(find.byTooltip('Rewind'));
        await tester.pump();
      },
    );
  }

  for (final sheet in [
    ...slidingPlates.sheets,
    ...timedPassages.sheets,
  ].where((sheet) => sheet.railTargets.isNotEmpty)) {
    test(
      '${sheet.number} keeps the fitted hardware clear at both rail stops',
      () {
        for (final (size, limitSpacing) in fitViewports) {
          final layout = MazeBoardLayout(sheet).fittedTo(
            size,
            limitSpacing: limitSpacing,
          );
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
          final routes = sheet.group == 5 ? railBuilds : timedBuilds;
          for (final route in routes[sheet.slot - 1]) {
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
