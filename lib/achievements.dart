import 'package:flutter/material.dart';

import 'sheet_style.dart';
import 'tutorial_progress.dart';

enum Achievement {
  firstSignal(
    'First Signal',
    'Solve any Endless puzzle.',
    Icons.flag_outlined,
    Icons.flag,
  );

  const Achievement(
    this.title,
    this.condition,
    this.unearnedIcon,
    this.earnedIcon,
  );

  final String title;
  final String condition;
  final IconData unearnedIcon;
  final IconData earnedIcon;
  bool isEarned(TutorialProgress? progress) =>
      progress?.endlessBoards.values.any((board) => board.solved) ?? false;
}

typedef AchievementStatus = ({Achievement achievement, bool earned});

class AchievementIcon extends StatelessWidget {
  const AchievementIcon({super.key, required this.status, this.size = 24});

  final AchievementStatus status;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Icon(
      status.earned
          ? status.achievement.earnedIcon
          : status.achievement.unearnedIcon,
      color: status.earned ? context.sheet.stamp : context.sheet.ink,
      size: size,
    ),
  );
}
