import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'achievements.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'localization.dart';
import 'puzzle_result.dart';
import 'sheet_style.dart';
import 'solution_stars.dart';

Future<void> showPuzzleAnnouncement(
  BuildContext context, {
  required String scenario,
  PuzzleResult? result,
  String? failureMessage,
  List<SolutionStar> stars = const [],
  List<String> starConditions = const [],
  List<Achievement> achievements = const [],
}) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xb3081118),
    builder: (context) => _PuzzleAnnouncement(
      key: const ValueKey('puzzle-announcement'),
      scenario: scenario,
      result: result,
      failureMessage: failureMessage,
      stars: stars,
      starConditions: starConditions,
      achievements: achievements,
    ),
  );
}

class _PuzzleAnnouncement extends StatelessWidget {
  const _PuzzleAnnouncement({
    super.key,
    required this.scenario,
    required this.result,
    required this.failureMessage,
    required this.stars,
    required this.starConditions,
    required this.achievements,
  });

  final String scenario;
  final PuzzleResult? result;
  final String? failureMessage;
  final List<SolutionStar> stars;
  final List<String> starConditions;
  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final accent = result == PuzzleResult.failed ? sheet.stamp : sheet.approval;
    final tint = Color.alphaBlend(accent.withValues(alpha: .08), sheet.paper);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 500),
      backgroundColor: sheet.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 16,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: accent.withValues(alpha: .65)),
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            // Keep the right edge clear of the fixed close button as details scroll.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16 + consoleButtonSize.width,
              16,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final emblem = _ResultEmblem(result: result, accent: accent);
                final details = _details(context, accent, tint);
                if (constraints.maxWidth < 316) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Center(child: emblem),
                      details,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 18,
                  children: [
                    emblem,
                    Expanded(child: details),
                  ],
                );
              },
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.outlined(
              tooltip: context.t('Dismiss'),
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                fixedSize: consoleButtonSize,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: sheet.ink,
                backgroundColor: tint,
                side: BorderSide(color: accent.withValues(alpha: .65)),
                shape: const RoundedRectangleBorder(),
              ),
              icon: const Icon(Icons.close, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, Color accent, Color tint) {
    final sheet = context.sheet;
    final title = context.t(result?.announcement ?? 'Awards earned');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Semantics(
              header: true,
              container: true,
              namesRoute: defaultTargetPlatform != TargetPlatform.iOS,
              child: Text(
                title,
                style: draftingLettering(
                  28,
                  color: sheet.ink,
                  spacing: .5,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              context.t(scenario),
              style: draftingLettering(16, color: sheet.faint, spacing: .5),
            ),
          ],
        ),
        if (failureMessage case final message?)
          DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              border: Border(left: BorderSide(color: accent, width: 3)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Text(
                context.t(message),
                style: draftingLettering(15, color: sheet.ink, spacing: .25),
              ),
            ),
          ),
        if (stars.isNotEmpty)
          Semantics(
            label: solutionStarProgress(context, stars),
            excludeSemantics: true,
            child: SolutionStars(stars: stars, size: 24, spacing: 4),
          ),
        for (final condition in starConditions)
          _Award(
            title: context.t('Solution Star earned'),
            condition: condition,
          ),
        for (final achievement in achievements)
          _Award(
            icon: AchievementIcon(
              status: (achievement: achievement, earned: true),
              size: 20,
            ),
            title: context.t('Achievement earned · {achievement}', {
              'achievement': context.t(achievement.title),
            }),
            condition: achievement.condition,
          ),
      ],
    );
  }
}

class _ResultEmblem extends StatelessWidget {
  const _ResultEmblem({required this.result, required this.accent});

  final PuzzleResult? result;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final icon = switch (result) {
      PuzzleResult.passed => Icons.check_rounded,
      PuzzleResult.failed => Icons.priority_high_rounded,
      null => Icons.emoji_events_outlined,
    };
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: accent.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(7),
        gradient: RadialGradient(
          center: const Alignment(0, -.32),
          colors: [
            Color.alphaBlend(accent.withValues(alpha: .19), sheet.paper),
            Color.alphaBlend(accent.withValues(alpha: .04), sheet.paper),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              painter: _EmblemTraces(accent),
              child: SizedBox(
                width: double.infinity,
                height: 84,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: .82, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: sheet.paper.withValues(alpha: .35),
                        ),
                      ),
                      child: Icon(icon, size: 34, color: sheet.paper),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (result case final outcome?) PuzzleResultStamp(outcome),
        ],
      ),
    );
  }
}

/// The result lamp is drawn into the same kind of traces and terminals as the
/// puzzle board.
class _EmblemTraces extends CustomPainter {
  const _EmblemTraces(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final line = Paint()
      ..color = accent.withValues(alpha: .53)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, 33, line);
    line.color = accent.withValues(alpha: .28);
    canvas.drawCircle(center, 38, line);
    line.color = accent.withValues(alpha: .60);
    for (final direction in [-1.0, 1.0]) {
      final terminal = center + Offset(53 * direction, -12);
      final bend = terminal + Offset(-12 * direction, 0);
      canvas.drawCircle(terminal, 2.5, line);
      canvas.drawPath(
        Path()
          ..moveTo(terminal.dx - 2.5 * direction, terminal.dy)
          ..lineTo(bend.dx, bend.dy)
          ..lineTo(center.dx + 33 * direction, center.dy),
        line,
      );
      canvas.drawLine(
        center + Offset(0, 39 * direction),
        center + Offset(0, 42 * direction),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_EmblemTraces oldDelegate) => accent != oldDelegate.accent;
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
            Text(
              title,
              style: draftingLettering(
                14,
                color: context.sheet.ink,
                spacing: .25,
                weight: FontWeight.w600,
              ),
            ),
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
