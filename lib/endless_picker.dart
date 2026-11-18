import 'package:flutter/material.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'drawing_path.dart';
import 'endless_levels.dart';
import 'localization.dart';
import 'tutorial_progress.dart';

class EndlessGroups extends StatelessWidget {
  const EndlessGroups({super.key, required this.onBack, required this.onOpen});

  final VoidCallback onBack;
  final ValueChanged<EndlessGroup> onOpen;

  @override
  Widget build(BuildContext context) => _EndlessRegister(
    title: context.t('ENDLESS'),
    onBack: onBack,
    path: DrawingPath(
      scrollKey: const ValueKey('endless-group-line'),
      main: EndlessGroup.values,
      entries: {
        for (final group in EndlessGroup.values)
          group: DrawingPathEntry(
            key: ValueKey('endless-group-${group.number}'),
            title: context.t(group.title),
            number: '${group.number}',
            kind: context.t('GROUP'),
            status: context.t('Open'),
            icon: Icons.arrow_forward,
            onOpen: () => onOpen(group),
          ),
      },
    ),
  );
}

class EndlessPicker extends StatefulWidget {
  const EndlessPicker({
    super.key,
    required this.group,
    required this.onBack,
    required this.onOpen,
    required this.progress,
    this.focus,
  });

  final EndlessGroup group;
  final VoidCallback onBack;
  final ValueChanged<EndlessLevel> onOpen;
  final TutorialProgress? progress;
  final EndlessLevel? focus;

  @override
  State<EndlessPicker> createState() => _EndlessPickerState();
}

class _EndlessPickerState extends State<EndlessPicker> {
  int _workbenchJumps = 0;

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final levels = group.levels;
    final byNumber = {for (final level in levels) level.number: level};
    final progress = widget.progress ?? TutorialProgress.empty;
    final next = progress.nextEndlessLevel(group);
    return _EndlessRegister(
      title: context.t(group.title).toUpperCase(),
      caption: context.t('GROUP {number}', {'number': group.number}),
      backLabel: context.t('Back to Endless groups'),
      onBack: widget.onBack,
      action: group == EndlessGroup.signalRouting
          ? TextButton(
              onPressed: () => setState(() => _workbenchJumps++),
              child: Text(context.t('Workbench sheets')),
            )
          : null,
      path: DrawingPath(
        key: ValueKey(_workbenchJumps),
        highlightCompleted: true,
        scrollKey: const ValueKey('endless-level-line'),
        main: levels.where((level) => level.variantOf == null).toList(),
        branches: {
          for (final level in levels)
            if (level.variantOf case final parent?) level: byNumber[parent]!,
        },
        entries: {for (final level in levels) level: _entry(level, progress)},
        focus: _workbenchJumps == 0
            ? widget.focus ?? next
            : EndlessLevel.diagonalLatch,
      ),
    );
  }

  DrawingPathEntry _entry(EndlessLevel level, TutorialProgress progress) {
    final unlocked = progress.isEndlessUnlocked(level);
    final saved = progress.endlessBoards[level.lesson?.id];
    final result = progress.resultFor(level);
    final complete = progress.isEndlessComplete(level);
    final (status, icon) = !unlocked
        ? (
            level.lesson == null ? context.t('Planned') : context.t('Locked'),
            Icons.lock_outline,
          )
        : complete
        ? (context.t('Replay'), Icons.replay)
        : saved != null
        ? (context.t('Resume'), Icons.play_circle_outline)
        : (context.t('Start'), Icons.play_arrow);
    final parent = level.variantOf;
    final group = widget.group;
    final number = group.sheetNumber(level);
    return DrawingPathEntry(
      key: ValueKey('endless-$number'),
      title: context.t(level.title),
      number: number,
      kind: parent == null ? context.t('PUZZLE') : context.t('VARIANT'),
      status: status,
      icon: icon,
      onOpen: unlocked ? () => widget.onOpen(level) : null,
      branchHint: parent == null
          ? null
          : context.t('Variant of {sheet}', {
              'sheet': '${group.number}.$parent',
            }),
      stars: level.starsFor(result?.stars ?? const {}),
      current: unlocked && !complete && parent == null,
      complete: complete,
    );
  }
}

class _EndlessRegister extends StatelessWidget {
  const _EndlessRegister({
    required this.title,
    required this.onBack,
    required this.path,
    this.caption,
    this.backLabel = 'Return to title',
    this.action,
  });

  final String title;
  final VoidCallback onBack;
  final Widget path;
  final Widget? action;
  final String? caption;
  final String backLabel;

  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: DraftingSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConsoleHeader(
            title: title,
            caption: caption,
            backLabel: backLabel,
            onBack: onBack,
            action: action,
          ),
          const SizedBox(height: 12),
          Expanded(child: path),
        ],
      ),
    ),
  );
}
