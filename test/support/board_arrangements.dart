import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';
import 'package:dark_port/socket_aim.dart';
import 'package:dark_port/splitter_blueprint.dart';

List<List<(SignalLink, LeadType)>> leadOptions(SignalBoardState state) {
  final board = state.board;
  final inputs = [
    for (final part in board.devices)
      for (var port = 0; port < part.inputs; port++) (part.id, port),
  ];
  final types = LeadType.values.where((type) => board.leadStock(type) != 0);
  final options = <List<(SignalLink, LeadType)>>[];
  for (final part in board.devices) {
    for (var output = 0; output < part.outputs; output++) {
      final choices = <(SignalLink, LeadType)>[];
      for (final (to, input) in inputs) {
        if (part.id == to) continue;
        final link = (from: part.id, to: to, output: output, input: input);
        for (final type in types) {
          if (board.cableIssue(
                link,
                state.positions,
                flipped: state.flipped,
                type: type,
              ) ==
              null) {
            choices.add((link, type));
          }
        }
      }
      if (choices.isNotEmpty) options.add(choices);
    }
  }
  return options;
}

Iterable<SignalBoardState> wiredArrangements(
  SignalBoard board, {
  bool freeGrid = false,
}) sync* {
  final losses = lossSettings(board).toList();

  Iterable<SignalBoardState> wire(
    SignalBoardState state,
    List<List<(SignalLink, LeadType)>> options,
    int index,
    Map<SignalLink, LeadType> leads,
  ) sync* {
    if (index == options.length) {
      yield state.copyWith(links: leads.keys.toList(), leadTypes: leads);
      return;
    }
    yield* wire(state, options, index + 1, leads);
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
            positions: state.positions,
            checkReach: false,
            type: type,
            leadTypes: leads,
          ) ==
          null) {
        yield* wire(state, options, index + 1, {...leads, link: type});
      }
    }
  }

  for (final positions in _wiredPlacements(board, freeGrid: freeGrid)) {
    for (final flipped in _flipSets(board)) {
      final geometry = SignalBoardState(
        board,
        positions: positions,
        flipped: flipped,
      );
      for (final state in wire(geometry, leadOptions(geometry), 0, {})) {
        for (final settings in losses) {
          yield settings.isEmpty ? state : state.copyWith(losses: settings);
        }
      }
    }
  }
}

Iterable<Map<String, SignalPoint>> _wiredPlacements(
  SignalBoard board, {
  required bool freeGrid,
}) sync* {
  final moving = board.devices.where((part) => !part.fixed).toList();
  final grid = freeGrid ? board.gridNodes.toList() : null;
  final fixed = {
    for (final part in board.devices.where((part) => part.fixed))
      part.id: part.initialPosition,
  };
  Iterable<Map<String, SignalPoint>> place(
    int index,
    Map<String, SignalPoint> positions,
  ) sync* {
    if (index == moving.length) {
      yield positions;
      return;
    }
    final part = moving[index];
    for (final node in grid ?? board.mountsFor(part.id)) {
      if (board.canMove(part.id, node.position, positions)) {
        yield* place(index + 1, {...positions, part.id: node.position});
      }
    }
  }

  yield* place(0, fixed);
}

Iterable<Set<String>> _flipSets(SignalBoard board) sync* {
  final parts = board.devices
      .where((part) => part.canFlip || part.canTurn)
      .toList();
  for (var mask = 0; mask < 1 << parts.length; mask++) {
    final flipped = {...board.initialFlipped};
    for (final (index, part) in parts.indexed) {
      flipped.remove(part.id);
      if (mask & (1 << index) != 0) flipped.add(part.id);
    }
    yield flipped;
  }
}

Iterable<Map<String, int>> lossSettings(SignalBoard board) =>
    _lossSettings(board.devices.where((part) => part.adjustableLoss).toList());

Iterable<Map<String, int>> _lossSettings(
  List<SignalDevice> parts, [
  int index = 0,
]) sync* {
  if (index == parts.length) {
    yield const {};
    return;
  }
  final part = parts[index];
  for (final rest in _lossSettings(parts, index + 1)) {
    for (final loss in part.lossOptions) {
      yield loss == part.attenuation ? rest : {...rest, part.id: loss};
    }
  }
}

Iterable<SplitterBlueprint> splitterDesigns() sync* {
  for (final a in SplitterPort.values) {
    for (final b in SplitterPort.values.skip(a.index + 1)) {
      for (final filter in [null, a, b]) {
        for (final aim in SocketAim.values.where(
          (aim) => aim.steps.abs() <= 1,
        )) {
          for (var turns = 0; turns < 4; turns++) {
            yield SplitterBlueprint(
              a,
              b,
              filteredPort: filter,
              inputAim: aim,
              turns: turns,
            );
          }
        }
      }
    }
  }
}

Iterable<List<Optic>> opticalArrangements(
  OpticalLevel board, {
  Iterable<SplitterBlueprint> designs = const [],
  bool Function(OpticalTrace)? interesting,
}) sync* {
  final fixed = board.initial.where((optic) => optic.fixed).toList();
  final pruneByTrace =
      interesting != null &&
      board.initial.every(
        (optic) =>
            optic.fabricationSocket == null && (!optic.fixed || !optic.canTurn),
      );
  final unmodified = pruneByTrace ? traceOptics(board, fixed) : null;
  // If the fixed board falls short, at least one loose part must intersect a
  // ray of its trace. Until such an intersection, the rays cannot change.
  final mustIntercept = unmodified != null && !interesting!(unmodified);
  final options = [
    for (final optic in board.initial)
      [
        if (optic.fixed) ...[
          (optic: optic, intercepts: false),
          if (optic.canTurn) (optic: optic.rotate(), intercepts: false),
        ] else
          for (final node in board.mounts[optic.id] ?? board.placementSpots)
            if (board.canPlace(optic.at(node.position), fixed))
              for (final design in [
                optic.blueprint,
                if (optic.fabricationSocket != null)
                  ...designs.where(optic.fabricationSocket!.accepts),
              ])
                for (final turned in [false, if (optic.canTurn) true])
                  (
                    optic: _placedOptic(optic, node.position, turned, design),
                    intercepts:
                        mustIntercept &&
                        unmodified.segments.any(
                          (beam) => _nearBeam(node.position, beam),
                        ),
                  ),
      ],
  ];
  final layout = board.initial.toList();
  Iterable<List<Optic>> place(int index, bool intercepts) sync* {
    if (index == options.length) {
      if (!mustIntercept || intercepts) yield layout.toList();
      return;
    }
    // On large grids, also prune last placements that leave a losing
    // partial trace unchanged. Smaller authored boards can be traced whole.
    final last = options[index];
    final partial =
        pruneByTrace &&
            intercepts &&
            index == options.length - 1 &&
            last.length > 32
        ? traceOptics(board, layout.sublist(0, index))
        : null;
    final mustChangePartial = partial != null && !interesting!(partial);
    for (final option in options[index]) {
      if (mustIntercept &&
          index == options.length - 1 &&
          !intercepts &&
          !option.intercepts) {
        continue;
      }
      final optic = option.optic;
      if (mustChangePartial &&
          !partial.segments.any((beam) => _nearBeam(optic.position, beam))) {
        continue;
      }
      if (!optic.fixed &&
          layout
              .take(index)
              .any(
                (other) =>
                    optic.position.squaredDistanceTo(other.position) <
                    4 * OpticalLevel.opticRadius * OpticalLevel.opticRadius,
              )) {
        continue;
      }
      layout[index] = optic;
      yield* place(index + 1, intercepts || option.intercepts);
    }
  }

  yield* place(0, false);
}

Optic _placedOptic(
  Optic prototype,
  FloorPoint position,
  bool rotate,
  SplitterBlueprint? design,
) {
  final optic = (rotate ? prototype.rotate() : prototype).at(position);
  return design == null ? optic : optic.fit(design);
}

bool _nearBeam(FloorPoint point, BeamSegment beam) {
  final ray = beam.to - beam.from;
  final offset = point - beam.from;
  final length = ray.x * ray.x + ray.y * ray.y;
  final progress = length == 0
      ? 0.0
      : ((offset.x * ray.x + offset.y * ray.y) / length).clamp(0.0, 1.0);
  // A generous bound includes stock reflecting faces, housings and apertures.
  return point.squaredDistanceTo(beam.from + ray * progress) <= .25;
}
