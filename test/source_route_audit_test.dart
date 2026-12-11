import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/final_state_builds.dart';
import 'support/maze_replay.dart';
import 'support/reference_builds.dart';
import 'support/material_straight_reviews.dart';
import 'support/source_route_audit.dart';

// Each entry acknowledges one measured outcome. A new lead, a different
// distance, or a cheaper winning build requires a fresh design review.
const reviewed = <String, Map<String, String>>{
  'return-crossing': {
    'faster/1': 'A counterclockwise command at D3 returns the bit through West in 16 beats and earns Delivery.',
    'fewer-sites/1/1/16': 'The West-only build leaves East untouched and cannot earn East Half Turn.',
    'fewer-sites/3/2/38': 'With B4 and K7 the bit takes the lower return but leaves East at its opening bearing. The two-clock build earns East Half Turn.',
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
  'radio-parity-loop': {
    'fixed-lead/B5/F2/9':
        'Later calls reuse TX after a routed and inverted return.',
  },
  'radio-offset-dial': {
    'fixed-lead/C8/F5/6': 'S1 crosses the opening disc. Its radio return sets the bearing for S2.',
    'fewer-sites/1/2/31': 'Delivery only. This two-site route is slower than the 24-beat reference.',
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

// Keep the stronger contract from the original five shortcut repairs even if
// a future change also rewrites the reference builds to take the shortcut.
const protectedDeliveries = {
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

void main() {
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

  test('Return Crossing can leave East untouched and deliver directly', () {
    final sheet = MazeSheet.atSlot(6);
    final run = fitPieces(sheet, [
      (BuildTool.clock, const Cell(1, 3), 1),
      (BuildTool.clock, const Cell(2, 3), 1),
    ]);
    play(run);
    expect((run.beat, run.solutionStars), (6, 1));
    expect(run.rotations, [2, 0]);

    final singleClock = fitPieces(sheet, [(BuildTool.clock, const Cell(3, 2), 2)]);
    play(singleClock);
    expect((singleClock.beat, singleClock.solutionStars), (16, 1));
    expect(singleClock.rotations[1], 0);

    final lowerReturn = fitPieces(sheet, [
      (BuildTool.clock, const Cell(1, 3), 1),
      (BuildTool.junction, const Cell(10, 6), 2),
    ]);
    play(lowerReturn);
    expect((lowerReturn.beat, lowerReturn.solutionStars), (38, 3));
    expect(lowerReturn.rotations[1], 0);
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

  const report = bool.fromEnvironment('ROUTE_AUDIT_REPORT');
  final sheets = allMazeSheets;
  const parallel = bool.fromEnvironment('ROUTE_AUDIT_PARALLEL');
  const sites = int.fromEnvironment('ROUTE_AUDIT_SITES', defaultValue: 2);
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
      final expected = reviewed[sheet.progressId] ?? {};
      final unexpected = audit.findings.keys.toSet().difference(
        expected.keys.toSet(),
      );
      final obsolete = expected.keys.toSet().difference(
        audit.findings.keys.toSet(),
      );
      final checkedOptics = sheet.materialMounts.isNotEmpty;
      final reviewedStraights = materialStraightReviews[sheet.progressId] ?? {};
      final observedStraights = {
        for (final entry in audit.straightLeadReadings.entries)
          '${entry.key} | inputs: ${entry.value}',
      };
      final messages = [
        if (audit.signalChoices.isEmpty) 'No reference build changes a delivered digit, inlet, token, memory, gate, clock, or radio result.',
        if (checkedOptics || const bool.fromEnvironment('ROUTE_AUDIT_DESIGN'))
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
