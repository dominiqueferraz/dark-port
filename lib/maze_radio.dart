part of 'junction_maze.dart';

enum RadioAntenna {
  omni(4),
  directional(7);

  const RadioAntenna(this.range);
  final int range;

  bool covers(Cell delta, int aim) {
    if (delta.x * delta.x + delta.y * delta.y > range * range) return false;
    if (this == omni) return true;
    final forward = headings[aim];
    final along = forward.x * delta.x + forward.y * delta.y;
    final across = forward.x * delta.y - forward.y * delta.x;
    return along >= across.abs();
  }
}

class RadioMount {
  const RadioMount.tx(
    this.channel,
    this.heading, {
    this.tool,
    this.antenna = RadioAntenna.omni,
    this.aim = 0,
  }) : transmits = true;

  const RadioMount.rx(
    this.channel,
    this.heading, {
    this.tool,
    this.antenna = RadioAntenna.omni,
    this.aim = 0,
  }) : transmits = false;

  final String channel;
  final int heading;
  final bool transmits;
  // A printed mount can require either a transceiver or an antenna.
  final BuildTool? tool;
  final RadioAntenna antenna;
  final int aim;
  String get mark => '${transmits ? 'TX' : 'RX'} $channel';
}

typedef RadioHop = ({Cell from, Cell to, int digit});
/// A broadcast retains its launch bearing and listeners until the receiving beat.
class RadioWave {
  RadioWave(this.from, this.digit, this.antenna, this.aim, Iterable<Cell> peers)
    : receivers = List.unmodifiable(peers);

  final Cell from;
  final int digit, aim;
  final RadioAntenna? antenna;
  final List<Cell> receivers;
}

extension MazeRadio on JunctionMaze {
  RadioAntenna? antennaAt(Cell cell) {
    final mount = sheet.radioMounts[cell];
    if (mount == null) return null;
    final fitting = build.radioFittings[cell];
    return switch (mount.tool) {
      null => mount.antenna,
      _ when fitting == null => null,
      BuildTool.directionalAntenna => RadioAntenna.directional,
      BuildTool.omniAntenna => RadioAntenna.omni,
      _ => mount.antenna,
    };
  }

  int aimAt(Cell cell) =>
      build.radioFittings[cell] ?? sheet.radioMounts[cell]!.aim;

  Iterable<Cell> radioPeers(Cell cell) => radioCandidates(cell).where(
    (peer) => sheet.materialMounts.isEmpty || screenHit(cell, peer) == null,
  );

  Iterable<Cell> radioCandidates(Cell cell) sync* {
    final mount = sheet.radioMounts[cell];
    final antenna = antennaAt(cell);
    if (mount == null || antenna == null) return;
    for (final entry in sheet.radioMounts.entries) {
      final other = entry.value;
      if (other.transmits == mount.transmits ||
          other.channel != mount.channel) {
        continue;
      }
      final delta = entry.key - cell;
      final peer = antennaAt(entry.key);
      if (peer != null &&
          antenna.covers(delta, aimAt(cell)) &&
          peer.covers(cell - entry.key, aimAt(entry.key))) {
        yield entry.key;
      }
    }
  }

  void _transmit(Cell from, int digit) {
    _onAir.add(
      RadioWave(from, digit, antennaAt(from), aimAt(from), radioPeers(from)),
    );
  }

  List<MazePulse> _receiveRadio() {
    radioHops.clear();
    radioCollisions.clear();
    radioMisses.clear();
    final arrivals = <Cell, List<RadioHop>>{};
    _arrivingRadio = _onAir.isEmpty ? const [] : _onAir;
    if (_onAir.isNotEmpty) _onAir = [];
    for (final message in _arrivingRadio) {
      final peers = message.receivers;
      if (peers.isEmpty) radioMisses.add(message.from);
      for (final peer in peers) {
        final hop = (from: message.from, to: peer, digit: message.digit);
        radioHops.add(hop);
        (arrivals[peer] ??= []).add(hop);
      }
    }
    final received = <MazePulse>[];
    for (final entry in arrivals.entries) {
      if (entry.value.length > 1) {
        radioCollisions.add(entry.key);
      } else {
        _activate(entry.key, null, kind: FittingContactKind.radio);
        final mount = sheet.radioMounts[entry.key]!;
        received.add(
          MazePulse(entry.key, mount.heading, entry.value.single.digit),
        );
      }
    }
    if (radioMisses.isNotEmpty) {
      _radioFailure = (MazeEnding.radioUnheard, radioMisses.first);
    }
    if (radioCollisions.isNotEmpty) {
      _radioFailure = (MazeEnding.radioCollision, radioCollisions.first);
    }
    return received;
  }
}
