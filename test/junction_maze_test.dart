import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/machine.dart' show Cell, headings;
import 'package:dark_port/title_cover.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void leg(JunctionMaze r) {
  while (!r.inDock && r.ending == null) {
    final previous = r.position,
        travel = r.heading,
        turn = r.turns,
        bit = r.digit;
    r.step();
    expect(r.beat, lessThan(500));
    expect(r.position, previous + headings[travel]);
    final reader = JunctionMaze.receivers[r.position];
    final aligned = reader?.heading == travel;
    expect(r.clockInput, aligned && reader?.socket == r.socket ? bit : null);
    expect(
      r.turns,
      turn + (aligned && reader?.socket == r.socket && bit == 1 ? 1 : 0),
    );
    expect(
      r.digit,
      aligned && reader?.part == FiberPart.invert ? 1 - bit : bit,
    );
    expect(r.heading, isNot((travel + 2) % 4));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(WatercolourArt.load);
  test('all four orientations mate at the rim, with receivers on a single straight strand', () {
    for (final map in JunctionMaze.orientations) {
      for (final e in map.entries) {
        final ports = <int>{};
        for (final l in e.value) {
          expect(l.a, isNot(l.b));
          for (final d in [l.a, l.b].where((v) => v >= 0)) {
            expect(ports.add(d), isTrue);
            final neighbor = map[e.key + headings[d]]!;
            expect(
              neighbor.any((k) => k.a == (d + 2) % 4 || k.b == (d + 2) % 4),
              isTrue,
            );
          }
        }
      }
      for (final d in JunctionMaze.devices) {
        final l = map[d.at]!.single;
        expect({l.a, l.b}, {d.heading, (d.heading + 2) % 4});
        expect(d.accepts((d.heading + 2) % 4, 0), isFalse);
        expect(d.accepts((d.heading + 2) % 4, 1), isFalse);
      }
    }
    final routes = <String>{};
    for (final map in JunctionMaze.orientations) {
      final ports = <String>[];
      for (final e in map.entries.where((e) => JunctionMaze.onPlate(e.key))) {
        for (final lane in e.value) {
          for (final incoming in [lane.a, lane.b]) {
            if (JunctionMaze.onPlate(e.key + headings[incoming])) continue;
            var p = e.key, entry = incoming;
            do {
              final l = map[p]!.singleWhere(
                (l) => l.a == entry || l.b == entry,
              );
              final out = l.a == entry ? l.b : l.a;
              p += headings[out];
              entry = (out + 2) % 4;
            } while (JunctionMaze.onPlate(p));
            ports.add('${e.key + headings[incoming]}->$p');
          }
        }
      }
      expect(ports, hasLength(8));
      routes.add((ports..sort()).join());
    }
    expect(routes, hasLength(4));
  });
  test(
    'every patch pair, both deliveries, retries and forward-only docking',
    () {
      for (final start in JunctionMaze.sockets) {
        final r = JunctionMaze(socket: start);
        leg(r);
        if (start == 'Y') {
          expect(r.ending, MazeEnding.locked);
          continue;
        }
        final c = r.checkpoint!;
        expect(c.turns, 1);
        expect(c.token, start == 'Z');
        expect(c.beat, start == 'X' ? 87 : 109);
        for (final socket in JunctionMaze.sockets) {
          r.retry();
          expect(r.socket, start);
          r.patch(socket);
          final pos = r.position;
          r.step();
          expect(r.position, pos);
          r.release();
          r.step();
          expect(r.position, pos + const Cell(-1, 0));
          r.patch('invalid');
          r.patch(socket == 'X' ? 'Z' : 'X');
          expect(r.socket, socket);
          leg(r);
          if (socket == 'Y') {
            expect(
              r.ending,
              start == 'Z' ? MazeEnding.escorted : MazeEnding.recovered,
            );
            expect(r.beat, start == 'Z' ? 219 : 197);
            expect(r.turns, 2);
          } else {
            expect(r.ending, MazeEnding.openEnd);
          }
        }
      }
    },
  );
  testWidgets('patch, rotate, hold, repatch and archive through the console', (
    t,
  ) async {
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

    await tap(find.text('Maze prototype'));
    await tap(find.byTooltip('Parts guide'));
    expect(find.text('Fiber turntable'), findsOneWidget);
    await tap(find.byTooltip('Close'));
    await tap(find.byKey(const ValueKey('patch-X')));
    await t.tap(find.byTooltip('Play'));
    await until(find.byTooltip('Release'));
    await tap(find.byKey(const ValueKey('patch-Y')));
    await t.tap(find.byTooltip('Release'));
    await until(find.text(MazeEnding.recovered.message));
    await tap(find.byTooltip('Retry transfer'));
    expect(find.text('Beat 87'), findsOneWidget);
    await tap(find.byTooltip('Rewind'));
    expect(find.text('Beat 0'), findsOneWidget);
    await tap(find.byTooltip('Back'));
    await tap(find.text('Play'));
    expect(campaign, isTrue);
  });
}
