import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/groups/light_group.dart';
import 'package:dark_port/optical_bay.dart';
import 'package:dark_port/optical_data.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';

import 'light_fixtures.dart';

TutorialProgress readyForBits() => lightGroup.fold(
  TutorialProgress.empty,
  (progress, level) => progress.recordEndless(lightWinningSave(level)),
);

GameSave bitsWinningSave(EndlessLevel level) {
  final lesson = level.lesson as OpticalLesson;
  final layout = lesson.board.initial;
  return switch (level.lesson.id) {
    'bits.one-bit' => GameSave(
      lesson,
      opticalData: const OpticalData(source: OpticalBit.zero),
    ),
    'bits.lit-blank' => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(7, 6))],
    ),
    'bits.send-again-powered' => GameSave(
      lesson,
      layout: [
        for (final optic in layout) optic.at(optic.position, inTray: true),
      ],
      opticalData: const OpticalData(memory: {0: OpticalBit.zero}, sent: true),
    ),
    'bits.copy-light' => GameSave(
      lesson,
      layout: [
        layout[0].at(const FloorPoint(3, 2)),
        layout[1].at(const FloorPoint(3, 5)),
      ],
    ),
    'bits.same-bit-twice' => GameSave(lesson, layout: [layout.single.rotate()]),
    'bits.conflicting-light' => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(6.5, 4.5))],
    ),
    'bits.shared-supply' => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(5, 3)).rotate()],
    ),
    'bits.only-one' => GameSave(
      lesson,
      layout: [
        ...layout.take(2),
        layout[2].at(const FloorPoint(3, 5)),
        layout[3],
        layout.last.at(const FloorPoint(6, 4)),
      ],
    ),
    'bits.two-for-one' => GameSave(
      lesson,
      layout: [
        ...layout.take(3),
        layout[3].at(const FloorPoint(4, 6)),
        layout[4].at(const FloorPoint(7, 4)),
        layout.last.at(const FloorPoint(4, 3)).rotate(),
      ],
    ),
    'bits.alternating' => GameSave(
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
    'bits.branch-out' => GameSave(
      lesson,
      layout: [layout.first, layout.last.rotate()],
    ),
    'bits.wrong-lane' => GameSave(
      lesson,
      layout: [for (final mirror in layout) mirror.at(mirror.position)],
    ),
    'bits.audit-pair-lanes' => GameSave(
      lesson,
      layout: [...layout.take(2), layout.last.rotate()],
    ),
    'bits.inverter' => GameSave(
      lesson,
      layout: [layout.first, layout.last.at(layout.last.position)],
    ),
    'bits.before-or-after' => GameSave(
      lesson,
      layout: [
        layout[0],
        layout[1].at(layout[1].position),
        layout[2].at(const FloorPoint(6, 5)),
      ],
    ),
    'bits.quiet-input' => GameSave(
      lesson,
      layout: [
        layout.first.at(const FloorPoint(6, 3)).rotate(),
        layout.last.at(layout.last.position),
      ],
    ),
    'bits.audit-register-bit' => GameSave(
      lesson,
      layout: [
        for (final optic in layout.take(3)) optic.at(optic.position),
        layout.last,
      ],
    ),
    'bits.powered-copy' => GameSave(
      lesson,
      layout: [
        layout.first.at(layout.first.position, inTray: true),
        layout.last.at(layout.last.position),
      ],
    ),
    'bits.two-copies-one-reading' => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    'bits.boost-one-branch' => GameSave(
      lesson,
      layout: [layout.first, layout.last.at(const FloorPoint(4, 4)).rotate()],
    ),
    'bits.around-both-sides' => GameSave(
      lesson,
      layout: [
        layout.first.at(const FloorPoint(3, 2)),
        layout.last.at(const FloorPoint(3, 5)),
      ],
    ),
    'bits.both-ones' ||
    'bits.shared-permit' ||
    'bits.exactly-one' ||
    'bits.compare-copies' ||
    'bits.change-detector' => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    'bits.dark-is-missing' => GameSave(
      lesson,
      layout: [layout.single.at(const FloorPoint(3.5, 2.5))],
    ),
    'bits.same-bit-two-stops' => _orderedSave(
      level,
      layout,
      lesson.board.initialData,
    ),
    'bits.send-to-one' => _orderedSave(level, [
      for (final optic in layout) optic.at(optic.position),
    ], lesson.board.initialData),
    'bits.two-saved-copies' => GameSave(
      lesson,
      layout: [
        for (final optic in layout) optic.at(optic.position, inTray: true),
      ],
      opticalData: const OpticalData(
        memory: {0: OpticalBit.zero, 2: OpticalBit.zero},
        sent: true,
      ),
    ),
    'bits.three-desks-bit' => _orderedSave(level, [
      layout.first.at(layout.first.position, inTray: true),
      for (final optic in layout.skip(1)) optic.at(optic.position),
    ], const OpticalData(source: OpticalBit.zero, memory: {0: OpticalBit.one})),
    'bits.compact-copy' ||
    'bits.live-copy' ||
    'bits.either-input' ||
    'bits.live-handoff' => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    'bits.mirror-register' => GameSave(
      lesson,
      layout: [layout.first.rotate(), ...layout.skip(1)],
    ),
    'bits.dark-audit-bit' => GameSave(
      lesson,
      layout: [for (final optic in layout) optic.at(optic.position)],
    ),
    'bits.brownout' => GameSave(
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
