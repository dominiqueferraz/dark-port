import 'dart:io';
import 'dart:math';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/maze_replay.dart';
import 'support/reference_builds.dart';
import 'support/source_route_audit.dart';

// These are observable consequences, not estimates of human completion rates.
// Compare against a fresh launch so a losing edit never alters the next test.
String _state(JunctionMaze run) =>
    '${run.registerBit}/${run.outputFilled}/${run.rotations.join(",")}/${run.shiftedPlates}/'
    '${run.pulses.map((p) => "${p.position}.${p.heading}.${p.digit}.${p.tokens}").join("|")}';

void _remove(JunctionMaze run, Cell cell) {
  if (run.sheet.junctions.containsKey(cell)) {
    run.build.junctionSettings.remove(cell);
  } else {
    expect(run.dropFitting(cell, null), isTrue);
  }
}

void _review(JunctionMaze solution, int number) {
  final sheet = solution.sheet;
  final cells = [
    for (final p in sheet.cells)
      if (solution.fittedToolAt(p) != null ||
          sheet.junctions.containsKey(p) &&
              solution.junctionSetting(p) != sheet.junctions[p])
        p,
  ];
  final trace = <String>[];
  var peak = 1;
  while (solution.ending == null &&
      solution.beat < 1280 &&
      solution.pulses.length <= 256) {
    solution.step();
    peak = max(peak, solution.pulses.length);
    trace.add(_state(solution));
  }
  expect(solution.ending?.won, isTrue, reason: sheet.number);
  var trials = 0, wins = 0, late = 0, longest = 0, paired = 0;
  String example = '-';
  final dropped = <Cell, bool>{};
  final report = const bool.fromEnvironment('ROUTE_AUDIT_REPORT');

  bool tryBuild(JunctionMaze candidate, String edit) {
    trials++;
    final run = JunctionMaze.fromBuild(candidate.build);
    int? changed;
    while (run.ending == null && run.beat < 1280 && run.pulses.length <= 256) {
      run.step();
      if (changed == null &&
          (run.beat == 0 ||
              run.beat > trace.length ||
              trace[run.beat - 1] != _state(run))) {
        changed = run.beat;
      }
    }
    expect(run.ending, isNotNull, reason: '${sheet.number} $edit cut off');
    if (run.ending!.won) {
      wins++;
      return true;
    }
    final delay = run.beat - (changed ?? run.beat);
    if (delay >= 3) late++;
    if (delay > longest) {
      longest = delay;
      example = edit;
    }
    return false;
  }

  for (final p in cells) {
    final at = cellLabel(p);
    final removed = JunctionMaze.fromBuild(solution.build);
    _remove(removed, p);
    dropped[p] = tryBuild(removed, '-$at');

    for (final tool in sheet.stock.keys) {
      if (tool == solution.fittedToolAt(p) || !removed.canFit(p, tool)) {
        continue;
      }
      final swap = JunctionMaze.fromBuild(removed.build);
      for (var i = 1; i <= fittingSettings(tool, sheet, p); i++) {
        if (!swap.fit(p, tool)) break;
        tryBuild(swap, '$at=${tool.name}×$i');
      }
    }
  }
  // A compensation is a pair of changes where either alone prevents
  // delivery but together they win. Changes of award are allowed here.
  for (final p in {...sheet.junctions.keys, ...cells}) {
    final tool = solution.fittedToolAt(p);
    final settings = tool == null ? 3 : fittingSettings(tool, sheet, p);
    final adjusted = JunctionMaze.fromBuild(solution.build);
    for (var i = 1; i < settings; i++) {
      if (!(tool == null ? adjusted.turnJunction(p) : adjusted.fit(p, tool))) {
        break;
      }
      final edit = '${cellLabel(p)}+$i';
      final alone = tryBuild(adjusted, edit);
      for (final q in cells.where((q) => q != p)) {
        final variant = JunctionMaze.fromBuild(adjusted.build);
        _remove(variant, q);
        if (tryBuild(variant, '$edit -${cellLabel(q)}') &&
            !alone &&
            !dropped[q]!) {
          paired++;
        }
      }
    }
  }
  for (final (i, p) in cells.indexed) {
    for (final q in cells.skip(i + 1)) {
      final variant = JunctionMaze.fromBuild(solution.build);
      _remove(variant, p);
      _remove(variant, q);
      if (tryBuild(variant, '-${cellLabel(p)} -${cellLabel(q)}') &&
          !dropped[p]! &&
          !dropped[q]!) {
        paired++;
      }
    }
  }
  if (report) {
    stdout.writeln(
      'Decisions ${sheet.number} $number ${dropped.values.where((win) => !win).length} '
      '$trials $wins $paired $peak $late $longest $example',
    );
  }
}

void main() {
  // The search keeps the fastest witness per (award mask, edit count).
  // Bound the cheapest wins separately from the delivery time. In particular
  // Double Mooring has a short three-site delivery, but no four-site T1 win.
  for (final (number, fewest, fastest, token) in <(String, int?, int?, int?)>[
    ('2.9', 3, 22, 24),
    ('2.18', null, null, null),
    ('3.10', 4, 38, 38),
    ('3.20', 4, 116, 116),
    ('5.10', 4, 45, 45),
    ('6.8', 3, 15, 45),
    ('6.9', 2, 21, 24),
    ('6.15', 2, 28, 32),
    ('6.16', 3, 18, null),
    ('7.17', 4, 21, null),
    ('7.20', null, null, null),
  ]) {
    test('$number four-site search preserves the reviewed tradeoffs', () {
      final sheet = allMazeSheets.singleWhere((s) => s.number == number);
      final search = SmallBuildSearch(
        sheet,
        siteLimit: 4,
        beatLimit: 640,
        pulseLimit: 256,
      );
      expect((search.beatCutoffs, search.pulseCutoffs), (0, 0));
      final wins = search.wins;
      final bonus = wins.where((w) => w.stars & 4 != 0);
      int? least(Iterable<int> values) =>
          values.isEmpty ? null : values.reduce(min);
      expect(least(wins.map((w) => w.edits.length)), fewest);
      expect(least(wins.map((w) => w.beats)), fastest);
      expect(least(bonus.map((w) => w.beats)), token);
    });
  }

  test('Arrival Order can sort by digit only when the siblings arrive far enough apart', () {
    final sheet = allMazeSheets.singleWhere((s) => s.number == '2.9');
    const fork = Cell(10, 4);
    for (final (i, run) in standardReferenceBuilds(sheet).indexed) {
      expect(run.dropFitting(fork, null), isTrue);
      expect(run.fit(fork, BuildTool.sorter), isTrue);
      play(run);
      expect(
        (run.ending, run.beat, run.solutionStars),
        i == 0
            ? (MazeEnding.outputBusy, 14, 0)
            : (MazeEnding.outputFull, 26, 5),
      );
    }
  });

  test('Open Return must build the upper passage before the second visit', () {
    final sheet = allMazeSheets.singleWhere((s) => s.number == '2.18');
    // Previously a NOT at B4, Toggle at C4 and Turn at F4 won on beat 8.
    final opening = JunctionMaze(sheet: sheet);
    expect(opening.fit(const Cell(1, 3), BuildTool.invert), isTrue);
    expect(opening.canFit(const Cell(2, 3), BuildTool.toggle), isFalse);
    for (final run in standardReferenceBuilds(sheet)) {
      expect(run.dropFitting(const Cell(3, 0), null), isTrue);
      play(run);
      expect(run.ending, MazeEnding.openEnd);
    }
  });

  test('Crossed Channels must sort the first 1 before the returning 0', () {
    const at = Cell(8, 3);
    for (final run in standardReferenceBuilds(radioLinks.sheets[9])) {
      expect(run.dropFitting(at, null), isTrue);
      expect(run.fit(at, BuildTool.toggle), isTrue);
      play(run);
      expect(
        (run.ending, run.beat, run.position),
        (MazeEnding.openEnd, 21, const Cell(15, 11)),
      );
    }
  });

  test(
    'Carrier Word distinguishes complementing the launch from every lap',
    () {
      for (final run in standardReferenceBuilds(radioLinks.sheets[19])) {
        expect(run.dropFitting(const Cell(3, 1), null), isTrue);
        play(run);
        expect(
          (run.ending, run.beat, run.digit),
          (MazeEnding.wrongOutput, 9, 0),
        );
      }
      final shared = standardReferenceBuilds(radioLinks.sheets[19]).last;
      expect(shared.dropFitting(const Cell(8, 2), null), isTrue);
      expect(shared.dropFitting(const Cell(3, 1), const Cell(6, 1)), isTrue);
      play(shared);
      expect((shared.beat, shared.solutionStars), (116, 5));
    },
  );

  test('Alternate Return cannot skip both Write and the final inversion', () {
    final run = standardReferenceBuilds(slidingPlates.sheets[9]).last;
    expect(run.dropFitting(const Cell(6, 4), null), isTrue);
    play(run);
    expect(run.dockReceipt, isNull);
    expect(run.ending?.won, isFalse);
  });

  for (final (sheet, at, beats) in [
    (timedPassages.sheets[14], const Cell(8, 4), [28, 32]),
    (materialsLab.sheets[16], const Cell(10, 3), [21, 24]),
  ]) {
    test(
      '${sheet.number} the other route’s gate delivers the wrong digit on time',
      () {
        for (final (i, run) in standardReferenceBuilds(sheet).indexed) {
          final other = run.fittedToolAt(at) == BuildTool.and
              ? BuildTool.xor
              : BuildTool.and;
          final heading = run.build.readers[at]!.heading;
          expect(run.dropFitting(at, null), isTrue);
          for (var taps = 0; taps < 4; taps++) {
            expect(run.fit(at, other), isTrue);
            if (run.build.readers[at]!.heading == heading) break;
          }
          expect(run.build.readers[at]!.heading, heading);
          play(run);
          expect(
            (run.ending, run.beat, run.digit),
            (MazeEnding.wrongReceiver, beats[i], sheet.group == 6 ? 0 : 1),
          );
        }
      },
    );
  }

  test('Double Mooring needs the delay before the upper shutter', () {
    final run = standardReferenceBuilds(timedPassages.sheets[15]).last;
    expect(run.dropFitting(const Cell(6, 4), null), isTrue);
    play(run);
    expect(
      (run.ending, run.position, run.beat),
      (MazeEnding.closedShutter, const Cell(7, 0), 11),
    );
  });

  test('compare local alternatives and feedback on every reference', () {
    for (final sheet in allMazeSheets) {
      for (final (i, solution) in referenceBuilds(sheet).indexed) {
        _review(solution, i + 1);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
