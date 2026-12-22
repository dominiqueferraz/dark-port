import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/terminal_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/board_paint.dart' show settleArtworkFit;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final radioSheets = allMazeSheets.where((s) => s.radioMounts.isNotEmpty);
  test('plain aligned exterior elbows use the same curve as plate elbows', () {
    for (final sheet in {...allMazeSheets, doubleSpiral}) {
      final layout = MazeBoardLayout(sheet);
      for (final entry in sheet.outside.entries) {
        final cell = entry.key, center = layout.point(cell);
        if (sheet.fixedReaders[cell]?.part == FiberPart.token) continue;
        if (cell == sheet.launchJoin) {
          final path = layout.lanePath(cell, entry.value.single).computeMetrics().single;
          final port = layout.joint(cell, cell + headings[entry.value.single.a]);
          final join = path.getTangentForOffset((port - center).distance)!;
          expect((join.position - center).distance, lessThan(.001), reason: sheet.title);
          continue;
        }
        for (final lane in entry.value) {
          if (lane.a < 0 || lane.b < 0 || lane.a.isEven == lane.b.isEven) {
            continue;
          }
          final a = layout.joint(cell, cell + headings[lane.a]);
          final b = layout.joint(cell, cell + headings[lane.b]);
          bool aligned(Offset p) => p.dx == center.dx || p.dy == center.dy;
          if (!aligned(a) || !aligned(b)) continue;
          final expected = fiberPassage(center, a, b).computeMetrics().single;
          final actual = layout.lanePath(cell, lane).computeMetrics().single;
          for (final t in [.25, .5, .75]) {
            final onGrid = expected.getTangentForOffset(expected.length * t)!;
            final drawn = actual.getTangentForOffset(actual.length * t)!;
            expect(
              (drawn.position - onGrid.position).distance,
              lessThan(.001),
              reason: '${sheet.number} ${cellLabel(cell)}',
            );
          }
        }
      }
    }
  });

  test('Bit Wheel’s long outer lead and plate elbow have the same bend', () {
    final sheet = MazeSheet.atSlot(11);
    final layout = MazeBoardLayout(sheet);
    const outer = Cell(8, 1), onPlate = Cell(4, 4);
    for (final (cell, lane) in [
      (outer, sheet.outside[outer]!.single),
      (onPlate, sheet.west.fixedPlate[onPlate - sheet.west.origin]!.single),
    ]) {
      final center = layout.point(cell);
      final a = layout.joint(cell, cell + headings[lane.a]);
      final b = layout.joint(cell, cell + headings[lane.b]);
      final path = layout.lanePath(cell, lane);
      // Measure in pixels so PathMetric resolves the small circular arc.
      const scale = 1000.0, radius = MazeBoardLayout.socketWidth / 2;
      final metric = path.transform(Matrix4.diagonal3Values(scale, scale, 1).storage)
          .computeMetrics().single;
      final expectedLength = (a - center).distance + (b - center).distance
          - 2 * radius + math.pi / 2 * radius;
      expect(metric.length / scale, closeTo(expectedLength, .001),
          reason: cellLabel(cell));
      final mid = metric.getTangentForOffset(
        ((a - center).distance - radius + math.pi / 4 * radius) * scale,
      )!.position / scale;
      Offset unit(Offset arm) => arm / arm.distance;
      final diagonal = unit(a - center) + unit(b - center);
      final expectedMid = center + diagonal * (radius * (1 - math.sqrt1_2));
      expect((mid - expectedMid).distance, lessThan(.001), reason: cellLabel(cell));
    }
  });

  test('the fiber meets each T1 inlet and passes through its center at Fit', () {
    const viewport = Size(350, 240);
    for (final sheet in [...allMazeSheets, doubleSpiral]) {
      final layout = MazeBoardLayout(sheet).fittedTo(viewport);
      final pitch = math.min(
        viewport.width / layout.field.width,
        viewport.height / layout.field.height,
      );
      for (final token in sheet.fixtures.where((f) => f.part == FiberPart.token)) {
        final run = JunctionMaze(sheet: sheet);
        final owner = sheet.plateIndex(token.at);
        final plate = owner < 0 ? null : sheet.plates[owner];
        final positions = plate?.rotates == true ? 4 : plate?.railOffset != null ? 2 : 1;
        final radius = terminalBadgeSize(FiberPart.token).width / 2 *
            layout.fittingScale(token.at, pitch, FiberPart.token);
        for (var position = 0; position < positions; position++) {
          if (plate?.rotates == true) run.rotations[owner] = position;
          if (plate?.railOffset != null && position == 1) run.shiftedPlates.add(owner);
          final cell = run.fittingPosition(token.at);
          final inlet = (run.fittingHeading(token) + 2) % 4;
          final lane = run.lanesAt(cell)!.singleWhere((l) => l.a == inlet || l.b == inlet);
          final center = layout.point(cell);
          final arrow = center + layout.localPoint(headings[inlet]) * radius;
          for (final state in [if (position == 0) null, run]) {
            final path = layout.lanePath(cell, lane, rotatingTip: plate?.rotates == true, run: state);
            final metric = path.computeMetrics().single;
            final samples = [
              for (var t = 0.0; t < metric.length; t += .01)
                metric.getTangentForOffset(t)!.position,
              metric.getTangentForOffset(metric.length)!.position,
            ];
            for (final point in [center, arrow]) {
              expect(
                samples.any((sample) => (sample - point).distance < .015),
                isTrue,
                reason: '${sheet.number} T1 at ${cellLabel(cell)}, carrier position $position',
              );
            }
          }
        }
      }
    }
  });

  test('Relay Yard and Operand Weave line up before reaching the plate', () {
    for (final (number, cells) in [
      ('3.28', [const Cell(9, 1), const Cell(10, 1)]),
      ('4.27', [const Cell(7, 0), const Cell(8, 0), const Cell(9, 0)]),
      (
        '4.27',
        [
          const Cell(6, 3),
          const Cell(7, 3),
          const Cell(8, 3),
          const Cell(9, 3),
        ],
      ),
      (
        '4.27',
        [
          const Cell(9, 7),
          const Cell(9, 6),
          const Cell(9, 5),
          const Cell(9, 4),
          const Cell(9, 3),
        ],
      ),
    ]) {
      final sheet = allMazeSheets.firstWhere((s) => s.number == number);
      final layout = MazeBoardLayout(sheet);
      final horizontal = cells.first.y == cells.last.y;
      final contact = layout.joint(cells.last, cells[cells.length - 2]);
      for (final cell in cells) {
        final point = layout.point(cell);
        expect(
          horizontal ? point.dy : point.dx,
          closeTo(horizontal ? contact.dy : contact.dx, .001),
          reason: '$number ${cellLabel(cell)}',
        );
      }
    }
  });

  test(
    'Relay Yard leaves a straight lead in front of its lower transmitter',
    () {
      final layout = MazeBoardLayout(
        allMazeSheets.firstWhere((s) => s.number == '3.28'),
      );
      const tx = Cell(15, 4);
      final center = layout.point(tx);
      final lead = layout.lanePath(tx, (a: -1, b: 2)).computeMetrics().single;
      final approach = lead.getTangentForOffset(.90)!;
      expect(
        (approach.position - (center - const Offset(.90, 0))).distance,
        lessThan(.001),
      );
      expect((approach.vector - const Offset(-1, 0)).distance, lessThan(.001));
    },
  );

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
          await settleArtworkFit(t);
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
