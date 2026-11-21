import 'dart:math' as math;

import 'package:dark_port/assembly.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial.dart';

import 'assembly_arrangements.dart';
import 'board_arrangements.dart';

/// Search bounds and counts for one free-grid run.
class FreeGridSearch {
  int layouts = 0;
  int states = 0;

  @override
  String toString() => '$layouts optical layouts, $states wired states';
}

// A loose part interacts with a beam only near its line. Optic bodies and
// apertures reach .34 from their centre, so .4 is a safe bound.
const _interaction = .4;

double _segmentDistance(FloorPoint point, FloorPoint from, FloorPoint to) {
  final ray = to - from;
  final length = ray.x * ray.x + ray.y * ray.y;
  final offset = point - from;
  final progress = length == 0
      ? 0.0
      : ((offset.x * ray.x + offset.y * ray.y) / length).clamp(0.0, 1.0);
  return point.distanceTo(from + ray * progress);
}

/// Whether a ray passes within [tolerance] of [point] between its ends.
bool _crosses(
  FloorPoint point,
  FloorPoint from,
  FloorPoint to,
  double tolerance,
) {
  final ray = to - from;
  final length = ray.magnitude;
  if (length < .2) return false;
  final heading = ray * (1 / length);
  final offset = point - from;
  final along = offset.x * heading.x + offset.y * heading.y;
  final across = (offset.x * heading.y - offset.y * heading.x).abs();
  return across <= tolerance && along > .1 && along < length - .1;
}

String _segmentsKey(OpticalTrace trace) => ([
  for (final beam in trace.segments)
    '${beam.from.x.toStringAsFixed(3)},${beam.from.y.toStringAsFixed(3)}>'
        '${beam.to.x.toStringAsFixed(3)},${beam.to.y.toStringAsFixed(3)}'
        ':${beam.strength}:${beam.receiver}:${beam.toOptic}:${beam.payload?.label}',
  for (final hop in trace.radioHops)
    'radio ${hop.converter} ${hop.to.x.toStringAsFixed(3)},'
        '${hop.to.y.toStringAsFixed(3)} ${hop.emitted}',
]..sort()).join(';');

/// One design per distinct optical behavior. Designs with the same input
/// direction, output directions and output powers are interchangeable.
List<SplitterBlueprint> distinctCaseDesigns() {
  final seen = <String>{};
  return [
    for (final design in splitterDesigns())
      if (seen.add(_designKey(design, mirrored: false))) design,
  ];
}

String _designKey(SplitterBlueprint design, {required bool mirrored}) {
  final outputs = [
    for (final (port, power) in design.emit(1))
      '${design.outputDirection(port, mirrored: mirrored).name}:$power',
  ]..sort();
  return '${design.inputDirection(mirrored: mirrored).name}|${outputs.join(',')}';
}

String _behaviorKey(Optic optic) => switch (optic.blueprint) {
  final design? => _designKey(design, mirrored: optic.turned),
  null => '${optic.turned}',
};

String _opticKey(Optic optic) =>
    '${optic.id}@${(optic.position.x * 1000).round()},'
    '${(optic.position.y * 1000).round()}:${_behaviorKey(optic)}';

List<Optic> _variants(Optic optic, List<SplitterBlueprint> designs) {
  if (optic.fabricationSocket case final socket?) {
    final seen = <String>{};
    return [
      for (final design in designs.where(socket.accepts))
        for (final mirrored in [false, true])
          if (seen.add(_designKey(design, mirrored: mirrored)))
            (mirrored ? optic.rotate() : optic).fit(design),
    ];
  }
  return [optic, if (optic.canTurn) optic.rotate()];
}

/// Explores every placement of the loose optics on the free grid where a part
/// changes the trace. Loose optics that touch no beam are parked on a clear
/// grid spot. Returns each distinct winning layout once with its trace.
Iterable<(List<Optic>, OpticalTrace)> freeOpticalLayouts(
  OpticalLevel board, {
  FreeGridSearch? stats,
}) sync* {
  final designs = distinctCaseDesigns();
  final loose = board.initial.where((optic) => !optic.fixed).toList();
  final spots = {
    ...board.freeSpots.map((spot) => spot.position),
    for (final marks in board.mounts.values) ...marks.map((m) => m.position),
  }.toList();
  final fixedOptions = [
    for (final optic in board.initial.where((optic) => optic.fixed))
      [optic, if (optic.canTurn) optic.rotate()],
  ];
  final variants = {
    for (final optic in loose)
      optic.id: [
        for (final variant in _variants(optic, designs))
          (variant, _behaviorKey(variant)),
      ],
  };
  final seenLayouts = <String>{};

  Iterable<List<Optic>> fixedLayouts(int index, List<Optic> chosen) sync* {
    if (index == fixedOptions.length) {
      yield chosen;
      return;
    }
    for (final option in fixedOptions[index]) {
      yield* fixedLayouts(index + 1, [...chosen, option]);
    }
  }

  for (final base in fixedLayouts(0, [])) {
    // Each entry is a layout and the sorted keys of its loose parts.
    final visited = <String>{};
    final pending = <(List<Optic>, List<String>)>[(base, const [])];
    while (pending.isNotEmpty) {
      final (placed, keys) = pending.removeLast();
      final trace = traceOptics(board, placed);
      stats?.layouts++;
      // Parking leaves the trace unchanged, so only a winning trace needs a
      // parked layout. An unplaced case counts as fitted once parked.
      final wins =
          trace.solves(board) ||
          (!trace.fabricatedPartsInstalled &&
              OpticalTrace(
                trace.segments,
                trace.lit,
                sourcePayloads: trace.sourcePayloads,
                converterInputs: trace.converterInputs,
                radioHops: trace.radioHops,
                radioReadings: trace.radioReadings,
              ).solves(board));
      final parked = wins ? _park(board, placed, trace, loose) : null;
      if (parked != null) {
        final (layout, finalTrace) = parked;
        final layoutKey = ([
          for (final optic in layout)
            if (placed.any((other) => other.id == optic.id)) _opticKey(optic),
        ]..sort()).join('|');
        if (seenLayouts.add(layoutKey)) yield (layout, finalTrace);
      }
      final current = _segmentsKey(trace);
      // Spots near a beam, and whether a body there must meet the beam.
      final near = <(FloorPoint, bool, bool)>[
        for (final spot in spots)
          if (trace.segments.any(
            (beam) =>
                _segmentDistance(spot, beam.from, beam.to) <= _interaction,
          ))
            (
              spot,
              trace.segments.any(
                (beam) => _crosses(spot, beam.from, beam.to, .3),
              ),
              trace.segments.any(
                (beam) => _crosses(spot, beam.from, beam.to, 1e-6),
              ),
            ),
      ];
      for (final optic in loose) {
        if (placed.any((other) => other.id == optic.id)) continue;
        for (final (spot, acrossBody, throughCentre) in near) {
          // A part whose body lies across a beam meets it before the beam
          // ends, so the trace must change. Optic bodies have radius .34. A
          // converter housing is only certain to meet a beam through its
          // centre.
          final onBeam = optic.converter == null ? acrossBody : throughCentre;
          for (final (variant, behavior) in variants[optic.id]!) {
            final partKey =
                '${optic.id}@${(spot.x * 1000).round()},'
                '${(spot.y * 1000).round()}:$behavior';
            final nextKeys = [...keys, partKey]..sort();
            final nextKey = nextKeys.join('|');
            if (visited.contains(nextKey)) continue;
            final moved = variant.at(spot);
            if (!board.canPlace(moved, placed)) continue;
            final next = [...placed, moved];
            if (!onBeam && _segmentsKey(traceOptics(board, next)) == current) {
              continue;
            }
            visited.add(nextKey);
            pending.add((next, nextKeys));
          }
        }
      }
    }
  }
}

/// Places every unplaced loose optic on a clear spot away from the beams.
(List<Optic>, OpticalTrace)? _park(
  OpticalLevel board,
  List<Optic> placed,
  OpticalTrace trace,
  List<Optic> loose,
) {
  final layout = placed.toList();
  final missing = loose.where(
    (optic) => !placed.any((other) => other.id == optic.id),
  );
  for (final optic in missing) {
    // A case must be fitted to count as installed. Park it with the first
    // accepted design, so it matches a player's fitted spare.
    var parkedOptic = optic;
    if (optic.fabricationSocket case final socket?
        when optic.blueprint == null) {
      parkedOptic = optic.fit(distinctCaseDesigns().firstWhere(socket.accepts));
    }
    if (board.canStow(parkedOptic)) {
      layout.add(parkedOptic.at(parkedOptic.position, inTray: true));
      continue;
    }
    final candidates = [
      optic.position,
      ...board.freeSpots.map((spot) => spot.position),
    ];
    Optic? spot;
    for (final position in candidates) {
      final candidate = parkedOptic.at(position);
      if (!board.canPlace(candidate, layout)) continue;
      if (trace.segments.any(
        (beam) => _segmentDistance(position, beam.from, beam.to) <= .75,
      )) {
        continue;
      }
      spot = candidate;
      break;
    }
    if (spot == null) return null;
    layout.add(spot);
  }
  final ordered = [
    for (final optic in board.initial)
      layout.firstWhere((other) => other.id == optic.id),
  ];
  final finalTrace = traceOptics(board, ordered);
  if (_segmentsKey(finalTrace) != _segmentsKey(trace)) return null;
  return (ordered, finalTrace);
}

const _offBoard = SignalPoint(-100, -100);

bool _isOptical(SignalDevice device) =>
    device.opticKind != null || device.kind == SignalDeviceKind.lightPickup;

Iterable<SignalPoint> _ports(SignalDevice device, SignalPoint at) sync* {
  for (final flipped in [false, true]) {
    for (var input = 0; input < device.inputs; input++) {
      yield at + SignalBoard.inputPort(input, flipped: flipped);
    }
    for (var output = 0; output < device.outputs; output++) {
      yield at + SignalBoard.outputPort(output, flipped: flipped);
    }
  }
}

double _manhattan(SignalPoint a, SignalPoint b) =>
    (a.x - b.x).abs() + (a.y - b.y).abs();

/// Enumerates the wired board arrangements that can matter on the free grid.
/// Without [keep], it yields only solved states.
///
/// Loose optics and pickups are placed where they touch a beam. Other loose
/// devices are placed within cable reach of another part, on a beam where
/// they can block it, or parked. Every flip, admissible lead, loss setting
/// and supplied assembly is tried at each placement.
Iterable<SignalBoardState> freeWiredArrangements(
  SignalBoard board, {
  Map<String, double> sourceStrengths = const {},
  bool Function(SignalBoardState)? keep,
  FreeGridSearch? stats,
}) sync* {
  final nodes = board.gridNodes.map((node) => node.position).toList();
  final loose = board.devices.where((device) => !device.fixed).toList();
  final looseOptics = loose.where(_isOptical).toList();
  final looseWired = loose.where((device) => !_isOptical(device)).toList();
  final base = {
    for (final device in board.devices)
      device.id: device.fixed ? device.initialPosition : _offBoard,
  };
  final fixedTurns = [
    for (final device in board.devices)
      if (device.fixed && device.canTurn) device.id,
  ];
  final assemblies = switch (board.fabrication) {
    final fixture? => smallAssemblies(fixture).where(fixture.solves).toList(),
    null => const <AssemblyBlueprint?>[null],
  };
  final losses = lossSettings(board).toList();

  // Optical geometry first: it does not depend on wiring.
  final opticalLayouts = <(Map<String, SignalPoint>, Set<String>)>[];
  final seen = <String>{};
  for (var mask = 0; mask < 1 << fixedTurns.length; mask++) {
    final turned = {
      for (final (index, id) in fixedTurns.indexed)
        if (mask & (1 << index) != 0) id,
    };
    final pending = <(Map<String, SignalPoint>, Set<String>)>[(base, turned)];
    final visited = <String>{};
    while (pending.isNotEmpty) {
      final (positions, flipped) = pending.removeLast();
      String keyOf(Map<String, SignalPoint> at, Set<String> turns) =>
          ([
            for (final device in looseOptics)
              if (at[device.id] != _offBoard)
                '${device.id}@${at[device.id]}:${turns.contains(device.id)}',
          ]..sort()).join('|') +
          ([...turns]..sort()).join(',');
      if (!visited.add(keyOf(positions, flipped))) continue;
      final trace = board.lightTrace(positions, flipped);
      if (seen.add(keyOf(positions, flipped))) {
        opticalLayouts.add((positions, flipped));
      }
      if (trace == null) continue;
      final current = _segmentsKey(trace.paths);
      final beams = [
        for (final beam in trace.paths.segments)
          (
            from: SignalPoint(beam.from.x, -beam.from.y),
            to: SignalPoint(beam.to.x, -beam.to.y),
          ),
      ];
      for (final device in looseOptics) {
        if (positions[device.id] != _offBoard) continue;
        for (final node in nodes) {
          final probes = device.kind == SignalDeviceKind.lightPickup
              ? [node, node + device.lightApertureOffset]
              : [node];
          if (!beams.any(
            (beam) => probes.any(
              (probe) =>
                  _segmentDistance(probe, beam.from, beam.to) <= _interaction,
            ),
          )) {
            continue;
          }
          if (!board.canMove(device.id, node, positions)) continue;
          for (final turn in [false, if (device.canTurn) true]) {
            final nextPositions = {...positions, device.id: node};
            final nextFlipped = {...flipped};
            if (turn) nextFlipped.add(device.id);
            final next = board.lightTrace(nextPositions, nextFlipped);
            if (next == null || _segmentsKey(next.paths) == current) continue;
            pending.add((nextPositions, nextFlipped));
          }
        }
      }
    }
  }

  final flippable = board.devices
      .where((device) => device.canFlip)
      .map((device) => device.id)
      .toList();
  final antennas = board.devices
      .where((device) => device.kind == SignalDeviceKind.antenna)
      .toList();
  if (board.devices.any(
    (device) =>
        !device.fixed &&
        (device.kind == SignalDeviceKind.transmitter ||
            device.kind == SignalDeviceKind.antenna ||
            device.kind == SignalDeviceKind.receiver ||
            device.kind == SignalDeviceKind.lightEmitter),
  )) {
    throw UnsupportedError('Declare a free-grid domain for loose endpoints.');
  }

  for (final (opticPositions, opticTurns) in opticalLayouts) {
    stats?.layouts++;
    final trace = board.lightTrace(opticPositions, opticTurns);
    final beams = [
      for (final beam in trace?.paths.segments ?? const <BeamSegment>[])
        (
          from: SignalPoint(beam.from.x, -beam.from.y),
          to: SignalPoint(beam.to.x, -beam.to.y),
        ),
    ];
    bool nearBeam(SignalPoint node, double distance) => beams.any(
      (beam) => _segmentDistance(node, beam.from, beam.to) <= distance,
    );
    // Park unused loose optics away from every beam.
    var positions = {...opticPositions};
    var parkedAll = true;
    for (final device in looseOptics) {
      if (positions[device.id] != _offBoard) continue;
      final spot = nodes
          .where(
            (node) =>
                board.canMove(device.id, node, positions) &&
                !nearBeam(node, .75) &&
                !nearBeam(node + device.lightApertureOffset, .75),
          )
          .firstOrNull;
      if (spot == null) {
        parkedAll = false;
        break;
      }
      positions = {...positions, device.id: spot};
    }
    if (!parkedAll) continue;

    bool adjacent(
      SignalDevice device,
      SignalPoint at,
      String other,
      SignalPoint there,
    ) {
      final part = board.device(other)!;
      final reach = math.max(device.range, part.range).toDouble();
      for (final a in _ports(device, at)) {
        for (final b in _ports(part, there)) {
          if (_manhattan(a, b) <= reach + 1e-9) return true;
        }
      }
      return false;
    }

    bool relevant(SignalDevice device, SignalPoint at) =>
        device.kind != SignalDeviceKind.broadcaster ||
        antennas.any(
          (antenna) =>
              at.distanceTo(positions[antenna.id]!) <= device.radioRange + 1e-9,
        );

    // Place each loose wired part next to a part that is already positioned,
    // on a beam where it can block light, or park it. A part that connects
    // to nothing positioned cannot carry a signal from a fixed source.
    final placements = <Map<String, SignalPoint>>[];
    final visited = <String>{};
    void place(Map<String, SignalPoint> at, Set<String> anchored) {
      final key = ([
        for (final device in looseWired)
          if (at[device.id] != _offBoard) '${device.id}@${at[device.id]}',
      ]..sort()).join('|');
      if (!visited.add(key)) return;
      placements.add(at);
      for (final device in looseWired) {
        if (at[device.id] != _offBoard) continue;
        for (final node in nodes) {
          if (!board.canMove(device.id, node, at)) continue;
          final linked =
              relevant(device, node) &&
              anchored.any(
                (other) => adjacent(device, node, other, at[other]!),
              );
          if (!linked && !nearBeam(node, .3)) continue;
          place({...at, device.id: node}, {...anchored, device.id});
        }
      }
    }

    place(positions, {
      for (final device in board.devices)
        if (device.fixed || _isOptical(device)) device.id,
    });

    for (final partial in placements) {
      // Park the rest away from beams. They carry no signal.
      var placed = {...partial};
      var ok = true;
      for (final device in looseWired) {
        if (placed[device.id] != _offBoard) continue;
        final spot = nodes
            .where(
              (node) =>
                  board.canMove(device.id, node, placed) &&
                  !nearBeam(node, .75),
            )
            .firstOrNull;
        if (spot == null) {
          ok = false;
          break;
        }
        placed = {...placed, device.id: spot};
      }
      if (!ok) continue;
      final light = board.lightTrace(placed, opticTurns);
      final seenOptions = <String>{};
      for (var mask = 0; mask < 1 << flippable.length; mask++) {
        final flipped = {
          ...opticTurns,
          for (final (index, id) in flippable.indexed)
            if (mask & (1 << index) != 0) id,
        };
        for (final assembly in assemblies) {
          final geometry = SignalBoardState(
            board,
            positions: placed,
            flipped: flipped,
            links: const [],
            sourceStrengths: sourceStrengths,
            assembly: assembly,
          );
          final options = leadOptions(geometry);
          final optionKey =
              '${assembly.hashCode} ${[for (final choices in options)
                for (final (link, type) in choices) '${link.from}.${link.output}>${link.to}.${link.input}:${type.name}']..sort()}';
          if (!seenOptions.add(optionKey)) continue;
          for (final state in _wire(geometry, options)) {
            for (final settings in losses) {
              stats?.states++;
              final deliveries = board.evaluate(
                state.links,
                positions: placed,
                flipped: flipped,
                losses: settings,
                leadTypes: state.leadTypes,
                light: light,
                sourceStrengths: sourceStrengths,
                assembly: assembly,
              );
              if (keep == null && !board.solves(deliveries)) continue;
              final candidate = settings.isEmpty
                  ? state
                  : state.copyWith(losses: settings);
              if (keep == null ? candidate.solved : keep(candidate)) {
                yield candidate;
              }
            }
          }
        }
      }
    }
  }
}

Iterable<SignalBoardState> _wire(
  SignalBoardState geometry,
  List<List<(SignalLink, LeadType)>> options,
) {
  final board = geometry.board;
  Iterable<SignalBoardState> wire(
    int index,
    Map<SignalLink, LeadType> leads,
  ) sync* {
    if (index == options.length) {
      yield geometry.copyWith(links: leads.keys.toList(), leadTypes: leads);
      return;
    }
    yield* wire(index + 1, leads);
    final links = leads.keys.toList();
    for (final (link, type) in options[index]) {
      if (links.any(
        (other) => other.to == link.to && other.input == link.input,
      )) {
        continue;
      }
      if (board.linkIssue(
            links,
            link,
            positions: geometry.positions,
            checkReach: false,
            type: type,
            leadTypes: leads,
          ) ==
          null) {
        yield* wire(index + 1, {...leads, link: type});
      }
    }
  }

  return wire(0, {});
}

/// Every free-grid win for a lesson, read back through the game's save.
///
/// Optical and wired sides are searched separately. A wired side that takes
/// its supply from optical receivers is searched once per supply.
List<GameSave> freeGridWins(TutorialLesson lesson, {FreeGridSearch? stats}) {
  switch (lesson) {
    case WiredLesson(:final board):
      return [
        for (final state in freeWiredArrangements(board, stats: stats))
          GameSave.fromSignal(lesson, state),
      ];
    case OpticalLesson(:final board, :final wiredBoard, :final wiredFeeds):
      final wins = <GameSave>[];
      final wiredWins = <String, List<SignalBoardState>>{};
      for (final (layout, trace) in freeOpticalLayouts(board, stats: stats)) {
        if (!trace.solves(board)) continue;
        if (wiredBoard == null) {
          wins.add(GameSave(lesson, layout: layout));
          continue;
        }
        final supply = {
          for (final entry in wiredFeeds.entries)
            entry.key: trace.receivedPower(entry.value) * 100,
        };
        final states = wiredWins['$supply'] ??= freeWiredArrangements(
          wiredBoard,
          sourceStrengths: supply,
          stats: stats,
        ).toList();
        for (final state in states) {
          wins.add(GameSave.fromSignal(lesson, state, layout: layout));
        }
      }
      return wins;
    case AssemblyLesson(:final fixture):
      return [
        for (final design in smallAssemblies(fixture).where(fixture.solves))
          GameSave(lesson, assembly: design, assemblyInstalled: true),
      ];
  }
}
