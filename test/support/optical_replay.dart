import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/splitter_blueprint.dart';

/// Tries different orders of the target moves, rotations and installations.
/// Each committed edit must keep the alarm live, and a solve ends editing.
List<List<Optic>>? opticalReplay(
  OpticalLevel board,
  List<Optic> destination, {
  Iterable<SplitterBlueprint> spareDesigns = const [],
  List<Optic>? start,
}) {
  final opening = start ?? board.initial;
  final direct = _orderEdits(board, opening, destination);
  if (direct != null) return direct;

  // Empty sockets cannot turn. A spare part can let the player turn the
  // socket before inserting a design that would solve as soon as it is fitted.
  for (final (index, optic) in opening.indexed) {
    final socket = optic.fabricationSocket;
    if (socket == null ||
        optic.blueprint != null ||
        optic.turned == destination[index].turned) {
      continue;
    }
    for (final spare in spareDesigns.where(socket.accepts)) {
      final staged = opening.toList()..[index] = optic.fit(spare);
      if (traceOptics(board, staged).interruptsAlarm(board)) continue;
      if (_orderEdits(board, staged, destination) case final edits?) {
        return [opening, ...edits];
      }
    }
  }
  return null;
}

List<List<Optic>>? _orderEdits(
  OpticalLevel board,
  List<Optic> start,
  List<Optic> destination,
) {
  final remaining = <(int, Optic Function(Optic))>[
    for (final (index, initial) in start.indexed) ...[
      if (initial.inTray != destination[index].inTray ||
          initial.position != destination[index].position)
        (
          index,
          (optic) => optic.at(
            destination[index].position,
            inTray: destination[index].inTray,
          ),
        ),
      if (initial.turned != destination[index].turned)
        (index, (optic) => optic.rotate()),
      if (initial.blueprint != destination[index].blueprint)
        (index, (optic) => optic.fit(destination[index].blueprint!)),
    ],
  ];
  final visited = <int>{};
  List<List<Optic>>? search(List<Optic> layout, int pending) {
    if (pending == 0) return [layout];
    if (!visited.add(pending) || traceOptics(board, layout).solves(board)) {
      return null;
    }
    for (final (step, (index, edit)) in remaining.indexed) {
      final bit = 1 << step;
      if (pending & bit == 0) continue;
      final before = layout[index];
      final after = edit(before);
      if (!after.inTray &&
          (before.inTray || before.position != after.position) &&
          (!board.canMove(before) || !board.canPlace(after, layout))) {
        continue;
      }
      if (before.turned != after.turned &&
          (before.inTray ||
              !before.canTurn ||
              (before.fabricationSocket != null && before.blueprint == null))) {
        continue;
      }
      final next = layout.toList()..[index] = after;
      if (traceOptics(board, next).interruptsAlarm(board)) continue;
      final rest = search(next, pending ^ bit);
      if (rest != null) return [layout, ...rest];
    }
    return null;
  }

  return search(start, (1 << remaining.length) - 1);
}
