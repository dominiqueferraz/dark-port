import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_brief.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/maze_grid.dart' show Cell, headings;
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/game_shell.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/switchback_solutions.dart';

void finish(JunctionMaze r) {
  for (var i = 0; i < 500 && r.ending == null; i++) {
    final travel = r.heading, bit = r.digit, before = r.turns;
    r.step();
    if (r.openJoint != null) break;
    final reader = r.readerAt(r.position);
    final aligned = reader?.heading == travel;
    expect(
      r.clockInput,
      aligned && reader?.part == FiberPart.clock ? bit : null,
    );
    expect(r.turns, before + (r.clockInput == 1 ? 1 : 0));
    expect(
      r.digit,
      aligned && reader?.part == FiberPart.invert ? 1 - bit : bit,
    );
    expect(r.heading, isNot((travel + 2) % 4));
  }
  expect(r.ending, isNotNull);
}

JunctionMaze assemble(LaunchSolution solution) {
  final r = JunctionMaze();
  for (final action in placements(solution)) {
    for (var i = 0; i < action.taps; i++) {
      expect(r.fit(Cell(action.x, action.y), action.tool), isTrue);
    }
  }
  return r;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  test(
    'painted components retain their proportions around the shared slot center',
    () {
      for (final side in [20.0, 33.0, 64.0]) {
        final slot = Rect.fromCenter(
          center: const Offset(61, 37),
          width: side,
          height: side,
        );
        for (final (part, ratio) in [
          (WatercolourArt.sink, 241 / 102),
          (WatercolourArt.invert, 241 / 116),
          (WatercolourArt.turn, 238 / 240),
          (WatercolourArt.token, 1.0),
        ]) {
          final face = part.faceIn(slot);
          expect(face.center.dx, closeTo(slot.center.dx, 1e-8));
          expect(face.center.dy, closeTo(slot.center.dy, 1e-8));
          expect(face.width / face.height, closeTo(ratio, 1e-8));
          expect(face.longestSide, closeTo(side, 1e-8));
        }
      }
    },
  );
  test(
    'First light has two fixed sockets, a crossing and a longer upper route',
    () {
      final sheet = MazeSheet.firstLight;
      final r = JunctionMaze(sheet: sheet);
      const inlet = Cell(2, 3), outlet = Cell(5, 3), crossing = Cell(4, 3);
      expect(sheet.rotates, isFalse);
      expect(sheet.onPlate(inlet) && sheet.onPlate(outlet), isTrue);
      expect(sheet.onPlate(sheet.source), isFalse);
      expect(r.lanesAt(const Cell(4, 2))!.single.b, -1);
      expect(r.canFit(crossing, BuildTool.straight), isFalse);
      for (final tool in [BuildTool.clock, BuildTool.invert]) {
        expect(r.fit(const Cell(1, 3), tool), isFalse);
      }
      expect(r.fit(inlet, BuildTool.straight), isTrue);
      final incomplete = JunctionMaze.fromBuild(r.build);
      finish(incomplete);
      expect(incomplete.openJoint, outlet);
      expect(incomplete.ending, MazeEnding.openEnd);
      expect(r.fit(outlet, BuildTool.straight), isTrue);
      List<Cell> trace(JunctionMaze run) {
        final path = <Cell>[];
        while (run.ending == null && path.length < 30) {
          run.step();
          path.add(run.position);
          expect(run.turns, 0);
          expect(run.canBuild, isFalse);
        }
        expect(run.ending, MazeEnding.lit);
        return path;
      }

      final direct = JunctionMaze.fromBuild(r.build);
      expect(
        trace(direct),
        containsAllInOrder([const Cell(3, 3), crossing, const Cell(5, 3)]),
      );
      expect(direct.beat, 7);
      for (var tap = 0; tap < 3; tap++) {
        expect(r.fit(inlet, BuildTool.elbow), isTrue);
      }
      for (var tap = 0; tap < 4; tap++) {
        expect(r.fit(outlet, BuildTool.elbow), isTrue);
      }
      expect(r.build.remaining(BuildTool.straight), 2);
      expect(r.build.remaining(BuildTool.elbow), 0);
      expect(trace(r), isNot(contains(crossing)));
      expect(r.beat, 11);
    },
  );

  test(
    'each plate uses the original square grid through all four orientations',
    () {
      for (final sheet in [
        MazeSheet.firstLight,
        MazeSheet.underpass,
        MazeSheet.switchback,
      ]) {
        final layout = MazeBoardLayout(sheet);
        final run = JunctionMaze(sheet: sheet);
        final expectedCells = sheet == MazeSheet.firstLight ? 4 : 5;
        expect(layout.rim.width, closeTo(expectedCells + .10, 1e-6));
        expect(layout.rim.height, layout.rim.width);
        expect(layout.rim.tlRadiusX, closeTo(.23, 1e-6));
        for (var t = 0; t < (sheet.rotates ? 4 : 1); t++) {
          run.turns = t;
          for (var y = 0; y < sheet.side; y++) {
            for (var x = 0; x < sheet.side; x++) {
              final local = Cell(x, y);
              final world = run.worldCell(local);
              expect(
                layout.localPoint(local),
                Offset(x.toDouble(), y.toDouble()),
              );
              expect(
                layout.point(world),
                Offset(world.x.toDouble(), world.y.toDouble()),
              );
            }
          }
        }
      }
    },
  );

  test(
    'plate rims clear socket faces, external fittings and connecting leads',
    () {
      for (final sheet in [
        MazeSheet.firstLight,
        MazeSheet.underpass,
        MazeSheet.switchback,
      ]) {
        final layout = MazeBoardLayout(sheet);
        final rim = layout.rim;
        final origin = layout.plateOrigin;
        for (final local in sheet.sockets) {
          final center = layout.point(sheet.origin + local) - origin;
          // Include the socket outline, rim stroke and a visible gap.
          final size = MazeBoardLayout.socketWidth + .24;
          final box = Rect.fromCenter(
            center: center,
            width: size,
            height: size,
          );
          for (final step in headings) {
            final inside = sheet.origin + local, outside = inside + step;
            if (!rim.contains(layout.point(outside) - origin) &&
                !sheet.outside.containsKey(outside) &&
                !sheet.fixedPlate.containsKey(outside - sheet.origin)) {
              final tip = layout.joint(inside, outside) - origin;
              expect(rim.deflate(.20).contains(tip), isTrue);
            }
          }
          for (final corner in [
            box.topLeft,
            box.topRight,
            box.bottomLeft,
            box.bottomRight,
          ]) {
            expect(
              rim.contains(corner),
              isTrue,
              reason: '${sheet.title} socket $local',
            );
          }
        }

        final run = JunctionMaze(sheet: sheet);
        final fittings = {
          sheet.source,
          for (final fixture in sheet.fixtures) fixture.at,
          for (final cell in sheet.outside.keys)
            if (run.canFit(cell, BuildTool.invert)) cell,
        };
        final radius = rim.tlRadiusX;
        final sweep = math.sqrt2 * (rim.width / 2 - radius) + radius;
        for (final cell in fittings) {
          final center = layout.point(cell) - origin;
          // Include the device face, its directional arrow and the outline.
          if (sheet.rotates) {
            expect(
              (center - rim.center).distance - sweep,
              greaterThan(.60 * MazeBoardLayout.deviceScale + .08),
              reason: '${sheet.title} fitting $cell during a turn',
            );
          } else {
            expect(
              rim.outerRect.inflate(.875).contains(center),
              isFalse,
              reason: '${sheet.title} fitting $cell',
            );
          }
        }

        var portCount = 0;
        for (final entry in sheet.outside.entries) {
          for (final lane in entry.value) {
            for (final d in [lane.a, lane.b]) {
              if (d < 0) continue;
              final inside = entry.key + headings[d];
              if (!sheet.onPlate(inside)) continue;
              portCount++;
              final join = layout.joint(entry.key, inside);
              expect(layout.joint(inside, entry.key), join);
              if (sheet.rotates) {
                expect(
                  (join - origin - rim.center).distance,
                  greaterThan(sweep + .15),
                );
              }
              final routingCell = sheet.rotates ? inside + headings[d] : inside;
              final lead = Rect.fromPoints(
                layout.point(entry.key) - origin,
                layout.point(routingCell) - origin,
              ).inflate(.001);
              final port = layout.rimOpenings.singleWhere(
                (gap) => lead.contains(gap.center),
              );
              expect(d.isEven ? port.height : port.width, greaterThan(.6));
            }
          }
        }
        expect(portCount, sheet.rotates ? 8 : 2);
      }
    },
  );

  test('Underpass keeps both bridges on their own strand', () {
    final sheet = MazeSheet.underpass;
    const first = Cell(3, 3), second = Cell(4, 3);
    for (final winding in [false, true]) {
      final run = JunctionMaze(sheet: sheet);
      void elbow(Cell cell, int taps) {
        for (var i = 0; i < taps; i++) {
          expect(run.fit(cell, BuildTool.elbow), isTrue);
        }
      }

      elbow(const Cell(2, 4), winding ? 2 : 3);
      elbow(const Cell(5, 3), winding ? 4 : 3);
      if (winding) {
        final incomplete = JunctionMaze.fromBuild(run.build);
        finish(incomplete);
        expect(incomplete.openJoint, const Cell(6, 3));
        elbow(const Cell(6, 3), 2);
      }
      final crossings = <(Cell, int)>[];
      while (run.ending == null && run.beat < 30) {
        final heading = run.heading;
        run.step();
        if (run.position == first || run.position == second) {
          expect(run.heading, heading);
          crossings.add((run.position, heading));
        }
      }
      expect(crossings, [(first, winding ? 3 : 0), (second, winding ? 1 : 0)]);
      expect(run.ending, MazeEnding.lit);
      expect(run.beat, winding ? 21 : 9);
    }
  });

  test(
    'the completed assembly mates on all eight ports throughout a full turn',
    () {
      final r = assemble(dockFirst);
      for (var turn = 0; turn < 4; turn++) {
        r.turns = turn;
        var rimPorts = 0;
        for (final local in r.plate.keys) {
          final rim = r.worldCell(local);
          expect(r.localCell(rim), local);
          for (final lane in r.lanesAt(rim)!) {
            for (final side in [lane.a, lane.b]) {
              final exterior = rim + headings[side];
              if (r.sheet.onPlate(exterior)) continue;
              expect(
                r
                    .lanesAt(exterior)!
                    .any((l) => l.a == (side + 2) % 4 || l.b == (side + 2) % 4),
                isTrue,
              );
              rimPorts++;
              var cell = rim, entry = side;
              final visited = <(Cell, int)>{};
              while (r.sheet.onPlate(cell)) {
                expect(visited.add((cell, entry)), isTrue);
                final segment = r
                    .lanesAt(cell)!
                    .singleWhere((l) => l.a == entry || l.b == entry);
                final exit = segment.a == entry ? segment.b : segment.a;
                cell += headings[exit];
                entry = (exit + 2) % 4;
              }
              expect(cell, isNot(exterior));
            }
          }
        }
        expect(rimPorts, 8);
      }
    },
  );
  test(
    'empty plate stops at the unjoined inlet and inventory can be recovered',
    () {
      final empty = JunctionMaze();
      finish(empty);
      expect(empty.ending, MazeEnding.openEnd);
      expect(empty.openJoint, isNotNull);
      final r = JunctionMaze();
      final cells = [
        for (var y = 1; y <= 5; y++)
          for (var x = 1; x <= 5; x++)
            if (r.canFit(r.worldCell(Cell(x, y)), BuildTool.elbow))
              r.worldCell(Cell(x, y)),
      ];
      for (final p in cells.take(7)) {
        expect(r.fit(p, BuildTool.elbow), isTrue);
      }
      expect(r.fit(cells[7], BuildTool.elbow), isFalse);
      expect(r.fit(cells.first, BuildTool.elbow), isTrue);
      expect(r.fit(cells.first, BuildTool.lift), isTrue);
      expect(r.fit(cells[7], BuildTool.elbow), isTrue);
      expect(r.fit(cells[7], BuildTool.straight), isTrue);
      expect(r.build.remaining(BuildTool.elbow), 1);
      for (final e in r.sheet.outside.entries) {
        final l = e.value.single;
        expect(
          r.canFit(e.key, BuildTool.clock),
          l.a >= 0 &&
              l.b == (l.a + 2) % 4 &&
              !r.sheet.fixedReaders.containsKey(e.key),
        );
      }
    },
  );
  test('Switchback returns stay alongside a single plate edge', () {
    final sheet = MazeSheet.switchback;
    final last = sheet.side - 1;
    for (final cell in sheet.outside.keys) {
      final local = cell - sheet.origin;
      final beyondX = local.x < 0 || local.x > last;
      final beyondY = local.y < 0 || local.y > last;
      expect(
        beyondX != beyondY,
        isTrue,
        reason: 'Exterior corner detour at $cell',
      );
      expect(local.x, inInclusiveRange(-2, last + 2));
      expect(local.y, inInclusiveRange(-2, last + 2));
    }
    final run = JunctionMaze();
    expect(sheet.onPlate(run.position + headings[run.heading]), isTrue);
  });

  test('three complete launch builds finish without any player input', () {
    for (final (solution, ending, dock, pickup, beats, turns) in [
      (dockFirst, MazeEnding.recovered, 10, 32, 42, 0),
      (tokenFirst, MazeEnding.escorted, 30, 16, 40, 0),
      (clockLoop, MazeEnding.recovered, 10, 42, 60, 1),
    ]) {
      final r = assemble(solution), original = r.build.copy();
      var tokenBeat = 0;
      for (var i = 0; i < 150 && r.ending == null; i++) {
        final hadToken = r.token;
        final previous = r.position,
            travel = r.heading,
            previousTurns = r.turns;
        r.step();
        expect(r.position, previous + headings[travel]);
        expect(r.canBuild, isFalse);
        expect(r.fit(const Cell(8, 2), BuildTool.lift), isFalse);
        expect(r.turns - previousTurns, r.clockInput == 1 ? 1 : 0);
        if (r.token && !hadToken) tokenBeat = r.beat;
        if (r.beat == dock) {
          expect(r.dockReceipt?.beat, dock);
          expect(r.digit, 0);
          expect(r.heading, travel);
        }
      }
      expect(r.dockReceipt, (beat: dock, token: pickup < dock));
      expect(tokenBeat, pickup);
      expect(r.ending, ending);
      expect(r.beat, beats);
      expect(r.turns, turns);
      expect(r.build.tiles, original.tiles);
      expect(r.build.readers, original.readers);
    }
  });
  test('removing the clock breaks the clock-loop build', () {
    final r = assemble(clockLoop);
    expect(r.fit(const Cell(7, 10), BuildTool.lift), isTrue);
    finish(r);
    expect(r.ending!.won, isFalse);
    expect(r.turns, 0);
  });
  test('two inverters occupy independent straight runs and can be lifted before launch', () {
    final r = JunctionMaze();
    for (final p in [const Cell(8, 2), const Cell(6, 2)]) {
      expect(r.fit(p, BuildTool.invert), isTrue);
    }
    expect(r.build.remaining(BuildTool.invert), 0);
    expect(r.fit(const Cell(3, 5), BuildTool.invert), isFalse);
    expect(r.fit(const Cell(8, 2), BuildTool.invert), isTrue);
    expect(r.fit(const Cell(8, 2), BuildTool.lift), isTrue);
    expect(r.fit(const Cell(3, 5), BuildTool.invert), isTrue);
  });
  testWidgets(
    'short landscape fits the maze and keeps every tray part and reading reachable',
    (t) async {
      await t.binding.setSurfaceSize(const Size(568, 320));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final tileSizes = <(MazeSheet, BuildTool), Size>{};
      for (final style in [SheetStyle.paperSheet, SheetStyle.fiberConsole]) {
        for (final sheet in puzzleSet.sheets) {
          await t.pumpWidget(
            MaterialApp(
              home: SheetLook(
                choice: SheetLookChoice(style: style),
                child: JunctionMazeRoom(key: ValueKey(sheet), sheet: sheet),
              ),
            ),
          );
          await t.pumpAndSettle();
          final board = t.getRect(find.byKey(const ValueKey('playing-area')));
          final info = t.getRect(find.byKey(const ValueKey('puzzle-info')));
          final wash = find.byKey(const ValueKey('board-wash'));
          if (style.usesWatercolourPaper) {
            expect(t.getRect(wash), board);
            await t.tap(find.byTooltip('Zoom in'));
            await t.pumpAndSettle();
            expect(t.getRect(wash), board);
            await t.tap(find.byTooltip('Fit board'));
            await t.pumpAndSettle();
          } else {
            expect(wash, findsNothing);
          }
          final layout = MazeBoardLayout(sheet);
          final socket = sheet.sockets.first + sheet.origin;
          final pitch = t
              .getSize(find.byKey(ValueKey('fit-${socket.x}-${socket.y}')))
              .width;
          for (final cell in sheet.outside.keys) {
            final center =
                board.center +
                (layout.point(cell) - layout.field.center) * pitch;
            final margin = .8 * pitch;
            expect(
              board.deflate(margin).contains(center),
              isTrue,
              reason: '${sheet.title} $cell',
            );
          }
          Future<void> checkVisible(Finder child) async {
            await t.ensureVisible(child);
            await t.pumpAndSettle();
            final content = t.getRect(child);
            final viewport = t.getRect(
              find.ancestor(
                of: child,
                matching: find.byType(SingleChildScrollView),
              ),
            );
            expect(viewport.inflate(.01).contains(content.topLeft), isTrue);
            expect(
              viewport.inflate(.01).contains(content.bottomRight),
              isTrue,
              reason: '${sheet.title} ${style.name}: $content in $viewport',
            );
            expect(info.contains(content.center), isTrue);
          }

          await t.tap(find.byKey(ValueKey('fit-${socket.x}-${socket.y}')));
          await t.pumpAndSettle();
          final selected = sheet.initialTool;
          for (final tool in [...sheet.stock.keys, BuildTool.lift]) {
            if (tool == selected && sheet.stock[tool] == 1) {
              expect(find.byKey(ValueKey('tool-${tool.name}')), findsNothing);
              continue;
            }
            final tile = find.byKey(ValueKey('tool-${tool.name}'));
            await checkVisible(tile);
            final shape = t.widget<TextButton>(tile).style!.shape!.resolve({});
            expect(shape!.side.style, BorderStyle.none);
            final size = t.getSize(tile);
            expect(size.height, greaterThanOrEqualTo(PartsTray.tileHeight));
            final previous = tileSizes.putIfAbsent((sheet, tool), () => size);
            expect(size, previous);
          }
          final digits = find.byType(PuzzleDigitSocket);
          for (var i = 0; i < digits.evaluate().length; i++) {
            await checkVisible(digits.at(i));
          }
          expect(t.takeException(), isNull);
        }
      }
    },
  );
  testWidgets(
    'construct, test an open joint, edit and deliver through the console',
    (t) async {
      await t.binding.setSurfaceSize(const Size(667, 375));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final store = _MemoryMazeStore();
      await t.runAsync(() async {
        await t.pumpWidget(MaterialApp(
          home: GameShell(store: store, settingsLoaded: true, audioEnabled: false),
        ));
        await Future<void>.delayed(Duration.zero);
      });
      await t.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      Future<void> until(Finder f) async {
        for (var i = 0; i < 350 && f.evaluate().isEmpty; i++) {
          await t.pump(const Duration(milliseconds: 115));
        }
        expect(f, findsOneWidget);
      }

      Future<void> fit(String tool, int x, int y, int count) async {
        await tap(find.byKey(ValueKey('tool-$tool')));
        for (var i = 0; i < count; i++) {
          await tap(find.byKey(ValueKey('fit-$x-$y')));
        }
      }

      await tap(find.text('Play'));
      expect(find.text('Puzzle Set'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Switchback'), 180);
      await tap(find.text('Switchback'));
      await tap(find.byTooltip('Parts guide'));
      expect(find.textContaining(BuildTool.clock.rule), findsOneWidget);
      await tap(find.byTooltip('Close'));
      expect(find.byTooltip('Maze help'), findsNothing);
      await t.tap(find.byTooltip('Play'));
      await until(find.byTooltip('Edit launch build'));
      await tap(find.byTooltip('Edit launch build'));
      for (final m in placements(clockLoop)) {
        await fit(m.tool.name, m.x, m.y, m.taps);
      }
      await t.tap(find.byTooltip('Play'));
      await until(find.text('Beat 10'));
      expect(find.text('B received a 0 without the token'), findsOneWidget);
      expect(find.byType(TrayPartFace), findsNothing);
      await t.tap(find.byTooltip('Pause'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('fit-8-2')), findsNothing);
      expect(find.byType(TrayPartFace), findsNothing);
      await t.tap(find.byTooltip('Play'));
      final mark = find.byKey(const ValueKey('maze-board-result'));
      await until(mark);
      expect(
        t.widget<Semantics>(mark).properties.label,
        MazeEnding.recovered.message,
      );
      expect(find.text(MazeEnding.recovered.message), findsNothing);
      await tap(find.byTooltip('Edit launch build'));
      expect(find.text('Beat 0'), findsOneWidget);
      final inverter = find.byKey(const ValueKey('tool-invert'));
      expect(inverter, findsNothing);
      await fit('lift', 8, 2, 1);
      expect(
        find.descendant(of: inverter, matching: find.text('×1')),
        findsOneWidget,
      );
      await fit('invert', 8, 2, 1);
      expect(inverter, findsNothing);
      await tap(find.byKey(const ValueKey('tool-lift')));
      await t.longPress(find.byKey(const ValueKey('fit-8-2')));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Play'));
      await until(mark);
      expect(
        t.widget<Semantics>(mark).properties.label,
        MazeEnding.recovered.message,
      );
      await tap(find.byTooltip('Home'));
      await tap(find.text('Play'));
      expect(store.completed, {'1.8'});
      expect(find.text('Puzzle Set'), findsOneWidget);
    },
  );
}


class _MemoryMazeStore extends MazeStore {
  Set<String> completed = {};
  @override
  Future<Set<String>> load() async => Set.of(completed);
  @override
  Future<void> write(Set<String> values) async => completed = Set.of(values);
}
