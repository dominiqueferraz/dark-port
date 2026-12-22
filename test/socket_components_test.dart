import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/group_builds.dart';
import 'support/maze_replay.dart';
import 'support/radio_builds.dart';

const socket = Cell(2, 2);
const drive = Cell(7, 1);

JunctionMaze testPlate({bool slides = false}) => JunctionMaze(
  sheet: MazeSheet(
    slot: 1,
    title: 'Socket test',
    progressId: 'socket-test',
    objective: '',
    initialTool: BuildTool.and,
    routeGoal: MazeRouteGoal.shortPassage,
    width: 10,
    height: 5,
    source: const Cell(1, 2),
    west: MazePlate(
      origin: const Cell(2, 1),
      side: 3,
      rotates: !slides,
      railOffset: slides ? const Cell(0, 1) : null,
      sockets: {Cell(0, 1), Cell(1, 1)},
      fixedPlate: {
        Cell(0, 0): [(a: 1, b: 3)],
        Cell(2, 0): [(a: 0, b: 2)],
      },
    ),
    outside: {
      drive: [(a: 0, b: 2)],
      Cell(8, 1): [(a: 0, b: 2)],
      Cell(1, 0): [(a: 1, b: 3)],
    },
    fixtures: [
      FiberReceiver(drive, 0, slides ? FiberPart.tripSwitch : FiberPart.clock),
    ],
    stock: {for (final tool in BuildTool.values) tool: 1},
  ),
);

void main() {
  test('a held bit keeps its bearing relative to a turning coil', () {
    const coil = Cell(4, 1);
    final run = testPlate();
    expect(run.fit(coil, BuildTool.delayCoil), isTrue);
    final bit = MazePulse(const Cell(3, 1), 0, 0)..tokens = 1;
    run.pulses = [bit, MazePulse(const Cell(6, 1), 0, 1)];
    run.step();
    expect(run.turns, 1);
    expect(bit.position, run.fittingPosition(coil));
    expect((bit.heading, bit.heldInCoil), (1, true));
    run.step();
    expect((bit.position, bit.digit, bit.tokens), (const Cell(4, 3), 0, 1));
    expect(bit.heldInCoil, isFalse);
  });

  test('a socket fitting owns its ports and returns the displaced piece', () {
    final run = testPlate();
    const straight = BuildTool.straight, invert = BuildTool.invert;
    expect(run.fit(socket, straight), isTrue);
    for (var h = 0; h < 4; h++) {
      expect(run.fit(socket, invert), isTrue);
      expect(run.readerAt(socket)!.heading, h);
      expect(run.lanesAt(socket), [(a: (h + 2) % 4, b: h)]);
      expect(run.build.remaining(straight), 1);
      expect(run.build.remaining(invert), 0);
    }
    final copy = JunctionMaze.fromBuild(run.build);
    expect(run.fit(socket, straight), isTrue);
    expect(run.build.remaining(invert), 1);
    expect(copy.dropFitting(socket, const Cell(1, 0)), isTrue);
    expect(copy.readerAt(const Cell(1, 0))!.heading, 3);
    expect(copy.lanesAt(socket), isNull);
    expect(copy.fit(const Cell(1, 0), invert), isTrue);
    expect(copy.readerAt(const Cell(1, 0))!.heading, 1);
    expect(copy.dropFitting(const Cell(1, 0), socket), isTrue);
    expect(copy.readerAt(socket)!.heading, 1);
    expect(copy.dropFitting(socket, null), isTrue);
    expect(copy.build.remaining(invert), 1);
    expect(copy.lanesAt(socket), isNull);
  });

  for (final tool in [BuildTool.invert, BuildTool.read, BuildTool.write]) {
    test('${tool.label} acts only along its socket arrow', () {
      for (final heading in [0, 2]) {
        final run = testPlate();
        expect(run.fit(socket, tool), isTrue);
        run.pulses = [MazePulse(socket - headings[heading], heading, 1)];
        run.step();
        if (heading == 2) {
          expect(run.ending, MazeEnding.blockedPort);
          expect(run.activatedFittings, isNot(contains(socket)));
          expect(run.pulses, isEmpty);
        } else {
          expect(run.ending, isNull);
          expect(run.pulses.single.digit, tool != BuildTool.write ? 0 : 1);
        }
        expect(
          run.registerBit,
          heading == 0 && tool == BuildTool.write ? 1 : 0,
        );
      }
    });
  }

  for (final tool in [BuildTool.and, BuildTool.or, BuildTool.xor]) {
    test('${tool.label} combines rear and left inputs and emits forward', () {
      for (var h = 0; h < 4; h++) {
        for (final a in [0, 1]) {
          for (final b in [0, 1]) {
            final run = testPlate();
            for (var n = 0; n <= h; n++) {
              expect(run.fit(socket, tool), isTrue);
            }
            final side = (h + 1) % 4;
            run.pulses = [
              MazePulse(socket - headings[h], h, a)..tokens = 1,
              MazePulse(socket - headings[side], side, b)..tokens = 2,
            ];
            run.step();
            final result = run.pulses.single;
            expect(
              (result.position, result.heading, result.tokens),
              (socket, h, 3),
            );
            expect(result.digit, switch (tool) {
              BuildTool.and => a & b,
              BuildTool.or => a | b,
              _ => a ^ b,
            });
          }
        }
      }
    });
  }

  test('the output blocks incoming bits and the unconnected side is open', () {
    for (final (travel, ending) in [
      (2, MazeEnding.blockedPort),
      (3, MazeEnding.openEnd),
    ]) {
      final run = testPlate();
      expect(run.fit(socket, BuildTool.and), isTrue);
      run.pulses = [MazePulse(socket - headings[travel], travel, 1)];
      run.step();
      expect(run.ending, ending);
    }
  });

  test(
    'an occupied gate turns with its plate and releases at its new position',
    () {
      final run = testPlate();
      expect(run.fit(socket, BuildTool.and), isTrue);
      run.pulses = [
        MazePulse(const Cell(1, 2), 0, 1),
        MazePulse(const Cell(2, 0), 1, 1),
        MazePulse(const Cell(6, 1), 0, 1),
      ];
      run.step();
      expect(run.rotations.single, 1);
      final sideInput = run.pulses.first;
      expect((sideInput.position, sideInput.heading), (const Cell(4, 1), 2));
      const turned = Cell(3, 1);
      expect(run.readerAt(turned)!.heading, 1);
      expect(run.gateReading(socket), '1 ·');
      run.step();
      final result = run.pulses.singleWhere(
        (pulse) => pulse.position == turned,
      );
      expect((result.digit, result.heading), (1, 1));
      expect(run.gateReading(socket), '· ·');
    },
  );

  test('a gate holding a bit prevents a slide at either rail stop', () {
    for (final shifted in [false, true]) {
      final run = testPlate(slides: true);
      expect(run.fit(socket, BuildTool.or), isTrue);
      if (shifted) run.shiftedPlates.add(0);
      final gate = run.fittingPosition(socket);
      run.pulses = [
        MazePulse(gate - headings[0], 0, 0),
        MazePulse(const Cell(6, 1), 0, 1),
      ];
      run.step();
      expect(run.ending, MazeEnding.occupiedPlate);
      expect(run.position, gate);
      expect(run.shiftedPlates.contains(0), shifted);
    }
  });

  test('socket NOT collects the tokens in Coupled Return and Relay Yard', () {
    final coupled = assemble(12, routes[12]!.first);
    const eastSocket = Cell(9, 10);
    expect(coupled.fittedToolAt(eastSocket), BuildTool.invert);
    final sheet = radioLinks.sheets[27];
    final relay = assembleRoute(sheet, radioBuilds[27].last);
    for (final (run, at, beats, heading, stars) in [
      (coupled, eastSocket, 127, 0, 7),
      (relay, const Cell(12, 2), 26, 3, 5),
    ]) {
      for (var n = 0; n < 4 && run.readerAt(at)?.heading != heading; n++) {
        expect(run.fit(at, BuildTool.invert), isTrue);
      }
      expect(run.readerAt(at)?.heading, heading);
      play(run);
      expect((run.beat, run.solutionStars), (beats, stars));
    }
  });
}
