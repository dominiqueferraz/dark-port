import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'achievements.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'lesson_guide.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'solution_stars.dart';

/// The text and optional drawing number supplied by the active game mode.
class PuzzleBrief {
  const PuzzleBrief({
    required this.title,
    this.sheet,
    this.objective,
    this.goal,
    this.notes = const [],
    this.stars = const [],
    this.achievements = const [],
  });

  final String title;
  final String? sheet;
  final String? objective;
  final String? goal;
  final List<String> notes;
  final List<SolutionStar> stars;
  final List<AchievementStatus> achievements;

  bool get hasHint => goal != null || notes.isNotEmpty || stars.isNotEmpty;

  Rect get awardBounds => Rect.fromLTWH(
    5,
    5,
    (stars.length + achievements.length) * PuzzleConsole._awardCell,
    PuzzleConsole._awardCell,
  );
}

/// The mode owns the destinations for leaving and completing a puzzle.
class PuzzleNavigation {
  const PuzzleNavigation({
    required this.backLabel,
    required this.onBack,
    this.backIcon = Icons.arrow_back,
    this.onStartLesson,
    this.onOpenSettings,
    this.advance,
    this.circuits,
  });

  final String backLabel;
  final VoidCallback onBack;
  final IconData backIcon;
  final VoidCallback? onStartLesson;
  final VoidCallback? onOpenSettings;
  final ({String label, IconData icon, VoidCallback onPressed})? advance;
  final ({
    bool opticalSelected,
    bool wiredSolved,
    bool opticalSolved,
    ValueChanged<bool> selectOptical,
  })?
  circuits;
}

/// Shared layout for a playable board and its readings, controls and status.
class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.brief,
    required this.navigation,
    required this.tools,
    required this.playfield,
    this.gridBounds,
    required this.readings,
    this.adjustments,
    required this.solved,
    this.failureMessage,
    this.inventory,
    this.canLeave = true,
    this.onHelp,
    this.feedback = const [],
  });

  final PuzzleBrief brief;
  final PuzzleNavigation navigation;
  final ConsoleTools tools;
  final Widget playfield;
  final Rect Function(Size size)? gridBounds;
  final Widget readings;
  final Widget? adjustments;
  final Widget? inventory;
  final bool solved;
  final String? failureMessage;
  final bool canLeave;
  final VoidCallback? onHelp;
  final List<Widget> feedback;

  static const _awardSize = 16.0;
  static const _awardInset = 4.0;
  static const _awardCell = _awardSize + 2 * _awardInset;
  static const _blueprintFlex = 7;
  static const _infoFlex = 3;
  // Leave room for the settings toolbar and its ruled dividers.
  static const _minSettingsToolbarWidth = 232.0;

  @override
  Widget build(BuildContext context) {
    final startLesson = navigation.onStartLesson;
    final guide = startLesson == null
        ? null
        : LessonGuide(
            key: const ValueKey('lesson-guide'),
            title: brief.title,
            goal: brief.goal,
            notes: brief.notes,
            onStart: startLesson,
          );
    return DraftingScaffold(
      balanceVerticalInsets: true,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: guide == null ? brief.title : null,
        child: _console(context, guide),
      ),
    );
  }

  double _controlWidth(BuildContext context, double width) {
    final available = width - DraftingSheetFrame.panelGap;
    final reservedWidth = available * _infoFlex / (_blueprintFlex + _infoFlex);
    return SheetLook.changerOf(context) == null
        ? reservedWidth
        : math.max(reservedWidth, _minSettingsToolbarWidth);
  }

  Widget _console(BuildContext context, Widget? guide) {
    return DraftingSheet(
      child: LayoutBuilder(
        builder: (context, constraints) => _withGuide(
          console: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: KeyedSubtree(
                  key: const ValueKey('landscape-viewport'),
                  child: _blueprint(context),
                ),
              ),
              const SizedBox(width: DraftingSheetFrame.panelGap),
              SizedBox(
                width: _controlWidth(context, constraints.maxWidth),
                child: _controls(context),
              ),
            ],
          ),
          guide: guide,
        ),
      ),
    );
  }

  Widget _withGuide({required Widget console, required Widget? guide}) => Stack(
    fit: StackFit.passthrough,
    children: [
      ExcludeSemantics(
        excluding: guide != null,
        child: ExcludeFocus(
          excluding: guide != null,
          child: AbsorbPointer(absorbing: guide != null, child: console),
        ),
      ),
      if (guide != null)
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final available = constraints.maxWidth;
              final width = math.min(396.0, available * .63);
              final gap = DraftingSheetFrame.panelGap;
              final seam =
                  available - _controlWidth(context, available) - gap / 2;
              // Leave more of the narrower info column visible.
              final left = (seam - width * .64).clamp(0.0, available - width);
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  left,
                  12,
                  available - left - width,
                  12,
                ),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // A strip of paper breaks the lines behind the card border.
                      color: context.sheet.paper,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: guide,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );

  Widget _controls(BuildContext context) {
    final scrollTogether = usesLargeText(context);
    const readingsKey = ValueKey('landscape-lesson-readings');
    const detailsKey = ValueKey('landscape-lesson-details');
    final objective = brief.sheet == null ? _objective() : null;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: feedback,
    );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?_circuitSelector(context),
        if (scrollTogether)
          _ReadingsFrame(key: readingsKey, child: readings)
        else
          Flexible(
            flex: 5,
            child: _PanelScroll(
              viewportKey: readingsKey,
              framed: true,
              child: readings,
            ),
          ),
        const SizedBox(height: 6),
        _toolbar(context),
        ?inventory,
        const SizedBox(height: 6),
        if (brief.sheet != null) ...[
          _titleBlock(context),
          if (failureMessage != null ||
              (!scrollTogether && adjustments != null) ||
              feedback.isNotEmpty ||
              (solved && navigation.advance != null))
            const SizedBox(height: 6),
        ],
        if (failureMessage case final message?) ...[
          _FailureNotice(message),
          const SizedBox(height: 6),
        ],
        if (objective != null)
          scrollTogether
              ? objective
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 72),
                  child: SingleChildScrollView(child: objective),
                ),
        if (!scrollTogether) ?adjustments,
        if (feedback.isNotEmpty)
          scrollTogether
              ? details
              : Flexible(
                  flex: 2,
                  child: _PanelScroll(viewportKey: detailsKey, child: details),
                ),
        if (solved && navigation.advance != null) _advanceButton(context),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(top: draftingGridMargins.top),
      child: scrollTogether
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PanelScroll(viewportKey: detailsKey, child: controls),
                ),
                if (adjustments case final outputControls?) ...[
                  const SizedBox(height: 6),
                  outputControls,
                ],
              ],
            )
          : controls,
    );
  }

  Widget? _circuitSelector(BuildContext context) {
    final circuits = navigation.circuits;
    if (circuits == null) return null;
    ButtonSegment<bool> circuit(bool optical, String label, bool complete) =>
        ButtonSegment(
          value: optical,
          label: Semantics(
            label: complete
                ? context.t('{label} complete', {'label': label})
                : label,
            child: Text(label, style: draftingLettering(12)),
          ),
          icon: complete ? const Icon(Icons.check, size: 12) : null,
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: SegmentedButton<bool>(
        segments: [
          circuit(false, context.t('Wired'), circuits.wiredSolved),
          circuit(true, context.t('Optical'), circuits.opticalSolved),
        ],
        selected: {circuits.opticalSelected},
        onSelectionChanged: canLeave
            ? (selected) => circuits.selectOptical(selected.single)
            : null,
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          foregroundColor: context.sheet.ink,
          selectedBackgroundColor: context.sheet.ink,
          selectedForegroundColor: context.sheet.paper,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
      ),
    );
  }

  String? get _objectiveText => brief.objective ?? brief.goal;

  bool get _hintBesideGoal => brief.sheet != null && _objectiveText != null;

  Widget? _objective() {
    final objective = _objectiveText;
    if (objective == null) return null;
    return Padding(
      key: const ValueKey('puzzle-objective'),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
      child: Text(objective, style: draftingLettering(14, spacing: .3)),
    );
  }

  Widget _titleBlock(BuildContext context) => PuzzleTitleBlock(
    brief: brief,
    canHint: canLeave,
    status: switch ((solved, failureMessage != null)) {
      (_, true) => DraftingStatus.failed,
      (true, false) => DraftingStatus.approved,
      _ => DraftingStatus.inProgress,
    },
  );

  Widget _blueprint(BuildContext context) {
    if (brief.stars.isEmpty && brief.achievements.isEmpty) return playfield;
    final sheet = context.sheet;
    return Stack(
      children: [
        playfield,
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final grid =
                  gridBounds?.call(size) ??
                  draftingGridMargins.deflateRect(Offset.zero & size);
              final origin = grid.topLeft + brief.awardBounds.topLeft;
              return Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.only(left: origin.dx, top: origin.dy),
                  child: Material(
                    key: const ValueKey('blueprint-awards'),
                    color: sheet.paper,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: sheet.ink, width: .9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (brief.stars.isNotEmpty) _starButton(context),
                        for (final achievement in brief.achievements)
                          _achievementButton(context, achievement),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _starButton(BuildContext context) => Semantics(
    label: context.t('Solution Stars'),
    value: solutionStarProgress(context, brief.stars),
    hint: context.t('Show star conditions'),
    child: TextButton(
      key: const ValueKey('puzzle-solution-stars'),
      onPressed: canLeave ? () => _showHint(context) : null,
      style: _blueprintButtonStyle(context),
      child: ExcludeSemantics(
        child: SolutionStars(
          stars: brief.stars,
          size: _awardSize,
          spacing: 2 * _awardInset,
        ),
      ),
    ),
  );

  ButtonStyle _blueprintButtonStyle(BuildContext context) =>
      TextButton.styleFrom(
        foregroundColor: context.sheet.ink,
        minimumSize: const Size.square(_awardCell),
        padding: const EdgeInsets.symmetric(horizontal: _awardInset),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(),
      );

  Widget _achievementButton(BuildContext context, AchievementStatus status) =>
      Semantics(
        label: context.t(status.achievement.title),
        value: status.earned ? context.t('Earned') : context.t('Unearned'),
        hint: context.t('Show achievement condition'),
        child: Tooltip(
          message: context.t(status.achievement.title),
          excludeFromSemantics: true,
          child: TextButton(
            key: ValueKey('puzzle-achievement-${status.achievement.name}'),
            onPressed: canLeave
                ? () => _showAchievement(context, status)
                : null,
            style: _blueprintButtonStyle(context),
            child: AchievementIcon(status: status, size: _awardSize),
          ),
        ),
      );

  void _showAchievement(BuildContext context, AchievementStatus status) {
    final sheet = context.sheet;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: sheet.paper,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: sheet.ink, width: 1.6),
        ),
        scrollable: true,
        icon: AchievementIcon(status: status, size: 28),
        title: Text(
          context.t(status.achievement.title),
          style: draftingLettering(16),
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(
              context.t(status.achievement.condition),
              style: draftingLettering(13),
            ),
            Text(
              status.earned ? context.t('EARNED') : context.t('UNEARNED'),
              style: draftingLettering(
                10,
                color: status.earned ? sheet.stamp : sheet.faint,
                spacing: .7,
              ),
            ),
          ],
        ),
        actions: [
          consoleButton(
            tooltip: context.t('Close achievement'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) => DecoratedBox(
    key: const ValueKey('lesson-toolbar'),
    decoration: BoxDecoration(
      border: Border.all(color: context.sheet.ink, width: .9),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: consoleButton(
              tooltip: navigation.backLabel,
              onPressed: canLeave ? navigation.onBack : null,
              icon: Icon(navigation.backIcon),
            ),
          ),
          const DraftingCellDivider(),
          Expanded(flex: 3, child: tools),
          if (!_hintBesideGoal) ...[
            const DraftingCellDivider(),
            Expanded(child: _hintButton(context)),
          ],
          if (onHelp case final help?) ...[
            const DraftingCellDivider(),
            Expanded(
              child: consoleButton(
                tooltip: context.t('Parts guide'),
                onPressed: help,
                icon: const Icon(Icons.help_outline),
              ),
            ),
          ],
          if (navigation.onOpenSettings case final openSettings?) ...[
            const DraftingCellDivider(),
            Expanded(
              child: consoleButton(
                tooltip: context.t('Settings'),
                onPressed: canLeave ? openSettings : null,
                icon: const Icon(Icons.tune),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _advanceButton(BuildContext context) {
    final action = navigation.advance!;
    return OutlinedButton.icon(
      key: const ValueKey('lesson-advance'),
      onPressed: canLeave ? action.onPressed : null,
      icon: Icon(action.icon, size: 18),
      label: Text(action.label, style: draftingLettering(14, spacing: .3)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        shape: const RoundedRectangleBorder(),
        side: BorderSide(color: context.sheet.ink, width: .9),
      ),
    );
  }

  Widget _hintButton(BuildContext context, {double? iconSize}) => consoleButton(
    tooltip: context.t('Hint'),
    onPressed: brief.hasHint && canLeave ? () => _showHint(context) : null,
    icon: Icon(Icons.lightbulb_outline, size: iconSize),
  );

  void _showHint(BuildContext context) => _showPuzzleHint(context, brief);
}

class PuzzleTitleBlock extends StatelessWidget {
  const PuzzleTitleBlock({
    super.key,
    required this.brief,
    required this.status,
    this.canHint = true,
  });

  final PuzzleBrief brief;
  final DraftingStatus status;
  final bool canHint;

  @override
  Widget build(BuildContext context) {
    final solved = status == DraftingStatus.approved;
    final objective = brief.objective ?? brief.goal;
    return Semantics(
      key: solved ? const ValueKey('lesson-complete') : null,
      liveRegion: solved,
      label: solved ? context.t('Complete') : null,
      child: DraftingTitleBlock(
        title: brief.title,
        sheet: brief.sheet!,
        goal: objective,
        goalAction: objective == null
            ? null
            : SizedBox.square(
                dimension: 36,
                child: consoleButton(
                  tooltip: context.t('Hint'),
                  onPressed: brief.hasHint && canHint
                      ? () => _showPuzzleHint(context, brief)
                      : null,
                  icon: const Icon(Icons.lightbulb_outline, size: 16),
                ),
              ),
        status: status,
      ),
    );
  }
}

void _showPuzzleHint(BuildContext context, PuzzleBrief brief) {
  final sheet = context.sheet;
  final hasStars = brief.stars.isNotEmpty;
  Text heading(String text) => Text(
    text,
    style: draftingLettering(
      12,
      color: sheet.faint,
      spacing: 1.2,
      weight: FontWeight.w600,
    ),
  );
  TextStyle body(double size) =>
      draftingLettering(size, color: sheet.ink, spacing: .3);
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: sheet.paper,
      insetPadding: hasStars
          ? const EdgeInsets.symmetric(horizontal: 40, vertical: 16)
          : null,
      iconPadding: hasStars ? const EdgeInsets.fromLTRB(24, 14, 24, 2) : null,
      contentPadding: hasStars ? const EdgeInsets.fromLTRB(24, 8, 24, 8) : null,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: sheet.ink, width: 1.6),
      ),
      scrollable: true,
      icon: Icon(Icons.lightbulb_outline, color: sheet.ink),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brief.goal case final goal?) ...[
            heading(context.t('GOAL')),
            const SizedBox(height: 6),
            Text(goal, style: body(16)),
            if (brief.notes.isNotEmpty) const SizedBox(height: 16),
          ],
          if (brief.notes.isNotEmpty) ...[
            heading(context.t('HOW IT WORKS')),
            const SizedBox(height: 6),
            for (final note in brief.notes)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('–  ', style: body(15)),
                    Expanded(child: Text(note, style: body(15))),
                  ],
                ),
              ),
          ],
          if (brief.stars.isNotEmpty) ...[
            if (brief.goal != null || brief.notes.isNotEmpty)
              Divider(
                key: const ValueKey('solution-stars-divider'),
                height: 24,
                thickness: 1,
                color: sheet.ink,
              ),
            heading(context.t('SOLUTION STARS')),
            const SizedBox(height: 8),
            for (final star in brief.stars)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SolutionStarIcon(earned: star.earned, size: 18),
                    Expanded(
                      child: Text(context.t(star.condition), style: body(15)),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
      actions: [
        consoleButton(
          tooltip: context.t('Close hint'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}

class _FailureNotice extends StatelessWidget {
  const _FailureNotice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final red = context.sheet.stamp;
    return Semantics(
      key: const ValueKey('puzzle-failure-notice'),
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: red),
          color: red.withValues(alpha: .07),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            spacing: 7,
            children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: red),
              Expanded(
                child: Text(
                  context.t(message),
                  style: draftingLettering(14, color: red, spacing: .2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingsFrame extends StatelessWidget {
  const _ReadingsFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border.all(color: context.sheet.ink, width: 1.2),
    ),
    child: child,
  );
}

class _PanelScroll extends StatefulWidget {
  const _PanelScroll({
    required this.viewportKey,
    required this.child,
    this.framed = false,
  });

  final Key viewportKey;
  final Widget child;
  final bool framed;

  @override
  State<_PanelScroll> createState() => _PanelScrollState();
}

class _PanelScrollState extends State<_PanelScroll> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Scrollbar(
      controller: _scroll,
      thumbVisibility: true,
      thickness: widget.framed ? 3 : null,
      child: SingleChildScrollView(
        key: widget.viewportKey,
        controller: _scroll,
        child: widget.child,
      ),
    );
    return widget.framed ? _ReadingsFrame(child: content) : content;
  }
}
