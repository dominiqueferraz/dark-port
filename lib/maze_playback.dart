import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show Matrix4;

import 'junction_maze.dart';
import 'maze_board_layout.dart';
import 'maze_grid.dart';

/// Drawing state for one simulation beat, including the CLK arrival times.
class MazePlaybackBeat {
  factory MazePlaybackBeat.atRest(JunctionMaze run) {
    final positions = _platePositions(run);
    return MazePlaybackBeat._(positions, positions, {}, const {}, {}, 0, 1, 0);
  }

  MazePlaybackBeat._(
    this.before,
    this.after,
    this.strands,
    this.clockPulses,
    this._turns,
    this._worldStart,
    this.duration,
    this.clockReadAt,
  );

  factory MazePlaybackBeat.advance(
    JunctionMaze run,
    MazeBoardLayout layout, {
    required bool reduceMotion,
  }) {
    final before = _platePositions(run);
    final start = run.worldTime;
    // Sources, released gates, radio receivers and held coils hand off a
    // pulse at their center. Ordinary strands hand it off at the shared tip.
    final departures = {for (final p in run.pulses) p: p.position};
    final centerStarts = {
      for (final p in run.pulses)
        if (p.incoming == null) p,
    };
    run.step();
    final after = _platePositions(run);
    final strands = <MazePulse, MazeTravelStrand>{};
    if (!run.justLaunched) {
      for (final pulse in run.visiblePulses) {
        // RX launches a new pulse at its mount without an incoming fiber.
        if (pulse.incoming == null) continue;
        final entry = (pulse.incoming! + 2) % 4;
        final previous = pulse.position + headings[entry];
        // Some failures stop at the tip without entering the next cell.
        if (run.ending != null && departures[pulse] != previous) continue;
        final endsAtCenter =
            pulse.heldInCoil || pulse.emitting || run.ending != null;
        var path = layout.lanePath(
          pulse.position,
          (a: entry, b: endsAtCenter ? -1 : pulse.heading),
          run: run,
          rotatingTip: run.sheet.onPlate(pulse.position),
        );
        if (centerStarts.contains(pulse) ||
            (!departures.containsKey(pulse) &&
                centerStarts.any((parent) => departures[parent] == previous))) {
          final launch = layout.lanePath(
            previous,
            (a: -1, b: pulse.incoming!),
            run: run,
            rotatingTip: run.plateAt(previous) >= 0,
          );
          launch.extendWithPath(path, Offset.zero);
          path = launch;
        }
        strands[pulse] = MazeTravelStrand(path, run.travelTimeFor(pulse));
      }
    }

    final clockPulses = <Cell, double>{};
    if (!reduceMotion) {
      for (final read in run.clockReads) {
        if (strands[read.pulse] case final strand?) {
          final pulse = read.pulse;
          strand.syncClock(
            layout.point(pulse.position),
            layout.localPoint(headings[pulse.incoming!]),
          );
        }
        if (read.turn != 0) clockPulses[read.at] = .5 / run.worldBeatDuration;
      }
    }
    final turns = <int, List<ClockTurn>>{};
    for (final turn in run.clockTurns) {
      if (turn.ends > start) (turns[turn.target] ??= []).add(turn);
    }
    return MazePlaybackBeat._(
      before,
      after,
      strands,
      clockPulses,
      turns,
      start,
      run.worldBeatDuration,
      run.clockReads.isEmpty || reduceMotion ? 0 : .5 / run.worldBeatDuration,
    );
  }

  final List<int> before, after;
  final Map<MazePulse, MazeTravelStrand> strands;
  final Map<Cell, double> clockPulses;
  final Map<int, List<ClockTurn>> _turns;
  final double _worldStart;
  final double duration, clockReadAt;

  double elapsed(double progress) => duration * progress;
  double opticalPhase(double progress) => math.min(1.0, elapsed(progress));

  static List<int> _platePositions(JunctionMaze run) => [
    for (final (index, turns) in run.rotations.indexed)
      run.shiftedPlates.contains(index) ? 1 : turns,
  ];

  bool get movesPlate => _turns.isNotEmpty || !listEquals(before, after);

  double bearing(int target, double progress, {bool reduceMotion = false}) {
    if (reduceMotion) return after[target].toDouble();
    if (_turns[target] case final turns?) {
      final instant = _worldStart + elapsed(progress);
      for (final turn in turns) {
        if (instant >= turn.ends) continue;
        if (instant <= turn.starts) return turn.from.toDouble();
        final fraction = (instant - turn.starts) / (turn.ends - turn.starts);
        return lerpDouble(
          turn.from,
          turn.to,
          Curves.easeInOut.transform(fraction),
        )!;
      }
      return turns.last.to.toDouble();
    }
    return lerpDouble(
      before[target],
      after[target],
      Curves.easeInOut.transform(progress),
    )!;
  }
}

// PathMetric flattens curves using a tolerance in path units. Measure in a
// larger coordinate space so sub-cell elbows retain their arc length.
class MazeTravelStrand {
  static const _scale = 256.0;
  static final _up = Matrix4.diagonal3Values(_scale, _scale, 1).storage;
  static final _down = Matrix4.diagonal3Values(
    1 / _scale,
    1 / _scale,
    1,
  ).storage;

  MazeTravelStrand(Path path, this.duration)
    : _metric = path.transform(_up).computeMetrics().first;
  final PathMetric _metric;
  final double duration;
  double get length => _metric.length / _scale;

  Offset pointAt(double distance) =>
      _metric.getTangentForOffset(distance * _scale)!.position / _scale;

  double? _clockCenter;

  double distanceAt(double elapsed) {
    final phase = math.min(elapsed, duration);
    final center = _clockCenter;
    if (center == null) return length * phase / duration;
    return phase <= .5
        ? center * (2 * phase)
        : lerpDouble(center, length, (phase - .5) / (duration - .5))!;
  }

  // CLK reads at the center of a bit step. The two drawn halves may have
  // different lengths, especially on the lead from a launch or a rim.
  void syncClock(Offset center, Offset direction) {
    var before = 0.0;
    var after = length;
    for (var i = 0; i < 16; i++) {
      final middle = (before + after) / 2;
      final delta = pointAt(middle) - center;
      if (delta.dx * direction.dx + delta.dy * direction.dy < 0) {
        before = middle;
      } else {
        after = middle;
      }
    }
    _clockCenter = after;
  }

  Path extractPath(double from, double to) =>
      _metric.extractPath(from * _scale, to * _scale).transform(_down);
}
