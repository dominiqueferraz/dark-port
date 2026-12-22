import 'dart:math';

import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/maze_grid.dart';
import 'package:flutter/foundation.dart' show listEquals, setEquals;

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
  final _best = <(int, int), SmallWin>{};
  List<SmallWin> get wins => _best.values.toList();

  // Fiber edits act where a pulse attempts to enter. Radio antennas, screens
  // and optical faces can also act at a distance from every fiber passage.
  // Each recursion replays from launch, allowing edit one to expose edit two.
  SmallBuildSearch(
    MazeSheet sheet, {
    required int beatLimit,
    required int siteLimit,
    required int pulseLimit,
  }) {
    if (beatLimit < 1 || pulseLimit < 1) {
      throw ArgumentError('Audit limits must be positive.');
    }
    if (siteLimit < 1 || siteLimit > 4) throw RangeError.range(siteLimit, 1, 4);
    final seen = <(int, int, int, int)>{};
    final ids = <RouteEdit, int>{};
    void search(MazeBuild build, List<RouteEdit> edits) {
      launches++;
      final run = JunctionMaze.fromBuild(build);
      final contacts = {...sheet.radioMounts.keys, ...sheet.materialMounts.keys};
      while (run.ending == null &&
          run.beat < beatLimit &&
          run.pulses.length <= pulseLimit) {
        if (edits.length < siteLimit) {
          for (final p in run.pulses) {
            if (!p.heldInCoil) {
              contacts.add(_launchCell(run, p.position + headings[p.heading]));
            }
          }
        }
        run.step();
      }
      if (run.ending?.won == true) {
        final key = (run.solutionStars, edits.length);
        final previous = _best[key];
        if (previous == null || run.beat < previous.beats) {
          _best[key] = (
            beats: run.beat,
            stars: run.solutionStars,
            edits: edits,
          );
        }
      } else if (run.ending == null) {
        if (run.pulses.length > pulseLimit) {
          pulseCutoffs++;
        } else {
          beatCutoffs++;
        }
      }
      if (edits.length == siteLimit) return;
      void visit(RouteEdit edit, MazeBuild next) {
        final nextEdits = [...edits, edit];
        if (edits.isNotEmpty) {
          final sorted = [
            for (final e in nextEdits) ids.putIfAbsent(e, () => ids.length + 1),
          ]..sort();
          if (!seen.add((
            sorted[0],
            sorted[1],
            sorted.elementAtOrNull(2) ?? 0,
            sorted.elementAtOrNull(3) ?? 0,
          ))) {
            return;
          }
        }
        search(next, nextEdits);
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

typedef _Lead = ({
  Cell from,
  Cell to,
  String emitter,
  int steps,
  String endpoint,
  bool fitted,
  int bends,
});
typedef _Origin = ({Cell at, String part, int steps, bool fitted, int bends});
_Origin _emit(Cell at, String part) =>
    (at: at, part: part, steps: 0, fitted: false, bends: 0);
bool _valueEmitter(String part) => part == 'Read' || part == 'NOT';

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

// Check the pose on the same fiber before and after a clock command. This
// also applies when a second clock turns the one the bit just passed through.
List<String> checkClockCarry(JunctionMaze run) {
  final clockHeadings = {
    for (final clock in [...run.sheet.fixtures, ...run.build.readers.values])
      if (clock.part == FiberPart.clock) clock.at: run.fittingHeading(clock),
  };
  run.step();
  if (run.ending != null) return [];
  return [
    for (final contact in run.fittingContacts)
      if (clockHeadings[contact.at] case final before?)
        if (contact.pulse case final pulse? when run.pulses.contains(pulse))
          if (run.fittingPosition(contact.at) case final position)
            if (run.readerAt(position) case final clock?)
              if (pulse.position != position ||
                  pulse.heading != (contact.heading! + clock.heading - before) % 4)
                'Beat ${run.beat}: CLK ${cellLabel(contact.at)} carried 1 to '
                '${cellLabel(position)}, but the bit was at ${cellLabel(pulse.position)} '
                'heading ${pulse.heading}.',
  ];
}

class _Replay {
  final JunctionMaze run;
  late final int sites;
  String? firstTransmission;
  final leadDigits = <_Lead, List<int>>{};
  final listeners = <Cell, Set<Cell>>{};
  // Compare the work done by two winning builds without including timestamps,
  // passive fiber, or the Short Passage award.
  final signals = <String, List<String>>{};
  void record(String part, Object value) =>
      signals.putIfAbsent(part, () => []).add(value.toString());

  _Replay(this.run, Set<Cell> configuredJunctions, Set<Cell> commonFiber,
      {bool requireDelivery = true}) {
    final sheet = run.sheet;
    sites = sheet.cells
        .where(
          (p) =>
              run.fittedToolAt(p) != null ||
              sheet.junctions.containsKey(p) &&
                  run.junctionSetting(p) != sheet.junctions[p],
        )
        .length;
    String sourceLabel() =>
        sheet.dispatches.isEmpty ? 'source' : 'S${run.sourceIndex + 1}';
    final origins = <MazePulse, List<_Origin>>{
      run.pulses.single: [_emit(run.position, sourceLabel())],
    };
    while (run.ending == null && run.beat < 2500 && run.pulses.length <= 256) {
      final before = run.pulses.toSet();
      final contacts = <(MazePulse, Cell, int, int, FiberReceiver)>[];
      final coils = <(MazePulse, Cell, int)>[];
      final transfers = <(MazePulse, Cell, int, String)>[];
      final arrivals = <(MazePulse, Cell, bool, int, _Lead)>[];
      final devices = <Cell, FiberPart>{};
      final split = <MazePulse, Cell>{};
      final values = <MazePulse, (Cell, String)>{};
      final incoming = <MazePulse, int>{};
      for (final pulse in before) {
        if (pulse.emitting) continue;
        if (pulse.heldInCoil) {
          coils.add((pulse, pulse.position, pulse.heading));
          continue;
        }
        final next = pulse.position + headings[pulse.heading];
        final cell = _launchCell(run, next);
        final originPlate = run.plateAt(pulse.position),
            nextPlate = run.plateAt(next);
        if (originPlate != nextPlate) {
          for (final plate in [originPlate, nextPlate]) {
            if (plate < 0) continue;
            final frame = sheet.plates[plate];
            if (!frame.rotates && frame.railOffset == null) continue;
            final entering = plate == nextPlate;
            final contact = entering ? next : pulse.position;
            transfers.add((
              pulse,
              next,
              plate,
              '${entering ? "enter" : "leave"} ${cellLabel(run.launchCellAt(contact, plate))} bearing ${run.rotations[plate] % 4}, ${run.shiftedPlates.contains(plate) ? "far" : "home"}',
            ));
          }
        }
        final device = run.readerAt(next);
        final part = device?.part;
        if (part == FiberPart.delayCoil) coils.add((pulse, next, pulse.heading));
        if (device != null && device.reads(pulse.heading)) {
          contacts.add((pulse, next, pulse.heading, pulse.digit, device));
        }
        if (part != null) devices[next] = part;
        if (part == FiberPart.copy &&
            device!.heading % 2 != pulse.heading % 2) {
          split[pulse] = next;
        }
        if ((part == FiberPart.read || part == FiberPart.invert) &&
            device!.reads(pulse.heading)) {
          values[pulse] = (next, part!.label);
        }
        final terminal =
            part == FiberPart.receiver ||
            part == FiberPart.zeroReceiver ||
            part == FiberPart.archive ||
            part == FiberPart.output ||
            part == FiberPart.hexDisplay;
        final station = sheet.radioMounts[next];
        final laser = sheet.materialMounts[next]?.tool == BuildTool.laser;
        final accepts = terminal && device!.reads(pulse.heading);
        final moved = _movedContact(run, next);
        final previous = origins[pulse] ?? [];
        final tool = run.fittedToolAt(cell);
        final fiberChoice =
            configuredJunctions.contains(cell) ||
            tool != null &&
                part == null &&
                station == null &&
                !commonFiber.contains(cell);
        // A chosen fiber is verified by traversal. Devices and transmitters
        // must also have acted on this beat.
        final deviceContact = part == FiberPart.copy
            ? split[pulse] == next
            : device?.reads(pulse.heading) == true;
        if (!moved &&
            (station?.transmits == true || laser || deviceContact || fiberChoice)) {
          for (final o in previous) {
            arrivals.add((
              pulse,
              cell,
              !fiberChoice,
              pulse.digit,
              (
                from: o.at,
                to: next,
                emitter: o.part,
                steps: o.steps + 1,
                endpoint: laser ? 'LAS' :
                    station?.mark ?? part?.label ?? tool?.label ?? 'junction',
                fitted: o.fitted,
                bends: o.bends,
              ),
            ));
          }
        }
        final passive =
            part == null ||
            part == FiberPart.turn ||
            part == FiberPart.invert ||
            part == FiberPart.token ||
            terminal && !device!.reads(pulse.heading);
        if (station != null || laser ||
            accepts ||
            moved ||
            configuredJunctions.contains(cell) ||
            tool != null && !commonFiber.contains(cell) ||
            !passive) {
          origins.remove(pulse);
        } else if (previous.isNotEmpty) {
          incoming[pulse] = pulse.heading;
          origins[pulse] = [
            for (final o in previous)
              (
                at: o.at,
                part: o.part,
                steps: o.steps + 1,
                fitted: o.fitted || tool != null,
                bends: o.bends,
              ),
          ];
        }
      }
      final clockFaults = checkClockCarry(run);
      // Inspect actual arrivals. A dispatch can replace the previous pulse
      // before it takes another step, even when it faces the next source.
      if (requireDelivery) {
        for (final pulse in run.pulses) {
          // Both the incoming heading and the clip ride any turn this beat.
          final device = run.readerAt(pulse.position);
          if (pulse.incoming != null &&
              device != null &&
              device.part.clipTool?.directionalClip == true &&
              pulse.incoming != device.heading) {
            throw StateError(
              '${sheet.number} enters ${device.part.label} at '
              '${cellLabel(device.at)} against its arrow on beat ${run.beat}',
            );
          }
          if (pulse.incoming != null && sheet.sourceCells.contains(pulse.position)) {
            throw StateError(
              '${sheet.title} routes a bit back into the source at '
              '${cellLabel(pulse.position)} on beat ${run.beat}',
            );
          }
        }
      }
      if (clockFaults.isNotEmpty) {
        throw StateError('${sheet.title}: ${clockFaults.join(" ")}');
      }
      if (firstTransmission == null) {
        final waves = run.outgoingRadio.toList();
        final launches = [
          for (final p in run.pulses.where((p) => p.emitting))
            'LAS ${cellLabel(p.position)}=${p.digit}',
          for (final w in waves)
            'TX ${cellLabel(w.from)}=${w.digit}'
                '${waves.length > 1 ? '→${w.receivers.map(cellLabel).join(",")}' : ''}',
        ]..sort();
        if (launches.isNotEmpty) {
          final other = run.pulses.where((p) => !p.emitting).map(
            (p) => '${cellLabel(p.position)}/${p.heading}/${p.digit}/${p.tokens}',
          ).toList()..sort();
          firstTransmission = [
            ...launches, ...other, 'M${run.registerBit}',
            'B0:${run.dockReceipt?.token}', 'turns:${run.rotations.join(",")}',
            'rail:${run.shiftedPlates.join(",")}',
            if (sheet.has(FiberPart.shutter)) 'parity:${run.beat % 2}',
          ].join(' ');
        }
      }
      for (final (pulse, from, heading) in coils) {
        if (run.readerAt(pulse.position)?.part != FiberPart.delayCoil ||
            (pulse.position == from && pulse.heading == heading)) {
          continue;
        }
        final direction = const ['east', 'south', 'west', 'north'][pulse.heading];
        record('Carried bit', '${pulse.digit} at ${cellLabel(from)} '
            'to ${cellLabel(pulse.position)} facing $direction');
      }
      for (final (pulse, at, plate, transfer) in transfers) {
        if (pulse.position == at && !run.justLaunched) {
          record('Plate ${plate + 1}', transfer);
        }
      }
      for (final (pulse, at, heading, digit, device) in contacts) {
        if (pulse.position != at || run.justLaunched) continue;
        final part = device.part;
        switch (part) {
          case FiberPart.output:
          case FiberPart.archive:
          case FiberPart.receiver:
          case FiberPart.zeroReceiver:
            record(
              '${part.label} ${cellLabel(at)}',
              '$digit from ${const ['west', 'north', 'east', 'south'][heading]}',
            );
          case FiberPart.hexDisplay:
            record(
              [
                part.label,
                ?sheet.displayMark(device.at),
                device.hexWeight(heading),
              ].join(' '),
              pulse.tokens == 0 ? '$digit' : '$digit with token',
            );
          case FiberPart.token:
            if (run.activatedFittings.contains(device.at)) {
              record('T1 ${cellLabel(device.at)}', 'collected');
            }
          case FiberPart.dock:
            if (run.dockReceipt?.beat == run.beat &&
                device.accepts(heading, digit)) {
              record(
                'B0 ${cellLabel(device.at)}',
                run.dockReceipt!.token ? 'with token' : 'without token',
              );
            }
          case FiberPart.coincidence:
            record(
              'SYNC ${heading == device.heading ? "rear" : "side"}',
              '$digit with ${pulse.tokens} tokens, inputs ${run.gateReading(device.at)}',
            );
          case FiberPart.and:
          case FiberPart.or:
          case FiberPart.xor:
            record(
              '${part.label} ${heading == device.heading ? "rear" : "side"}',
              digit,
            );
          case FiberPart.invert:
            final fixed = sheet.fixedReaders[device.at]?.part == part;
            record(
              fixed ? 'Printed NOT ${cellLabel(device.at)}' : 'Fitted NOT',
              '$digit→${pulse.digit}',
            );
          case FiberPart.tripSwitch:
            final fixed = sheet.fixedReaders[device.at]?.part == part;
            record(
              fixed ? 'Printed switch' : 'Fitted switch',
              run.switchTargetAt(at),
            );
          case FiberPart.shutter:
            record('Shutter ${cellLabel(at)}', '$digit on ${run.beat.isOdd ? "odd" : "even"}');
          case FiberPart.delayCoil:
            record('Coil ${cellLabel(at)}', '$digit with ${pulse.tokens} tokens');
          case FiberPart.write:
            record('Write', digit);
          case FiberPart.read:
            record('Read', pulse.digit);
          default:
            break;
        }
      }
      for (final flight in run.beamFlights) {
        final detector = flight.trace.detector;
        if (detector != null) {
          record('DET ${cellLabel(detector)}', flight.pulse.digit);
          origins[flight.pulse] = [_emit(detector, 'DET')];
        }
      }
      for (final clock in run.clockReads) {
        record('CLK ${clock.target}', clock.turn);
      }
      for (final plate in run.trippedPlates) {
        record('Slide $plate', run.shiftedPlates.contains(plate));
      }
      for (final hop in run.radioHops) {
        if (!run.radioCollisions.contains(hop.to)) {
          record(
            'RX ${cellLabel(hop.to)}',
            '${hop.digit} from ${cellLabel(hop.from)}',
          );
        }
      }
      for (final (pulse, cell, needsActivation, digit, lead) in arrivals) {
        if (pulse.position == lead.to &&
            !run.justLaunched &&
            (!needsActivation || run.activatedFittings.contains(cell))) {
          leadDigits.putIfAbsent(lead, () => []).add(digit);
        }
      }
      for (final wave in run.outgoingRadio) {
        listeners[wave.from] = wave.receivers.toSet();
      }
      final recovered = run.radioHops
          .where((hop) => !run.radioCollisions.contains(hop.to))
          .map((h) => h.to)
          .toSet();
      for (final p in run.pulses) {
        final at = p.position;
        if (run.justLaunched) {
          origins[p] = [_emit(at, sourceLabel())];
        } else if (!before.contains(p)) {
          if (recovered.contains(at) && p.incoming == null) {
            origins[p] = [_emit(at, sheet.radioMounts[at]!.mark)];
          } else if (devices[at] == FiberPart.copy && p.incoming != null) {
            origins[p] = [_emit(at, 'Copy branch')];
          } else if (devices[at]?.clipTool?.gate == true) {
            origins[p] = [_emit(at, devices[at]!.label)];
          }
        } else if (split[p] == at) {
          origins[p] = [_emit(at, 'Copy through')];
        } else {
          if (incoming.containsKey(p) && incoming[p] != p.heading) {
            origins[p] = [
              for (final o in origins[p]!)
                (
                  at: o.at,
                  part: o.part,
                  steps: o.steps,
                  fitted: o.fitted,
                  bends: o.bends + 1,
                ),
            ];
          }
          if (values[p] case (final cell, final label) when cell == at) {
            origins[p] = [
              ...?origins[p]?.where((o) => !_valueEmitter(o.part)),
              _emit(at, label),
            ];
          }
        }
      }
      origins.removeWhere((p, _) => !run.pulses.contains(p));
    }
    if (requireDelivery && run.ending?.won != true) {
      throw StateError(
        'Reference did not deliver on ${sheet.title} at beat ${run.beat}',
      );
    }
  }
}

// Walk the printed fiber, including stretches between two bends or devices.
// Keep plate-local runs separate even when the opening bearings happen to line up.
Iterable<List<Cell>> _longPlacementRuns(JunctionMaze opening) sync* {
  final sheet = opening.sheet;
  final stops = {
    sheet.source,
    ...sheet.dispatches.expand((d) => [d.source, d.sink]),
    ...sheet.fixedReaders.keys,
    ...sheet.radioMounts.keys,
    ...sheet.materialMounts.keys,
    ...sheet.junctions.keys,
    ...sheet.routingSites,
    ...sheet.crossingMounts,
  };
  for (final heading in [0, 1]) {
    final step = headings[heading];
    bool plain(Cell cell) {
      if (stops.contains(cell) || sheet.socketAt(cell) != null) return false;
      final lane = opening.lanesAt(cell)?.singleOrNull;
      return lane != null &&
          ((lane.a == heading && lane.b == heading + 2) ||
              (lane.b == heading && lane.a == heading + 2));
    }

    for (final start in sheet.cells) {
      if (!plain(start)) continue;
      final owner = sheet.plateIndex(start);
      final previous = start - step;
      if (sheet.plateIndex(previous) == owner && plain(previous)) continue;
      final cells = <Cell>[];
      for (var p = start; sheet.plateIndex(p) == owner && plain(p); p += step) {
        cells.add(p);
      }
      if (cells.length > 4) yield cells;
    }
  }
}

// Compare the readings of the moved fitting by identity. Its address can
// change while the rest of the signal follows exactly the same itinerary.
Map<String, List<String>> _placementSignals(_Replay replay, Cell clip) {
  final at = cellLabel(clip);
  String label(String key) =>
      key == 'Coil $at' || key == 'Shutter $at' ? 'Moved clip' : key;
  return {for (final entry in replay.signals.entries) label(entry.key): entry.value};
}

List<Cell> _matchingPlacements(
  _Replay reference,
  Cell from,
  List<Cell> cells,
  Set<Cell> configuredJunctions,
  Set<Cell> commonFiber,
) {
  final build = reference.run.build;
  final signals = _placementSignals(reference, from);
  final same = <Cell>[];
  for (final to in cells) {
    if (to == from) {
      same.add(to);
      continue;
    }
    final trial = JunctionMaze.fromBuild(build);
    final tool = trial.fittedToolAt(from)!;
    if (trial.fittedToolAt(to) != null ||
        !trial.canFit(to, tool, movingFrom: from)) {
      continue;
    }
    trial.dropFitting(from, to);
    if (trial.fittedToolAt(to) != tool) continue;
    final replay = _Replay(trial, configuredJunctions, commonFiber,
        requireDelivery: false);
    if (trial.ending != reference.run.ending ||
        trial.beat != reference.run.beat ||
        trial.solutionStars != reference.run.solutionStars) {
      continue;
    }
    final moved = _placementSignals(replay, to);
    if (signals.length == moved.length &&
        signals.entries.every((e) => listEquals(e.value, moved[e.key]))) {
      same.add(to);
    }
  }
  return same;
}

class SourceRouteAudit {
  final placementRuns = <String>[];
  final findings = <String, String>{};
  final emitterLeads = <String>{};
  final straightLeads = <String>{};
  final straightLeadReadings = <String, String>{};
  late final SmallBuildSearch search;
  late final List<int> referenceBeats;
  final signalChoices = <String>[];

  SourceRouteAudit(
    MazeSheet sheet,
    Iterable<JunctionMaze> builds, {
    int siteLimit = 2,
    int beatLimit = 640,
    int pulseLimit = 256,
  }) {
    final opening = JunctionMaze(sheet: sheet);
    for (final fitting in sheet.fixtures.where((f) => f.part == FiberPart.invert)) {
      final inlet = (fitting.heading + 2) % 4;
      final lanes = opening.lanesAt(fitting.at) ?? const <FiberLane>[];
      if (!lanes.any((lane) => lane.a == inlet || lane.b == inlet)) {
        final seat = cellLabel(fitting.at);
        findings['unsupported-not/$seat'] =
            'Printed NOT at $seat has no printed fiber at its reading inlet.';
      }
    }
    final launches = builds.toList();
    final configuredJunctions = {
      for (final run in launches)
        for (final setting in run.build.junctionSettings.entries)
          if (setting.value != sheet.junctions[setting.key]) setting.key,
    };
    final commonFiber = <Cell>{};
    if (launches.isNotEmpty) {
      final first = launches.first;
      for (final cell in sheet.cells) {
        final tool = first.fittedToolAt(cell);
        if (tool != BuildTool.straight &&
            tool != BuildTool.elbow &&
            tool != BuildTool.junction) {
          continue;
        }
        if (launches.every(
          (r) =>
              r.fittedToolAt(cell) == tool &&
              listEquals(r.lanesAt(cell), first.lanesAt(cell)),
        )) {
          commonFiber.add(cell);
        }
      }
    }
    final references = [
      for (final run in launches)
        _Replay(run, configuredJunctions, commonFiber),
    ];
    for (final goal in [sheet.routeGoal, ?sheet.bonusGoal]) {
      if (goal.passage case (final at, final heading)) {
        final station = sheet.fixedReaders[at];
        if (station?.part != FiberPart.token || !station!.reads(heading)) continue;
        findings['unconfirmed-token-passage'] =
            '${goal.title} scores a passage at T1 separately from its pickup. '
            'Choose a visible fiber passage or let Token Run credit the pickup.';
      }
    }
    for (final cells in _longPlacementRuns(opening)) {
      final ends = '${cellLabel(cells.first)}–${cellLabel(cells.last)}';
      placementRuns.add('$ends: ${cells.length} plain positions');
      for (final (i, reference) in references.indexed) {
        for (final clip in reference.run.build.readers.entries) {
          final same = _matchingPlacements(
            reference, clip.key, cells, configuredJunctions, commonFiber,
          );
          if (same.length <= 4) continue;
          findings.putIfAbsent('interchangeable-run/$ends', () =>
              'Build ${i + 1} delivers in ${reference.run.beat} beats with the same '
              'signal and awards at ${same.length} ${clip.value.part.label} '
              'positions: ${same.map(cellLabel).join(", ")}.');
        }
      }
    }
    if (sheet.materialMounts.isNotEmpty && references.length >= 2) {
      final signatures = references.map((r) => r.firstTransmission).toSet();
      if (signatures.length == 1) {
        findings['compulsory-launch'] = 'All winning references reach the same '
            'first transmission in the same signal state: ${signatures.single}';
      }
    }
    if (references.isEmpty) {
      throw StateError('Missing reference for ${sheet.title}');
    }
    referenceBeats = [for (final ref in references) ref.run.beat];
    final first = references.first.signals;
    for (final (index, alternative) in references.skip(1).indexed) {
      for (final key in {...first.keys, ...alternative.signals.keys}) {
        final a = first[key] ?? [], b = alternative.signals[key] ?? [];
        if (!listEquals(a, b)) {
          signalChoices.add(
            'builds 1 and ${index + 2}: $key ${a.join(",")} / ${b.join(",")}',
          );
        }
      }
    }
    // A token detour should change where a stationary NOT lesson reads its bit.
    // Reuse the first build's clips with the other build's junction settings.
    if (sheet.stock.keys.singleOrNull == BuildTool.invert &&
        sheet.has(FiberPart.dock) &&
        sheet.plates.every((p) => !p.rotates && p.railOffset == null)) {
      for (final alternative in references.skip(1)) {
        final original = references.first.run;
        final target = alternative.run;
        if (original.dockReceipt?.token == target.dockReceipt?.token ||
            original.position != target.position ||
            original.heading != target.heading) {
          continue;
        }
        final trial = JunctionMaze.fromBuild(original.build);
        trial.build.junctionSettings
          ..clear()
          ..addAll(target.build.junctionSettings);
        final replay = _Replay(
          trial,
          configuredJunctions,
          commonFiber,
          requireDelivery: false,
        );
        if (trial.ending == target.ending &&
            trial.solutionStars == target.solutionStars &&
            replay.signals.length == alternative.signals.length &&
            alternative.signals.entries.every(
              (e) => listEquals(e.value, replay.signals[e.key]),
            )) {
          findings['reused-not-clips'] =
              'Both routes can use NOT at '
              '${trial.build.readers.keys.map(cellLabel).join(" and ")}. '
              'Changing just the junctions earns the other route’s awards '
              'and reaches the same receiver inlet.';
        }
      }
    }
    search = SmallBuildSearch(
      sheet,
      beatLimit: max(beatLimit, referenceBeats.reduce(max)),
      siteLimit: siteLimit,
      pulseLimit: pulseLimit,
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
    for (final lead in references.expand((r) => r.leadDigits.keys).toSet()) {
      final from = cellLabel(lead.from), to = cellLabel(lead.to);
      final description =
          '${lead.emitter} $from → ${lead.endpoint} $to | ${lead.steps} steps | ${lead.bends} bends | ${lead.fitted ? "same fitted fiber on all references" : "printed fiber"}';
      emitterLeads.add(description);
      if (lead.steps >= 3 && lead.bends == 0) {
        straightLeads.add(description);
        final readings = [
          for (final r in references) r.leadDigits[lead]?.join() ?? 'unused',
        ];
        straightLeadReadings[description] = readings.join(' / ');
      }
      final fromSource =
          lead.emitter == 'source' ||
          RegExp(r'^S[0-9]+$').hasMatch(lead.emitter);
      final tx = sheet.radioMounts[lead.to];
      final laser = sheet.materialMounts[lead.to]?.tool == BuildTool.laser;
      final launchOrigin = fromSource || lead.emitter.startsWith('RX ') || lead.emitter == 'DET';
      if (sheet.materialMounts.isNotEmpty && launchOrigin &&
          lead.bends == 0 && lead.steps >= 3 &&
          references.every((r) => r.leadDigits.containsKey(lead)) &&
          references.map((r) => r.leadDigits[lead]!.join(',')).toSet().length == 1) {
        findings['fixed-approach/$from/$to'] = description;
      }
      if (sheet.materialMounts.isNotEmpty && lead.bends == 0 &&
          launchOrigin &&
          (laser || tx?.transmits == true)) {
        findings['direct-transmission/$from/$to'] = description;
      }
      final terminal = const {
        'A1', 'OUT', 'Display', 'R0', 'R1',
      }.contains(lead.endpoint);
      if (lead.fitted ||
          !(fromSource && (tx != null || terminal) ||
              lead.emitter.startsWith('RX ') && tx != null)) {
        continue;
      }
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
      final origin = lead.emitter;
      findings['fixed-lead/$from/$to/${lead.steps}'] =
          '$origin $from → ${lead.endpoint} $to, ${lead.steps} fixed fiber steps';
    }
  }
}
