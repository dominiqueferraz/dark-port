import 'assembly.dart';
import 'fabrication_socket.dart';
import 'socket_aim.dart';
import 'workbench_part_mark.dart';

const splitterFabricationSocket = FabricationSocket<SplitterBlueprint>(
  'Optical case socket',
);

enum SplitterPort {
  left90(-2, '−90°'),
  left45(-1, '−45°'),
  straight(0, '0°'),
  right45(1, '+45°'),
  right90(2, '+90°');

  const SplitterPort(this.steps, this.label);

  /// Clockwise eighth-turns from the incoming beam.
  final int steps;
  final String label;

  SplitterPort get opposite => values[values.length - index - 1];
}

class SplitterBlueprint {
  const SplitterBlueprint._(
    this.first,
    this.second,
    this.filteredPort,
    this.inputAim,
    this.turns,
    this.mark, [
    this.assembly,
  ]);

  factory SplitterBlueprint(
    SplitterPort a,
    SplitterPort b, {
    SplitterPort? filteredPort,
    SocketAim inputAim = SocketAim.straight,
    int turns = 0,
    WorkbenchPartMark mark = unmarkedWorkbenchPart,
  }) {
    if (inputAim.steps.abs() > 1) {
      throw ArgumentError('Input points into the enclosure wall.');
    }
    if (a == b) throw ArgumentError('Choose two different output directions.');
    if (filteredPort != null && filteredPort != a && filteredPort != b) {
      throw ArgumentError('The filter must be fitted to one of the outputs.');
    }
    final (first, second) = a.index < b.index ? (a, b) : (b, a);
    return SplitterBlueprint._(
      first,
      second,
      filteredPort,
      inputAim,
      turns % 4,
      mark,
    );
  }

  /// Adapts a finished case to the one-input, two-output optical mount.
  static SplitterBlueprint? fromAssembly(AssemblyBlueprint design) {
    if (design.inputCount != 1 || design.outputCount != 2) return null;
    final connected = {
      for (final wire in design.wires)
        if (wire.to.cell == AssemblyBlueprint.outputs) wire.to.port,
    };
    if (connected.length != 2) return null;
    final a = SplitterPort.values[_outputAim(design, 0).index];
    final b = SplitterPort.values[_outputAim(design, 1).index];
    if (a == b) return null;
    final (first, second) = a.index < b.index ? (a, b) : (b, a);
    return SplitterBlueprint._(
      first,
      second,
      null,
      design.aim((cell: AssemblyBlueprint.inputs, port: 0)),
      design.caseTurns,
      design.mark,
      design,
    );
  }

  static SocketAim _outputAim(AssemblyBlueprint design, int port) =>
      design.aim((cell: AssemblyBlueprint.outputs, port: port));

  factory SplitterBlueprint.fromJson(Object? value) {
    if (value case {'assembly': final Map map}) {
      return fromAssembly(AssemblyBlueprint.fromJson(map)) ??
          (throw const FormatException('Invalid optical case sockets.'));
    }
    var aim = SocketAim.straight;
    var turns = 0;
    var mark = unmarkedWorkbenchPart;
    Object? ports = value;
    if (value is Map) {
      mark = readWorkbenchPartMark(value['part']);
      if (value
          case {
            'ports': final List saved,
            'inputAim': final int steps,
            'turns': final int rotation,
          }
          when rotation >= 0 && rotation < 4) {
        ports = saved;
        turns = rotation;
        final inputAim = SocketAim.fromSteps(steps);
        if (inputAim == null || inputAim.steps.abs() > 1) {
          throw const FormatException('Input points into the enclosure wall.');
        }
        aim = inputAim;
      } else {
        throw const FormatException('Invalid splitter orientation.');
      }
    }
    final (a, b, filter) = switch (ports) {
      [final String a, final String b] => (a, b, null),
      [final String a, final String b, final String filter] => (a, b, filter),
      _ => throw const FormatException('Invalid splitter blueprint.'),
    };
    final first = SplitterPort.values
        .where((port) => port.name == a)
        .firstOrNull;
    final second = SplitterPort.values
        .where((port) => port.name == b)
        .firstOrNull;
    if (first != null &&
        second != null &&
        first != second &&
        (filter == null || filter == a || filter == b)) {
      return SplitterBlueprint(
        first,
        second,
        filteredPort: filter == null
            ? null
            : filter == a
            ? first
            : second,
        inputAim: aim,
        turns: turns,
        mark: mark,
      );
    }
    throw const FormatException('Invalid splitter blueprint.');
  }

  final SplitterPort first;
  final SplitterPort second;
  final SplitterPort? filteredPort;
  final SocketAim inputAim;
  final int turns;
  final WorkbenchPartMark mark;
  final AssemblyBlueprint? assembly;

  SplitterBlueprint withMark(WorkbenchPartMark mark) => SplitterBlueprint._(
    first,
    second,
    filteredPort,
    inputAim,
    turns,
    mark,
    assembly?.withMark(mark),
  );

  /// Imports pre-assembly blueprints as ordinary mounted and connected parts.
  AssemblyBlueprint toAssembly() {
    if (assembly case final design?) return design;
    const core = 4;
    const filter = 5;
    const input = (cell: AssemblyBlueprint.inputs, port: 0);
    var design = AssemblyBlueprint.blank
        .withJacks(1, 2)
        .place(core, AssemblyModule.opticalSplitter)
        .turnCase(turns)
        .withMark(mark)
        .aimSocket(input, inputAim);
    design = design.connect(input, (cell: core, port: 0))!;
    for (final (port, angle) in ports.indexed) {
      final output = (cell: AssemblyBlueprint.outputs, port: port);
      final branch = (cell: core, port: port);
      design = design.aimSocket(output, SocketAim.values[angle.index]);
      if (angle == filteredPort) {
        design = design.place(filter, AssemblyModule.opticalFilter);
        design = design.connect(branch, (cell: filter, port: 0))!;
        design = design.connect((cell: filter, port: 0), output)!;
      } else {
        design = design.connect(branch, output)!;
      }
    }
    return design;
  }

  String get partName => mark.nameOr(
    assembly != null
        ? 'Optical case'
        : filteredPort == null
        ? 'Workbench splitter'
        : 'Filtered splitter',
  );

  List<SplitterPort> get ports => [first, second];
  SplitterBlueprint get mirrored {
    if (assembly case final design?) {
      return fromAssembly(
        design
            .aimSocket((
              cell: AssemblyBlueprint.inputs,
              port: 0,
            ), inputAim.mirrored)
            .aimSocket((
              cell: AssemblyBlueprint.outputs,
              port: 0,
            ), _outputAim(design, 0).mirrored)
            .aimSocket((
              cell: AssemblyBlueprint.outputs,
              port: 1,
            ), _outputAim(design, 1).mirrored),
      )!;
    }
    return SplitterBlueprint(
      second.opposite,
      first.opposite,
      filteredPort: filteredPort?.opposite,
      inputAim: inputAim.mirrored,
      turns: turns,
      mark: mark,
    );
  }

  Iterable<(SplitterPort, double)> emit(double strength) sync* {
    if (assembly case final design?) {
      for (final (index, power) in design.evaluate([
        strength * 100,
      ], 2).indexed) {
        if (power > 0) {
          yield (
            SplitterPort.values[_outputAim(design, index).index],
            power / 100,
          );
        }
      }
    } else {
      for (final port in ports) {
        yield (port, strength * (port == filteredPort ? .25 : .5));
      }
    }
  }

  String get label => '${first.label} / ${second.label}';
  Object toJson() {
    if (assembly case final design?) return {'assembly': design.toJson()};
    final ports = [
      first.name,
      second.name,
      if (filteredPort case final port?) port.name,
    ];
    if (inputAim == SocketAim.straight &&
        turns == 0 &&
        mark == unmarkedWorkbenchPart) {
      return ports;
    }
    return {
      'ports': ports,
      'inputAim': inputAim.steps,
      'turns': turns,
      if (mark != unmarkedWorkbenchPart) 'part': mark.toJson(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SplitterBlueprint &&
      first == other.first &&
      second == other.second &&
      filteredPort == other.filteredPort &&
      inputAim == other.inputAim &&
      turns == other.turns &&
      mark == other.mark &&
      assembly == other.assembly;

  @override
  int get hashCode =>
      Object.hash(first, second, filteredPort, inputAim, turns, mark, assembly);
}
