import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/radio_group.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/signal_board.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'wire_fixtures.dart';

final radioCoverageLead = lead('feed', 'mast');

GameSave radioWinningSave(EndlessLevel level) {
  final lesson = level.lesson;
  final board = switch (lesson) {
    WiredLesson() => lesson.board,
    OpticalLesson() => lesson.wiredBoard!,
    _ => throw ArgumentError.value(level, 'level', 'Expected a Radio circuit'),
  };
  final positions = {...board.initialPositions};
  final links = [...board.initialLinks];
  final flipped = {...board.initialFlipped};
  final leadTypes = <SignalLink, LeadType>{};
  final losses = <String, int>{};
  OpticalData? opticalData;
  switch (level.number) {
    case 1:
      positions['mast'] = const SignalPoint(3.5, 2.5);
      links.add(radioCoverageLead);
    case 2 || 3 || 4:
      positions['mast'] = const SignalPoint(4.5, 2.5);
      links.add(radioCoverageLead);
    case 5:
      links
        ..clear()
        ..add(lead('feed12', 'mast'));
    case 6:
      links.add(lead('splitter', 'mastEast', output: 1));
    case 7:
      positions['mastEast'] = const SignalPoint(6.5, 3.5);
      links.add(lead('feedEast', 'mastEast'));
    case 8:
      links
        ..add(lead('feed12', 'mastA'))
        ..add(lead('feed9', 'mastB'));
    case 9:
      positions['mast'] = const SignalPoint(2.5, 3.5);
      links.add(radioCoverageLead);
    case 10:
      final trunk = lead('splitter', 'mastEast');
      links.add(trunk);
      leadTypes[trunk] = LeadType.trunk;
    case 11:
      flipped.remove('mirror');
    case 12:
      links
        ..add(lead('feed', 'relay'))
        ..add(lead('relay', 'pad'));
      losses['pad'] = 10;
    case 13:
      positions['mast'] = const SignalPoint(3.5, 4.5);
      links.add(radioCoverageLead);
    case 14:
      positions['mast'] = const SignalPoint(2.5, 1.5);
      links.add(radioCoverageLead);
    case 15:
      losses['pad'] = 20;
    case 16:
      links.addAll([
        lead('feed', 'splitter'),
        lead('splitter', 'mastWest', output: 1),
        lead('splitter', 'mastEast'),
      ]);
    case 17:
      opticalData = const OpticalData(source: OpticalBit.zero);
      links.add(lead('feed6', 'mastEast'));
    case 18:
      flipped.remove('mirror');
    case 19:
      links
        ..clear()
        ..add((from: 'standby', to: 'alarm', input: 1, output: 0))
        ..add(lead('pilot', 'mast'));
    case 20:
      links.addAll([
        lead('splitter', 'mastMiddle'),
        lead('feed9', 'relay'),
        lead('relay', 'mastEast'),
      ]);
    default:
      throw ArgumentError.value(level, 'level', 'No Radio reference solve');
  }
  return GameSave(
    lesson,
    links: links,
    positions: positions,
    flipped: flipped,
    leadTypes: leadTypes,
    losses: losses,
    opticalData: opticalData,
  );
}

GameSave coverageGolfOneMastSolve() {
  final lesson = radioCoverageGolf.lesson;
  final start = GameSave.starting(lesson).signal!;
  return GameSave.fromSignal(
    lesson,
    start.copyWith(
      positions: {...start.positions, 'mastWest': const SignalPoint(5.5, .5)},
      stowed: {'mastEast'},
      links: [lead('feed', 'pad'), lead('pad', 'mastWest')],
      losses: {'pad': 20},
    ),
  );
}

GameSave relayMastTrunkSolve() {
  final lesson = radioRelayMast.lesson;
  final start = GameSave.starting(lesson).signal!;
  final trunk = lead('feed', 'pad');
  return GameSave.fromSignal(
    lesson,
    start.copyWith(
      links: [...start.links, trunk],
      leadTypes: {trunk: LeadType.trunk},
      losses: {'pad': 10},
    ),
  );
}

TutorialProgress readyForRadio() => EndlessGroup.wire.levels.fold(
  readyForWire(),
  (progress, level) => progress.recordEndless(wireWinningSave(level)),
);
