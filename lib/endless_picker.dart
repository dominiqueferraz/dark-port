import 'package:flutter/material.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'drawing_path.dart';
import 'endless_levels.dart';
import 'localization.dart';
import 'tutorial_progress.dart';

String _groupTitle(BuildContext context, EndlessGroup group) {
  final key = group.titleKey;
  final title = context.t(key);
  return title == key ? group.title : title;
}

class EndlessGroups extends StatelessWidget {
  const EndlessGroups({
    super.key,
    required this.onBack,
    required this.onOpen,
    required this.progress,
  });

  final VoidCallback onBack;
  final ValueChanged<EndlessGroup> onOpen;
  final TutorialProgress progress;

  @override
  Widget build(BuildContext context) => _EndlessRegister(
    title: context.t('ENDLESS'),
    onBack: onBack,
    path: DrawingPath(
      scrollKey: const ValueKey('endless-group-line'),
      main: EndlessGroup.values,
      entries: {
        for (final group in EndlessGroup.values) group: _entry(context, group),
      },
      trailingMessage: context.t('New levels are coming'),
    ),
  );

  DrawingPathEntry _entry(BuildContext context, EndlessGroup group) {
    final unlocked = progress.isEndlessGroupUnlocked(group);
    final stars = group.levels.expand(progress.starsFor).toList();
    return DrawingPathEntry(
      key: ValueKey('endless-group-${group.name}'),
      title: _groupTitle(context, group),
      number: '${group.number}',
      kind: context.t('GROUP'),
      status: context.t(unlocked ? 'Open' : 'Locked'),
      icon: unlocked ? Icons.arrow_forward : Icons.lock_outline,
      onOpen: unlocked ? () => onOpen(group) : null,
      starCount: (
        earned: stars.where((star) => star.earned).length,
        total: stars.length,
      ),
    );
  }
}

class EndlessPicker extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final progress = this.progress ?? TutorialProgress.empty;
    final levels = group.levels;
    return _EndlessRegister(
      title: _groupTitle(context, group).toUpperCase(),
      caption: context.t('GROUP {number}', {'number': group.number}),
      backLabel: context.t('Back to Endless groups'),
      onBack: onBack,
      path: DrawingPath(
        highlightCompleted: true,
        scrollKey: const ValueKey('endless-level-line'),
        main: levels,
        entries: {
          for (final level in levels) level: _entry(context, level, progress),
        },
        focus: focus ?? progress.nextEndlessLevel(group),
      ),
    );
  }

  DrawingPathEntry _entry(
    BuildContext context,
    EndlessLevel level,
    TutorialProgress progress,
  ) {
    final unlocked = progress.isEndlessUnlocked(level);
    final saved = progress.endlessBoards[level.lesson.id];
    final complete = progress.isEndlessComplete(level);
    final (status, icon) = !unlocked
        ? (context.t('Locked'), Icons.lock_outline)
        : complete
        ? (context.t('Replay'), Icons.replay)
        : saved != null
        ? (context.t('Resume'), Icons.play_circle_outline)
        : (context.t('Start'), Icons.play_arrow);
    final number = group.sheetNumber(level);
    return DrawingPathEntry(
      key: ValueKey('endless-$number'),
      title: context.t(level.title),
      number: number,
      kind: context.t('PUZZLE'),
      status: status,
      icon: icon,
      onOpen: unlocked ? () => onOpen(level) : null,
      stars: progress.starsFor(level),
      showApprovalStamp: true,
      current: unlocked && !complete,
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
  });

  final String title;
  final VoidCallback onBack;
  final Widget path;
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
          ),
          const SizedBox(height: 12),
          Expanded(child: path),
        ],
      ),
    ),
  );
}
