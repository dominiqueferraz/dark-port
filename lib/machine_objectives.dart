import 'machine.dart';

typedef ObjectiveText = ({String message, Map<String, Object> values});

String squareName(Cell cell) =>
    '${String.fromCharCode(65 + cell.x)}${cell.y + 1}';

String arrivalPhrase(int direction) => 'from the ${arrivalSides[direction]}';

ObjectiveText challengeObjective(
  MachineLevel level, {
  String Function(String)? translateTerm,
}) {
  String sink(int index) => level.sinks[index].label;
  String term(String text) => translateTerm?.call(text) ?? text;
  return switch (level.challenge) {
    RouteThrough(:final cell) => (
      message: 'Route a bit through {cell}',
      values: {'cell': squareName(cell)},
    ),
    TransmitFrom(:final cell) => (
      message: 'Broadcast from {cell}',
      values: {'cell': squareName(cell)},
    ),
    FillBefore(:final first, :final second) => (
      message: 'Fill {first} before {second}',
      values: {'first': sink(first), 'second': sink(second)},
    ),
    FillTogether(:final first, :final second) => (
      message: 'Fill {first} and {second} on the same beat',
      values: {'first': sink(first), 'second': sink(second)},
    ),
    DeliverySide(sink: final target, :final direction) => (
      message: 'Feed {sink} {side}',
      values: {'sink': sink(target), 'side': term(arrivalPhrase(direction))},
    ),
    TwoDeliverySides(sink: final target) => (
      message: 'Feed {sink} from two sides',
      values: {'sink': sink(target)},
    ),
    SpareReach(sink: final target, :final minimum) => (
      message: 'Keep {n}+ cells of reach at {sink}',
      values: {'sink': sink(target), 'n': minimum},
    ),
    DeliveryGap(sink: final target, every: true, :final limit) => (
      message: 'Keep gaps at {sink} to {n} beats or less',
      values: {'sink': sink(target), 'n': limit},
    ),
    DeliveryGap(sink: final target, limit: 0) => (
      message: 'Fill two slots at {sink} on the same beat',
      values: {'sink': sink(target)},
    ),
    DeliveryGap(sink: final target, limit: 1) => (
      message: 'Deliver two bits to {sink} at most one beat apart',
      values: {'sink': sink(target)},
    ),
    DeliveryGap(sink: final target, :final limit) => (
      message: 'Deliver two bits to {sink} at most {n} beats apart',
      values: {'sink': sink(target), 'n': limit},
    ),
    PartBudget(:final limit, part: final part?) => (
      message: '{part} limit · {n}',
      values: {'part': term(part.label), 'n': limit},
    ),
    PartBudget(limit: 1) => (message: 'Use at most one part', values: {}),
    PartBudget(:final limit) => (
      message: 'Use at most {n} parts',
      values: {'n': limit},
    ),
  };
}

String? sinkChallengeHelp(SheetChallenge challenge) => switch (challenge) {
  FillBefore() =>
    'For the fill-order star, the first sink must finish on an earlier beat.',
  FillTogether() => 'Both sinks must take their last bit on the same beat.',
  DeliveryGap(every: true) =>
    'Count beats between accepted bits. The wait for the first bit is free.',
  DeliveryGap() => 'Only accepted bits count. Bits from different sides can fill two slots together.',
  DeliverySide() || TwoDeliverySides() =>
    'The entry side is where an accepted bit comes into the sink.',
  SpareReach() =>
    'Every accepted bit must have reach left after entering the sink.',
  _ => null,
};

const transmitChallengeHelp =
    'The named antenna must send a bit to another antenna in range.';
