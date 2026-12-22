import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show Matrix4;

import 'junction_maze.dart';
import 'maze_board_layout.dart';
import 'maze_grid.dart';

typedef FittingPulse = ({Cell at, double phase});
typedef TravelSignal = ({int digit, int tokens});
typedef _StrandAxis = ({int target, Offset center, int bearing});

/// Drawing state for one simulation beat, including when the bit reaches each
/// fitting on its drawn path.
class MazePlaybackBeat {
  factory MazePlaybackBeat.atRest(JunctionMaze run) {
    final positions = _platePositions(run);
    return MazePlaybackBeat._(
      positions,
      positions,
      {},
      {},
      const {},
      const [],
      {},
      0,
      1,
    );
  }

  MazePlaybackBeat._(
    this.before,
    this.after,
    this.strands,
    this.approaches,
    this.departingSignals,
    this.fittingPulses,
    this._turns,
    this._worldStart,
    this.duration,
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
    final departingSignals = {
      for (final p in run.pulses) p: (digit: p.digit, tokens: p.tokens),
    };
    run.step();
    final after = _platePositions(run);
    MazeTravelStrand strandTo(
      MazePulse pulse,
      Cell cell,
      int incoming,
      int exit,
      double duration,
    ) {
      final entry = (incoming + 2) % 4;
      final previous = cell + headings[entry];
      var path = layout.lanePath(
        cell,
        (a: entry, b: exit),
        run: run,
        rotatingTip: run.sheet.onPlate(cell),
      );
      if (centerStarts.contains(pulse) ||
          (!departures.containsKey(pulse) &&
              centerStarts.any((parent) => departures[parent] == previous))) {
        var launch = layout.lanePath(
          previous,
          (a: -1, b: incoming),
          run: run,
          rotatingTip: run.plateAt(previous) >= 0,
        );
        if (previous == run.sheet.launchJoin && run.beat == 1) {
          launch = layout.sourceLead..extendWithPath(launch, Offset.zero);
        }
        launch.extendWithPath(path, Offset.zero);
        path = launch;
      }
      final owner = run.plateAt(cell);
      final axes = <_StrandAxis>[];
      if (owner >= 0) {
        final plate = run.sheet.plates[owner];
        if (plate.rotates) {
          final drawing = layout.forPlate(plate);
          axes.add((
            target: owner,
            center: drawing.plateOrigin + drawing.rim.center,
            bearing: run.rotations[owner],
          ));
        }
        final local = run.localCell(cell, owner);
        if (run.sheet.rotorCells[(plate: owner, local: local)] case final insert?) {
          final target = run.sheet.plates.length + insert;
          axes.add((
            target: target,
            center: layout.point(run.worldCell(run.sheet.rotors[insert].center, owner)),
            bearing: run.rotations[target],
          ));
        }
      }
      return MazeTravelStrand(path, duration, axes);
    }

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
        strands[pulse] = strandTo(
          pulse,
          pulse.position,
          pulse.incoming!,
          endsAtCenter ? -1 : pulse.heading,
          run.travelTimeFor(pulse),
        );
      }
    }

    for (final read in run.clockReads) {
      if (strands[read.pulse] case final strand?) {
        final pulse = read.pulse;
        strand.syncContact(
          layout.point(pulse.position),
          layout.localPoint(headings[pulse.incoming!]),
          .5,
        );
      }
    }
    final approaches = <MazePulse, MazeTravelStrand>{};
    final fittingPulses = <FittingPulse>[];
    final duration = run.worldBeatDuration;
    for (final contact in run.fittingContacts) {
      var time = 0.0;
      if (!reduceMotion) {
        switch (contact.kind) {
          case FittingContactKind.source:
            break;
          case FittingContactKind.beam:
            time = 1;
          case FittingContactKind.radio:
            time = run.arrivingRadio
                .where((wave) => wave.receivers.contains(contact.at))
                .map((wave) => layout.wavefront(wave).arrivalPhase(contact.at))
                .reduce(math.max);
          case FittingContactKind.fiber:
            final pulse = contact.pulse!;
            final clock = run.clockReads.any((read) => read.pulse == pulse);
            final tx = run.sheet.radioMounts[contact.at]?.transmits == true;
            final endpointTime = clock || tx ? .5 : 1.0;
            final strand =
                strands[pulse] ??
                approaches.putIfAbsent(
                  pulse,
                  () => strandTo(
                    pulse,
                    contact.position,
                    contact.heading!,
                    -1,
                    endpointTime,
                  ),
                );
            if (clock ||
                tx ||
                pulse.heldInCoil ||
                pulse.emitting ||
                approaches.containsKey(pulse) ||
                run.ending != null) {
              time = clock ? .5 : strand.duration;
            } else {
              time = strand.contactTime(layout.point(pulse.position));
            }
        }
      }
      fittingPulses.add((at: contact.at, phase: time / duration));
    }
    fittingPulses.sort((a, b) => a.phase.compareTo(b.phase));
    final turns = <int, List<ClockTurn>>{};
    for (final turn in run.clockTurns) {
      if (turn.ends > start) (turns[turn.target] ??= []).add(turn);
    }
    return MazePlaybackBeat._(
      before,
      after,
      strands,
      approaches,
      departingSignals,
      fittingPulses,
      turns,
      start,
      run.worldBeatDuration,
    );
  }

  final List<int> before, after;
  final Map<MazePulse, MazeTravelStrand> strands;
  final Map<MazePulse, MazeTravelStrand> approaches;
  final Map<MazePulse, TravelSignal> departingSignals;
  final List<FittingPulse> fittingPulses;

  bool reached(Cell cell, double progress) => fittingPulses.every(
    (pulse) => pulse.at != cell || progress >= pulse.phase,
  );

  double outgoingRadioPhase(Cell cell, double progress) {
    final launch = elapsed(
      fittingPulses.firstWhere((pulse) => pulse.at == cell).phase,
    );
    return ((opticalPhase(progress) - launch) / (1 - launch)).clamp(0.0, 1.0);
  }

  final Map<int, List<ClockTurn>> _turns;
  final double _worldStart;
  final double duration;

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

  MazeTravelStrand(Path path, this.duration, this._axes)
    : _metric = path.transform(_up).computeMetrics().first;
  final PathMetric _metric;
  final double duration;
  final List<_StrandAxis> _axes;
  double get length => _metric.length / _scale;

  Offset pointAt(double distance) =>
      _metric.getTangentForOffset(distance * _scale)!.position / _scale;

  ({double distance, double time})? _contact;
  double? get contactTimeOnStrand => _contact?.time;

  double distanceAt(double elapsed) {
    final phase = math.min(elapsed, duration);
    final contact = _contact;
    if (contact == null) return length * phase / duration;
    final (distance: center, :time) = contact;
    return phase <= time
        ? center * (phase / time)
        : lerpDouble(center, length, (phase - time) / (duration - time))!;
  }

  // CLK reads at the center of a bit step. The two drawn halves may have
  // different lengths, especially on the lead from a launch or a rim.
  void syncContact(Offset center, Offset direction, double time) {
    _contact = (distance: _distanceToContact(center, direction), time: time);
  }

  double contactTime(Offset center) {
    // A curved route, such as an inline dock on a bend, can pass under the
    // fitting without crossing its geometric center.
    var before = 0.0;
    var after = length;
    for (var i = 0; i < 24; i++) {
      final left = (2 * before + after) / 3;
      final right = (before + 2 * after) / 3;
      if ((pointAt(left) - center).distanceSquared <
          (pointAt(right) - center).distanceSquared) {
        after = right;
      } else {
        before = left;
      }
    }
    final distance = (before + after) / 2;
    final time = duration * distance / length;
    _contact = (distance: distance, time: time);
    return time;
  }

  double _distanceToContact(Offset center, Offset direction) {
    var before = 0.0;
    var after = length;
    for (var i = 0; i < 16; i++) {
      final middle = (before + after) / 2;
      final delta = pointAt(middle) - center;
      if (delta.dx * direction.dx + delta.dy * direction.dy < -1e-5) {
        before = middle;
      } else {
        after = middle;
      }
    }
    return after;
  }

  Matrix4? transformAt(MazePlaybackBeat beat, double progress, bool reduceMotion) {
    if (_axes.isEmpty) return null;
    Matrix4? transform;
    for (final axis in _axes) {
      final turns = beat.bearing(axis.target, progress, reduceMotion: reduceMotion) -
          axis.bearing;
      if (turns % 4 == 0) continue;
      (transform ??= Matrix4.identity())
        ..translateByDouble(axis.center.dx, axis.center.dy, 0, 1)
        ..rotateZ(turns * math.pi / 2)
        ..translateByDouble(-axis.center.dx, -axis.center.dy, 0, 1);
    }
    return transform;
  }

  Path extractPath(double from, double to) =>
      _metric.extractPath(from * _scale, to * _scale).transform(_down);
}
