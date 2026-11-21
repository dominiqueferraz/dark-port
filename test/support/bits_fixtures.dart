import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'light_fixtures.dart';

TutorialProgress readyForBits() => lightGroup
    .where(
      (level) =>
          level.parent == null &&
          level != lightLongWayRound &&
          level.role != EndlessRole.capstone,
    )
    .fold(TutorialProgress.empty, (progress, level) {
      return progress.recordEndless(lightWinningSave(level));
    });

GameSave bitsWinningSave(EndlessLevel level) {
  final lesson = level.lesson as OpticalLesson;
  final layout = lesson.board.initial;
  return switch (level.number) {
    1 => GameSave(
      lesson,
      opticalData: const OpticalData(source: OpticalBit.zero),
    ),
    2 => GameSave(lesson, layout: [layout.single.at(const FloorPoint(7, 6))]),
    3 => GameSave(
      lesson,
      layout: [
        for (final optic in layout) optic.at(optic.position, inTray: true),
      ],
      opticalData: const OpticalData(memory: {0: OpticalBit.zero}, sent: true),
    ),
    4 => GameSave(
      lesson,
      layout: [
        layout[0].at(const FloorPoint(3, 2)),
        layout[1].at(const FloorPoint(3, 5)),
      ],
    ),
    5 => GameSave(lesson, layout: [layout.single.rotate()]),
    6 => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(6.5, 4.5))],
    ),
    7 => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(5, 3)).rotate()],
    ),
    8 => GameSave(
      lesson,
      layout: [
        ...layout.take(2),
        layout[2].at(const FloorPoint(3, 5)),
        layout[3],
        layout.last.at(const FloorPoint(6, 4)),
      ],
    ),
    9 => GameSave(
      lesson,
      layout: [
        ...layout.take(3),
        layout[3].at(const FloorPoint(4, 6)),
        layout[4].at(const FloorPoint(7, 4)),
        layout.last.at(const FloorPoint(4, 3)).rotate(),
      ],
    ),
    10 => GameSave(
      lesson,
      layout: [
        layout[0],
        layout[1].at(const FloorPoint(3, 4)),
        layout[2].at(const FloorPoint(3, 6)),
        layout[3].at(const FloorPoint(7, 5)),
        layout[4].at(const FloorPoint(7, 2)),
        layout[5].at(const FloorPoint(5, 2)),
      ],
    ),
    11 => GameSave(lesson, layout: [layout.single.at(const FloorPoint(7, 4))]),
    12 => GameSave(
      lesson,
      layout: [for (final mirror in layout) mirror.at(mirror.position)],
    ),
    13 => GameSave(lesson, layout: [...layout.take(2), layout.last.rotate()]),
    14 => GameSave(
      lesson,
      layout: [layout.first, layout.last.at(layout.last.position)],
    ),
    15 => GameSave(
      lesson,
      layout: [
        layout[0],
        layout[1].at(layout[1].position),
        layout[2].at(const FloorPoint(6, 5)),
      ],
    ),
    16 => GameSave(
      lesson,
      layout: [
        layout.first.at(const FloorPoint(6, 3)).rotate(),
        layout.last.at(layout.last.position),
      ],
    ),
    17 => GameSave(
      lesson,
      layout: [
        for (final optic in layout.take(3)) optic.at(optic.position),
        layout.last,
      ],
    ),
    18 => GameSave(
      lesson,
      layout: [
        layout.first.at(layout.first.position, inTray: true),
        layout.last.at(layout.last.position),
      ],
    ),
    19 => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    20 => GameSave(
      lesson,
      layout: [layout.first, layout.last.at(const FloorPoint(4, 4)).rotate()],
    ),
    21 => GameSave(
      lesson,
      layout: [
        layout.first.at(const FloorPoint(3, 2)),
        layout.last.at(const FloorPoint(3, 5)),
      ],
    ),
    22 || 24 || 25 || 26 || 27 => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    23 => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(3.5, 2.5))],
    ),
    28 => _orderedSave(level, layout, lesson.board.initialData),
    29 => _orderedSave(level, [
      for (final optic in layout) optic.at(optic.position),
    ], lesson.board.initialData),
    30 => GameSave(
      lesson,
      layout: [
        for (final optic in layout) optic.at(optic.position, inTray: true),
      ],
      opticalData: const OpticalData(
        memory: {0: OpticalBit.zero, 2: OpticalBit.zero},
        sent: true,
      ),
    ),
    31 => _orderedSave(level, [
      layout.first.at(layout.first.position, inTray: true),
      for (final optic in layout.skip(1)) optic.at(optic.position),
    ], const OpticalData(source: OpticalWord(2), memory: {0: OpticalWord(4)})),
    32 || 35 || 37 => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    33 => GameSave(lesson, layout: [layout.first.rotate(), ...layout.skip(1)]),
    34 => GameSave(
      lesson,
      layout: [
        layout.first.rotate(),
        for (final optic in layout.skip(1)) optic.at(optic.position),
      ],
    ),
    36 => GameSave(
      lesson,
      layout: [...layout.take(2), layout.last.at(const FloorPoint(6, 5.5))],
    ),
    _ => throw ArgumentError.value(level.number),
  };
}

GameSave _orderedSave(
  EndlessLevel level,
  List<Optic> layout,
  OpticalData start,
) {
  final lesson = level.lesson as OpticalLesson;
  final board = lesson.board;
  final first = board.send(layout, start);
  final done = board.send(layout, first.switchSelector());
  return GameSave(lesson, layout: layout, opticalData: done);
}
