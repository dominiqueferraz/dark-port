// A socket may turn to either side of its outward wall normal.
enum SocketAim {
  farLeft(-2),
  left(-1),
  straight(0),
  right(1),
  farRight(2);

  const SocketAim(this.steps);

  final int steps;

  SocketAim? turn(int delta, {bool wide = false}) {
    final next = index + delta;
    final limit = wide ? 2 : 1;
    return (steps + delta).abs() <= limit ? values[next] : null;
  }

  SocketAim get mirrored => values[values.length - index - 1];

  static SocketAim? fromSteps(Object? value) =>
      values.where((aim) => value is int && aim.steps == value).firstOrNull;
}
