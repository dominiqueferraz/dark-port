import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/machine.dart' show Cell, headings;
import 'package:dark_port/title_cover.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void leg(JunctionMaze r) {
  for (var i = 0; i < 500 && r.ending == null && !r.inDock; i++) {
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
  expect(r.inDock || r.ending != null, isTrue);
}

typedef TileSpec = (int, int, int, int);
const launchTiles = <TileSpec>[
  (1, 2, 0, 2),
  (2, 2, 2, 3),
  (2, 1, 1, 3),
  (5, 2, 0, 1),
  (5, 3, 1, 3),
  (5, 4, 0, 3),
  (3, 3, 0, 2),
  (4, 3, 2, 3),
  (4, 2, 1, 3),
];
const rewireTiles = <TileSpec>[
  (4, 2, 3, 0),
  (5, 2, 2, 0),
  (5, 4, 0, 2),
  (4, 4, 0, 2),
  (3, 4, 0, 3),
  (3, 3, 1, 2),
];
void lay(JunctionMaze r, Iterable<TileSpec> tiles) {
  for (final (x, y, a, b) in tiles) {
    final local = Cell(x, y), world = r.worldCell(local);
    final tool = (a - b) % 4 == 2 ? BuildTool.straight : BuildTool.elbow;
    for (var i = 0; i <= 4; i++) {
      final l = r.build.tiles[local]?.single;
      if (l != null && {l.a, l.b}.containsAll([a, b])) break;
      expect(i, lessThan(4));
      expect(r.fit(world, tool), isTrue);
    }
  }
}

void install(JunctionMaze r, Cell p, BuildTool tool, int heading) {
  expect(r.fit(p, tool), isTrue);
  if (r.readerAt(p)!.heading != heading) expect(r.fit(p, tool), isTrue);
  expect(r.readerAt(p)!.heading, heading);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  test(
    'the completed assembly mates on all eight ports throughout a full turn',
    () {
      final r = JunctionMaze();
      lay(r, launchTiles);
      for (var turn = 0; turn < 4; turn++) {
        r.turns = turn;
        var rimPorts = 0;
        for (final local in r.plate.keys) {
          final world = r.worldCell(local);
          expect(r.localCell(world), local);
          for (final lane in r.lanesAt(world)!) {
            for (final exit in [lane.a, lane.b]) {
              final next = world + headings[exit];
              if (!JunctionMaze.onPlate(next)) rimPorts++;
              final entry = (exit + 2) % 4;
              expect(
                r.lanesAt(next)!.any((l) => l.a == entry || l.b == entry),
                isTrue,
              );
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
      leg(empty);
      expect(empty.ending, MazeEnding.openEnd);
      expect(empty.openJoint, isNotNull);
      final r = JunctionMaze();
      final cells = [
        for (var y = 1; y <= 5; y++)
          for (var x = 1; x <= 5; x++)
            if (r.canFit(r.worldCell(Cell(x, y)), BuildTool.elbow))
              r.worldCell(Cell(x, y)),
      ];
      for (final p in cells.take(6)) {
        expect(r.fit(p, BuildTool.elbow), isTrue);
      }
      expect(r.fit(cells[6], BuildTool.elbow), isFalse);
      expect(r.fit(cells.first, BuildTool.elbow), isTrue);
      expect(r.fit(cells.first, BuildTool.lift), isTrue);
      expect(r.fit(cells[6], BuildTool.elbow), isTrue);
      expect(r.fit(cells[6], BuildTool.straight), isTrue);
      expect(r.build.remaining(BuildTool.elbow), 1);
      for (final e in JunctionMaze.outside.entries) {
        final l = e.value.single;
        expect(
          r.canFit(e.key, BuildTool.clock),
          l.a >= 0 &&
              l.b == (l.a + 2) % 4 &&
              !JunctionMaze.fixedReaders.containsKey(e.key),
        );
      }
    },
  );
  test(
    'both token deliveries and physically distinct player-built inlet paths',
    () {
      for (final detour in [false, true]) {
        for (final early in [false, true]) {
          final r = JunctionMaze();
          lay(
            r,
            detour
                ? [
                    ...launchTiles.skip(3),
                    (1, 2, 0, 2),
                    (2, 2, 0, 2),
                    (3, 2, 2, 3),
                    (3, 1, 1, 2),
                    (2, 1, 0, 3),
                  ]
                : launchTiles,
          );
          install(
            r,
            early ? const Cell(5, 1) : const Cell(4, 12),
            BuildTool.clock,
            2,
          );
          install(r, const Cell(1, 11), BuildTool.invert, 3);
          leg(r);
          expect(r.checkpoint!.token, early);
          expect(r.turns, 1);
          final dock = r.position;
          r.fit(const Cell(12, 5), BuildTool.clock);
          r.release();
          r.step();
          expect(r.position, dock + headings[2]);
          expect(r.fit(const Cell(4, 12), BuildTool.clock), isFalse);
          leg(r);
          expect(r.ending, early ? MazeEnding.escorted : MazeEnding.recovered);
          expect(
            r.beat,
            detour ? greaterThan(early ? 219 : 197) : equals(early ? 219 : 197),
          );
        }
      }
    },
  );
  test('rebuild fibers at the rotated dock with both control clips staying in place', () {
    final r = JunctionMaze();
    lay(r, launchTiles);
    install(r, const Cell(4, 12), BuildTool.clock, 2);
    install(r, const Cell(12, 5), BuildTool.invert, 0);
    leg(r);
    expect(r.checkpoint!.beat, 161);
    final modules = Map.of(r.build.readers), heldTiles = Map.of(r.build.tiles);
    r.release();
    leg(r);
    expect(r.ending?.won, isFalse);
    r.retry();
    for (final p in [const Cell(5, 3), const Cell(4, 3)]) {
      expect(r.fit(r.worldCell(p), BuildTool.lift), isTrue);
    }
    lay(r, rewireTiles);
    expect(r.build.readers, modules);
    expect(r.build.tiles, isNot(heldTiles));
    r.release();
    leg(r);
    expect(r.ending, MazeEnding.recovered);
    expect(r.beat, 197);
    r.retry();
    expect(r.build.tiles, heldTiles);
    expect(r.build.readers, modules);
    expect(r.turns, 1);
  });
  testWidgets(
    'construct, test an open joint, edit and deliver through the console',
    (t) async {
      await t.binding.setSurfaceSize(const Size(667, 375));
      addTearDown(() => t.binding.setSurfaceSize(null));
      var campaign = false;
      await t.pumpWidget(
        MaterialApp(
          home: TitleCover(
            onPlay: () {
              campaign = true;
            },
            onHelp: () {},
            onSettings: () {},
          ),
        ),
      );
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

      await tap(find.text('Maze prototype'));
      await tap(find.byTooltip('Parts guide'));
      await tap(find.byTooltip('Close'));
      await t.tap(find.byTooltip('Play'));
      await until(find.byTooltip('Edit launch build'));
      await tap(find.byTooltip('Edit launch build'));
      await fit('straight', 5, 5, 1);
      await fit('elbow', 6, 5, 3);
      await fit('straight', 6, 4, 2);
      await fit('elbow', 9, 5, 1);
      await fit('straight', 9, 6, 2);
      await fit('elbow', 9, 7, 4);
      await fit('straight', 7, 6, 1);
      await fit('elbow', 8, 6, 3);
      await fit('straight', 8, 5, 2);
      await fit('clock', 4, 12, 2);
      await fit('invert', 1, 11, 2);
      await t.tap(find.byTooltip('Play'));
      await until(find.byTooltip('Release'));
      await fit('clock', 12, 5, 1);
      await t.tap(find.byTooltip('Release'));
      await until(find.text(MazeEnding.recovered.message));
      await tap(find.byTooltip('Edit docked build'));
      expect(find.text('Beat 87'), findsOneWidget);
      await tap(find.byTooltip('Rewind'));
      await tap(find.byTooltip('Back'));
      await tap(find.text('Play'));
      expect(campaign, isTrue);
    },
  );
}
