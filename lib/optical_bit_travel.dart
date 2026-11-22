import 'dart:math' as math;

import 'optical_bay.dart';
import 'optical_data.dart';

typedef OpticalBitLeg = ({OpticalBit payload, double start, double end});

/// Presentation timing for the bit-carrying routes changed by one board edit.
class OpticalBitTravel {
  OpticalBitTravel._(
    this.before,
    this.previousMemory,
    this.legs,
    this._arrivals,
    this._distance,
  );

  static OpticalBitTravel? between(
    OpticalTrace before,
    OpticalTrace after, {
    Map<int, OpticalBit> previousMemory = const {},
    Iterable<int> replaySources = const [],
  }) {
    final previous = before.segments.toSet();
    final moving = {
      ...replaySources,
      for (final beam in after.segments)
        if (beam.payload?.isValue == true && !previous.contains(beam))
          beam.source,
    };
    final turns = <(int, String, FloorPoint), double>{};
    final partArrivals = <String, double>{};
    final legs = <int, OpticalBitLeg>{};
    final arrivals = <int, double>{};
    var distance = 0.0;
    // Follow trace order so each branch starts when its incoming bit arrives.
    for (final (index, beam) in after.segments.indexed) {
      final payload = beam.payload;
      final inputs = after.derivedInputs[beam.source] ?? const [];
      final part = after.derivedParts[beam.source];
      final inputArrival = part != null
          ? partArrivals[part]
          : inputs
                .map((input) => arrivals[input])
                .nonNulls
                .fold<double?>(
                  null,
                  (previous, time) =>
                      previous == null ? time : math.max(previous, time),
                );
      if ((!moving.contains(beam.source) && inputArrival == null) ||
          payload?.isValue != true) {
        continue;
      }
      final start = beam.fromOptic == null || beam.fromOptic == part
          ? inputArrival ?? 0.0
          : turns[(beam.source, beam.fromOptic!, beam.from)];
      if (start == null) continue;
      final end = start + beam.from.distanceTo(beam.to);
      if (beam.toOptic case final part? when !beam.blocked) {
        turns.putIfAbsent((beam.source, part, beam.to), () => end);
        partArrivals.update(
          part,
          (time) => math.max(time, end),
          ifAbsent: () => end,
        );
      }
      if (beam.receiver case final receiver?) {
        arrivals.update(
          receiver,
          (time) => math.max(time, end),
          ifAbsent: () => end,
        );
      }
      legs[index] = (payload: payload!, start: start, end: end);
      distance = math.max(distance, end);
    }

    if (distance == 0) return null;
    return OpticalBitTravel._(
      before,
      previousMemory,
      Map.unmodifiable(legs),
      Map.unmodifiable(arrivals),
      distance,
    );
  }

  final OpticalTrace before;
  final Map<int, OpticalBit> previousMemory;
  final Map<int, OpticalBitLeg> legs;
  final Map<int, double> _arrivals;
  final double _distance;
  static const _holdMs = 260;
  static const _settleDelayMs = 60;

  int get _travelMs => (_distance * 105).round().clamp(430, 1450);
  Duration get duration => Duration(milliseconds: _travelMs + _holdMs);
  double position(double progress) =>
      progress * (_travelMs + _holdMs) / _travelMs * _distance;

  /// The route's value markers fade in after the last moving bit arrives.
  double settledMarkerOpacity(double position) {
    final elapsedSinceArrival = (position / _distance - 1) * _travelMs;
    return ((elapsedSinceArrival - _settleDelayMs) / (_holdMs - _settleDelayMs))
        .clamp(0, 1);
  }

  /// Fade for the cue shown after a bit reaches a receiver.
  double arrivalHighlight(int receiver, double position) {
    final arrival = _arrivals[receiver];
    if (arrival == null || position < arrival) return 0;
    const highlightMs = 240;
    final elapsed = (position - arrival) / _distance * _travelMs;
    return (1 - elapsed / highlightMs).clamp(0, 1);
  }

  bool approaching(int receiver, double position) =>
      position < (_arrivals[receiver] ?? 0);
}
