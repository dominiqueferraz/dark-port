import 'dart:math' as math;

import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/radio_propagation.dart';
import 'package:flutter_test/flutter_test.dart';

const _splitter = Optic(
  'splitter',
  OpticKind.splitter,
  FloorPoint(2.5, 1.5),
  fixed: true,
);
const _turnAcross = Optic('west', OpticKind.mirror, FloorPoint(2.5, 4.5));
const _turnDown = Optic(
  'east',
  OpticKind.mirror,
  FloorPoint(8.5, 4.5),
  turned: true,
);

// The apertures stand in for the two inputs of the planned coherent merge.
const _loop = OpticalLevel(
  title: 'In Step trial',
  laser: FloorPoint(.9, 1.5),
  laserFoot: FloorPoint(.5, 1.5),
  direction: BeamDirection.east,
  receivers: [
    OpticalReceiver('Straight arm', FloorPoint(8.5, 1.5), BeamDirection.east),
    OpticalReceiver('Mirrored arm', FloorPoint(8.5, 2.5), BeamDirection.south),
  ],
  goal: {0, 1},
  initial: [_splitter, _turnAcross, _turnDown],
  floor: math.Rectangle(0, 0, 10, 6),
  tileSize: 1,
);

typedef _Outputs = ({double carrier, double relay});

_Outputs _merge(double straight, double mirrored, int delay) {
  final halfPower = (straight + mirrored) / 2;
  // The two coupler turns put the carrier's contributions opposite at +0.
  final alignment = switch (delay % 4) {
    0 => -1,
    2 => 1,
    _ => 0,
  };
  final interference = alignment * math.sqrt(straight * mirrored);
  return (carrier: halfPower + interference, relay: halfPower - interference);
}

_Outputs _evaluate(List<Optic> optics, int delay) {
  final trace = traceOptics(_loop, optics);
  return _merge(
    100 * trace.receivedPower(0),
    100 * trace.receivedPower(1),
    delay,
  );
}

void main() {
  test('the delay setting swaps the constructive and destructive exits', () {
    final trace = traceOptics(_loop, _loop.initial);
    expect(trace.receivedPower(0), .5);
    expect(trace.receivedPower(1), .5);
    expect(
      [for (var delay = 0; delay < 4; delay++) _evaluate(_loop.initial, delay)],
      [
        (carrier: 0.0, relay: 100.0),
        (carrier: 50.0, relay: 50.0),
        (carrier: 100.0, relay: 0.0),
        (carrier: 50.0, relay: 50.0),
      ],
    );
  });

  test('removing or turning either mirror leaves 25 u at both exits', () {
    for (final brokenPath in [
      [_splitter, _turnDown],
      [_splitter, _turnAcross],
      [_splitter, _turnAcross.rotate(), _turnDown],
      [_splitter, _turnAcross, _turnDown.rotate()],
    ]) {
      for (var delay = 0; delay < 4; delay++) {
        expect(_evaluate(brokenPath, delay), (carrier: 25.0, relay: 25.0));
      }
    }
  });

  test('unequal arms cancel partly and keep the total power', () {
    final result = _merge(50, 12.5, 2);
    expect(result, (carrier: 56.25, relay: 6.25));
    expect(result.carrier + result.relay, 62.5);
    expect(_merge(0, 0, 2), (carrier: 0.0, relay: 0.0));
  });

  test('only the constructive carrier can supply a 70 u radio target', () {
    final readings = [
      for (var delay = 0; delay < 4; delay++)
        radioStrength(
          _evaluate(_loop.initial, delay).carrier,
          3,
          loss: RadioLoss.perRing10,
        ),
    ];
    expect(readings, [0, 20, 70, 20]);
  });
}
