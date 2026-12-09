import 'dart:math';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter/foundation.dart' show setEquals;

import 'maze_replay.dart';

typedef RouteEdit = ({Cell cell, BuildTool? tool, int taps});
typedef SmallWin = ({int beats, int stars, List<RouteEdit> edits});

String describeEdit(RouteEdit edit) =>
    '${edit.tool?.label ?? "turn junction"} ${cellLabel(edit.cell)} ×${edit.taps}';

Cell _launchCell(JunctionMaze run, Cell world) {
  final plate = run.plateAt(world);
  return plate < 0 ? world : run.launchCellAt(world, plate);
}

class SmallBuildSearch {
  int launches = 0, beatCutoffs = 0, pulseCutoffs = 0;
  final wins = <SmallWin>[];

  // For an optical edit to change a run, a pulse must attempt to enter its
  // cell. Radios can act at a distance, so always try every station as well.
  // Each recursion replays from launch, allowing edit one to expose edit two.
  SmallBuildSearch(MazeSheet sheet, {required int beatLimit}) {
    final seenPairs = <(RouteEdit, RouteEdit)>{};
    void search(MazeBuild build, List<RouteEdit> edits) {
      launches++;
      final run = JunctionMaze.fromBuild(build);
      final contacts = {...sheet.radioMounts.keys};
      while (run.ending == null &&
          run.beat < beatLimit &&
          run.pulses.length <= 64) {
        if (edits.length < 2) {
          for (final p in run.pulses) {
            contacts.add(_launchCell(run, p.position + headings[p.heading]));
          }
        }
        run.step();
      }
      if (run.ending?.won == true) {
        wins.add((beats: run.beat, stars: run.solutionStars, edits: edits));
      } else if (run.ending == null) {
        if (run.pulses.length > 64) {
          pulseCutoffs++;
        } else {
          beatCutoffs++;
        }
      }
      if (edits.length == 2) return;
      void visit(RouteEdit edit, MazeBuild next) {
        if (edits.isNotEmpty) {
          final first = edits.single;
          if (seenPairs.contains((edit, first)) ||
              !seenPairs.add((first, edit))) {
            return;
          }
        }
        search(next, [...edits, edit]);
      }

      for (final cell in contacts) {
        if (edits.any((e) => e.cell == cell)) continue;
        if (sheet.junctions.containsKey(cell)) {
          final edit = JunctionMaze.fromBuild(build);
          for (var taps = 1; taps <= 2; taps++) {
            edit.turnJunction(cell);
            visit((cell: cell, tool: null, taps: taps), edit.build);
          }
        }
        for (final tool in sheet.stock.keys) {
          final edit = JunctionMaze.fromBuild(build);
          if (!edit.canFit(cell, tool)) continue;
          for (
            var taps = 1;
            taps <= fittingSettings(tool, sheet, cell);
            taps++
          ) {
            if (!edit.fit(cell, tool)) {
              throw StateError('Cannot fit ${tool.name} at ${cellLabel(cell)}');
            }
            visit((cell: cell, tool: tool, taps: taps), edit.build);
          }
        }
      }
    }

    search(JunctionMaze(sheet: sheet).build, []);
  }
}

typedef _Lead = ({Cell from, Cell to, int steps, String endpoint});

bool _movedContact(JunctionMaze run, Cell world) {
  final plate = run.plateAt(world);
  if (plate != run.sheet.plateIndex(world)) return true;
  if (plate < 0) return false;
  if (run.rotations[plate] % 4 != 0 || run.shiftedPlates.contains(plate)) {
    return true;
  }
  final rotor =
      run.sheet.rotorCells[(plate: plate, local: run.localCell(world, plate))];
  return rotor != null &&
      (run.rotations[run.sheet.plates.length + rotor] -
                  run.sheet.rotors[rotor].openingTurns) %
              4 !=
          0;
}

class _Replay {
  final JunctionMaze run;
  late final int sites;
  final leads = <_Lead>{};
  final listeners = <Cell, Set<Cell>>{};
  _Replay(this.run, Set<Cell> configuredJunctions) {
    final sheet = run.sheet;
    sites = sheet.cells
        .where(
          (p) =>
              run.fittedToolAt(p) != null ||
              sheet.junctions.containsKey(p) &&
                  run.junctionSetting(p) != sheet.junctions[p],
        )
        .length;
    final origins = <MazePulse, (Cell, int)>{
      run.pulses.single: (run.position, 0),
    };
    while (run.ending == null && run.beat < 2500 && run.pulses.length <= 256) {
      // Keep identity across a fiber step. A copy or a gate output starts a
      // new pulse and cannot inherit the original pulse's direct lead.
      final arrivals = <(MazePulse, _Lead)>[];
      for (final p in run.pulses) {
        final origin = origins[p];
        if (origin == null) continue;
        final next = p.position + headings[p.heading];
        final cell = _launchCell(run, next);
        final device = run.readerAt(next);
        final part = device?.part;
        final terminal =
            part == FiberPart.receiver ||
            part == FiberPart.zeroReceiver ||
            part == FiberPart.archive ||
            part == FiberPart.output;
        final station = sheet.radioMounts[next];
        final fromRX = sheet.radioMounts[origin.$1]?.transmits == false;
        final moved = _movedContact(run, next);
        final accepts = terminal && !fromRX && device!.reads(p.heading);
        if (!moved && (station?.transmits == true || accepts)) {
          arrivals.add((
            p,
            (
              from: origin.$1,
              to: next,
              steps: origin.$2 + 1,
              endpoint: station?.mark ?? part!.label,
            ),
          ));
        }
        // A printed inverter, token or Turn on a compulsory passage still
        // gives no choice of fiber. Other active devices can change the run.
        final passive =
            part == null ||
            part == FiberPart.turn ||
            part == FiberPart.invert ||
            part == FiberPart.token ||
            terminal && !device!.reads(p.heading);
        if (station != null ||
            accepts ||
            moved ||
            configuredJunctions.contains(cell) ||
            run.fittedToolAt(cell) != null ||
            !passive) {
          origins.remove(p);
        } else {
          origins[p] = (origin.$1, origin.$2 + 1);
        }
      }
      run.step();
      for (final (pulse, lead) in arrivals) {
        if (pulse.position == lead.to &&
            !run.justLaunched &&
            run.activatedFittings.contains(_launchCell(run, lead.to))) {
          leads.add(lead);
        }
      }
      for (final wave in run.outgoingRadio) {
        listeners[wave.from] = wave.receivers.toSet();
      }
      final recovered = run.radioHops
          .where((h) => !run.radioCollisions.contains(h.to))
          .map((h) => h.to)
          .toSet();
      for (final p in run.pulses) {
        if (run.justLaunched ||
            recovered.contains(p.position) && p.incoming == null) {
          origins[p] = (p.position, 0);
        }
      }
      origins.removeWhere((p, _) => !run.pulses.contains(p));
    }
    if (run.ending?.won != true) {
      throw StateError(
        'Reference did not deliver on ${sheet.title} at beat ${run.beat}',
      );
    }
  }
}

class SourceRouteAudit {
  final findings = <String, String>{};
  late final SmallBuildSearch search;
  late final List<int> referenceBeats;

  SourceRouteAudit(MazeSheet sheet, Iterable<JunctionMaze> builds) {
    final launches = builds.toList();
    final configuredJunctions = {
      for (final run in launches)
        for (final setting in run.build.junctionSettings.entries)
          if (setting.value != sheet.junctions[setting.key]) setting.key,
    };
    final references = [
      for (final run in launches) _Replay(run, configuredJunctions),
    ];
    if (references.isEmpty) {
      throw StateError('Missing reference for ${sheet.title}');
    }
    referenceBeats = [for (final ref in references) ref.run.beat];
    search = SmallBuildSearch(
      sheet,
      beatLimit: max(160, referenceBeats.reduce(max)),
    );
    final wins = search.wins
      ..sort((a, b) {
        final bySites = a.edits.length.compareTo(b.edits.length);
        return bySites != 0 ? bySites : a.beats.compareTo(b.beats);
      });
    final fewerSites = <int>{};
    for (final win in wins) {
      final sameAward = references.where(
        (r) => r.run.solutionStars & win.stars == win.stars,
      );
      final moves = win.edits.isEmpty
          ? 'untouched board'
          : win.edits.map(describeEdit).join(', ');
      final witness = '${win.beats} beats, star mask ${win.stars}, $moves';
      if (win.edits.isEmpty) findings['untouched'] = witness;
      if (sameAward.isEmpty) {
        findings.putIfAbsent('unrecorded-awards/${win.stars}', () => witness);
        continue;
      }
      if (win.beats < sameAward.map((r) => r.run.beat).reduce(min)) {
        findings.putIfAbsent(
          'faster/${win.stars}',
          () =>
              '$witness (reference beats ${sameAward.map((r) => r.run.beat).join("/")})',
        );
      }
      if (win.edits.length < sameAward.map((r) => r.sites).reduce(min) &&
          fewerSites.add(win.stars)) {
        findings.putIfAbsent(
          'fewer-sites/${win.stars}/${win.edits.length}/${win.beats}',
          () =>
              '$witness (reference sites ${sameAward.map((r) => r.sites).join("/")})',
        );
      }
    }
    for (final lead in references.expand((r) => r.leads)) {
      final tx = sheet.radioMounts[lead.to];
      final listeners = references.map((r) => r.listeners[lead.to]).nonNulls;
      // A common listener and an aim-dependent side listener give the player
      // a real launch decision at the transmitter (e.g. Common Bearing).
      if (tx?.tool == BuildTool.directionalAntenna &&
          references
                  .where((r) => r.listeners.containsKey(lead.to))
                  .map((r) => r.run.aimAt(lead.to))
                  .toSet()
                  .length >
              1 &&
          listeners.any(
            (a) =>
                a.length > 1 &&
                listeners.any(
                  (b) => a.intersection(b).isNotEmpty && !setEquals(a, b),
                ),
          )) {
        continue;
      }
      final from = cellLabel(lead.from), to = cellLabel(lead.to);
      final origin = sheet.radioMounts[lead.from]?.mark ?? 'source';
      findings['fixed-lead/$from/$to/${lead.steps}'] =
          '$origin $from → ${lead.endpoint} $to, ${lead.steps} fixed fiber steps';
    }
  }
}
