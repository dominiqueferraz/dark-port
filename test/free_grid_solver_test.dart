import 'dart:math' as math;

import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/free_grid_search.dart';

/// A rule from the PRD that every winning arrangement must follow.
typedef _Rule = (String, bool Function(GameSave));

void main() {
  for (final level in EndlessGroup.signalRouting.levels) {
    final sheet = level.group.sheetNumber(level);
    test(
      'free-grid solver: $sheet ${level.title} wins only by its intended route',
      () {
        final stats = FreeGridSearch();
        final wins = freeGridWins(level.lesson!, stats: stats);
        expect(wins, isNotEmpty, reason: 'No win in $stats');
        final stars = <String?>{};
        for (final win in wins) {
          expect(win.solved, isTrue);
          final star = switch (win.signal) {
            final signal? => level.solutionFor(signal),
            null => level.solutionIds.single,
          };
          stars.add(star);
          for (final (rule, holds) in [..._shared, ...?_intent[level]]) {
            expect(
              holds(win),
              isTrue,
              reason: '$sheet: $rule\n${_describe(win)}',
            );
          }
          if (_starRules[star] case final rule?) {
            expect(
              rule(win),
              isTrue,
              reason: '$sheet $star\n${_describe(win)}',
            );
          }
        }
        expect(stars, unorderedEquals(level.solutionIds), reason: '$stats');
        expect(GameSave.fromJson(wins.first.toJson()).solved, isTrue);
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  }

  test('free-grid solver: Tutorial Antenna Test lands on the boundary', () {
    final wins = freeGridWins(tutorialAntennaTest);
    expect(wins, isNotEmpty);
    for (final win in wins) {
      expect(
        _radio(win, 'testAntenna'),
        closeTo(40, 1e-9),
        reason: _describe(win),
      );
    }
  });
}

final _shared = <_Rule>[
  ('the saved arrangement still solves', (win) => win.solved),
];

final _intent = <EndlessLevel, List<_Rule>>{
  EndlessLevel.cornerMirrorBridge: [
    ('the load is fed across the light bridge', _bridged),
    ('the mirror turns the beam', (win) => _hits(win, 'mirror')),
  ],
  EndlessLevel.edgeOfCoverageBridge: [
    ('the beam takes both mirror turns', (win) => _hits(win, 'mirrorA')),
    ('the beam takes both mirror turns', (win) => _hits(win, 'mirrorB')),
    ('the broadcaster is fed across the light bridge', _bridged),
    (
      'the antenna receives 40 u at the four-step boundary',
      (win) => (_radio(win, 'serviceAntenna') - 40).abs() < 1e-9,
    ),
  ],
  EndlessLevel.blindCornerBridge: [
    ('the broadcaster is fed across the light bridge', _bridged),
    (
      'the spare channel-9 feed powers nothing',
      (win) => !_fed(win, 'spareFeed'),
    ),
    (
      'the antenna accepts channel 12',
      (win) => _arrival(win, 'cornerAntenna')?.channel == 12,
    ),
  ],
  EndlessLevel.corridorLights: [
    (
      'the readings match the balanced or cascaded distribution',
      (win) {
        final readings = [
          for (final light in ['light1', 'light2', 'light3'])
            _arrival(win, light)!.strength,
        ]..sort();
        return switch (EndlessLevel.corridorLights.solutionFor(win.signal!)) {
          'balanced' => readings.every((units) => units == 100),
          'cascade' => readings.join(',') == '75.0,75.0,150.0',
          _ => false,
        };
      },
    ),
  ],
  EndlessLevel.fadingSplit: [
    (
      'the mast shares the split feed with the local load',
      (win) => _fedBy(win, 'broadcaster', 'splitter'),
    ),
  ],
  EndlessLevel.relayLight: [
    ('the relay is fed across the light bridge', _bridged),
    (
      'the relay restarts cable reach toward the mast',
      (win) =>
          _fedBy(win, 'relay', 'pickup') && _fedBy(win, 'broadcaster', 'relay'),
    ),
    (
      'a shielded lead crosses the wall at its feedthrough',
      (win) => win.signal!.links.any(
        (link) =>
            win.signal!.leadType(link) == LeadType.shielded &&
            win.signal!.deliveries.containsKey(link) &&
            _crossesX(win, link, 7.5),
      ),
    ),
  ],
  EndlessLevel.mobileMasts: [
    // The two masts are interchangeable. Either can take either side.
    (
      'the trunk lead feeds the mast beyond the wall',
      (win) => [
        for (final mast in ['localMast', 'remoteMast'])
          (win.positions[mast]!.x > 5.5) ==
              (_leadInto(win, mast) == LeadType.trunk),
      ].every((ok) => ok),
    ),
    (
      'one mast takes a patch lead',
      (win) => {
        _leadInto(win, 'localMast'),
        _leadInto(win, 'remoteMast'),
      }.contains(LeadType.patch),
    ),
  ],
  EndlessLevel.quietSplit: [
    (
      'concrete screens the protected antenna inside coverage',
      (win) => _screened(win, 'broadcaster', 'protected'),
    ),
  ],
  EndlessLevel.splitBridge: [
    ('the mirror turns one branch', (win) => _hits(win, 'mirror')),
    (
      'each load takes its own pickup',
      (win) =>
          _fedBy(win, 'localLoad', 'localPickup') &&
          _fedBy(win, 'remoteLoad', 'pickup'),
    ),
  ],
  EndlessLevel.routingBaffle: [
    ('the mirror turns the far branch', (win) => _hits(win, 'M1')),
  ],
  EndlessLevel.routingBothFaces: [
    (
      'one mirror turns both lasers',
      (win) =>
          {
            for (final beam in _trace(win).segments)
              if (beam.toOptic == 'M1') beam.source,
          }.length ==
          2,
    ),
  ],
  EndlessLevel.routedBranches: [
    ('both branches bend', (win) => _hits(win, 'M1') && _hits(win, 'M2')),
  ],
  EndlessLevel.routedConversion: [
    ('the mirror feeds the converter', (win) => _feeds(win, 'M1', 'C1')),
  ],
  EndlessLevel.routedMesh: [
    (
      'the converter radio passes through mesh',
      (win) => _hopCrosses(win, 'C1', BarrierMaterial.mesh),
    ),
  ],
  EndlessLevel.routedShield: [
    (
      'the converter radio passes through mesh',
      (win) => _hopCrosses(win, 'C1', BarrierMaterial.mesh),
    ),
    (
      'the wired mast reaches the local antenna',
      (win) => _radio(win, 'localAntenna') >= 30,
    ),
  ],
  EndlessLevel.routedSplitTwice: [
    (
      'both splitters divide light',
      (win) => _hits(win, 'S1') && _hits(win, 'S2'),
    ),
    ('the mirror feeds the converter', (win) => _feeds(win, 'M1', 'C1')),
  ],
  EndlessLevel.routedChannels: [
    ('each converter transmits', (win) => _trace(win).radioHops.length == 2),
  ],
  EndlessLevel.routedService: [
    ('the guard stays below 40 u', (win) => _radio(win, 'guard') < 40),
  ],
  EndlessLevel.routedWindows: [
    (
      'one mirror turns both lasers',
      (win) =>
          {
            for (final beam in _trace(win).segments)
              if (beam.toOptic == 'M1') beam.source,
          }.length ==
          2,
    ),
  ],
  EndlessLevel.routedDual: [
    (
      'one mirror turns both lasers',
      (win) =>
          {
            for (final beam in _trace(win).segments)
              if (beam.toOptic == 'M1') beam.source,
          }.length ==
          2,
    ),
  ],
  EndlessLevel.routingDiagonal: [
    (
      'the case has straight and 45° ports',
      (win) => _ports(win, [SplitterPort.straight, SplitterPort.right45]),
    ),
  ],
  EndlessLevel.routingTwinLatches: [
    (
      'the case has two opposing 45° ports',
      (win) => _ports(win, [SplitterPort.left45, SplitterPort.right45]),
    ),
  ],
  EndlessLevel.routedOffset: [
    (
      'the case has 45° and 90° ports',
      (win) =>
          _ports(win, [SplitterPort.left45, SplitterPort.right90]) ||
          _ports(win, [SplitterPort.left90, SplitterPort.right45]),
    ),
    ('the mirror turns the side branch', (win) => _hits(win, 'M1')),
  ],
  EndlessLevel.routedFold: [
    ('the mirror folds the side branch', (win) => _feeds(win, 'M1', 'C1')),
  ],
  EndlessLevel.routedSplitCase: [
    ('the stock splitter divides one branch', (win) => _hits(win, 'S1')),
  ],
  EndlessLevel.routedFiltered: [
    ('the case has an inline filter', (win) => _case(win).filteredPort != null),
    ('the mirror turns the dimmed branch', (win) => _hits(win, 'M1')),
  ],
  EndlessLevel.routedTwinRelease: [
    ('the enable feed crosses the light bridge', _bridged),
  ],
  EndlessLevel.routedDimmedRelease: [
    ('the enable feed crosses the light bridge', _bridged),
    (
      'concrete screens the protected antenna inside coverage',
      (win) => _screened(win, 'broadcaster', 'guard'),
    ),
  ],
};

final _starRules = <String, bool Function(GameSave)>{
  'shielded-service': (win) =>
      _mastLeadIssue(win) == LinkIssue.interference &&
      _leadInto(win, 'broadcaster') == LeadType.shielded,
  'trunk-service': (win) =>
      _mastLeadIssue(win) == LinkIssue.feedthrough &&
      _leadInto(win, 'broadcaster') == LeadType.trunk,
  'ordinary-service': (win) => _mastLeadIssue(win) == null,
};

LinkIssue? _mastLeadIssue(GameSave win) {
  final state = win.signal!;
  final lead = state.links.singleWhere((link) => link.to == 'broadcaster');
  return state.board.cableIssue(lead, state.positions, flipped: state.flipped);
}

OpticalTrace _trace(GameSave win) => traceOptics(win.opticalBoard!, win.layout);

List<BeamSegment> _beams(GameSave win) => win.opticalBoard == null
    ? win.signal!.light!.paths.segments
    : _trace(win).segments;

bool _hits(GameSave win, String optic) =>
    _beams(win).any((beam) => beam.toOptic == optic);

bool _feeds(GameSave win, String from, String to) =>
    _beams(win).any((beam) => beam.fromOptic == from && beam.toOptic == to);

SignalDelivery? _arrival(GameSave win, String id) => win.deliveries.entries
    .where((entry) => entry.key.to == id)
    .firstOrNull
    ?.value;

double _radio(GameSave win, String antenna) {
  if (win.signal case final signal? when signal.board.device(antenna) != null) {
    return _arrival(win, antenna)?.strength ?? 0;
  }
  final board = win.opticalBoard!;
  final index = board.antennas.indexWhere((item) => item.label == antenna);
  return _trace(win).radioReadings[index].power;
}

bool _bridged(GameSave win) => win.deliveries.keys.any(
  (link) =>
      link.output == SignalBoard.lightOutput &&
      win.signal!.board.device(link.from)?.kind ==
          SignalDeviceKind.lightEmitter,
);

bool _fed(GameSave win, String from) =>
    win.deliveries.keys.any((link) => link.from == from);

bool _fedBy(GameSave win, String to, String from) =>
    win.deliveries.keys.any((link) => link.from == from && link.to == to);

LeadType? _leadInto(GameSave win, String to) {
  final state = win.signal!;
  final link = state.links
      .where((link) => link.to == to && state.deliveries.containsKey(link))
      .firstOrNull;
  return link == null ? null : state.leadType(link);
}

bool _crossesX(GameSave win, SignalLink link, double x) {
  final state = win.signal!;
  final route = state.board.cableRoute(
    link,
    state.positions,
    flipped: state.flipped,
  );
  final ports = state.board.linkPorts(
    link,
    state.positions,
    flipped: state.flipped,
  );
  final points = route?.points ?? [ports.from, ports.to];
  for (var index = 1; index < points.length; index++) {
    final (a, b) = (points[index - 1], points[index]);
    if (math.min(a.x, b.x) < x && math.max(a.x, b.x) > x) return true;
  }
  return false;
}

bool _screened(GameSave win, String broadcaster, String antenna) {
  final state = win.signal!;
  final board = state.board;
  final path = board.radioPath(
    board.device(broadcaster)!,
    board.device(antenna)!,
    state.positions,
  );
  return path.inRange && path.blockedAt != null;
}

bool _hopCrosses(GameSave win, String converter, BarrierMaterial material) {
  final hop = _trace(win).radioHops
      .where((hop) => hop.converter == converter)
      .single;
  final steps = (hop.from.distanceTo(hop.to) * 20).ceil();
  return win.opticalBoard!.barriers.any(
    (barrier) =>
        barrier.material == material &&
        Iterable.generate(steps + 1).any(
          (step) => barrier.bounds.containsPoint(
            hop.from + (hop.to - hop.from) * (step / steps),
          ),
        ),
  );
}

SplitterBlueprint _case(GameSave win) =>
    win.layout.singleWhere((optic) => optic.id == 'W1').blueprint!;

bool _ports(GameSave win, List<SplitterPort> ports) {
  final design = _case(win);
  return {design.first, design.second}.containsAll(ports) ||
      {design.first.opposite, design.second.opposite}.containsAll(ports);
}

String _describe(GameSave win) {
  final parts = [
    for (final optic in win.layout.where((optic) => !optic.fixed))
      '${optic.id}@(${optic.position.x}, ${optic.position.y})'
          '${optic.turned ? ' turned' : ''}'
          '${optic.blueprint == null ? '' : ' ${optic.blueprint!.first.name}/${optic.blueprint!.second.name}'}',
    if (win.signal case final signal?) ...[
      for (final device in signal.board.devices.where((part) => !part.fixed))
        '${device.id}@(${signal.positions[device.id]!.x}, '
            '${signal.positions[device.id]!.y})',
      for (final link in signal.links)
        '${link.from}.${link.output}→${link.to}.${link.input} '
            '${signal.leadType(link).name}',
      for (final entry in signal.deliveries.entries)
        if (signal.board.goals.any((goal) => goal.id == entry.key.to))
          '${entry.key.to} ${entry.value.strength.toStringAsFixed(2)} u '
              'ch${entry.value.channel}',
    ],
  ];
  return parts.join('\n');
}
