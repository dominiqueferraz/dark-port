sealed class OpticalPayload {
  String get label;
  int? get width;
  bool get isValue;
}

/// Missing data is null. A conflict is a reading, never a storable bit.
enum OpticalBit implements OpticalPayload {
  zero('[0]'),
  one('[1]'),
  conflict('Bit conflict');

  const OpticalBit(this.label);

  @override
  final String label;

  @override
  int? get width => isValue ? 1 : null;

  @override
  bool get isValue => this != conflict;

  OpticalBit inverted() => switch (this) {
    zero => one,
    one => zero,
    conflict => conflict,
  };
}

class OpticalWord implements OpticalPayload {
  const OpticalWord(this.value) : assert(value >= 0 && value < 16);

  final int value;

  static OpticalWord? pack(List<OpticalPayload?> lanes) {
    if (lanes.length != 4) return null;
    var word = 0;
    for (final lane in lanes) {
      if (lane is! OpticalBit || !lane.isValue) return null;
      word = (word << 1) | (lane == OpticalBit.one ? 1 : 0);
    }
    return OpticalWord(word);
  }

  static String reading(List<OpticalPayload?> lanes) =>
      '[${lanes.map((lane) => switch (lane) {
        OpticalBit.zero => '0',
        OpticalBit.one => '1',
        null => '–',
        _ => '×',
      }).join(' ')}]';

  OpticalBit bitAt(int lane) {
    RangeError.checkValueInInterval(lane, 0, 3, 'lane');
    return value & (1 << (3 - lane)) == 0 ? OpticalBit.zero : OpticalBit.one;
  }

  @override
  String get label =>
      '[${value.toRadixString(2).padLeft(4, '0').split('').join(' ')}]';

  @override
  int get width => 4;

  @override
  bool get isValue => true;

  @override
  bool operator ==(Object other) =>
      other is OpticalWord && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

enum MatcherState {
  waiting,
  rejected,
  conflict,
  accepted;

  static MatcherState forValue(
    OpticalPayload? received,
    OpticalPayload expected,
  ) => switch (received) {
    null => waiting,
    OpticalBit.conflict => conflict,
    _ => received == expected ? accepted : rejected,
  };
}

/// The trace reads live inputs. This state holds register snapshots and sends.
class OpticalData {
  const OpticalData({
    this.source,
    this.memory = const {},
    this.selectorB = false,
    this.sent = false,
    this.sentToB = false,
    this.acceptedSends = 0,
  });

  final OpticalPayload? source;
  final Map<int, OpticalPayload> memory;
  final bool selectorB;
  final bool sent;
  final bool sentToB;
  final int acceptedSends;

  OpticalBit? get storedBit => switch (memory[0]) {
    final OpticalBit bit => bit,
    _ => null,
  };

  OpticalData edited() =>
      OpticalData(source: source, memory: memory, selectorB: selectorB);

  OpticalData changeSource(OpticalPayload value) =>
      OpticalData(source: value, memory: memory, selectorB: selectorB);

  OpticalData store(int register, OpticalPayload value) =>
      memory[register] == value
      ? this
      : OpticalData(
          source: source,
          memory: Map.unmodifiable({...memory, register: value}),
          selectorB: selectorB,
        );

  OpticalData switchSelector() => OpticalData(
    source: source,
    memory: memory,
    selectorB: !selectorB,
    sent: sent,
    sentToB: sentToB,
    acceptedSends: acceptedSends,
  );

  OpticalData forSend({bool? route, bool accepted = false}) => OpticalData(
    source: source,
    memory: memory,
    selectorB: selectorB,
    sent: true,
    sentToB: route ?? selectorB,
    acceptedSends: acceptedSends + (accepted ? 1 : 0),
  );

  bool get isEmpty =>
      source == null &&
      memory.isEmpty &&
      !selectorB &&
      !sent &&
      acceptedSends == 0;
}

const emptyOpticalData = OpticalData();
