import 'dart:collection';

import 'package:dark_port/signal_board.dart';
import 'package:dark_port/signal_board_state.dart';

import 'board_arrangements.dart';

class LiveWiringStep {
  const LiveWiringStep(this.state, this.previous);

  final SignalBoardState state;
  final LiveWiringStep? previous;

  List<SignalBoardState> get replay {
    final states = <SignalBoardState>[];
    for (LiveWiringStep? step = this; step != null; step = step.previous) {
      states.add(step.state);
    }
    return states.reversed.toList();
  }
}

/// Visits states reachable by individual patch-lead edits and loss changes
/// while the alarm stays live. An open board can bound the search by part pair.
Iterable<LiveWiringStep> liveWiring(
  SignalBoardState start, {
  Set<(String, String)>? connections,
}) sync* {
  final board = start.board;
  final links = {
    ...start.links,
    for (final output in leadOptions(start))
      for (final (link, type) in output)
        if (type == LeadType.patch &&
            (connections == null || connections.contains((link.from, link.to))))
          link,
  }.toList();
  final settings = lossSettings(board).toList();
  final adjustable = settings.expand((losses) => losses.keys).toSet();
  final seen = <(String, int)>{};
  final frontier = Queue<(LiveWiringStep, int)>();

  void add(SignalBoardState state, int setting, LiveWiringStep? previous) {
    final key = (
      links.map((link) => state.links.contains(link) ? '1' : '0').join(),
      setting,
    );
    if (seen.add(key) && !state.alarmFailed) {
      frontier.add((LiveWiringStep(state, previous), setting));
    }
  }

  add(start, settings.indexWhere((losses) => losses.isEmpty), null);
  while (frontier.isNotEmpty) {
    final (step, setting) = frontier.removeFirst();
    final state = step.state;
    yield step;
    for (final link in links) {
      if (state.links.contains(link)) {
        add(
          state.copyWith(
            links: state.links.where((other) => other != link).toList(),
          ),
          setting,
          step,
        );
        continue;
      }
      final bypass = board.attenuatorBypass(state.links, link);
      final remaining = state.links
          .where(
            (other) =>
                other != bypass &&
                (other.to != link.to || other.input != link.input),
          )
          .toList();
      final issue = board.linkIssue(
        bypass == null ? state.links : remaining,
        link,
        positions: state.positions,
        flipped: state.flipped,
      );
      if (issue == null) {
        add(state.copyWith(links: [...remaining, link]), setting, step);
      }
    }
    for (final (index, losses) in settings.indexed) {
      if (adjustable.where((id) => losses[id] != state.losses[id]).length ==
          1) {
        add(state.copyWith(losses: losses), index, step);
      }
    }
  }
}

/// Finds an order for the placement and flip edits before adding cables.
SignalBoardState? stageLiveWiring(SignalBoardState destination) {
  final board = destination.board;
  final initial = SignalBoardState(board);
  final edits = <SignalBoardState? Function(SignalBoardState)>[];
  for (final part in board.devices) {
    final id = part.id;
    final point = destination.positions[id]!;
    if (initial.positions[id] != point) {
      edits.add(
        (state) => board.canMove(id, point, state.positions)
            ? state.copyWith(positions: {...state.positions, id: point})
            : null,
      );
    }
    if (initial.flipped.contains(id) != destination.flipped.contains(id)) {
      edits.add(
        (state) => state.copyWith(
          flipped: {
            ...state.flipped.where((other) => other != id),
            if (destination.flipped.contains(id)) id,
          },
        ),
      );
    }
  }
  final seen = <int>{};
  SignalBoardState? place(SignalBoardState state, int pending) {
    if (pending == 0) return state;
    if (!seen.add(pending)) return null;
    for (final (index, edit) in edits.indexed) {
      final bit = 1 << index;
      if (pending & bit == 0) continue;
      final next = edit(state);
      if (next == null || next.alarmFailed) continue;
      if (place(next, pending ^ bit) case final staged?) return staged;
    }
    return null;
  }

  return place(initial, (1 << edits.length) - 1);
}
