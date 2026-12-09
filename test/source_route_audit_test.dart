import 'dart:io';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/reference_builds.dart';
import 'support/source_route_audit.dart';

// Each entry acknowledges one measured outcome. A new lead, a different
// distance, or a cheaper winning build requires a fresh design review.
const reviewed = <String, Map<String, String>>{
  'branch-second-switch': {
    'fixed-lead/A5/D5/3': 'Only the first of six ordered writes is automatic.',
  },
  'radio-narrow-beam': {
    'fixed-lead/A4/D4/3': 'Aim selects the return that must deliver 1 to CLK.',
  },
  'radio-two-listeners': {
    'fixed-lead/A4/E4/4': 'The broadcast feeds two branches. The build pairs a dock read with a carrier.',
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
  'memory-initial-value': {
    'fixed-lead/A3/E3/4': 'The opening write is automatic. The return must supply the second digit.',
  },
  'memory-one-behind': {
    'fewer-sites/5/2/68': 'Read and Copy still have to sample memory as the carrier writes, for all four output digits.',
  },
  'memory-twin-aerials': {
    'fixed-lead/A3/E3/4': 'The sector must supply both XOR operands.',
  },
  'memory-operand-weave': {
    'fixed-lead/A3/E3/4': 'The 16- and 25-beat builds feed both XOR inlets. In route_memory_scenarios_test.dart, turning only E3 south leaves XOR waiting on both routes.',
  },
  'memory-final-dispatch': {
    'fixed-lead/P6/N3/7':
        'Three comparisons precede the inherited Last Broadcast relay.',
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
  'return-crossing': 64,
  'rim-circuit': 23,
  'last-collection': 66,
  'branch-return-address': 41,
};

void main() {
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
    expect(audit.referenceBeats, [5]);
    expect(audit.findings['untouched'], contains('3 beats'));
    expect(audit.findings.keys, containsAll(['faster/3', 'fewer-sites/3/0/3']));
  });

  const report = bool.fromEnvironment('ROUTE_AUDIT_REPORT');
  final sheets = {...allMazeSheets, doubleSpiral};
  var levels = 0,
      references = 0,
      launches = 0,
      beatCutoffs = 0,
      pulseCutoffs = 0;
  var known = 0, added = 0;
  if (report) {
    tearDownAll(
      () => stdout.writeln(
        'Route audit: $levels levels, $references references, $launches small builds.\n'
        '$added new findings, $known reviewed observations. '
        'Cutoffs: $beatCutoffs beat, $pulseCutoffs pulse.',
      ),
    );
  }
  for (final sheet in sheets) {
    test('source routes · ${sheet.title} (${sheet.progressId})', () {
      final audit = SourceRouteAudit(sheet, referenceBuilds(sheet));
      final search = audit.search;
      final expected = reviewed[sheet.progressId] ?? {};
      final unexpected = audit.findings.keys.toSet().difference(
        expected.keys.toSet(),
      );
      final obsolete = expected.keys.toSet().difference(
        audit.findings.keys.toSet(),
      );
      final messages = [
        for (final key in unexpected) 'NEW $key: ${audit.findings[key]}',
        for (final key in obsolete)
          'RESOLVED $key: remove or revise its review note.',
      ];
      final limit = protectedDeliveries[sheet.progressId];
      if (limit != null) {
        for (final win in search.wins.where((w) => w.beats <= limit).take(1)) {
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
        stdout.writeln(
          '${sheet.title} [${sheet.progressId}] — reference beats ${audit.referenceBeats.join("/")}, '
          '${search.launches} small builds. Cutoffs (beat/pulse): ${search.beatCutoffs}/${search.pulseCutoffs}.',
        );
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
