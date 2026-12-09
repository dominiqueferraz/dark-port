import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final radioSheets = allMazeSheets.where((s) => s.radioMounts.isNotEmpty);
  setUpAll(WatercolourArt.load);
  testWidgets('TX and RX are separated on the grid and at Fit', (t) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    Rect badgeAt(Cell cell) {
      final target = find.byKey(ValueKey('radio-${cell.x}-${cell.y}'));
      final hit = t.getRect(
        target.evaluate().isNotEmpty
            ? target
            : find.byKey(ValueKey('fit-${cell.x}-${cell.y}')),
      );
      final face = MazeBoardLayout.radioBadgeSize * hit.width;
      return Rect.fromCenter(
        center: hit.center,
        width: face.width,
        height: face.height,
      );
    }

    for (final size in [const Size(568, 320), const Size(874, 402)]) {
      await t.binding.setSurfaceSize(size);
      for (final style in SheetStyle.playerThemes) {
        for (final sheet in radioSheets) {
          await t.pumpWidget(
            MaterialApp(
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(key: ValueKey(sheet), sheet: sheet),
              ),
            ),
          );
          final board = t.getRect(find.byKey(const ValueKey('maze-fibers')));
          final stations = sheet.radioMounts.entries;
          for (final tx in stations.where((e) => e.value.transmits)) {
            final a = badgeAt(tx.key);
            for (final rx in stations.where((e) => !e.value.transmits)) {
              final b = badgeAt(rx.key);
              final reason = '${sheet.number} ${tx.key} to ${rx.key} on $size';
              final cells = rx.key - tx.key;
              expect(
                cells.x * cells.x + cells.y * cells.y,
                greaterThanOrEqualTo(9),
                reason: reason,
              );
              final clearance = Offset(
                math.max(0, math.max(a.left - b.right, b.left - a.right)),
                math.max(0, math.max(a.top - b.bottom, b.top - a.bottom)),
              ).distance;
              expect(
                clearance,
                greaterThanOrEqualTo(board.width * .05),
                reason: reason,
              );
            }
          }
        }
      }
    }
  });

  test(
    'TX and RX have a straight lead and plates retain their square pitch',
    () {
      for (final sheet in radioSheets) {
        final layout = MazeBoardLayout(sheet).fittedTo(const Size(540, 310));
        for (final entry in sheet.radioMounts.entries) {
          final mount = entry.value;
          final heading = (mount.heading + (mount.transmits ? 2 : 0)) % 4;
          final direction = headings[heading];
          final station = layout.point(entry.key);
          final wire = entry.key + direction;
          final lead = layout.point(wire) - station;
          final reason = '${sheet.number} ${mount.mark} ${entry.key}';
          expect(
            lead.dx * direction.x + lead.dy * direction.y,
            greaterThanOrEqualTo(1.4),
            reason: reason,
          );
          // Follow the painted lead from the badge to the contact. A fixed
          // plate can have a different pitch beyond the straight badge stem.
          final stem = layout
              .lanePath(entry.key, (a: -1, b: heading))
              .computeMetrics()
              .single;
          final axis = Offset(direction.x.toDouble(), direction.y.toDouble());
          for (final distance in [.4, .7]) {
            final tangent = stem.getTangentForOffset(distance)!;
            expect(
              (tangent.position - station - axis * distance).distance,
              lessThan(.001),
              reason: reason,
            );
            expect(
              (tangent.vector - axis).distance,
              lessThan(.001),
              reason: reason,
            );
          }
          expect(
            (stem.getTangentForOffset(stem.length)!.position -
                    layout.joint(entry.key, wire))
                .distance,
            lessThan(.001),
            reason: reason,
          );
          expect(
            layout.joint(entry.key, wire),
            layout.joint(wire, entry.key),
            reason: reason,
          );
          final badge = Rect.fromCenter(
            center: station,
            width: MazeBoardLayout.radioBadgeSize.width,
            height: MazeBoardLayout.radioBadgeSize.height,
          );
          expect(layout.field.contains(badge.topLeft), isTrue, reason: reason);
          expect(
            layout.field.contains(badge.bottomRight),
            isTrue,
            reason: reason,
          );
        }
        for (final plate in sheet.plates) {
          final drawing = layout.forPlate(plate);
          for (var y = 0; y < plate.side; y++) {
            for (var x = 0; x < plate.side; x++) {
              final local = Cell(x, y);
              expect(
                (layout.point(plate.origin + local) -
                        drawing.plateOrigin -
                        drawing.localPoint(local))
                    .distance,
                lessThan(.001),
                reason: sheet.number,
              );
            }
          }
        }
      }
    },
  );

  test(
    'range previews have a circular edge and straight quarter-sector sides',
    () {
      for (final sheet in radioSheets) {
        final layout = MazeBoardLayout(sheet).fittedTo(const Size(540, 310));
        for (final cell in sheet.radioMounts.keys) {
          final center = layout.point(cell);
          final circle = layout.radioCoverage(cell, RadioAntenna.omni, 0);
          final bounds = circle.getBounds(), r = bounds.width / 2;
          expect((bounds.center - center).distance, lessThan(.001));
          expect(bounds.height, closeTo(bounds.width, .001));
          // Includes listeners on the arc or a sector edge, for which
          // Path.contains alone is ambiguous.
          for (final peer in sheet.radioMounts.keys) {
            final delta = layout.localPoint(peer - cell);
            final drawn = layout.point(peer) - center;
            expect(
              (drawn - delta * (r / RadioAntenna.omni.range)).distance,
              lessThan(.001),
              reason: '${sheet.number} $cell to $peer',
            );
          }
          for (var aim = 0; aim < 4; aim++) {
            final sector = layout.radioCoverage(
              cell,
              RadioAntenna.directional,
              aim,
            );
            final reach =
                r * RadioAntenna.directional.range / RadioAntenna.omni.range;
            for (var degrees = -179; degrees < 180; degrees += 2) {
              final angle = aim * math.pi / 2 + degrees * math.pi / 180;
              final ray = Offset(math.cos(angle), math.sin(angle));
              expect(circle.contains(center + ray * (r * .99)), isTrue);
              expect(circle.contains(center + ray * (r * 1.01)), isFalse);
              if (degrees.abs() == 45) continue;
              expect(
                sector.contains(center + ray * (reach * .99)),
                degrees.abs() < 45,
              );
              expect(sector.contains(center + ray * (reach * 1.01)), isFalse);
            }
          }
        }
      }
    },
  );

  test('drawn coverage follows the logical grid over extended radio leads', () {
    for (final sheet in radioSheets) {
      final layout = MazeBoardLayout(sheet);
      for (final station in sheet.radioMounts.keys) {
        for (final antenna in RadioAntenna.values) {
          for (
            var aim = 0;
            aim < (antenna == RadioAntenna.omni ? 1 : 4);
            aim++
          ) {
            final area = layout.radioCoverage(station, antenna, aim);
            for (final peer in sheet.radioMounts.keys) {
              final delta = peer - station;
              final distanceSquared = delta.x * delta.x + delta.y * delta.y;
              if (distanceSquared == antenna.range * antenna.range ||
                  (antenna == RadioAntenna.directional &&
                      delta.x.abs() == delta.y.abs())) {
                continue; // A point on the outline is still in radio range.
              }
              expect(
                area.contains(layout.point(peer)),
                antenna.covers(delta, aim),
                reason: '${sheet.number} $station to $peer, $antenna, aim $aim',
              );
            }
          }
        }
      }
    }
  });
}
