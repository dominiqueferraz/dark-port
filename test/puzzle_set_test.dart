import 'dart:math' as math;

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/output_readout.dart';
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/group_builds.dart';

import 'support/maze_replay.dart';

import 'support/board_paint.dart' show settleArtworkFit;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Group 1 numbers the mazes and preserves their completion IDs', () {
    expect(puzzleSet.sheets.map((s) => (s.number, s.title, s.progressId)), [
      ('1.1', 'First Fiber', 'first-fiber'),
      ('1.2', 'Token Bend', 'token-bend'),
      ('1.3', 'Quarter Turn', 'quarter-turn'),
      ('1.4', 'Four Ends', 'four-ends'),
      ('1.5', 'Second Pass', 'second-pass'),
      ('1.6', 'Return Crossing', 'return-crossing'),
      ('1.7', 'Change Bit', 'change-bit'),
      ('1.8', 'Return to One', 'dock-receipt'),
      ('1.9', 'Switchback', '1.8'),
      ('1.10', 'First Write', 'first-write'),
      ('1.11', 'Bit Wheel', 'bit-wheel'),
      ('1.12', 'Coupled Return', 'coupled-return'),
      ('1.13', 'Two Arrivals', 'two-arrivals'),
      ('1.14', 'Carbon Copy', 'carbon-copy'),
      ('1.15', 'Relay Copies', 'relay-copies'),
      ('1.16', 'Hold Position', 'hold-position'),
      ('1.17', 'Needle Eye', 'needle-eye'),
      ('1.18', 'Archive Receipt', 'archive-receipt'),
      ('1.19', 'Twin Needles', 'twin-needles'),
      ('1.20', 'Halfway Round', 'halfway-round'),
      ('1.21', 'Two Sources', 'two-sources'),
      ('1.22', 'Change of Shift', 'change-of-shift'),
      ('1.23', 'Negative Space', 'negative-space'),
      ('1.24', 'Counterflow', 'counterflow'),
      ('1.25', 'Borrowed Turn', 'borrowed-turn'),
      ('1.26', 'Return Passage', 'return-passage'),
      ('1.27', 'Rim Circuit', 'rim-circuit'),
      ('1.28', 'Sealed Circuit', 'sealed-circuit'),
      ('1.29', 'Last Collection', 'last-collection'),
    ]);
    expect(routes.keys, puzzleSet.sheets.map((s) => s.slot));
  });

  for (final entry in routes.entries) {
    final slot = entry.key;
    test(
      '1.$slot replays each reference build and rejects an incomplete one',
      () {
        for (final (i, actions) in entry.value.indexed) {
          final run = assemble(slot, actions);
          final clocks = play(run);
          expect(run.ending!.won, isTrue);
          expect(run.beat, actions.beats);
          expect(run.solutionStars, actions.stars);
          if (slot == 5) {
            expect(clocks, [(0, 1), (0, 1)]);
            expect(run.token, i == 1);
          }

          final edit = JunctionMaze.fromBuild(run.build);
          expect(edit.rotations, [
            for (final _ in run.sheet.plates) 0,
            for (final rotor in run.sheet.rotors) rotor.openingTurns,
          ]);
          expect(edit.beat, 0);
          expect(edit.litSinks, isEmpty);
          expect(edit.token, isFalse);
          expect(edit.dockReceipt, isNull);
          expect(edit.dropFitting(actions.fits.first.$2, null), isTrue);
          play(edit);
          expect(edit.ending, switch (run.sheet.progressId) {
            'change-bit' => MazeEnding.wrongReceiver,
            'two-arrivals' => MazeEnding.outputShort,
            'archive-receipt' => MazeEnding.locked,
            'sealed-circuit' => MazeEnding.missingToken,
            'rim-circuit' => i == 0 ? MazeEnding.wrongReceiver : MazeEnding.missingReceipt,
            'last-collection' => i == 1 ? MazeEnding.wrongOutput : MazeEnding.openEnd,
            _ => MazeEnding.openEnd,
          });
          expect(edit.solutionStars, 0);
          expect(edit.build.junctionSettings, run.build.junctionSettings);
        }
      },
    );
  }

  test('Sealed Circuit trades the four-site par for a two-site insert ride', () {
    final par = assemble(28, routes[28]!.last);
    play(par);
    expect((par.beat, par.solutionStars), (37, 3));
    final ride = fitPieces(MazeSheet.atSlot(28), [
      (BuildTool.invert, const Cell(5, 4), 1),
      (BuildTool.clock, const Cell(1, 1), 1),
    ]);
    while (ride.beat < 36 && ride.ending == null) {
      ride.step();
    }
    expect(ride.dockReceipt, (beat: 2, token: false));
    expect(ride.clockReads.single.turn, 1);
    expect(ride.position, const Cell(3, 1));
    expect(ride.token, isFalse);
    play(ride);
    expect(ride.collectedTokens, {const Cell(0, 0)});
    expect((ride.ending, ride.beat, ride.solutionStars),
        (MazeEnding.recovered, 53, 5));
  });

  test('Coupled Return can earn Short Passage, Token Run and West Half Turn together', () {
    final run = assemble(12, routes[12]!.first);
    expect(run.dropFitting(const Cell(8, 7), const Cell(6, 2)), isTrue);
    play(run);
    expect(run.ending, MazeEnding.outputFull);
    expect((run.beat, run.solutionStars), (125, 15));
  });

  test('the 25-beat Relay Copies shortcut misses the final inlet', () {
    final run = assemble(15, routes[15]![2]);
    expect(run.dropFitting(const Cell(2, 3), const Cell(3, 9)), isTrue);
    // Turn the relocated Copy from north to south.
    for (var i = 0; i < 2; i++) {
      expect(run.fit(const Cell(3, 9), BuildTool.copy), isTrue);
    }
    play(run);
    expect(run.ending, MazeEnding.wrongOutputInlet);
    expect((run.beat, run.outputFilled, run.solutionStars), (25, 2, 0));
  });

  test('Change Bit needs the upper NOT to bring the token to B0', () {
    final short = assemble(7, routes[7]!.first);
    play(short);
    expect(short.dockReceipt, (beat: 7, token: false));

    final token = assemble(7, routes[7]!.last);
    play(token);
    expect(token.dockReceipt, (beat: 9, token: true));
    expect((token.digit, token.ending), (0, MazeEnding.lit));

    final reused = assemble(7, routes[7]!.last);
    expect(reused.dropFitting(const Cell(5, 0), const Cell(3, 1)), isTrue);
    play(reused);
    expect(reused.collectedTokens, {const Cell(3, 0)});
    expect(reused.dockReceipt, isNull);
    expect((reused.digit, reused.ending), (1, MazeEnding.wrongReceiver));
  });

  test('Return to One needs a different powered turn for each approach', () {
    for (final (route, turn, entry, heading, token) in [
      (routes[8]!.first, 1, const Cell(8, 4), 0, false),
      (routes[8]!.last, -1, const Cell(7, 3), 1, true),
    ]) {
      final run = assemble(8, route);
      final clock = route.fits[2].$2;
      while (run.position != clock && run.ending == null) {
        run.step();
      }
      expect(run.dockReceipt, (beat: 3, token: false));
      expect(run.clockReads.single.input, 1);
      expect(run.clockReads.single.turn, turn);
      while (run.position != entry && run.ending == null) {
        run.step();
      }
      expect((run.position, run.digit, run.ending), (entry, 1, null));
      play(run);
      expect((run.digit, run.heading, run.token), (1, heading, token));

      final unpowered = assemble(8, route);
      expect(unpowered.fit(route.fits[1].$2, BuildTool.invert), isTrue);
      while (unpowered.position != clock && unpowered.ending == null) {
        unpowered.step();
      }
      expect(unpowered.clockReads.single.input, 0);
      expect(unpowered.rotations, [0]);
      play(unpowered);
      expect((unpowered.position, unpowered.openJoint, unpowered.ending),
          (entry, null, MazeEnding.openEnd));

      final reversed = assemble(8, route);
      reverseClock(reversed, clock);
      play(reversed);
      expect(reversed.dockReceipt, run.dockReceipt);
      expect((reversed.position, reversed.openJoint), (entry, null));
      expect((reversed.digit, reversed.ending), (1, MazeEnding.openEnd));
    }
  });

  test('First Write returns the original bit to the same OUT after NOT', () {
    for (final (route, first, second, token) in [
      (routes[10]!.first, 4, 20, false),
      (routes[10]!.last, 6, 24, true),
    ]) {
      final run = assemble(10, route);
      final writes = <(int, int, bool)>[];
      final returns = <(int, int)>[];
      while (run.ending == null && run.beat <= second) {
        final filled = run.outputFilled;
        run.step();
        expect(run.position, isNot(run.sheet.source));
        if (run.position == const Cell(1, 1)) returns.add((run.beat, run.digit));
        if (run.outputFilled > filled) {
          expect(run.position, run.sheet.outputStation!.at);
          writes.add((run.beat, run.digit, run.token));
        }
      }
      expect(returns, [(token ? 18 : 16, 0)]);
      expect(writes, [(first, 1, token), (second, 0, token)]);
      expect(run.ending, MazeEnding.outputFull);
    }
  });

  test('the shortcut brings a token-bearing 1 to the locked archive', () {
    final run = assemble(18, routes[18]!.first);
    expect(run.turnJunction(const Cell(3, 1)), isTrue);
    expect(run.turnJunction(const Cell(3, 1)), isTrue);
    expect(run.turnJunction(const Cell(3, 3)), isTrue);
    play(run);
    expect(run.ending, MazeEnding.locked);
    expect(run.beat, 8);
    expect(run.digit, 1);
    expect(run.token, isTrue);
    expect(run.dockReceipt, isNull);
  });

  test(
    'local turns exchange insert passages while their frames stay still',
    () {
      final twin = assemble(19, routes[19]!.last);
      Cell firstOutlet() {
        final pulse = JunctionMaze.fromBuild(twin.build);
        // Both settings read the same west inlet on beat 2.
        pulse.step();
        do {
          pulse.step();
        } while (pulse.ending == null &&
            (pulse.position.x - 3).abs() <= 1 &&
            (pulse.position.y - 3).abs() <= 1);
        expect(pulse.ending, isNull);
        return pulse.position;
      }

      expect(firstOutlet(), const Cell(3, 1));
      expect(twin.fit(const Cell(1, 3), BuildTool.clock), isTrue);
      expect(firstOutlet(), const Cell(4, 5));
      expect(twin.rotations, [0, 0, 0, 0]);
      for (final route in routes[22]!) {
        final shift = assemble(22, route);
        while (shift.sourceIndex == 0 && shift.ending == null) {
          shift.step();
        }
        expect(shift.sourceIndex, 1);
        expect(shift.rotations, [0, 1]);
        expect(shift.litSinks, {shift.sheet.dispatches.first.sink});
        play(shift);
        expect(shift.ending, MazeEnding.allLit);
        expect(shift.rotations, [0, 1]);
      }
    },
  );

  test('Borrowed Turn needs both the insert turn and its host plate turn', () {
    for (final route in routes[25]!) {
      final run = assemble(25, route);
      final insert = run.sheet.rotors.single;
      Cell axle() => run.worldCell(insert.center, insert.plate);
      final start = axle();
      final reads = <(int, int)>[];
      while (run.ending == null && run.beat <= route.beats) {
        run.step();
        for (final read in run.clockReads) {
          reads.add((read.target, read.input));
          if (read.input == 1 && read.target == 1) {
            expect(run.rotations, [0, 1]);
            expect(axle(), start);
          }
          if (read.input == 1 && read.target == 0) {
            expect(run.rotations, [1, 1]);
            expect(axle(), isNot(start));
          }
        }
      }
      expect(reads, [(1, 1), (0, 1), if (route.beats == 36) (1, 0), (0, 0)]);
      expect(run.ending, MazeEnding.outputFull);
      expect(run.rotations, [1, 1]);
      final rewind = JunctionMaze.fromBuild(run.build);
      expect(rewind.rotations, [0, 0]);
      expect(rewind.worldCell(insert.center, insert.plate), start);
      for (final (tool, clock, _) in route.fits) {
        if (tool != BuildTool.clock) continue;
        final miss = JunctionMaze.fromBuild(run.build);
        expect(miss.dropFitting(clock, null), isTrue);
        play(miss);
        expect(miss.outputFilled, 1);
        expect(miss.ending!.won, isFalse);
        expect(miss.openJoint, isNull);
      }
    }
  });

  test('the new side contacts have reachable capped ends', () {
    for (final route in routes[12]!) {
      final run = assemble(12, route);
      expect(run.turnJunction(const Cell(9, 13)), isTrue);
      expect(run.turnJunction(const Cell(9, 13)), isTrue);
      play(run);
      expect(
        (run.beat, run.position, run.openJoint),
        (101, const Cell(9, 14), null),
      );
      expect(run.ending, MazeEnding.openEnd);
    }
    for (final route in routes[24]!) {
      final run = assemble(24, route);
      expect(run.turnJunction(const Cell(3, 4)), isTrue);
      expect(run.turnJunction(const Cell(3, 4)), isTrue);
      play(run);
      expect(
        (run.beat, run.position, run.openJoint),
        (6, const Cell(1, 3), null),
      );
      expect(run.ending, MazeEnding.openEnd);
    }
  });

  test('every ordered output objective references the live target pattern', () {
    for (final sheet in allMazeSheets.where((s) => s.outputTarget.isNotEmpty)) {
      expect(sheet.objective, contains('{pattern}'), reason: sheet.title);
    }
  });

  test('every sheet with an output sequence has one physical OUT station', () {
    for (final sheet in puzzleSet.sheets.where(
      (s) => s.outputTarget.isNotEmpty,
    )) {
      expect(
        sheet.fixtures.where((f) => f.part == FiberPart.output),
        hasLength(1),
      );
    }
  });
  test('Copy branches reach the same terminal OUT on separate beats', () {
    // Each write records its beat and travel heading into the single OUT.
    for (final (slot, index, arrivals, clockBeats, pickups) in [
      (14, 0, [(16, 1), (18, 3)], <int>[], 1),
      (14, 1, [(16, 1), (22, 2)], <int>[], 2),
      (14, 2, [(20, 0), (22, 1)], <int>[], 1),
      (14, 3, [(18, 3), (20, 0)], <int>[], 0),
      (15, 0, [(11, 0), (19, 1), (29, 2)], [3], 2),
      (15, 1, [(11, 0), (19, 3), (31, 2)], [3], 3),
      (15, 2, [(19, 3), (23, 0), (33, 2)], [9], 3),
      (15, 3, [(11, 1), (17, 3), (33, 2)], [6], 0),
    ]) {
      final run = assemble(slot, routes[slot]![index]);
      final writes = <(int, int)>[];
      final turns = <int>[];
      var mostPulses = 0;
      while (run.ending == null && run.beat <= arrivals.last.$1) {
        if (pickups == 0) {
          for (final pulse in run.pulses) {
            final next = pulse.position + headings[pulse.heading];
            expect(
              run.readerAt(next)?.part,
              isNot(FiberPart.token),
              reason: '${run.sheet.title} should bypass T1 at $next',
            );
          }
        }
        final entering = [
          for (final p in run.pulses)
            if (p.position + headings[p.heading] == run.sheet.outputStation!.at)
              p.heading,
        ];
        final filled = run.outputFilled;
        run.step();
        mostPulses = math.max(mostPulses, run.pulses.length);
        if (run.outputFilled != filled) {
          expect(run.lastWriteBeat, run.beat);
          writes.add((run.beat, entering.single));
        }
        if (run.clockInput == 1) turns.add(run.beat);
        if (run.outputFilled < arrivals.length) expect(run.ending, isNull);
      }
      expect(writes, arrivals);
      expect(turns, clockBeats);
      expect(mostPulses, slot == 14 ? 2 : 3);
      expect(run.ending, MazeEnding.outputFull);
      expect(run.collectedTokens.length, pickups);
      final rewind = JunctionMaze.fromBuild(run.build);
      expect(rewind.collectedTokens, isEmpty);
      expect(rewind.outputFilled, 0);
      expect(rewind.lastWriteBeat, isNull);
      expect(rewind.pulses.single.tokens, 0);
      expect(rewind.build.readers, run.build.readers);
    }
  });

  test('each Relay plate decoy stops a pulse from a real launch', () {
    for (final (route, changes, tip) in [
      (4, [(BuildTool.elbow, const Cell(11, 3), 1)], const Cell(12, 3)),
      (0, [(BuildTool.straight, const Cell(13, 3), 2)], const Cell(14, 2)),
      (0, [
        (BuildTool.straight, const Cell(13, 4), 1),
        (BuildTool.straight, const Cell(14, 4), 1),
      ], const Cell(15, 6)),
    ]) {
      final run = assemble(15, routes[15]![route]);
      for (final (tool, cell, taps) in changes) {
        if (run.fittedToolAt(cell) != null) {
          expect(run.dropFitting(cell, null), isTrue);
        }
        for (var tap = 0; tap < taps; tap++) {
          expect(run.fit(cell, tool), isTrue);
        }
      }
      play(run);
      expect(run.ending, MazeEnding.openEnd);
      expect(run.openJoint, isNull);
      expect(run.localCell(run.position, 0) + run.sheet.origin, tip);
    }
  });

  test('the Relay blind tip meets the socket edge through every turn', () {
    final run = JunctionMaze(sheet: MazeSheet.atSlot(15));
    final layout = MazeBoardLayout(run.sheet);
    const socket = Cell(11, 3), tip = Cell(12, 3);
    for (var turn = 0; turn < 4; turn++) {
      run.rotations[0] = turn;
      final a = run.worldCell(socket - run.sheet.origin, 0);
      final b = run.worldCell(tip - run.sheet.origin, 0);
      final delta = b - a;
      final edge = layout.point(a) +
          Offset(delta.x.toDouble(), delta.y.toDouble()) *
              (MazeBoardLayout.socketWidth / 2);
      expect(layout.joint(a, b, run: run), edge);
      expect(layout.joint(b, a, run: run), edge);
      if (turn == 0) {
        expect(layout.joint(a, b), edge);
        expect(layout.joint(b, a), edge);
      }
    }
  });

  test('Copy splits either digit from either side of its arrow', () {
    final blank = JunctionMaze(sheet: doubleSpiral);
    final cell = doubleSpiral.outside.keys.firstWhere(
      (at) => blank.canFit(at, BuildTool.copy),
    );
    for (var heading = 0; heading < 4; heading++) {
      for (final digit in [0, 1]) {
        final run = fitPieces(doubleSpiral, [(BuildTool.copy, cell, 3)]);
        final original = MazePulse(cell - headings[heading], heading, digit)..tokens = 1;
        run.pulses = [original];
        run.step();
        expect(run.pulses.first, same(original));
        expect(run.pulses.map((p) => (p.position, p.heading, p.digit, p.tokens)), [
          (cell, heading, digit, 1),
          if (heading.isOdd) (cell, 2, digit, 0),
        ]);
      }
    }
  });

  test('a copied bit returns to the same Copy and feeds the next delivery', () {
    final run = assemble(15, routes[15]![4]);
    const copy = Cell(2, 3), inverter = Cell(1, 7);
    expect(run.sheet.fixedReaders[inverter]?.part, FiberPart.invert);
    expect(
      run.build.readers.values.where((r) => r.part == FiberPart.copy),
      hasLength(1),
    );
    var returning = run.pulses.single;
    final splits = <(int, int)>[], writes = <(int, int)>[];
    final clocks = <(int, int)>[];
    while (run.ending == null && run.beat < 100) {
      final incoming = returning.position + headings[returning.heading] == copy;
      final arriving = [
        for (final p in run.pulses)
          if (p.position + headings[p.heading] == run.sheet.outputStation!.at)
            p.digit,
      ];
      final before = run.outputFilled;
      run.step();
      if (incoming) {
        final atCopy = run.pulses.where((p) => p.position == copy);
        expect(atCopy, hasLength(2));
        expect(atCopy.first, same(returning));
        returning = atCopy.last;
        expect(returning.heading, 1);
        splits.add((run.beat, returning.digit));
      }
      if (run.clockInput case final input?) clocks.add((run.beat, input));
      if (run.outputFilled > before) {
        writes.add((run.beat, arriving.single));
      }
    }
    expect(splits, [(2, 1), (18, 0), (34, 1), (50, 0)]);
    expect(clocks, [(3, 1), (19, 0), (35, 1), (51, 0)]);
    expect(writes, [(29, 1), (45, 0), (63, 1)]);
    expect(run.ending, MazeEnding.outputFull);
  });

  test('Relay can divert just the second copy through one token station', () {
    final run = assemble(15, routes[15]![3]);
    expect(run.fit(const Cell(3, 6), BuildTool.straight), isTrue);
    expect(run.dropFitting(const Cell(5, 7), const Cell(5, 6)), isTrue);
    expect(run.turnJunction(const Cell(2, 6)), isTrue);
    expect(run.dropFitting(const Cell(4, 10), const Cell(4, 9)), isTrue);
    play(run);
    expect(run.ending, MazeEnding.outputFull);
    expect(run.collectedTokens, {const Cell(2, 7)});
    expect(run.solutionStars, 1);
  });

  test('the two three-token Relay builds exchange clock and plate duties', () {
    for (final (route, originalClocks) in [
      (routes[15]![1], false),
      (routes[15]![2], true),
    ]) {
      final run = assemble(15, route);
      final original = run.pulses.single;
      final clockedBy = <MazePulse>[], crossedBy = <MazePulse>[];
      while (run.ending == null && run.beat < route.beats) {
        for (final pulse in run.pulses) {
          final next = pulse.position + headings[pulse.heading];
          final reader = run.readerAt(next);
          if (reader?.part == FiberPart.clock &&
              reader!.reads(pulse.heading) && pulse.digit == 1) {
            clockedBy.add(pulse);
          }
          if (!run.sheet.onPlate(pulse.position) && run.sheet.onPlate(next)) {
            crossedBy.add(pulse);
          }
        }
        run.step();
      }
      expect(run.ending, MazeEnding.outputFull);
      expect(clockedBy.single == original, originalClocks);
      expect(crossedBy.single == original, !originalClocks);
      expect(run.collectedTokens.length, 3);
    }
  });

  test(
    'Copy duplicates either digit and leaves carried tokens on the original',
    () {
      for (final bit in [0, 1]) {
        final run = assemble(14, routes[14]!.first);
        final original = run.pulses.single;
        original.digit = bit;
        original.tokens = 1;
        run.step();
        expect(
          run.pulses.map((p) => (p.position, p.heading, p.digit, p.tokens)),
          [(const Cell(2, 3), 0, bit, 1), (const Cell(2, 3), 1, bit, 0)],
        );
        run.step();
        expect(run.pulses.map((p) => p.position), [
          const Cell(3, 3),
          const Cell(2, 4),
        ]);
      }

      final straight = assemble(14, routes[14]!.first);
      expect(straight.fit(const Cell(2, 3), BuildTool.copy), isTrue);
      play(straight);
      expect(straight.outputFilled, 1);
      expect(straight.ending, MazeEnding.outputShort);
      expect(straight.solutionStars, 0);
    },
  );

  test('turning into the capped upper lead stops Carbon Copy', () {
    final run = assemble(14, routes[14]!.first);
    expect(run.fit(const Cell(7, 3), BuildTool.elbow), isTrue);
    play(run);
    expect(run.ending, MazeEnding.openEnd);
    expect(run.position, const Cell(6, 3));
    expect(run.outputFilled, 0);
  });

  test('a busy OUT rejects both arrivals, including on the final slot', () {
    for (final filled in [0, 1]) {
      final run = assemble(14, routes[14]!.first);
      run.outputFilled = filled;
      run.pulses.single
        ..position = const Cell(13, 4)
        ..heading = 1
        ..digit = run.sheet.outputTarget[filled];
      run.pulses.add(MazePulse(const Cell(13, 6), 3, 0));
      run.step();
      expect(run.ending, MazeEnding.outputBusy);
      expect(run.outputFilled, filled);
      expect(run.position, run.sheet.outputStation!.at);
      expect(run.solutionStars, 0);
    }
  });

  test('lengthening a Carbon Copy branch by two cells causes a collision', () {
    final run = assemble(14, routes[14]!.first);
    for (var x = 4; x <= 7; x++) {
      expect(run.dropFitting(Cell(x, 4), Cell(x, 5)), isTrue);
    }
    for (final x in [4, 7]) {
      expect(run.fit(Cell(x, 4), BuildTool.straight), isTrue);
      expect(run.fit(Cell(x, 4), BuildTool.straight), isTrue);
    }
    play(run);
    expect(run.beat, 18);
    expect(run.ending, MazeEnding.outputBusy);
    expect(run.outputFilled, 0);
  });

  test('a T1 pays out once when two copies reach it together', () {
    final pickup = assemble(14, routes[14]!.first);
    pickup.pulses.single.position = const Cell(10, 3);
    pickup.pulses.add(MazePulse(const Cell(10, 3), 0, 1));
    pickup.step();
    expect(pickup.pulses.map((p) => p.tokens), [1, 0]);
    expect(pickup.collectedTokens, {const Cell(11, 3)});
  });

  test('a sibling clock changes the plate only after all pulses advance', () {
    final run = assemble(15, routes[15]!.first);
    run.pulses.single
      ..position = const Cell(2, 3)
      ..heading = 1;
    run.pulses.add(MazePulse(const Cell(9, 3), 0, 1));
    run.step();
    expect(run.rotations, [1]);
    expect(run.ending, isNull);
    expect(run.pulses.last.position, const Cell(14, 1));
    expect(run.pulses.last.heading, 0); // The original bend, rotated with the plate.
  });

  test('the feedback routes revisit one physical OUT for all three digits', () {
    for (final slot in [11, 12]) {
      for (final (i, route) in routes[slot]!.indexed) {
        final run = assemble(slot, route);
        final writes = <(int, Cell, int)>[];
        final clocks = <(int, int)>[];
        while (run.ending == null && run.beat < 250) {
          final filled = run.outputFilled;
          run.step();
          if (run.clockInput case final input?) clocks.add((run.clockTarget, input));
          if (run.outputFilled > filled) {
            writes.add((run.beat, run.position, run.digit));
          }
          if (run.outputFilled < 3) expect(run.ending, isNull);
        }
        expect(run.ending, MazeEnding.outputFull);
        const out = Cell(1, 2), transfer = Cell(8, 3);
        expect(writes, switch ((slot, i)) {
          (11, 0) => [(27, out, 0), (57, out, 1), (73, out, 1)],
          (11, _) => [(29, out, 0), (61, out, 1), (79, out, 1)],
          (12, 0) => [(13, transfer, 1), (43, transfer, 1), (125, transfer, 0)],
          _ => [(13, transfer, 1), (43, transfer, 1), (127, transfer, 0)],
        });
        expect(clocks, switch ((slot, i)) {
          (11, _) => [(0, 0), (0, 1)],
          _ => [(1, 1), (0, 1), (1, 1), (0, 0)],
        });
        for (final head in run.sheet.fixtures.where((f) => f.part == FiberPart.output)) {
          final rewind = JunctionMaze.fromBuild(run.build);
          expect(rewind.outputFilled, 0);
          final reverse = (head.heading + 2) % 4;
          rewind.position = head.at - headings[reverse];
          rewind.heading = reverse;
          rewind.step();
          expect(rewind.position, head.at);
          expect(rewind.outputFilled, 0);
        }
      }
    }
  });

  test('both Coupled Return plates support different player-built passages', () {
    final second = assemble(12, routes[12]!.first);
    for (final (i, plate) in second.sheet.plates.indexed) {
      final first = assemble(12, routes[12]!.last);
      final firstOnly = first.build.tiles.keys.where(
        (socket) => socket.plate == i && !second.build.tiles.containsKey(socket),
      );
      expect(firstOnly, isNotEmpty);
      final gap = plate.origin + firstOnly.first.local;
      expect(first.dropFitting(gap, null), isTrue);
      play(first);
      expect(first.ending, MazeEnding.openEnd);
    }
  });

  test('reversing a feedback clock spoils delivery', () {
    for (final slot in [11, 12]) {
      for (final route in routes[slot]!) {
        for (final (_, at, _) in route.fits.where((a) => a.$1 == BuildTool.clock)) {
          final run = assemble(slot, route);
          reverseClock(run, at);
          if (slot == 11) {
            final printed = run.sheet.fixedReaders[const Cell(6, 2)]!;
            final flips = <(int, int)>[];
            while (run.ending == null && run.beat < 250) {
              final incoming = run.digit;
              run.step();
              if (run.activatedFittings.contains(printed.at)) {
                flips.add((incoming, run.digit));
              }
            }
            expect(flips, [(1, 0)]);
            expect(run.ending, MazeEnding.wrongOutput);
          } else {
            play(run);
          }
          expect(run.ending!.won, isFalse);
          expect(run.outputFilled, lessThan(3));
          expect(run.solutionStars, 0);
        }
      }
    }
  });

  test('Switchback preserves the dock, token and clock order of the original builds', () {
    for (final (route, dock, pickup, clock) in [
      (routes[9]![1], 12, 22, null),
      (routes[9]![2], 32, 14, null),
      (routes[9]![3], 12, 22, 8),
    ]) {
      final run = assemble(9, route);
      int? tokenBeat;
      final turns = <int>[];
      while (run.ending == null && run.beat < 100) {
        run.step();
        if (run.token) tokenBeat ??= run.beat;
        if (run.clockInput == 1) turns.add(run.beat);
      }
      expect(run.ending, MazeEnding.lit);
      expect(run.dockReceipt, (beat: dock, token: pickup < dock));
      expect(tokenBeat, pickup);
      expect(turns, [?clock]);
    }
  });

  test('Switchback keeps working clip choices on its shortened leads', () {
    final direct = routes[9]!.first;
    // Both upper mounts and both source mounts can supply the dock with a 0.
    for (final (at, taps) in [
      (const Cell(5, 1), 2),
      (const Cell(6, 0), 1),
      (const Cell(1, 4), 1),
      (const Cell(2, 4), 1),
    ]) {
      for (final receiverX in [11, 12]) {
        final run = assemble(9, direct);
        for (final clip in run.build.readers.keys.toList()) {
          run.dropFitting(clip, null);
        }
        for (var i = 0; i < taps; i++) {
          expect(run.fit(at, BuildTool.invert), isTrue);
        }
        expect(run.fit(Cell(receiverX, 6), BuildTool.invert), isTrue);
        play(run);
        expect(run.solutionStars, 1);
        expect(run.beat, direct.beats);
      }
    }

    // On the clocked build either free straight before T1 restores the 1.
    final clocked = routes[9]!.last;
    for (final beforeToken in [5, 7]) {
      final run = assemble(9, clocked);
      run.dropFitting(const Cell(10, 5), null);
      expect(run.fit(Cell(10, beforeToken), BuildTool.invert), isTrue);
      expect(play(run), [(0, 1)]);
      expect(run.beat, clocked.beats);
      expect(run.solutionStars, 7);
    }
  });

  test('Switchback requires a dock receipt and the right delivery digit', () {
    final route = routes[9]!.first;
    final missingReceipt = assemble(9, route);
    for (final (tool, at, _) in route.fits.where((a) => a.$1 == BuildTool.invert)) {
      expect(missingReceipt.fit(at, tool), isTrue);
    }
    play(missingReceipt);
    expect(missingReceipt.ending, MazeEnding.missingReceipt);
    expect(missingReceipt.solutionStars, 0);

    final wrongDigit = assemble(9, route);
    expect(wrongDigit.fit(const Cell(11, 6), BuildTool.invert), isTrue);
    play(wrongDigit);
    expect(wrongDigit.ending, MazeEnding.wrongReceiver);
    expect(wrongDigit.solutionStars, 0);
  });

  test('CLK uses signed turns and NOT follows its arrow on both axes', () {
    for (final tool in [BuildTool.clock, BuildTool.invert]) {
      final edit = JunctionMaze(sheet: MazeSheet.atSlot(9));
      for (final (cell, axis) in [
        (const Cell(6, 0), 0),
        (const Cell(5, 1), 1),
      ]) {
        for (final facing in [axis, axis + 2]) {
          expect(edit.fit(cell, tool), isTrue);
          expect(edit.readerAt(cell)!.heading, tool == BuildTool.clock ? axis : facing);
          for (final travel in [axis, axis + 2]) {
            for (final bit in [0, 1]) {
              final run = JunctionMaze.fromBuild(edit.build)
                ..position = cell - headings[travel]
                ..heading = travel
                ..digit = bit;
              run.step();
              final reads = travel == facing;
              expect(run.position, cell);
              expect(run.heading, travel);
              expect(
                run.digit,
                reads && tool == BuildTool.invert ? 1 - bit : bit,
              );
              expect(
                run.clockInput,
                tool == BuildTool.clock ? bit : null,
              );
              expect(run.turns, tool == BuildTool.clock ? (facing < 2 ? bit : -bit) : 0);
            }
          }
        }
        expect(edit.dropFitting(cell, null), isTrue);
      }
    }
  });

  test(
    'a fitted fiber carries the pulse both ways through each paired port',
    () {
      const cell = Cell(6, 2);
      for (final tool in [
        BuildTool.straight,
        BuildTool.elbow,
        BuildTool.junction,
      ]) {
        final edit = JunctionMaze(
          sheet: MazeSheet.atSlot(tool == BuildTool.junction ? 4 : 5),
        );
        final at = tool == BuildTool.junction ? cell : const Cell(8, 3);
        for (
          var turn = 0;
          turn < (tool == BuildTool.junction ? 3 : 4);
          turn++
        ) {
          expect(edit.fit(at, tool), isTrue);
          final lanes = tool == BuildTool.junction
              ? junctionPassages[turn]
              : [(a: turn, b: (turn + (tool == BuildTool.elbow ? 1 : 2)) % 4)];
          for (var entry = 0; entry < 4; entry++) {
            final run = JunctionMaze.fromBuild(edit.build)
              ..position = at + headings[entry]
              ..heading = (entry + 2) % 4;
            run.step();
            final lane = lanes
                .where((l) => l.a == entry || l.b == entry)
                .firstOrNull;
            if (lane == null) {
              expect(run.openJoint, at);
            } else {
              expect(run.position, at);
              expect(run.heading, lane.a == entry ? lane.b : lane.a);
            }
          }
        }
      }
    },
  );

  test('Return Crossing exterior wired builds need three pieces and working track pairings', () {
    final sheet = MazeSheet.atSlot(6);
    final empty = JunctionMaze(sheet: sheet);
    final sites = sheet.clockSites!.keys.where((at) => !sheet.west.contains(at)).toList();
    expect(sheet.stock, {BuildTool.junction: 1, BuildTool.clock: 2});
    expect(sheet.junctions, {const Cell(8, 6): 0});
    expect(sheet.fixedReaders[const Cell(11, 9)]?.part, FiberPart.clock);
    expect(sheet.has(FiberPart.invert), isFalse);
    expect(sites.where((p) => empty.canFit(p, BuildTool.clock)), sites);

    // Visit each partial and complete placement once, in mount order.
    Iterable<MazeBuild> clockBuilds(MazeBuild build, int start) sync* {
      yield build;
      if (build.remaining(BuildTool.clock) == 0) return;
      for (var i = start; i < sites.length; i++) {
        final edit = JunctionMaze.fromBuild(build);
        for (var direction = 0; direction < 2; direction++) {
          expect(edit.fit(sites[i], BuildTool.clock), isTrue);
          yield* clockBuilds(edit.build.copy(), i + 1);
        }
      }
    }

    final wins = <(int, int, bool), int>{};
    var builds = 0;
    for (final build in clockBuilds(empty.build, 0)) {
      for (var near = 0; near < 3; near++) {
        for (var far = 0; far <= 3; far++) {
          final run = JunctionMaze.fromBuild(build);
          for (var i = 0; i < near; i++) {
            expect(run.turnJunction(const Cell(8, 6)), isTrue);
          }
          for (var i = 0; i < far; i++) {
            expect(run.fit(const Cell(10, 6), BuildTool.junction), isTrue);
          }
          builds++;
          final crossings = <(int, int)>[];
          final clocks = <int>[];
          while (run.ending == null && run.beat < 300) {
            run.step();
            if (run.position.x == 9) {
              crossings.add((run.position.y, run.heading));
            }
            clocks.addAll(
              run.clockReads.where((read) => read.turn != 0).map((read) => read.target),
            );
          }
          expect(run.ending, isNotNull);
          expect(run.solutionStars & 7, run.ending!.won ? (run.token ? 5 : 3) : 0);
          if (!run.ending!.won) continue;
          expect(run.build.remaining(BuildTool.clock), 0);
          expect(run.build.remaining(BuildTool.junction), 0);
          expect(clocks, [0, 1, 0]);
          expect(crossings, run.token ? [(6, 0), (5, 2)] : [(5, 0), (6, 2)]);
          expect(run.beat, isIn([54, 66]));
          wins.update(
            (near, far, run.token),
            (count) => count + 1,
            ifAbsent: () => 1,
          );
        }
      }
    }
    expect(builds, 876);
    expect(wins, {(0, 3, false): 6, (1, 1, true): 6});
  });

  test('a clock at Return Crossing F4 fires before the west joint is clear', () {
    const clock = Cell(5, 3), joint = Cell(4, 7);
    for (final useFarCrossing in [false, true]) {
      final run = JunctionMaze(sheet: MazeSheet.atSlot(6));
      expect(run.fit(clock, BuildTool.clock), isTrue);
      for (var turn = 0; turn < 2; turn++) {
        expect(
          useFarCrossing
              ? run.fit(const Cell(10, 6), BuildTool.junction)
              : run.turnJunction(const Cell(8, 6)),
          isTrue,
        );
      }
      expect(play(run), [(0, 1)]);
      expect(
        (run.ending, run.position, run.openJoint, run.beat, run.digit),
        (MazeEnding.openEnd, const Cell(4, 6), joint, 5, 1),
      );
    }
  });

  test('the far crossing can send 1 to East before its return passage opens', () {
    final run = assemble(6, routes[6]!.first);
    expect(run.turnJunction(const Cell(10, 6)), isTrue);
    expect(play(run), [(0, 1), (0, 1)]);
    expect((run.ending, run.position, run.beat),
        (MazeEnding.openEnd, const Cell(14, 7), 38));
    expect((run.digit, run.openJoint, run.solutionStars), (1, null, 0));
  });

  test('a misplaced Return Crossing clock sends the bit into the capped return', () {
    final run = assemble(6, routes[6]!.first);
    // Move the departure CLK onto the upright below the left crossing.
    expect(run.dropFitting(const Cell(6, 2), const Cell(8, 7)), isTrue);
    expect(run.fittedToolAt(const Cell(8, 7)), BuildTool.clock);
    play(run);
    expect(run.ending, MazeEnding.openEnd);
    expect(run.position, const Cell(2, 1));
    expect(run.openJoint, isNull);
    expect(run.rotations, [0, 0]);
    expect(run.litSinks, isEmpty);
  });

  test(
    'moving a crossing keeps its pairing and removing it restores stock',
    () {
      final run = JunctionMaze(sheet: MazeSheet.atSlot(4));
      const left = Cell(2, 1), right = Cell(6, 2);
      expect(run.fit(left, BuildTool.junction), isTrue);
      expect(run.turnJunction(left), isTrue);
      expect(run.dropFitting(left, right), isTrue);
      expect(run.lanesAt(left), junctionPassages.first);
      expect(run.junctionSetting(right), 1);
      expect(run.build.remaining(BuildTool.junction), 1);
      expect(run.dropFitting(right, null), isTrue);
      expect(run.fittedToolAt(right), isNull);
      expect(run.build.remaining(BuildTool.junction), 2);

      final rim = JunctionMaze(sheet: MazeSheet.atSlot(6));
      const lead = Cell(10, 6);
      expect(rim.fit(lead, BuildTool.junction), isTrue);
      expect(rim.dropFitting(lead, null), isTrue);
      expect(rim.lanesAt(lead), [(a: 0, b: -1)]);
    },
  );

  test('Second Pass requires a working clock on both laps', () {
    for (final route in routes[5]!) {
      final clock = route.fits.last.$2;
      final reversed = assemble(5, route);
      expect(reversed.fit(clock, BuildTool.clock), isTrue);
      expect(play(reversed), [(0, 1)]);
      expect(reversed.turns, -1);
      expect(reversed.ending, MazeEnding.openEnd);
      expect(reversed.position, isNot(clock));

      final once = assemble(5, route);
      while (once.turns == 0 && once.ending == null) {
        once.step();
      }
      expect(once.turns, 1);
      once.build.readers.remove(clock);
      expect(play(once), isEmpty);
      expect(once.ending, MazeEnding.orbit);
    }
  });

  test(
    'moving the last fitting carries its orientation and obeys clip mounts',
    () {
      final run = assemble(5, routes[5]!.first);
      const elbow = Cell(8, 3), otherSocket = Cell(7, 2);
      final lane = run.lanesAt(elbow);
      expect(run.dropFitting(elbow, elbow), isFalse);
      expect(run.dropFitting(elbow, otherSocket), isTrue);
      expect(run.lanesAt(elbow), isNull);
      expect(run.lanesAt(otherSocket), lane);
      expect(run.build.remaining(BuildTool.elbow), 0);

      const clock = Cell(7, 3), vertical = Cell(8, 5);
      expect(run.fit(clock, BuildTool.clock), isTrue);
      expect(run.readerAt(clock)!.clockwise, isFalse);
      expect(run.dropFitting(clock, vertical), isTrue);
      expect(run.readerAt(vertical)!.heading, 1);
      expect(run.readerAt(vertical)!.clockwise, isFalse);
      expect(run.dropFitting(vertical, run.sheet.source), isTrue);
      expect(run.readerAt(vertical), isNull);
      expect(run.build.remaining(BuildTool.clock), 1);
      expect(run.dropFitting(run.sheet.source, null), isFalse);
      run.step();
      expect(run.dropFitting(otherSocket, null), isFalse);
      expect(run.lanesAt(otherSocket), lane);
    },
  );

  test('clocked routes need their turns to reconnect', () {
    for (final slot in routes.keys) {
      for (final route in routes[slot]!) {
        if (!route.fits.any((fit) => fit.$1 == BuildTool.clock)) continue;
        final run = assemble(slot, route);
        var intercepted = false;
        while (run.ending == null && run.beat < 2500) {
          final before = [...run.rotations];
          run.step();
          if (run.clockInput == 1) {
            intercepted = true;
            run.rotations.setAll(0, before);
          }
        }
        expect(intercepted, isTrue);
        expect(run.ending?.won, isFalse, reason: run.sheet.title);
      }
    }
  });
  test('stationary loops compact on both sides of the Arrival Order link row', () {
    final layout = MazeBoardLayout(branchingPassages.sheets[8]);
    final link = layout.point(const Cell(8, 4));
    final socketSide = layout.point(const Cell(9, 4));
    expect(link.dy, closeTo(socketSide.dy, 1e-9));
    expect(
      link.dy - layout.point(const Cell(8, 0)).dy,
      inInclusiveRange(3.0, 4.0),
    );
    expect(layout.point(const Cell(8, 9)).dy - link.dy, lessThan(5.0));

    final negativeSpace = MazeBoardLayout(MazeSheet.atSlot(23));
    final token = negativeSpace.point(const Cell(11, 5));
    final output = negativeSpace.point(const Cell(11, 3));
    expect(token.dy - output.dy, greaterThan(1));
  });

  test('small sheets leave visible fiber between a station and a loose clip', () {
    for (final (sheet, tool, token, clip, returnLead) in [
      (routeMemory.sheets[0], BuildTool.read, const Cell(2, 2), const Cell(2, 4), const Cell(5, 0)),
      (routeMemory.sheets[1], BuildTool.write, const Cell(6, 0), const Cell(5, 0), const Cell(6, 4)),
    ]) {
      final layout = MazeBoardLayout(sheet);
      expect(JunctionMaze(sheet: sheet).canFit(clip, tool), isTrue);
      expect((layout.point(token) - layout.point(clip)).distance, greaterThan(1.25));
      expect((layout.point(returnLead).dy - layout.point(token).dy).abs(), greaterThanOrEqualTo(2));
    }

    for (final size in [const Size(350, 240), const Size(540, 310)]) {
      for (final sheet in allMazeSheets) {
        final field = MazeBoardLayout(sheet).fittedTo(size).field;
        final pitch = math.min(
          size.width / field.width,
          size.height / field.height,
        );
        final scale = MazeBoardLayout.deviceScale(pitch);
        expect(pitch * scale, lessThanOrEqualTo(48.0001), reason: sheet.number);
        if (pitch <= 48) expect(scale, .90, reason: sheet.number);
      }
    }
  });

  test('the plate rims retain the specified padding and insert mounts', () {
    for (final sheet in allMazeSheets) {
      final layout = MazeBoardLayout(sheet);
      for (final plate in sheet.plates) {
        final rim = layout.forPlate(plate).rim;
        final edge = plate.side - 1;
        final rimSockets = plate.sockets.where((p) =>
            p.x == 0 || p.y == 0 || p.x == edge || p.y == edge);
        for (final socket in rimSockets) {
          expect(rim.contains(layout.localPoint(socket)), isTrue, reason: sheet.title);
        }
        final innerSpan = plate.side -
            (plate.rotates && plate.side > 3 && rimSockets.isEmpty ? 3 : 1);
        final padding = plate.side == 1 && plate.railOffset != null ? .91 : 1.10;
        expect(rim.width, closeTo(innerSpan + padding, 1e-9), reason: sheet.title);
        expect(rim.height, closeTo(rim.width, 1e-9), reason: sheet.title);
        expect(rim.tlRadiusX, .23, reason: sheet.title);
      }
    }
    final shift = MazeSheet.atSlot(22);
    final plate = shift.plates[shift.rotors.single.plate];
    expect(plate.side, 5);
    expect(plate.origin, const Cell(3, 3));
    expect(shift.rotors.single.center, const Cell(2, 2));
  });

  test('fixed and loose devices clear every plate in the set', () {
    for (final sheet in puzzleSet.sheets) {
      final run = JunctionMaze(sheet: sheet);
      final devices = {
        sheet.source,
        for (final launch in sheet.dispatches) launch.source,
        for (final part in sheet.fixtures) part.at,
        for (final point in sheet.outside.keys)
          if (run.canFit(point, BuildTool.clock) ||
              run.canFit(point, BuildTool.invert))
            point,
      };
      for (final plate in sheet.plates) {
        final layout = MazeBoardLayout(sheet, plate: plate);
        final rim = layout.rim;
        for (final p in devices) {
          if (plate.contains(p)) continue;
          final center = layout.point(p) - layout.plateOrigin;
          final reason = '${sheet.number} ${plate.origin} fitting $p';
          if (plate.rotates) {
            final sweep =
                math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;
            expect(
              (center - rim.center).distance - sweep,
              greaterThan(.62),
              reason: reason,
            );
          } else {
            expect(
              rim.outerRect.inflate(.875).contains(center),
              isFalse,
              reason: reason,
            );
          }
        }
      }
    }
  });

  test(
    'every rotating contact agrees with the routed fibers at all four angles',
    () {
      for (final sheet in puzzleSet.sheets) {
        final run = assemble(sheet.slot, routes[sheet.slot]!.first);
        final contacts = rotationContacts(run.build);
        run.rotations.fillRange(0, run.rotations.length, 0);
        bool accepts(Cell p, int d) =>
            run.lanesAt(p)?.any((l) => l.a == d || l.b == d) ?? false;
        for (final (target, marks) in contacts.indexed) {
          final insert = target >= sheet.plates.length;
          if (!insert && !sheet.plates[target].rotates) {
            expect(marks.moving, isEmpty);
            expect(marks.stationary, isEmpty);
            continue;
          }
          final rotor = insert
              ? sheet.rotors[target - sheet.plates.length]
              : null;
          final plate = sheet.plates[rotor?.plate ?? target];
          final side = insert ? 3 : plate.side;
          final origin = rotor == null
              ? plate.origin
              : plate.origin + rotor.center - const Cell(1, 1);
          final seenMoving = <FiberTip>{}, seenStationary = <FiberTip>{};
          for (var angle = 0; angle < 4; angle++) {
            run.rotations[target] = angle;
            for (var y = 0; y < side; y++) {
              for (var x = 0; x < side; x++) {
                final cell = origin + Cell(x, y);
                for (var d = 0; d < 4; d++) {
                  final neighbor = cell + headings[d],
                      local = neighbor - origin;
                  if (local.x >= 0 &&
                      local.y >= 0 &&
                      local.x < side &&
                      local.y < side) {
                    continue;
                  }
                  final back = (d + 2) % 4;
                  if (!accepts(cell, d) || !accepts(neighbor, back)) continue;
                  seenStationary.add((cell: neighbor, direction: back));
                  var start = Cell(x, y);
                  for (var n = 0; n < angle; n++) {
                    start = Cell(start.y, side - 1 - start.x);
                  }
                  seenMoving.add((
                    cell: origin + start,
                    direction: (d - angle) % 4,
                  ));
                }
              }
            }
          }
          run.rotations[target] = 0;
          expect(marks.moving, seenMoving, reason: sheet.title);
          expect(marks.stationary, seenStationary, reason: sheet.title);
        }
      }
    },
  );

  test('stationary crossings and junctions clear the swept rim', () {
    for (final sheet in allMazeSheets) {
      final crossings = {
        for (final e in sheet.outside.entries)
          if (e.value.length > 1) e.key,
        for (final plate in sheet.plates.where((p) => !p.rotates))
          for (final e in plate.fixedPlate.entries)
            if (e.value.length > 1) plate.origin + e.key,
        ...sheet.junctions.keys.where(
          (p) =>
              !sheet.onPlate(p) || !sheet.plates[sheet.plateIndex(p)].rotates,
        ),
      };
      for (final plate in sheet.plates.where((p) => p.rotates)) {
        final layout = MazeBoardLayout(sheet, plate: plate);
        final rim = layout.rim;
        final sweep =
            math.sqrt2 * (rim.width / 2 - rim.tlRadiusX) + rim.tlRadiusX;
        final axle = layout.plateOrigin + rim.center;
        for (final direction in headings) {
          final extreme =
              axle + Offset(direction.x * sweep, direction.y * sweep);
          expect(
            layout.field.contains(extreme),
            isTrue,
            reason: '${sheet.number} rotating rim at fit',
          );
        }
        final contacts = rotationContacts(JunctionMaze(sheet: sheet).build);
        for (final tip in contacts[sheet.plates.indexOf(plate)].moving) {
          final joint = layout.joint(
            tip.cell,
            tip.cell + headings[tip.direction],
            rotatingTip: true,
          );
          final stub = layout.point(tip.cell);
          final lead = layout.point(tip.cell + headings[tip.direction]);
          final lanes = plate.fixedPlate[tip.cell - plate.origin];
          if (lanes != null &&
              (lanes.length > 1 ||
                  lanes.any((lane) => lane.b != (lane.a + 2) % 4))) {
            expect(
              (joint - stub).distance,
              greaterThan(.49),
              reason: sheet.title,
            );
          }
          expect((lead - joint).distance, greaterThan(.49), reason: sheet.title);
          for (final d in headings) {
            final edge =
                joint +
                Offset(d.x.toDouble(), d.y.toDouble()) *
                    MazeBoardLayout.contactRadius;
            expect(
              layout.field.contains(edge),
              isTrue,
              reason: '${sheet.number} contact at fit',
            );
          }
        }
        for (final p in crossings) {
          final c = layout.point(p) - layout.plateOrigin - rim.center;
          // A four-port junction's 0.94-cell square also clears at its corners.
          final radius = sheet.junctions.containsKey(p)
              ? .47 * math.sqrt2
              : .35;
          expect(
            c.distance - radius,
            greaterThan(sweep),
            reason: '${sheet.number} ${cellLabel(p)}',
          );
        }
      }
    }
  });

  test('all sixteen orientation pairs preserve both plates’ local lanes', () {
    for (final sheet in puzzleSet.sheets.where(
      (sheet) => sheet.plates.length == 2 && sheet.rotors.isEmpty,
    )) {
      final slot = sheet.slot;
      final run = assemble(slot, routes[slot]!.first);
      for (var west = 0; west < 4; west++) {
        for (var east = 0; east < 4; east++) {
          run.rotations.setAll(0, [west, east]);
          for (final (i, plate) in sheet.plates.indexed) {
            for (var y = 0; y < plate.side; y++) {
              for (var x = 0; x < plate.side; x++) {
                final local = Cell(x, y);
                final world = run.worldCell(local, i);
                expect(run.localCell(world, i), local);
                final launch = plate.origin + local;
                final lanes = sheet.junctions.containsKey(launch)
                    ? junctionPassages[run.junctionSetting(launch)]
                    : run.build.tiles[(plate: i, local: local)] ??
                          plate.fixedPlate[local];
                final rotation = run.rotations[i];
                expect(
                  run.lanesAt(world),
                  lanes == null
                      ? null
                      : [
                          for (final lane in lanes)
                            (
                              a: lane.a < 0 ? -1 : (lane.a + rotation) % 4,
                              b: lane.b < 0 ? -1 : (lane.b + rotation) % 4,
                            ),
                        ],
                );
              }
            }
          }
        }
      }
    }
  });

  for (final style in SheetStyle.playerThemes) {
    testWidgets(
      'reference routes play through the ${style.name} theme on every sheet',
      (t) async {
        await t.binding.setSurfaceSize(const Size(667, 375));
        addTearDown(() => t.binding.setSurfaceSize(null));
        for (final entry in routes.entries) {
          final sheet = MazeSheet.atSlot(entry.key);
          for (final (i, actions) in entry.value.indexed) {
            var wins = 0;
            await t.pumpWidget(
              MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(disableAnimations: true),
                  child: child!,
                ),
                home: SheetLook(
                  choice: SheetLookChoice(style: style),
                  child: JunctionMazeRoom(
                    key: ValueKey((sheet, i)),
                    sheet: sheet,
                    onCompleted: (marks) {
                      expect(marks, actions.stars);
                      wins++;
                    },
                  ),
                ),
              ),
            );
            await settleArtworkFit(t);
            await t.pumpAndSettle();
            for (final action in actions.fits) {
              await replayFit(t, action);
            }
            for (final (cell, turns) in actions.junctions) {
              for (var turn = 0; turn < turns; turn++) {
                await t.tap(
                  find.byKey(ValueKey('junction-${cell.x}-${cell.y}')),
                );
                await t.pump();
              }
            }
            // Touching a disc during construction must leave its launch bearing intact.
            for (final (i, _) in sheet.rotors.indexed) {
              final mark = sheet.targetMark(sheet.plates.length + i);
              await t.tapAt(t.getCenter(find.byKey(ValueKey('rotor-$mark'))));
              await t.pump();
            }
            final stars = find.byKey(const ValueKey('solution-stars'));
            expect(stars, findsOneWidget);
            final headerCenter = t.getCenter(stars);
            await t.tap(find.byTooltip('Play'));
            await t.pump();
            expect(stars, findsNothing);
            expect(t.getCenter(find.text('Beat 1')), headerCenter);
            await t.tap(find.text('Beat 1'));
            await t.pump();
            expect(find.text('Beat 1'), findsOneWidget);
            final beat = JunctionMazeRoom.beatDurationFor(sheet);
            await t.pump(beat * (actions.beats + 1));
            expect(wins, 1, reason: '${sheet.number} build ${i + 1}');
            expect(stars, findsOneWidget);
            if (sheet.progressId == 'coupled-return') {
              await t.tap(stars);
              await t.pumpAndSettle();
              expect(find.text('Delivered in ${actions.beats} beats'), findsOneWidget);
              await t.tap(find.byTooltip('Close'));
              await t.pumpAndSettle();
            }
            final readout = find.byType(OutputReadout);
            if (sheet.outputTarget.isNotEmpty) {
              expect(t.widget<OutputReadout>(readout).filled, sheet.outputTarget.length);
            }
            await t.tap(find.byTooltip('Rewind'));
            await t.pumpAndSettle();
            expect(stars, findsOneWidget);
            if (sheet.outputTarget.isNotEmpty) {
              expect(t.widget<OutputReadout>(readout).filled, 0);
            }
          }
        }
      },
    );
  }
}
