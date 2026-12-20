import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter_test/flutter_test.dart';

import 'support/final_state_builds.dart';
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';
import 'support/material_straight_reviews.dart';
import 'support/campaign_straight_reviews.dart';
import 'support/source_route_audit.dart';

// Each entry acknowledges one measured outcome. A new lead, a different
// distance, or a cheaper winning build requires a fresh design review.
const reviewed = <String, Map<String, String>>{
  'return-crossing': {
    'faster/1': 'D4 carries 1 onto the lower lead. I7 must pair south to west to come home without K7. The other pairing opens the far route.',
    'fewer-sites/1/2/32': 'The D4 and I7 return misses T1, Lower Return and East Half Turn. See the paired crossing replay below.',
    'fewer-sites/3/2/38': 'With D4 and K7 the bit takes the lower return but leaves East at its opening bearing. The two-clock build earns East Half Turn.',
  },
  'sealed-circuit': {
    'fewer-sites/5/2/53': 'NOT at F5 earns the receipt before the B2 clock carries the bit toward T1. Four fittings give the 37-beat par route.',
  },
  'branch-home-signal': {
    'interchangeable-run/J11–N11':
        'The clock positions share a return. The 78-beat reference uses the loose NOT twice. The 82-beat reference restores the 1 with the printed NOT at L3.',
  },
  'radio-quiet-crossing': {
    'interchangeable-run/L7–R7':
        'The restoration clock shares a return after RX. The 28- and 32-beat references differ in whether the upper branch collects T1 before transmitting.',
  },
  'radio-round-trip': {
    'fixed-lead/B3/F4/5':
        'The returning pulse reuses TX for its second clock read.',
  },
  'radio-offset-dial': {
    'fixed-lead/D8/G5/6': 'S1 crosses the opening disc. Its radio return sets the bearing for S2.',
  },
  'radio-return-band': {
    'fixed-lead/B1/E5/11': 'The return uses the opening junction again after RX clocks the plate. Its pairing controls whether R0 sees the inverted bit.',
  },
  'radio-last-broadcast': {
    'fixed-lead/P4/N1/7': 'The relay must register the receipt before the separate archive carrier arrives.',
  },
  'memory-final-dispatch': {
    'fixed-lead/P6/N3/7':
        'Three comparisons precede the inherited Last Broadcast relay.',
  },
  'rail-reply-crossing': {
    'fixed-lead/P4/N1/7':
        'The 0 trips P7 on beat 88 or Q4 on beat 62. B0 registers the reply on beat 92 or 72 before the token reaches A1.',
  },
  'rail-port-authority': {
    'fixed-lead/P6/N3/7':
        'The relay moves the plate after the carrier clears it.',
  },
};

// Each alternative still uses the lesson. Bind the review to the recorded
// award and cost so a new shortcut still needs a replay.
const threeSiteReviews = {
  'return-crossing': {
    'faster/9': 'B4 and D4 turn both discs. I7 cuts the trip to 32 but loses Lower Return and T1.',
    'faster/3': 'G3 reversed and F6 bring the bit through K7 in 36 without East Half Turn.',
    'fewer-sites/5/3/38': 'D4 with both crossings reaches J7 on 14 but leaves East unturned.',
  },
  'twin-needles': {
    'fewer-sites/5/3/43': 'D3 and H5 drive the inserts. D2 supplies 0 at H1 on 10, before T1 on 34.',
    'fewer-sites/3/3/49': 'B4 and M3 reverse the order. T1 on 10, printed NOT on 23 and B0 on 40.',
  },
  'sealed-circuit': {
    'faster/3': 'E3 feeds B3 on 13 and CLK on 18. The western token reaches A1 in 35 without coverage.',
    'fewer-sites/3/3/35': 'The B2 insert ride uses the printed inversion instead of spending NOT at G4.',
    'fewer-sites/1/3/43': 'Turning E2 instead delays that same CLK to 26 and loses par and coverage.',
  },
  'radio-offset-dial': {
    'fewer-sites/1/3/32': 'G6 turns the disc before the call. J5 receives 1 on 7 and S2 still needs the new bearing. Neither route star.',
  },
  'timed-late-transfer': {
    'fewer-sites/5/3/45': 'On the upper loop the carrier itself trips E3 on 10, clear of the deck. The printed coil at J1 times D6 on 43.',
  },
  'timed-second-through': {
    'faster/5': 'D5 delays the copy instead of the original. The token build uses even beats 12 and 14 and completes OUT on 24.',
  },
};

// Keep the stronger contract from the shortcut repairs even if
// a future change also rewrites the reference builds to take the shortcut.
const protectedDeliveries = {
  'return-crossing': 31,
  'second-pass': 54,
  'branch-return-drill': 62,
  'rim-circuit': 23,
  'last-collection': 66,
  'branch-return-address': 41,
};

Future<SourceRouteAudit> _isolatedAudit(
  MazeSheet sheet,
  List<MazeBuild> builds,
  int sites,
  int beats,
  int pulses,
) => Isolate.run(
  () => SourceRouteAudit(
    sheet,
    builds.map(JunctionMaze.fromBuild),
    siteLimit: sites,
    beatLimit: beats,
    pulseLimit: pulses,
  ),
);

// Compare the visible pulse history, including the order of simultaneous bits.
// Keep the same bounds as the small-build audit for runaway copies and loops.
List<String> _trace(JunctionMaze run) {
  final path = <String>[];
  while (run.ending == null && run.beat < 640 && run.pulses.length <= 256) {
    run.step();
    path.add(run.pulses.map((p) =>
        '${p.position.x},${p.position.y},${p.heading},${p.digit},${p.tokens}').join('/'));
  }
  return path;
}

// A token can isolate a lesson or mark a route that changes *when* or
// *where* the same digit is used. See the paired routes in the campaign plan.
const tokenLessons = {
  '1.4', '1.5', '1.10', '1.17', '1.18', '1.21',
  '2.2', '2.3', '2.4', '2.5', '2.8', '2.14',
  '3.4',
  '4.1', '4.3', '4.4', '4.5', '4.9',
  '5.4', '5.14', '5.17',
};

void main() {
  // Check what the player has to supply, even when an automatic fixture
  // would produce the same trace. Count a decision only if undoing it
  // changes delivery or an earned objective.
  const decisions = {
    'radio-parity-loop': {BuildTool.turn, BuildTool.sorter, BuildTool.invert},
    'memory-one-behind': {BuildTool.invert, BuildTool.write, BuildTool.toggle},
    'timed-travelling-axle': {BuildTool.tripSwitch, BuildTool.clock, BuildTool.delayCoil},
    'materials-carrier-wave': {BuildTool.turn, BuildTool.copperScreen, BuildTool.detector},
    'materials-latent-image': {BuildTool.turn, BuildTool.detector, BuildTool.invert},
    'materials-reciprocity': {BuildTool.turn, BuildTool.mirror, BuildTool.delayCoil},
    'radio-narrow-beam': {BuildTool.directionalAntenna, BuildTool.clock},
    'radio-offset-dial': {BuildTool.turn, BuildTool.clock},
    'memory-watch-change': {BuildTool.turn, BuildTool.write, BuildTool.read},
    'rail-second-sailing': {BuildTool.turn, BuildTool.toggle},
    'rail-opposing-traffic': {BuildTool.write, BuildTool.tripSwitch},
    'rail-closing-time': {BuildTool.write, BuildTool.invert, BuildTool.tripSwitch},
    'timed-late-transfer': {BuildTool.delayCoil, BuildTool.tripSwitch},
    'timed-double-mooring': {BuildTool.copy, BuildTool.clock, BuildTool.shutter},
    'materials-differential': {BuildTool.copy, BuildTool.glassWedge, BuildTool.xor},
    'materials-null-test': {BuildTool.mirror, BuildTool.copy, BuildTool.turn},
  };
  for (final entry in decisions.entries) {
    final sheet = allMazeSheets.singleWhere((s) => s.progressId == entry.key);
    test('${sheet.number} keeps its linked decisions on both routes', () {
      for (final run in standardReferenceBuilds(sheet)) {
        final remaining = {...entry.value};
        play(run);
        for (final at in sheet.cells) {
          final edit = JunctionMaze.fromBuild(run.build);
          final tool = edit.fittedToolAt(at);
          if (!remaining.contains(tool)) continue;
          expect(edit.dropFitting(at, null), isTrue);
          play(edit);
          if (!edit.ending!.won || edit.solutionStars != run.solutionStars) {
            remaining.remove(tool);
          }
        }
        expect(remaining, isEmpty, reason: '${sheet.title} in ${run.beat} beats');
      }
    });
  }

  test('separate consecutive operations on the same signal', () {
    // Full Coverage and the dispatch returns use adjoining junctions.
    // Pin the actual passages so a new cluster on the same sheet still fails.
    const retained = {
      '2.21': {'F4 → G4 → G5'},
      '3.27': {'D4 → E4 → F4'},
      '4.25': {'D6 → E6 → F6'},
      '5.19': {'D4 → E4 → F4'},
      '5.20': {'D6 → E6 → F6', 'E4 → E3 → D3'},
    };
    final problems = <String>{};
    for (final sheet in allMazeSheets) {
      final limit = sheet.number == '7.12' ? 1 : 2;
      final clusters = <String>{};
      for (final run in referenceBuilds(sheet)) {
        // Two simultaneous launches or a radio hop do not form one run
        // of adjacent fittings. Use actual contact positions on moving plates.
        final paths = <MazePulse, List<Cell>>{};
        while (run.ending == null && run.beat < 1500) {
          run.step();
          final active = <MazePulse>{};
          for (final contact in run.fittingContacts) {
            final pulse = contact.pulse;
            if (pulse == null) continue;
            final part = (run.build.readers[contact.at] ?? sheet.fixedReaders[contact.at])?.part;
            if (part != null && part.clipTool == null) continue;
            active.add(pulse);
            final path = paths.putIfAbsent(pulse, () => []);
            if (path.isNotEmpty && (path.last - contact.position).magnitude != 1) {
              path.clear();
            }
            path.add(contact.position);
            if (path.length > limit) clusters.add(path.map(cellLabel).join(' → '));
          }
          paths.removeWhere((pulse, _) => !active.contains(pulse) && !pulse.heldInCoil);
        }
      }
      if (clusters.isEmpty && !retained.containsKey(sheet.number)) continue;
      final longest = clusters.where((c) => !clusters.any((other) => other != c && other.contains(c)));
      final report = '${sheet.number} ${sheet.title} ${longest.join(", ")}';
      if (const bool.fromEnvironment('ROUTE_AUDIT_REPORT')) stdout.writeln('Spacing: $report');
      final expected = retained[sheet.number] ?? const <String>{};
      if (!setEquals(expected, longest.toSet())) problems.add(report);
    }
    expect(problems, isEmpty);
  });

  for (final (number, at, part, alternative, failure, end) in [
    ('3.14', const Cell(2, 3), BuildTool.toggle, BuildTool.sorter, MazeEnding.outputShort, const Cell(23, 7)),
    ('4.12', const Cell(10, 2), BuildTool.xor, BuildTool.or, MazeEnding.wrongOutput, const Cell(12, 2)),
    ('4.23', const Cell(8, 4), BuildTool.and, BuildTool.xor, MazeEnding.wrongArchive, const Cell(9, 4)),
    ('4.30', const Cell(11, 1), BuildTool.sorter, BuildTool.toggle, MazeEnding.openEnd, const Cell(12, 1)),
    ('7.16', const Cell(15, 5), BuildTool.and, BuildTool.xor, MazeEnding.wrongArchive, const Cell(15, 7)),
  ]) {
    test('$number substituting ${alternative.name} changes delivery', () {
      final sheet = allMazeSheets.singleWhere((s) => s.number == number);
      final builds = referenceBuilds(sheet).toList();
      expect(builds.length, greaterThanOrEqualTo(2));
      for (final solution in builds) {
        final trial = JunctionMaze.fromBuild(solution.build);
        expect(trial.fittedToolAt(at), part);
        final heading = trial.build.readers[at]!.heading;
        expect(trial.dropFitting(at, null), isTrue);
        expect(trial.fit(at, alternative), isTrue);
        if (trial.build.readers[at]!.heading != heading) {
          expect(trial.fit(at, alternative), isTrue);
        }
        expect(trial.build.readers[at]!.heading, heading);
        play(solution);
        play(trial);
        expect(solution.ending?.won, isTrue);
        expect((trial.ending, trial.position), (failure, end));
        switch (failure) {
          case MazeEnding.outputShort:
            expect(trial.dockReceipt?.beat, 24);
          case MazeEnding.wrongOutput:
            expect((trial.outputFilled, trial.beat), (4, solution.beat));
          case MazeEnding.wrongArchive:
            expect(trial.dockReceipt, isNotNull);
            expect(trial.dockReceipt, solution.dockReceipt);
            expect((trial.beat, trial.digit), (solution.beat, 0));
          case MazeEnding.openEnd:
            expect((trial.beat, trial.digit), (16, 1));
            expect(trial.hexInput(const Cell(7, 3), 1), isNull);
          default:
            fail('Missing comparison for $failure');
        }
      }
    });
  }

  test('Afterimage direct catch trades a wrong digit for a closed shutter', () {
    final failures = <(MazeEnding?, int, int)>[];
    for (final run in standardReferenceBuilds(materialsLab.sheets[11])) {
      expect(run.dropFitting(const Cell(12, 4), null), isTrue);
      final detector = run.sheet.materialMounts.keys.singleWhere(
        (at) => run.fittedToolAt(at) == BuildTool.detector,
      );
      expect(run.dropFitting(detector, const Cell(14, 4)), isTrue);
      play(run);
      failures.add((run.ending, run.beat, run.digit));
    }
    expect(failures, unorderedEquals([
      (MazeEnding.wrongReceiver, 17, 0),
      (MazeEnding.closedShutter, 20, 1),
    ]));
  });

  test('Waiting Room lower route makes the beat but misses the bit', () {
    final run = JunctionMaze(sheet: timedPassages.sheets[11]);
    expect(run.turnJunction(const Cell(2, 3)), isTrue);
    play(run);
    expect((run.ending, run.beat, run.gateReading(const Cell(9, 5))),
        (MazeEnding.missedCoincidence, 13, '1 0'));
  });

  test('Opposite Inputs can earn the receipt and still deliver zero', () {
    const gate = Cell(17, 1);
    for (final run in standardReferenceBuilds(materialsLab.sheets[12])) {
      expect(run.dropFitting(gate, null), isTrue);
      expect(run.fit(gate, BuildTool.and), isTrue);
      play(run);
      expect(run.dockReceipt, isNotNull);
      expect((run.ending, run.position, run.digit),
          (MazeEnding.wrongReceiver, const Cell(19, 1), 0));
    }
  });

  test('Alternate Return rejects an immediate turn toward R0', () {
    final early = fitPieces(slidingPlates.sheets[9], const [
      (BuildTool.toggle, Cell(1, 2), 1),
      (BuildTool.invert, Cell(3, 2), 1),
      (BuildTool.turn, Cell(5, 2), 2),
    ]);
    play(early);
    expect((early.ending, early.beat, early.digit), (MazeEnding.missingReceipt, 7, 0));
  });

  test('Alternate Return needs a second visit to route the returning bit', () {
    const fork = Cell(5, 2);
    for (final run in standardReferenceBuilds(slidingPlates.sheets[9])) {
      expect(run.dropFitting(fork, null), isTrue);
      expect(run.fit(fork, BuildTool.sorter), isTrue);
      play(run);
      expect((run.ending, run.beat, run.digit), (MazeEnding.wrongReceiver, 7, 1));
      final tempting = JunctionMaze.fromBuild(run.build);
      if (tempting.fittedToolAt(const Cell(8, 7)) != null) {
        expect(tempting.dropFitting(const Cell(8, 7), null), isTrue);
      }
      expect(tempting.fit(const Cell(3, 2), BuildTool.invert), isTrue);
      play(tempting);
      if (tempting.fittedToolAt(const Cell(6, 4)) == BuildTool.write) {
        // Writing 0 sends 1 out of K5. It misses B0 and re-enters the loop.
        expect(tempting.dockReceipt, isNull);
        expect((tempting.ending, tempting.beat), (MazeEnding.openEnd, 47));
      } else {
        expect(tempting.dockReceipt?.beat, 23);
        expect((tempting.ending, tempting.beat, tempting.digit),
            (MazeEnding.wrongReceiver, 35, 1));
      }
    }
  });

  test('Waiting Room lets the two detours replace the loose coil', () {
    final sheet = timedPassages.sheets.singleWhere((s) => s.progressId == 'timed-waiting-room');
    for (final run in standardReferenceBuilds(sheet)) {
      final bare = JunctionMaze.fromBuild(run.build);
      for (final at in run.sheet.cells) {
        if (bare.fittedToolAt(at) == BuildTool.delayCoil) {
          expect(bare.dropFitting(at, null), isTrue);
        }
      }
      play(run);
      play(bare);
      if (run.collectedTokens.isNotEmpty) {
        expect(run.build.remaining(BuildTool.delayCoil), 1);
        expect((bare.ending?.won, bare.beat, bare.solutionStars), (true, 19, 5));
      } else {
        expect(bare.ending, MazeEnding.missedCoincidence);
      }
    }
  });

  test('Afterimage rewards the longer approach with earlier delivery', () {
    final sheet = materialsLab.sheets.singleWhere((s) => s.progressId == 'materials-afterimage');
    final launches = <(int, int, int, int)>[];
    for (final run in standardReferenceBuilds(sheet)) {
      final wrong = JunctionMaze.fromBuild(run.build);
      expect(wrong.fit(const Cell(12, 4), BuildTool.mirror), isTrue);
      final bottom = run.fittedToolAt(const Cell(12, 6)) == BuildTool.detector;
      expect(wrong.dropFitting(Cell(12, bottom ? 6 : 0), Cell(12, bottom ? 0 : 6)), isTrue);
      play(wrong);
      expect((wrong.position, wrong.digit, wrong.ending?.won), (const Cell(14, 8), 0, false));
      while (run.ending == null && run.beamFlights.isEmpty) {
        run.step();
      }
      final launch = run.beat;
      final bit = run.beamFlights.single.pulse.digit;
      play(run);
      expect(run.ending?.won, isTrue);
      launches.add((launch, run.registerBit, bit, run.beat));
    }
    launches.sort((a, b) => a.$1.compareTo(b.$1));
    // Launch, saved bit, beam digit, delivery.
    expect(launches, [(13, 1, 0, 27), (18, 0, 1, 26)]);
  });

  test('Parity Loop must restore 1 before the token on the outer return', () {
    final sheet = radioLinks.sheets[11];
    final run = standardReferenceBuilds(sheet).first;
    // Reset L8 alone, leaving the par inverter on the inner passage.
    const crossing = Cell(11, 7);
    run.build.junctionSettings.remove(crossing);
    play(run);
    expect(run.ending, MazeEnding.wrongOutput);
    expect(run.collectedTokens, isEmpty);
    final outer = JunctionMaze.fromBuild(run.build);
    expect(outer.dropFitting(const Cell(7, 7), const Cell(9, 8)), isTrue);
    play(outer);
    expect((outer.beat, outer.solutionStars), (85, 5));
  });

  test('one NOT on the B receiver corrects both replies but misses T1', () {
    final sheet = radioLinks.sheets[11];
    final run = fitPieces(sheet, const [
      (BuildTool.turn, Cell(6, 1), 3),
      (BuildTool.turn, Cell(9, 4), 1),
      (BuildTool.sorter, Cell(9, 1), 3),
      (BuildTool.invert, Cell(9, 5), 2),
    ]);
    final replies = <int>[];
    final corrected = <int>[];
    while (run.ending == null && run.beat < 100) {
      run.step();
      for (final hop in run.radioHops) {
        if (hop.to == const Cell(9, 6)) replies.add(hop.digit);
      }
      for (final pulse in run.pulses) {
        if (pulse.position == const Cell(9, 5)) corrected.add(pulse.digit);
      }
    }
    expect(replies, [1, 0]);
    expect(corrected, [0, 1]);
    expect(run.ending, MazeEnding.outputFull);
    expect((run.beat, run.solutionStars), (85, 1));
  });

  test('Switch Timing hands the same inverter from carrier to pilot', () {
    for (final run in referenceBuilds(slidingPlates.sheets[6])) {
      final shifts = <(int, int)>[];
      final flips = <(Cell, int)>[];
      final triggers = <(Cell, int)>[];
      while (run.ending == null && run.beat < 36) {
        run.step();
        for (final plate in run.trippedPlates) {
          shifts.add((plate, run.beat));
        }
        for (final p in run.pulses) {
          if (run.beat == 8 && run.readerAt(p.position)?.part == FiberPart.tripSwitch) {
            triggers.add((p.position, p.digit));
          }
          if (p.position.x == 5) flips.add((p.position, p.digit));
        }
      }
      expect(triggers, [run.beat == 21 ? (const Cell(6, 3), 0) : (const Cell(3, 0), 1)]);
      expect(flips, [(const Cell(5, 3), 0), (const Cell(5, 0), 0)]);
      expect(shifts, [(1, 8), (0, run.beat == 21 ? 12 : 19)]);
      expect(run.dockReceipt?.beat, 20);
      expect(run.ending?.won, isTrue);
    }
  });

  test('Return Crossing carries the bit with the West clock at D4', () {
    final sheet = MazeSheet.atSlot(6);
    final run = assembleRoute(sheet, finalStateBuilds[sheet.progressId]!);
    for (var beat = 0; beat < 3; beat++) {
      expect(checkClockCarry(run), isEmpty);
    }
    expect((run.position, run.heading), (const Cell(4, 4), 1));
    run.step();
    expect((run.position, run.ending), (const Cell(4, 5), null));
    play(run);
    expect((run.beat, run.solutionStars), (38, 11));
  });

  test('West cannot feed the receiver directly from its opening lead', () {
    final sheet = MazeSheet.atSlot(6);
    for (final route in [
      [(BuildTool.clock, const Cell(1, 3), 1), (BuildTool.clock, const Cell(2, 3), 1)],
      [(BuildTool.clock, const Cell(3, 2), 2)],
    ]) {
      final run = fitPieces(sheet, route);
      play(run);
      expect(run.ending!.won, isFalse);
      expect(run.rotations.first, 0);
    }
    const i7 = Cell(8, 6), k7 = Cell(10, 6);
    for (final (crossing, direction, outcome) in [
      (i7, 2, (32, 1)),
      (k7, 3, (38, 3)),
    ]) {
      final run = fitPieces(sheet, [
        (BuildTool.clock, const Cell(3, 3), 1),
        (BuildTool.junction, crossing, 2),
      ]);
      for (var beat = 0; beat < 13; beat++) {
        run.step();
      }
      expect((run.position, run.digit, run.heading), (i7, 1, direction));
      play(run);
      expect((run.beat, run.solutionStars), outcome);
      expect(run.rotations[1], 0);
    }
  });

  test('the returning 0 shifts Reply Crossing before B0 takes its receipt', () {
    final sheet = allMazeSheets.singleWhere((s) => s.progressId == 'rail-reply-crossing');
    final builds = referenceBuilds(sheet).toList();
    expect(builds, hasLength(2));
    for (final (index, run) in builds.indexed) {
      final (trigger, shiftBeat, dockBeat, arrival, stars) = [
        (const Cell(15, 6), 88, 92, 100, 5),
        (const Cell(16, 3), 62, 72, 74, 3),
      ][index];
      final missing = JunctionMaze.fromBuild(run.build);
      expect(missing.dropFitting(trigger, null), isTrue);
      while (missing.ending == null && missing.beat < arrival) {
        missing.step();
      }
      expect((missing.ending, missing.openJoint, missing.dockReceipt),
          (MazeEnding.openEnd, const Cell(13, 5), null));

      while (run.beat < shiftBeat - 1 && run.ending == null) {
        run.step();
      }
      expect(run.shiftedPlates, isEmpty);
      run.step();
      expect(run.shiftedPlates, {2});
      expect(run.pulses.map((p) => (p.position, p.digit, p.tokens)), unorderedEquals([
        (trigger, 0, 0),
        (const Cell(14, 2), 1, 1),
      ]));
      while (run.ending == null && run.beat < arrival) {
        run.step();
      }
      expect(run.dockReceipt, (beat: dockBeat, token: false));
      expect((run.ending, run.beat, run.solutionStars),
          (MazeEnding.recovered, arrival, stars));
    }
  });

  test('a default switch target does not break a run between bends', () {
    for (final length in [4, 5]) {
      final end = length + 1;
      final sheet = MazeSheet(
        slot: 1,
        progressId: 'clip-run',
        title: 'Return lead',
        objective: '',
        width: end + 1,
        height: 2,
        source: const Cell(0, 0),
        sourceHeading: 1,
        west: const MazePlate(
          origin: Cell(1, 0),
          side: 1,
          fixedPlate: {},
          sockets: {},
          railOffset: Cell(1, 0),
        ),
        switchSites: {const Cell(3, 1): 0},
        routeGoal: MazeRouteGoal.shortPassage,
        parBeats: end + 2,
        initialTool: BuildTool.invert,
        stock: const {BuildTool.invert: 1},
        outside: {
          const Cell(0, 0): [(a: 1, b: -1)],
          const Cell(0, 1): [(a: 3, b: 0)],
          for (var x = 1; x <= length; x++) Cell(x, 1): [(a: 0, b: 2)],
          Cell(end, 1): [(a: 2, b: 3)],
          Cell(end, 0): [(a: 1, b: -1)],
        },
        fixtures: [FiberReceiver(Cell(end, 0), 3, FiberPart.zeroReceiver)],
      );
      final audit = SourceRouteAudit(sheet, [
        JunctionMaze(sheet: sheet)..fit(const Cell(1, 1), BuildTool.invert),
      ]);
      final runs = audit.findings.entries.where(
        (entry) => entry.key.startsWith('interchangeable-run/'),
      );
      if (length == 4) {
        expect(runs, isEmpty);
      } else {
        expect(runs.single.value, contains('5 NOT positions'));
      }
    }
  });

  test('a remote mirror exposes two wins outside the source fiber', () {
    final sheet = materialsLab.sheets[2];
    final search = SmallBuildSearch(sheet, beatLimit: 32, siteLimit: 2, pulseLimit: 4);
    final wins = {for (final win in search.wins) win.stars: win};
    expect(wins[3]?.beats, 8);
    expect(wins[5]?.beats, 14);
    expect(wins[3]?.edits.single.cell, const Cell(6, 1));
    expect(wins[5]?.edits.map((e) => e.cell), contains(const Cell(9, 5)));
  });

  test('different catches cannot excuse a compulsory source-to-laser wire', () {
    const laser = Cell(1, 0), near = Cell(2, 0), far = Cell(4, 0);
    final sheet = MazeSheet(
      slot: 1, progressId: 'audit-direct-laser', title: 'Direct laser',
      objective: '', width: 6, height: 1, source: const Cell(0, 0),
      west: const MazePlate.field(), initialTool: BuildTool.detector,
      routeGoal: MazeRouteGoal.shortPassage, parBeats: 3,
      stock: const {BuildTool.detector: 1},
      materialMounts: {
        laser: const MaterialMount(BuildTool.laser, fixed: true),
        near: const MaterialMount(BuildTool.detector),
        far: const MaterialMount(BuildTool.detector),
      },
      outside: {for (var x = 0; x < 6; x++) Cell(x, 0): [(a: 0, b: 2)]},
      fixtures: const [FiberReceiver(Cell(5, 0), 0, FiberPart.receiver)],
    );
    final audit = SourceRouteAudit(sheet, [
      JunctionMaze(sheet: sheet)..fit(near, BuildTool.detector),
      JunctionMaze(sheet: sheet)..fit(far, BuildTool.detector),
    ]);
    expect(audit.referenceBeats, [5, 3]);
    expect(audit.signalChoices, isNotEmpty);
    expect(audit.findings, contains('compulsory-launch'));
    expect(audit.findings, contains('direct-transmission/A1/B1'));
  });

  test('a default crossing skips the longer reference and its edit', () {
    const fork = Cell(1, 1);
    final sheet = MazeSheet(
      slot: 1,
      progressId: 'audit-fork',
      title: 'Test fork',
      objective: '',
      width: 4,
      height: 2,
      source: const Cell(0, 1),
      west: const MazePlate.field(),
      routeGoal: MazeRouteGoal.shortPassage,
      parBeats: 5,
      initialTool: BuildTool.junction,
      stock: const {},
      junctions: {fork: 0},
      outside: {
        Cell(1, 0): [(a: 1, b: 0)],
        Cell(2, 0): [(a: 2, b: 1)],
        Cell(2, 1): [(a: 0, b: -1), (a: 2, b: -1), (a: 3, b: -1)],
        Cell(3, 1): [(a: 2, b: -1)],
      },
      routingSites: {const Cell(2, 1)},
      fixtures: const [
        FiberReceiver(Cell(2, 1), 0, FiberPart.turn),
        FiberReceiver(Cell(3, 1), 0, FiberPart.receiver),
      ],
    );
    final reference = JunctionMaze(sheet: sheet)..turnJunction(fork);
    final audit = SourceRouteAudit(sheet, [reference]);
    final defaultOnly = SourceRouteAudit(sheet, [JunctionMaze(sheet: sheet)]);
    expect(
      defaultOnly.findings['fixed-lead/A2/D2/3'],
      contains('source A2 → R1 D2'),
    );
    final pacing = SourceRouteAudit(sheet, [
      JunctionMaze(sheet: sheet),
      JunctionMaze(sheet: sheet)..turnJunction(fork),
    ]);
    expect(pacing.referenceBeats, [3, 5]);
    expect(pacing.signalChoices, isEmpty);
    expect(audit.referenceBeats, [5]);
    expect(audit.findings['untouched'], contains('3 beats'));
    expect(audit.findings.keys, containsAll(['faster/3', 'fewer-sites/3/0/3']));
  });

  test(
    'follow both Copy outputs, recovered radio, memory and released gate bits',
    () {
      const copy = Cell(1, 1), gate = Cell(7, 1);
      const straight = [(a: 0, b: 2)];
      final sheet = MazeSheet(
        slot: 1,
        progressId: 'audit-emissions',
        title: 'Emitter test',
        objective: '',
        width: 11,
        height: 3,
        source: const Cell(0, 1),
        west: const MazePlate.field(),
        routeGoal: MazeRouteGoal.shortPassage,
        parBeats: 20,
        initialTool: BuildTool.copy,
        stock: const {},
        routingSites: {gate},
        outside: {
          copy: [...straight, (a: 3, b: 1)],
          const Cell(2, 1): straight,
          const Cell(3, 1): [(a: 2, b: -1)],
          const Cell(5, 1): [(a: 0, b: -1)],
          const Cell(6, 1): straight,
          gate: [(a: 0, b: -1), (a: 2, b: -1), (a: 1, b: -1)],
          const Cell(8, 1): straight,
          const Cell(9, 1): straight,
          const Cell(10, 1): [(a: 2, b: -1)],
          const Cell(1, 2): [(a: 3, b: 0)],
          for (var x = 2; x < 7; x++) Cell(x, 2): straight,
          const Cell(7, 2): [(a: 2, b: 3)],
        },
        radioMounts: {
          const Cell(3, 1): const RadioMount.tx('A', 0),
          const Cell(5, 1): const RadioMount.rx('A', 0),
        },
        fixtures: const [
          FiberReceiver(copy, 1, FiberPart.copy),
          FiberReceiver(Cell(3, 2), 0, FiberPart.read),
          FiberReceiver(gate, 0, FiberPart.xor),
          FiberReceiver(Cell(8, 1), 0, FiberPart.invert),
          FiberReceiver(Cell(10, 1), 0, FiberPart.zeroReceiver),
        ],
      );
      final audit = SourceRouteAudit(sheet, [JunctionMaze(sheet: sheet)]);
      final connections = audit.emitterLeads.map(
        (lead) => lead.split(' | ').first,
      );
      expect(
        connections,
        containsAll([
          'source A2 → Copy B2',
          'Copy through B2 → TX A D2',
          'RX A F2 → XOR H2',
          'Copy branch B2 → Read D3',
          'Read D3 → XOR H2',
          'XOR H2 → NOT I2',
          'NOT I2 → R0 K2',
        ]),
      );
    },
  );

  test('every Materials Lab finale route combines operands before launching', () {
    for (final run in referenceBuilds(materialsLab.finale)) {
      final inputs = <int>[];
      while (run.beamFlights.isEmpty && run.ending == null && run.beat < 100) {
        for (final pulse in run.pulses) {
          final next = pulse.position + headings[pulse.heading];
          if (run.readerAt(next)?.part.clipTool?.gate == true) inputs.add(pulse.digit);
        }
        run.step();
      }
      expect(inputs, [1, 0]);
      expect(run.beamFlights, hasLength(1));
    }
  });

  test('reference builds have distinct routes across sheets and no idle fittings', () {
    final seen = <String, String>{};
    final problems = <String>[];
    for (final sheet in allMazeSheets) {
      for (final run in referenceBuilds(sheet)) {
        final path = _trace(run);
        expect(run.ending?.won, isTrue, reason: sheet.title);
        final first = seen.putIfAbsent(path.join(';'), () => sheet.number);
        if (first != sheet.number) problems.add('$first and ${sheet.number} at ${run.beat}');
        for (final at in sheet.cells) {
          if (run.fittedToolAt(at) == null) continue;
          final trial = JunctionMaze.fromBuild(run.build);
          expect(trial.dropFitting(at, null), isTrue);
          if (listEquals(path, _trace(trial)) && trial.solutionStars == run.solutionStars) {
            problems.add('${sheet.number} unused fitting at ${cellLabel(at)}');
          }
        }
      }
    }
    expect(problems, isEmpty);
  });

  test('review long waits after a single setting change', () {
    final late = <String>[];
    for (final sheet in allMazeSheets) {
      for (final base in referenceBuilds(sheet)) {
        final path = _trace(base);
        for (final at in sheet.cells) {
          final printed = sheet.junctions.containsKey(at);
          final tool = printed ? BuildTool.junction : base.fittedToolAt(at);
          if (tool == null) continue;
          final edit = JunctionMaze.fromBuild(base.build);
          for (var i = 1; i < fittingSettings(tool, sheet, at); i++) {
            if (printed) {
              expect(edit.turnJunction(at), isTrue);
            } else if (!edit.fit(at, tool)) {
              break;
            }
            final run = JunctionMaze.fromBuild(edit.build);
            final trial = _trace(run);
            if (run.ending?.won == true) continue;
            var common = 0;
            while (common < min(path.length, trial.length) && path[common] == trial[common]) {
              common++;
            }
            final first = common + 1;
            if (run.ending == null || run.beat - first >= 100) {
              late.add('${sheet.number} ${tool.label} ${cellLabel(at)} +$i: $first → ${run.beat}');
            }
          }
        }
      }
    }
    expect(late, isEmpty);
  });

  test('the one-Copy relay spends its straights on the plate and feedback loop', () {
    final sheet = MazeSheet.atSlot(15);
    for (final (at, gap) in [
      (const Cell(2, 6), const Cell(3, 6)),
      (const Cell(8, 3), const Cell(8, 2)),
    ]) {
      final run = referenceBuilds(sheet).last;
      expect(run.turnJunction(at), isTrue);
      play(run);
      expect((run.ending, run.openJoint), (MazeEnding.openEnd, gap));
      expect(run.beat, lessThanOrEqualTo(9));
    }
  });

  test('a crossing alone cannot earn the other star on rails or advanced token routes', () {
    final bypasses = <String>[];
    for (final sheet in allMazeSheets) {
      final advancedToken = sheet.slot > 5 &&
          !sheet.coverageStar &&
          sheet.routeGoal == MazeRouteGoal.shortPassage &&
          sheet.bonusGoal == null;
      if (sheet.group != 5 && !advancedToken) continue;
      for (final run in referenceBuilds(sheet)) {
        play(run);
        if (run.solutionStars & 2 == 0) continue;
        for (final at in sheet.crossingMounts) {
          if (run.fittedToolAt(at) != BuildTool.junction) continue;
          final trial = JunctionMaze.fromBuild(run.build);
          expect(trial.dropFitting(at, null), isTrue);
          play(trial);
          if (run.solutionStars & 4 == 0 && trial.solutionStars & 4 != 0) {
            bypasses.add('${sheet.number} remove ${cellLabel(at)}: ${run.beat} → ${trial.beat}');
          }
        }
      }
    }
    expect(bypasses, isEmpty);
  });

  const report = bool.fromEnvironment('ROUTE_AUDIT_REPORT');
  final sheets = allMazeSheets;
  const parallel = bool.fromEnvironment('ROUTE_AUDIT_PARALLEL');
  const sites = int.fromEnvironment('ROUTE_AUDIT_SITES', defaultValue: 3);
  const beats = int.fromEnvironment('ROUTE_AUDIT_BEATS', defaultValue: 640);
  const pulses = int.fromEnvironment('ROUTE_AUDIT_PULSES', defaultValue: 256);
  // Include the complete builds for these sheets.
  int siteLimitFor(MazeSheet sheet) => switch (sheet.progressId) {
    'dock-receipt' => 4,
    'change-bit' || 'timed-held-bearing' => max(3, sites),
    _ => sites,
  };
  final results = <String, SourceRouteAudit>{};
  if (parallel) {
    setUpAll(() async {
      final queue = sheets.iterator;
      Future<void> worker() async {
        while (queue.moveNext()) {
          final sheet = queue.current;
          final builds = referenceBuilds(sheet).map((r) => r.build).toList();
          results[sheet.progressId] = await _isolatedAudit(
            sheet,
            builds,
            siteLimitFor(sheet),
            beats,
            pulses,
          );
        }
      }

      final workers = min(Platform.numberOfProcessors, sheets.length);
      stdout.writeln(
        'Route audit: $workers workers, $sites default edited cells, $beats beats, $pulses live pulses.',
      );
      await Future.wait(List.generate(workers, (_) => worker()));
    });
  }
  var levels = 0,
      references = 0,
      launches = 0,
      beatCutoffs = 0,
      pulseCutoffs = 0;
  var known = 0, added = 0, straightLeads = 0, straightSheets = 0;
  var reviewedLeads = 0, missingReviews = 0;
  if (report) {
    tearDownAll(
      () => stdout.writeln(
        'Route audit: $levels levels, $references references, $launches small builds.\n'
        '$added new routing findings, $known reviewed observations. '
        '$straightLeads straight design candidates on $straightSheets levels. '
        '$reviewedLeads reviewed straight leads, $missingReviews missing required reviews. '
        'Cutoffs: $beatCutoffs beat, $pulseCutoffs pulse.',
      ),
    );
  }
  for (final sheet in sheets) {
    test('source routes · ${sheet.title} (${sheet.progressId})', () {
      final audit =
          results[sheet.progressId] ??
          SourceRouteAudit(
            sheet,
            referenceBuilds(sheet),
            siteLimit: siteLimitFor(sheet),
            beatLimit: beats,
            pulseLimit: pulses,
          );
      final search = audit.search;
      final expected = {
        ...?reviewed[sheet.progressId],
        if (siteLimitFor(sheet) >= 3) ...?threeSiteReviews[sheet.progressId],
      };
      final unexpected = audit.findings.keys.toSet().difference(
        expected.keys.toSet(),
      );
      final obsolete = expected.keys.toSet().difference(
        audit.findings.keys.toSet(),
      );
      final reviewedStraights = {
        ...?materialStraightReviews[sheet.progressId],
        ...?campaignStraightReviews[sheet.progressId],
      };
      final observedStraights = {
        for (final entry in audit.straightLeadReadings.entries)
          '${entry.key} | inputs: ${entry.value}',
      };
      final messages = [
        if (!tokenLessons.contains(sheet.number) &&
            audit.signalChoices.every((choice) => choice.contains(': T1 ')))
          'Only T1 changes on ${sheet.number}. Check the alternate solution.',
        if (audit.signalChoices.isEmpty) 'No reference build changes a delivered digit, inlet, token, memory, gate, clock, or radio result.',
        for (final lead in observedStraights)
          if (!reviewedStraights.containsKey(lead)) 'DESIGN $lead',
        for (final lead in reviewedStraights.keys)
          if (!observedStraights.contains(lead)) 'RESOLVED design review: $lead',
        for (final key in unexpected) 'NEW $key: ${audit.findings[key]}',
        for (final key in obsolete)
          'RESOLVED $key: remove or revise its review note.',
      ];
      final limit = protectedDeliveries[sheet.progressId];
      if (limit != null) {
        for (final win
            in search.wins
                .where((w) => w.edits.length <= 2 && w.beats <= limit)
                .take(1)) {
          messages.add(
            'Two-site delivery within $limit beats: ${win.beats} beats, ${win.edits.map(describeEdit).join(", ")}',
          );
        }
      }
      if (report) {
        levels++;
        references += audit.referenceBeats.length;
        launches += search.launches;
        beatCutoffs += search.beatCutoffs;
        pulseCutoffs += search.pulseCutoffs;
        known += audit.findings.length - unexpected.length;
        added += unexpected.length;
        reviewedLeads += observedStraights.where(reviewedStraights.containsKey).length;
        missingReviews += messages.where((m) => m.startsWith('DESIGN ')).length;
        straightLeads += audit.straightLeads.length;
        if (audit.straightLeads.isNotEmpty) straightSheets++;
        stdout.writeln(
          '${sheet.title} [${sheet.progressId}] — reference beats ${audit.referenceBeats.join("/")}, '
          '${search.launches} small builds. Cutoffs (beat/pulse): ${search.beatCutoffs}/${search.pulseCutoffs}.',
        );
        for (final stretch in audit.placementRuns) {
          stdout.writeln('  Placement run: $stretch');
        }
        for (final difference in audit.signalChoices) {
          stdout.writeln('  Choice: $difference');
        }
        for (final lead in audit.emitterLeads.toList()..sort()) {
          stdout.writeln('  Emitter: $lead');
        }
        for (final lead in observedStraights) {
          final review = reviewedStraights[lead];
          stdout.writeln('  Straight: $lead${review == null ? "" : " | Reviewed: $review"}');
        }
        for (final key in expected.keys.where(audit.findings.containsKey)) {
          stdout.writeln(
            '  Reviewed: ${audit.findings[key]}. ${expected[key]}',
          );
        }
      }
      expect(
        messages,
        isEmpty,
        reason: '${sheet.title}\n${messages.join("\n")}',
      );
    });
  }
}
