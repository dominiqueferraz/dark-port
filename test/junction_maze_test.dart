import 'package:flutter/gestures.dart' show PointerScrollEvent;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_brief.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/maze_grid.dart' show Cell;
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/game_shell.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/group_builds.dart';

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
  test('Switchback retains its open construction grid, inventory and four return pairs', () {
    final run = JunctionMaze();
    final sheet = run.sheet;
    expect(sheet.title, 'Switchback');
    final sockets = sheet.sockets.map((p) => sheet.origin + p).toList();
    expect(sockets.length, greaterThanOrEqualTo(13));
    for (final p in sockets.take(7)) {
      expect(run.fit(p, BuildTool.elbow), isTrue);
    }
    expect(run.fit(sockets[7], BuildTool.elbow), isFalse);
    expect(run.dropFitting(sockets.first, null), isTrue);
    expect(run.fit(sockets[7], BuildTool.elbow), isTrue);
    expect(run.fit(sockets[7], BuildTool.straight), isTrue);
    expect(run.build.remaining(BuildTool.elbow), 1);
    final layout = MazeBoardLayout(sheet);
    expect(layout.rimOpenings.length, 8);
    for (var turn = 0; turn < 4; turn++) {
      run.turns = turn;
      for (final local in sheet.fixedPlate.keys) {
        final world = run.worldCell(local);
        expect(run.localCell(world), local);
        expect(
          layout.point(world) - layout.plateOrigin,
          layout.localPoint(world - sheet.origin),
        );
      }
    }
  });

  testWidgets('drag fitted pieces between sockets or off the line', (t) async {
    final sheet = MazeSheet.atSlot(0);
    await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: sheet)));
    Finder target(int x, int y) => find.byKey(ValueKey('fit-$x-$y'));
    final straight = find.byKey(const ValueKey('tool-straight'));
    await t.tap(find.byTooltip('Board zoom'));
    await t.pumpAndSettle();
    await t.tap(find.byWidgetPredicate(
      (w) => w is CheckedPopupMenuItem<double> && w.value == 2,
    ));
    await t.pumpAndSettle();
    final from = t.getCenter(target(9, 3));
    final to = t.getCenter(target(7, 8));
    await t.tapAt(from);
    await t.pump();
    expect(straight, findsNothing);

    final cancel = await t.startGesture(from);
    await cancel.moveBy(const Offset(24, 0));
    await t.pump();
    await cancel.cancel();
    await t.pumpAndSettle();
    expect(target(9, 3), findsOneWidget);
    expect(straight, findsNothing);

    await t.dragFrom(from, to - from);
    await t.pumpAndSettle();
    expect(target(9, 3), findsNothing);
    expect(target(7, 8), findsOneWidget);
    expect(straight, findsNothing);

    final board = t.getRect(find.byKey(const ValueKey('playing-area')));
    await t.dragFrom(to, board.bottomLeft + const Offset(8, -8) - to);
    await t.pumpAndSettle();
    expect(straight, findsOneWidget);
    await t.tap(target(9, 3));
    await t.pump();
    expect(straight, findsNothing);
  });

  testWidgets(
    'a board can be zoomed at a junction, panned, edited and fitted',
    (t) async {
      final sheet = MazeSheet.switchback;
      await t.pumpWidget(MaterialApp(home: JunctionMazeRoom(sheet: sheet)));
      final board = find.byKey(const ValueKey('playing-area'));
      final center = t.getCenter(board);
      final points = [
        for (final p in sheet.junctions.keys)
          find.byKey(ValueKey('junction-${p.x}-${p.y}')),
      ];
      points.sort(
        (a, b) => (t.getCenter(a) - center).distance.compareTo(
          (t.getCenter(b) - center).distance,
        ),
      );
      final target = points.first;
      final at = t.getCenter(target);
      await t.sendEventToBinding(
        PointerScrollEvent(position: at, scrollDelta: const Offset(0, -300)),
      );
      await t.pump();
      expect((t.getCenter(target) - at).distance, lessThan(.01));
      expect(find.byTooltip('Board zoom'), findsOneWidget);
      await t.dragFrom(center, const Offset(18, 22));
      await t.pump();
      await t.tap(target);
      await t.pump();
      await t.tap(find.byTooltip('Board zoom'));
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<double> && w.value == 1,
        ),
      );
      await t.pump();
      expect(t.getCenter(target), at);
      await t.tap(find.byTooltip('Board zoom'));
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<double> && w.value == 10,
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getRect(target).width / t.getSize(target).width,
        closeTo(10, .001),
      );
      await t.tap(find.byTooltip('Board zoom'));
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<double> && w.value == 1,
        ),
      );
      await t.pump();
      expect(t.getCenter(target), at);
    },
  );
  testWidgets('Fit centers the field with asymmetric landscape safe areas', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(950, 430));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final sheet = MazeSheet.atSlot(21);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: const EdgeInsets.fromLTRB(58, 0, 22, 18)),
          child: child!,
        ),
        home: JunctionMazeRoom(sheet: sheet),
      ),
    );
    final pane = t.getRect(find.byKey(const ValueKey('board-pane')));
    final layout = MazeBoardLayout(sheet);
    final socket = t.getRect(find.byKey(const ValueKey('fit-8-6')));
    final fieldCenter =
        socket.center +
        (layout.field.center - layout.point(const Cell(8, 6))) * socket.width;
    expect((fieldCenter - pane.center).distance, lessThan(.01));
    final footer = t.getRect(find.byKey(const ValueKey('edit-toolbar-frame')));
    final header = t.getRect(find.byType(PuzzleNavigation));
    expect(footer.bottom, 430 - 18 - header.top);
    expect(footer.left, header.left);
    expect(footer.right, header.right);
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
          final pane = t.getRect(find.byKey(const ValueKey('board-pane')));
          final footer = t.getRect(
            find.byKey(const ValueKey('edit-toolbar-frame')),
          );
          expect(board.center, pane.center);
          final header = t.getRect(find.byType(PuzzleNavigation));
          expect(footer.left, header.left);
          expect(footer.right, header.right);
          expect(info.bottom - footer.bottom, header.top - info.top);
          expect(footer.top, greaterThan(header.bottom));
          expect(
            t.getCenter(find.byTooltip('Play')).dx,
            t.getCenter(find.byTooltip('Back to group')).dx,
          );
          expect(
            t.getCenter(find.byTooltip('Board zoom')).dx,
            t.getCenter(find.byTooltip('Settings')).dx,
          );
          final brief = t.getRect(
            find.byKey(const ValueKey('puzzle-brief-frame')),
          );
          final tray = t.getRect(find.byKey(const ValueKey('tray-frame')));
          expect(brief.left, greaterThan(info.left + 6));
          expect(brief.right, lessThan(info.right - 6));
          expect(tray.left, brief.left);
          expect(tray.right, brief.right);
          final wash = find.byKey(const ValueKey('board-wash'));
          if (style.usesWatercolourPaper) {
            expect(t.getRect(wash), board);
            await t.tap(find.byTooltip('Board zoom'));
            await t.pumpAndSettle();
            await t.tap(
              find.byWidgetPredicate(
                (w) => w is CheckedPopupMenuItem<double> && w.value == 2,
              ),
            );
            await t.pumpAndSettle();
            expect(t.getRect(wash), board);
            await t.tap(find.byTooltip('Board zoom'));
            await t.pumpAndSettle();
            await t.tap(
              find.byWidgetPredicate(
                (w) => w is CheckedPopupMenuItem<double> && w.value == 1,
              ),
            );
            await t.pumpAndSettle();
          } else {
            expect(wash, findsNothing);
          }
          final layout = MazeBoardLayout(sheet);
          final build = JunctionMaze(sheet: sheet);
          final socket = [
            ...sheet.outsideSockets,
            ...sheet.sockets.map((p) => p + sheet.origin),
            ...?sheet.clockSites?.keys,
          ].firstWhere((p) => build.canFit(p, sheet.initialTool));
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
          for (final tool in sheet.stock.keys) {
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
        await t.pumpWidget(
          MaterialApp(
            home: GameShell(
              store: store,
              settingsLoaded: true,
              audioEnabled: false,
            ),
          ),
        );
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
      final route = routes[15]![2];
      for (final (tool, cell, taps) in route.fits) {
        await fit(tool.name, cell.x, cell.y, taps);
      }
      for (final (cell, taps) in route.junctions) {
        for (var i = 0; i < taps; i++) {
          await tap(find.byKey(ValueKey('junction-${cell.x}-${cell.y}')));
        }
      }
      final inverterCell = route.fits
          .firstWhere((a) => a.$1 == BuildTool.invert)
          .$2;
      final fitting = find.byKey(
        ValueKey('fit-${inverterCell.x}-${inverterCell.y}'),
      );
      await t.tap(find.byTooltip('Play'));
      await until(find.text('B received a 0 without the token'));
      expect(find.byType(TrayPartFace), findsNothing);
      await t.tap(find.byTooltip('Pause'));
      await t.pumpAndSettle();
      expect(fitting, findsNothing);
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
      final panel = t.getRect(find.byKey(const ValueKey('puzzle-info')));
      await t.drag(fitting, panel.center - t.getCenter(fitting));
      await t.pumpAndSettle();
      expect(
        find.descendant(of: inverter, matching: find.text('×1')),
        findsOneWidget,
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
