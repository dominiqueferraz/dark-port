import 'dart:convert';
import 'dart:io';

import 'package:dark_port/machine.dart';

const usage = '''dart tool/tune_levels.dart audit [sheet-id]
dart tool/tune_levels.dart replay <sheet-id> <standard|token|challenge|layout.json>
dart tool/tune_levels.dart tune <sheet-id> <standard|token|challenge|layout.json>
dart tool/tune_levels.dart search <sheet-id> <max-parts> <max-layouts>

Replay prints the ordered bits and sink fills on every beat. Tune tries every
legal one-piece addition, removal, move or rotation from the starting layout.
Search enumerates row-major layouts in increasing part count up to the budget.
Coordinates in layout files are zero-based "x,y" keys paired with [code, direction].''';

enum Stop { won, exhausted, loop, limit }

typedef Run = ({Stop stop, int beats, int stars});

Run replay(
  MachineLevel level,
  Layout layout, {
  void Function(int, MachineBeat)? trace,
}) {
  var state = MachineBeat.start(level);
  final seen = <String>{};
  for (var beat = 0; ; beat++) {
    trace?.call(beat, state);
    final Stop stop;
    if (state.won) {
      stop = Stop.won;
    } else if (state.bits.isEmpty) {
      stop = Stop.exhausted;
    } else if (!seen.add('${state.bits}|${state.fills}')) {
      // The ordered bits (including reach) and sink fills determine the next beat.
      stop = Stop.loop;
    } else if (beat >= 512) {
      stop = Stop.limit;
    } else {
      state = state.next(level, layout);
      continue;
    }
    return (
      stop: stop,
      beats: beat,
      stars: state.earnedStars(level, layout: layout, beat: beat),
    );
  }
}

typedef Route = ({Layout layout, int beats, int stars});

const routeNames = ['standard', 'token', 'challenge'];

Route storedRoute(MachineLevel level, String name) {
  if (name == 'challenge') {
    final row = bonusRoutes[level.id];
    if (row == null) throw FormatException('Missing challenge route');
    return (
      layout: decodeLayout(level, row['parts']),
      beats: row['beats'] as int,
      stars: row['token'] == true ? 7 : 5,
    );
  }
  final key = name == 'standard' ? 'ref' : 'starRef';
  final rows = sheetReplays.where(
    (r) => r['id'] == level.id && r['reference'] == key,
  );
  if (rows.length != 1) {
    throw FormatException('Expected one $name route, found ${rows.length}');
  }
  final row = rows.single;
  return (
    layout: decodeLayout(level, row['parts']),
    beats: (row['beats'] as List).length,
    stars: name == 'standard' ? 1 : 3,
  );
}

void audit(MachineLevel level) {
  if (level.width == 0 ||
      level.rows.any((row) => row.length != level.width) ||
      level.sources.isEmpty ||
      level.sinks.isEmpty ||
      level.sinks.map((s) => s.label).toSet().length != level.sinks.length ||
      level.sinks.any(
        (s) => s.wants.isEmpty || s.wants.any((bit) => bit != 0 && bit != 1),
      ) ||
      level.sources.any((s) => s.value != 0 && s.value != 1) ||
      level.stock.values.any((n) => n < 1)) {
    throw FormatException(
      'Check board dimensions, source and sink digits, labels, and tray quantities',
    );
  }
  if (!level.passable(level.tokenCell) ||
      !headings.any(
        (d) =>
            level.allowsPart(level.tokenCell + d) &&
            level.allowsPart(level.tokenCell - d),
      )) {
    throw StateError('Token needs an open passage');
  }
  final empty = replay(level, {});
  if (empty.stop == Stop.won || empty.stop == Stop.limit) {
    throw StateError('Empty board ended with ${empty.stop.name}');
  }
  final results = <String>[];
  for (final name in routeNames) {
    final route = storedRoute(level, name), run = replay(level, route.layout);
    final starsMatch = name == 'token'
        ? run.stars & 3 == 3
        : run.stars == route.stars;
    if (!starsMatch ||
        run.beats != route.beats ||
        (name == 'standard' && route.layout.length != level.par)) {
      throw StateError(
        '$name ${run.stop.name} at beat ${run.beats} with ${run.stars} star mask and ${route.layout.length} parts; expected beat ${route.beats}, star mask ${route.stars}${name == 'standard' ? ', par ${level.par}' : ''}',
      );
    }
    results.add('$name ${run.beats}b/${route.layout.length}p');
  }
  stdout.writeln('${level.id.padRight(16)} ${results.join('   ')}');
}

Iterable<Layout> edits(MachineLevel level, Layout layout) sync* {
  for (final source in [null, ...layout.keys]) {
    final remaining = Map.of(layout);
    final removed = remaining.remove(source);
    if (removed != null) yield remaining;
    final kinds = removed == null ? level.stock.keys : [removed.part];
    for (final part in kinds.where((p) => level.left(remaining, p) > 0)) {
      for (var y = 0; y < level.height; y++) {
        for (var x = 0; x < level.width; x++) {
          final at = Cell(x, y);
          if (!level.allowsPart(at) || remaining.containsKey(at)) continue;
          for (var d = 0; d < part.orientations; d++) {
            final piece = (part: part, direction: d);
            if (source == at && piece == removed) continue;
            yield source == at
                ? {...layout, at: piece}
                : {...remaining, at: piece};
          }
        }
      }
    }
  }
}

Iterable<Layout> arrangements(MachineLevel level, int maxParts) sync* {
  final cells = [
    for (var y = 0; y < level.height; y++)
      for (var x = 0; x < level.width; x++)
        if (level.allowsPart(Cell(x, y))) Cell(x, y),
  ];
  final layout = <Cell, Piece>{};
  Iterable<Layout> place(int first, int remaining) sync* {
    if (remaining == 0) {
      yield Map.of(layout);
      return;
    }
    for (var i = first; i <= cells.length - remaining; i++) {
      for (final part in level.stock.keys) {
        if (level.left(layout, part) == 0) continue;
        for (var d = 0; d < part.orientations; d++) {
          layout[cells[i]] = (part: part, direction: d);
          yield* place(i + 1, remaining - 1);
        }
        layout.remove(cells[i]);
      }
    }
  }

  final stock = level.stock.values.fold(0, (a, b) => a + b);
  for (
    var count = 0;
    count <= maxParts && count <= stock && count <= cells.length;
    count++
  ) {
    yield* place(0, count);
  }
}

void compare(MachineLevel level, Iterable<Layout> layouts, {int? budget}) {
  final best = <String, ({Layout layout, Run run})>{};
  var checked = 0, wins = 0, limited = 0;
  for (final layout in layouts) {
    if (checked == budget) {
      stdout.writeln('Layout budget reached; some candidates remain untested.');
      break;
    }
    checked++;
    final run = replay(level, layout);
    if (run.stop == Stop.limit) limited++;
    if (run.stop != Stop.won) continue;
    wins++;
    for (final (goal, mask) in [
      ('completion', 1),
      ('token', 3),
      ('challenge', 5),
      ('both bonuses', 7),
    ]) {
      if (run.stars & mask != mask) continue;
      final prior = best[goal];
      if (prior == null ||
          run.beats < prior.run.beats ||
          (run.beats == prior.run.beats &&
              layout.length < prior.layout.length)) {
        best[goal] = (layout: layout, run: run);
      }
    }
  }
  stdout.writeln(
    '$checked arrangements checked, $wins winning, $limited reached the 512-beat limit.',
  );
  for (final entry in best.entries) {
    final value = entry.value;
    stdout.writeln(
      '${entry.key}: ${value.run.beats} beats, parts ${value.layout.length}  ${jsonEncode(encodeLayout(value.layout))}',
    );
  }
}

dynamic readJson(String path) => jsonDecode(File(path).readAsStringSync());

final sheetReplays = readJson('test/fixtures/sheet-replays.json') as List;
final bonusRoutes =
    readJson('test/fixtures/bonus-routes.json') as Map<String, dynamic>;

void main(List<String> args) {
  if (args.contains('--help')) {
    stdout.writeln(usage);
    return;
  }
  final command = args.firstOrNull ?? 'audit';
  if (!(command == 'audit' && args.length <= 2 ||
      (command == 'replay' || command == 'tune') && args.length == 3 ||
      command == 'search' && args.length == 4)) {
    stderr.writeln(usage);
    exitCode = 64;
    return;
  }
  try {
    final levels = MachineLevel.catalog(
      File('assets/machine/levels.json').readAsStringSync(),
    );
    final ids = levels.map((l) => l.id).toSet();
    if (ids.length != levels.length || levels.isEmpty) {
      throw StateError('Expected unique sheet IDs in a nonempty catalog');
    }
    if (args.length > 1 && !ids.contains(args[1])) {
      throw FormatException('Unknown sheet "${args[1]}"');
    }
    if (command == 'audit' &&
        args.length <= 1 &&
        (bonusRoutes.keys.any((id) => !ids.contains(id)) ||
            sheetReplays.length != 2 * ids.length)) {
      throw StateError('Reference fixtures and registered sheets differ');
    }
    var passed = 0;
    for (final level in levels.where(
      (l) => args.length < 2 || l.id == args[1],
    )) {
      try {
        if (command == 'audit') {
          audit(level);
          passed++;
          continue;
        }
        if (command == 'search') {
          final parts = int.parse(args[2]), budget = int.parse(args[3]);
          if (parts < 0 || budget < 1) {
            throw FormatException(
              'Expected a nonnegative part limit and a positive layout budget',
            );
          }
          compare(level, arrangements(level, parts), budget: budget);
          continue;
        }
        final selector = args[2];
        final layout = routeNames.contains(selector)
            ? storedRoute(level, selector).layout
            : decodeLayout(level, readJson(selector));
        if (command == 'tune') {
          compare(level, [layout].followedBy(edits(level, layout)));
        } else {
          final run = replay(
            level,
            layout,
            trace: (n, s) {
              stdout.writeln(
                'beat $n   fills ${s.fills}   token ${s.hasDataToken}   bits ${s.bits}',
              );
            },
          );
          stdout.writeln(
            '${run.stop.name} at beat ${run.beats}, star mask ${run.stars}',
          );
          if (run.stop != Stop.won) exitCode = 1;
        }
      } catch (error) {
        stderr.writeln('${level.id}: $error');
        exitCode = 1;
      }
    }
    if (command == 'audit') stdout.writeln('$passed sheets passed.');
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
