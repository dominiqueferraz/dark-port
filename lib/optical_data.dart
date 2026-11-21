/// Missing data is null. A conflict is a reading, never a storable bit.
enum OpticalBit {
  zero('[0]'),
  one('[1]'),
  conflict('Bit conflict');

  const OpticalBit(this.label);

  final String label;

  bool get isValue => this != conflict;

  OpticalBit inverted() => switch (this) {
    zero => one,
    one => zero,
    conflict => conflict,
  };
}

enum MatcherState { waiting, rejected, conflict, accepted }

/// The live input comes from the trace. The register holds its own snapshot.
typedef OpticalData = ({
  OpticalBit? sourceBit,
  OpticalBit? storedBit,
  bool sent,
});

const OpticalData emptyOpticalData = (
  sourceBit: null,
  storedBit: null,
  sent: false,
);
