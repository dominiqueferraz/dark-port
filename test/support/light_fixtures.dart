import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/tutorial.dart';

const lightReferenceTurns =
    <String, List<({FloorPoint position, bool turned})>>{
      'light.first-reflection': [
        (position: FloorPoint(1.05, -2.37), turned: false),
      ],
      'light.around-the-baffle': [
        (position: FloorPoint(2, 2), turned: false),
        (position: FloorPoint(9, 2), turned: false),
      ],
      'light.back-door': [
        (position: FloorPoint(9, 2), turned: false),
        (position: FloorPoint(9, 6), turned: true),
      ],
      'light.long-way-round': [
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(3, 5), turned: false),
        (position: FloorPoint(10, 5), turned: false),
      ],
      'light.divided-beam': [
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(9, 2), turned: false),
      ],
      'light.straight-and-turned': [
        (position: FloorPoint(3, 3), turned: false),
      ],
      'light.half-power': [
        (position: FloorPoint(6.5, 2.5), turned: false),
        (position: FloorPoint(3, 4), turned: false),
      ],
      'light.quarter-shares': [
        (position: FloorPoint(3, 3), turned: false),
        (position: FloorPoint(7, 3), turned: false),
      ],
      'light.two-branches-two-bends': [
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(3, 6), turned: false),
        (position: FloorPoint(9, 2), turned: false),
      ],
      'light.crossing-lanes': [(position: FloorPoint(4, 6), turned: false)],
      'light.both-faces': [(position: FloorPoint(6, 4), turned: false)],
      'light.one-mirror-one-splitter': [
        (position: FloorPoint(3, 4), turned: false),
        (position: FloorPoint(8.5, 3.5), turned: false),
      ],
      'light.interlock': [
        (position: FloorPoint(-3.15, .78), turned: false),
        (position: FloorPoint(-1.05, .78), turned: false),
        (position: FloorPoint(3.15, .78), turned: false),
      ],
      'light.hold-the-line': [
        (position: FloorPoint(3, 3), turned: false),
        (position: FloorPoint(3, 5), turned: true),
      ],
      'light.alarm-watch': [
        (position: FloorPoint(9, 5), turned: true),
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(3, 5), turned: true),
      ],
      'light.keep-it-dark': [
        (position: FloorPoint(3, 3), turned: false),
        (position: FloorPoint(9, 3), turned: true),
      ],
      'light.own-shadow': [
        (position: FloorPoint(3, 4), turned: false),
        (position: FloorPoint(8, 4), turned: false),
      ],
      'light.sealed-bay': [
        (position: FloorPoint(9, 5), turned: true),
        (position: FloorPoint(3, 5), turned: true),
        (position: FloorPoint(3, 2), turned: false),
      ],
      'light.four-lamps': [
        (position: FloorPoint(3, 3), turned: false),
        (position: FloorPoint(3, 5), turned: false),
        (position: FloorPoint(9, 3), turned: false),
      ],
      'light.hall-of-mirrors': [
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(3, 5), turned: false),
        (position: FloorPoint(10, 5), turned: false),
        (position: FloorPoint(11, 5), turned: false),
      ],
      'light.return-signal': [
        (position: FloorPoint(6, 4), turned: false),
        (position: FloorPoint(6, 6), turned: false),
      ],
      'light.spare-quarter': [
        (position: FloorPoint(3, 3), turned: false),
        (position: FloorPoint(3, 4), turned: false),
      ],
      'light.dark-handoff': [
        (position: FloorPoint(3, 2), turned: false),
        (position: FloorPoint(3, 5), turned: true),
      ],
    };

GameSave lightWinningSave(EndlessLevel slot) {
  final lesson = slot.lesson! as OpticalLesson;
  final turns = lightReferenceTurns[lesson.id]!;
  return GameSave(
    lesson,
    layout: [
      for (final (index, initial) in lesson.board.initial.indexed)
        (initial.turned == turns[index].turned ? initial : initial.rotate()).at(
          turns[index].position,
        ),
    ],
  );
}

GameSave lightServiceGapSave() {
  final ordinary = lightWinningSave(lightLongWayRound);
  return GameSave(
    ordinary.lesson,
    layout: [
      ordinary.layout[0].rotate(),
      ordinary.layout[1].at(const FloorPoint(3, 1)).rotate(),
      ordinary.layout[2].at(const FloorPoint(10, 1)),
    ],
  );
}

final lightMirrorFixtures = [
  (slot: lightAroundTheBaffle, wins: 6),
  (slot: lightBackDoor, wins: 8),
  (slot: lightLongWayRound, wins: 36),
];
