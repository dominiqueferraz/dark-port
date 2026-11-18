import 'package:flutter/material.dart';

import 'achievements.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'solution_stars.dart';

Future<void> showPuzzleAnnouncement(
  BuildContext context, {
  required String title,
  required String scenario,
  String? failureMessage,
  List<SolutionStar> stars = const [],
  List<String> starConditions = const [],
  List<Achievement> achievements = const [],
}) {
  final sheet = context.sheet;
  final showStarProgress = stars.length > 1;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('puzzle-announcement'),
      backgroundColor: sheet.paper,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: sheet.ink, width: 1.6),
      ),
      scrollable: true,
      title: Text(
        context.t(title),
        style: draftingLettering(18, color: sheet.ink),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text(
            context.t(scenario),
            style: draftingLettering(15, color: sheet.ink),
          ),
          if (failureMessage != null)
            Text(
              context.t(failureMessage),
              style: draftingLettering(14, color: sheet.ink),
            ),
          if (showStarProgress)
            Semantics(
              label: solutionStarProgress(context, stars),
              excludeSemantics: true,
              child: SolutionStars(stars: stars, size: 22, spacing: 4),
            ),
          for (final condition in starConditions)
            _Award(
              icon: showStarProgress
                  ? null
                  : const SolutionStarIcon(earned: true, size: 22),
              title: context.t('Solution Star earned'),
              condition: condition,
            ),
          for (final achievement in achievements)
            _Award(
              icon: AchievementIcon(
                status: (achievement: achievement, earned: true),
                size: 22,
              ),
              title: context.t('Achievement earned · {achievement}', {
                'achievement': context.t(achievement.title),
              }),
              condition: achievement.condition,
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('Dismiss')),
        ),
      ],
    ),
  );
}

class _Award extends StatelessWidget {
  const _Award({this.icon, required this.title, required this.condition});

  final Widget? icon;
  final String title;
  final String condition;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      ?icon,
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(title, style: draftingLettering(14, color: context.sheet.ink)),
            Text(
              context.t(condition),
              style: draftingLettering(12, color: context.sheet.ink),
            ),
          ],
        ),
      ),
    ],
  );
}
