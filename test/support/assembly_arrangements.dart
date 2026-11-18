import 'package:dark_port/assembly.dart';

/// Enumerates functional circuits with up to two modules. Cell permutations,
/// markings and socket angles do not change an assembly's input/output table.
Iterable<AssemblyBlueprint> smallAssemblies(AssemblyFixture fixture) sync* {
  final empty = AssemblyBlueprint.empty.withJacks(
    fixture.feeds.length,
    fixture.targets.length,
  );
  for (final a in [null, ...AssemblyModule.values]) {
    for (final b in [
      null,
      if (a != null) ...AssemblyModule.values.skip(a.index),
    ]) {
      final design = empty.place(3, a).place(4, b);
      final outputs = [
        for (var port = 0; port < design.inputCount; port++)
          (cell: AssemblyBlueprint.inputs, port: port),
        for (final entry in design.modules.entries)
          for (var port = 0; port < entry.value.outputs; port++)
            (cell: entry.key, port: port),
      ];
      final inputs = [
        for (var port = 0; port < design.outputCount; port++)
          (cell: AssemblyBlueprint.outputs, port: port),
        for (final entry in design.modules.entries)
          for (var port = 0; port < entry.value.inputs; port++)
            (cell: entry.key, port: port),
      ];
      Iterable<AssemblyBlueprint> wire(
        AssemblyBlueprint circuit,
        int index,
      ) sync* {
        if (index == outputs.length) {
          yield circuit;
          return;
        }
        yield* wire(circuit, index + 1);
        for (final input in inputs) {
          if (circuit.wires.any((lead) => lead.to == input)) continue;
          if (circuit.connect(outputs[index], input) case final next?) {
            yield* wire(next, index + 1);
          }
        }
      }

      yield* wire(design, 0);
    }
  }
}
