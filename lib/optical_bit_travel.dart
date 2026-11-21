import 'dart:math' as math;

import 'optical_bay.dart';
import 'optical_data.dart';

typedef OpticalBitLeg = ({OpticalBit bit, double start, double end});

/// Presentation timing for the bit-carrying routes changed by one board edit.
class OpticalBitTravel {
  OpticalBitTravel._(
    this.before,
    this.previousStoredBit,
    this.legs,
    this._arrivals,
    this._distance,
  );

  static OpticalBitTravel? between(
    OpticalTrace before,
    OpticalTrace after, {
    required OpticalBit? previousStoredBit,
    int? replaySource,
  }) {
    final previous = {
      for (final beam in before.segments) (beam, before.bitOn(beam)),
    };
    final moving = {
      ?replaySource,
      for (final beam in after.segments)
        if (after.bitOn(beam)?.isValue == true &&
            !previous.contains((beam, after.bitOn(beam))))
          beam.source,
    };
    final turns = <(int, String, FloorPoint), double>{};
    final legs = <int, OpticalBitLeg>{};
    final arrivals = <int, double>{};
    var distance = 0.0;
    // The trace lists each incoming segment before the branches it produces.
    for (final (index, beam) in after.segments.indexed) {
      final bit = after.bitOn(beam);
      if (!moving.contains(beam.source) || bit?.isValue != true) continue;
      final start = beam.fromOptic == null
          ? 0.0
          : turns[(beam.source, beam.fromOptic!, beam.from)];
      if (start == null) continue;
      final end = start + beam.from.distanceTo(beam.to);
      if (beam.toOptic case final part? when !beam.blocked) {
        turns.putIfAbsent((beam.source, part, beam.to), () => end);
      }
      if (beam.receiver case final receiver?) {
        arrivals.update(
          receiver,
          (time) => math.max(time, end),
          ifAbsent: () => end,
        );
      }
      legs[index] = (bit: bit!, start: start, end: end);
      distance = math.max(distance, end);
    }
    if (distance == 0) return null;
    return OpticalBitTravel._(
      before,
      previousStoredBit,
      Map.unmodifiable(legs),
      Map.unmodifiable(arrivals),
      distance,
    );
  }

  final OpticalTrace before;
  final OpticalBit? previousStoredBit;
  final Map<int, OpticalBitLeg> legs;
  final Map<int, double> _arrivals;
  final double _distance;
  static const _holdMs = 260;

  int get _travelMs => (_distance * 105).round().clamp(430, 1450);
  Duration get duration => Duration(milliseconds: _travelMs + _holdMs);
  double position(double progress) =>
      progress * (_travelMs + _holdMs) / _travelMs * _distance;

  bool approaching(int receiver, double position) =>
      position < (_arrivals[receiver] ?? 0);
}
