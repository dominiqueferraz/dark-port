import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'achievements.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'lesson_guide.dart';
import 'localization.dart';
import 'night_survey.dart';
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
    PuzzleConsole._awardCornerInset,
    PuzzleConsole._awardCornerInset,
    (stars.length + achievements.length) * PuzzleConsole._awardCell,
    PuzzleConsole._awardCell,
  );
}

/// The mode owns the destinations for leaving and completing a puzzle.
class PuzzleNavigation {
  const PuzzleNavigation({
    required this.backLabel,
    required this.onBack,
    this.advance,
    this.passed = false,
    this.onStartLesson,
    this.onOpenSettings,
    this.circuits,
    this.panel,
  });

  final String backLabel;
  final VoidCallback onBack;
  final PuzzleAdvance? advance;
  final bool passed;
  final VoidCallback? onStartLesson;
  final VoidCallback? onOpenSettings;
  final ({bool opticalSelected, ValueChanged<bool> selectOptical})? circuits;
  final ({PuzzlePanelTab selected, ValueChanged<PuzzlePanelTab> select})? panel;
}

enum PuzzlePanelTab { puzzle, parts }

typedef PuzzleAdvance = ({String label, IconData icon, VoidCallback proceed});

Widget puzzleAdvanceButton(
  BuildContext context,
  PuzzleAdvance advance, {
  required bool enabled,
}) => consoleButton(
  key: const ValueKey('lesson-advance'),
  tooltip: context.t(advance.label),
  onPressed: enabled ? advance.proceed : null,
  icon: Icon(advance.icon),
);

/// Shared layout for the board, readings and controls.
class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.brief,
    required this.navigation,
    required this.tools,
    required this.playfield,
    this.gridBounds,
    required this.readings,
    this.failureMessage,
    this.inventory,
    this.fabrication,
    this.canLeave = true,
    this.onHelp,
    this.feedback,
  });

  final PuzzleBrief brief;
  final PuzzleNavigation navigation;
  final ConsoleTools tools;
  final Widget playfield;
  final Rect Function(Size size)? gridBounds;
  final Widget readings;
  final Widget? inventory;
  final Widget? fabrication;
  final String? failureMessage;
  final bool canLeave;
  final VoidCallback? onHelp;
  final Widget? feedback;

  static const _awardSize = 16.0;
  static const _awardInset = 4.0;
  static const _awardCell = _awardSize + 2 * _awardInset;
  static const _awardCornerInset = 12.0;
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
                  child: SurveyPlayfield(child: Builder(builder: _blueprint)),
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
    final sheet = context.sheet;
    final workshop = sheet == SheetStyle.harborWorkshop;
    return Padding(
      padding: EdgeInsets.only(top: draftingGridMargins.top),
      child: _PuzzlePanel(
        selection: navigation.panel,
        canSwitch: canLeave,
        actions: _toolbar(context),
        leadStock: inventory,
        readings: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            DecoratedBox(
              position: workshop
                  ? DecorationPosition.background
                  : DecorationPosition.foreground,
              decoration: BoxDecoration(
                color: workshop ? sheet.paper : null,
                border: Border.all(
                  color: workshop ? sheet.fineRule : sheet.ink,
                  width: 1.2,
                ),
                borderRadius: workshop
                    ? const BorderRadius.all(Radius.circular(5))
                    : null,
                boxShadow: workshop ? _workshopPanelShadow : null,
              ),
              child: readings,
            ),
            ?feedback,
          ],
        ),
        details: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ?_circuitSelector(context),
            ?fabrication,
            if (brief.sheet != null)
              PuzzleTitleBlock(
                brief: brief,
                canHint: canLeave,
                showInstructions: true,
              )
            else
              ?_objective(),
            ?feedback,
          ],
        ),
      ),
    );
  }

  Widget? _circuitSelector(BuildContext context) {
    final circuits = navigation.circuits;
    if (circuits == null) return null;
    ButtonSegment<bool> circuit(bool optical, String label) => ButtonSegment(
      value: optical,
      label: Text(label, style: draftingLettering(12)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: SegmentedButton<bool>(
        segments: [
          circuit(false, context.t('Wired')),
          circuit(true, context.t('Optical')),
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

  Widget _blueprint(BuildContext context) {
    if (failureMessage == null &&
        brief.stars.isEmpty &&
        brief.achievements.isEmpty) {
      return playfield;
    }
    final sheet = context.sheet;
    return Stack(
      children: [
        playfield,
        if (brief.stars.isNotEmpty || brief.achievements.isNotEmpty)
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
        if (failureMessage case final message?)
          Positioned(
            bottom: 8,
            left: 16,
            right: 16,
            child: IgnorePointer(child: _FailureNotice(message)),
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
      gradient: context.sheet == SheetStyle.harborWorkshop
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xff101c27), Color(0xff111f2c), Color(0xff263c48)],
              stops: [0, .68, 1],
            )
          : null,
      border: Border.all(
        color: context.sheet == SheetStyle.harborWorkshop
            ? context.sheet.fineRule
            : context.sheet.ink,
        width: .9,
      ),
      borderRadius: context.sheet == SheetStyle.harborWorkshop
          ? const BorderRadius.all(Radius.circular(5))
          : null,
      boxShadow: context.sheet == SheetStyle.harborWorkshop
          ? _workshopPanelShadow
          : null,
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: consoleButton(
              tooltip: navigation.backLabel,
              onPressed: canLeave ? navigation.onBack : null,
              icon: const Icon(Icons.arrow_back),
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
                icon: const Icon(Icons.menu_book_outlined),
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
          if (navigation.advance case final advance?) ...[
            const DraftingCellDivider(),
            Expanded(
              child: puzzleAdvanceButton(
                context,
                advance,
                enabled: navigation.passed && canLeave,
              ),
            ),
          ],
        ],
      ),
    ),
  );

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
    this.canHint = true,
    this.showInstructions = false,
  });

  final PuzzleBrief brief;
  final bool canHint;
  final bool showInstructions;

  @override
  Widget build(BuildContext context) {
    final objective = brief.objective ?? brief.goal;
    return DraftingTitleBlock(
      title: brief.title,
      sheet: brief.sheet!,
      goal: objective,
      goalFontSize: showInstructions ? 14 : 12,
      instructions: showInstructions && brief.goal != objective
          ? brief.goal
          : null,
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
          color: context.sheet.paper,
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

const _workshopPanelShadow = [
  BoxShadow(color: Color(0xff09141f), offset: Offset(1.5, 3), spreadRadius: 1),
];

class _PuzzlePanel extends StatefulWidget {
  const _PuzzlePanel({
    required this.selection,
    required this.canSwitch,
    required this.actions,
    required this.leadStock,
    required this.readings,
    required this.details,
  });

  final ({PuzzlePanelTab selected, ValueChanged<PuzzlePanelTab> select})?
  selection;
  final bool canSwitch;
  final Widget actions;
  final Widget? leadStock;
  final Widget readings;
  final Widget details;

  @override
  State<_PuzzlePanel> createState() => _PuzzlePanelState();
}

class _PuzzlePanelState extends State<_PuzzlePanel> {
  final _scroll = ScrollController();
  final _positions = PageStorageBucket();
  final _bollardAnchor = LayerLink();
  var _localTab = PuzzlePanelTab.puzzle;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _panelScroll(
    PuzzlePanelTab tab,
    Widget content, {
    required bool showBollard,
  }) {
    final key = PageStorageKey(tab);
    if (!showBollard) {
      return SingleChildScrollView(
        key: key,
        controller: _scroll,
        child: content,
      );
    }
    return CustomScrollView(
      key: key,
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(child: content),
        SliverLayoutBuilder(
          builder: (context, constraints) {
            // Artwork uses only the remaining space below the controls.
            final room =
                constraints.viewportMainAxisExtent -
                constraints.precedingScrollExtent;
            if (room < 56) return const SliverToBoxAdapter();
            return SliverToBoxAdapter(
              child: SizedBox(
                height: room,
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: CompositedTransformTarget(
                    key: const ValueKey('harbor-mooring-anchor'),
                    link: _bollardAnchor,
                    child: const SizedBox.shrink(),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final selection = widget.selection;
    final tab = selection?.selected ?? _localTab;
    final showingParts = tab == PuzzlePanelTab.parts;
    final showBollard =
        sheet == SheetStyle.harborWorkshop &&
        (!showingParts || widget.leadStock == null);
    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        widget.actions,
        SegmentedButton<PuzzlePanelTab>(
          key: const ValueKey('lesson-readings-tabs'),
          segments: [
            ButtonSegment(
              value: PuzzlePanelTab.puzzle,
              label: Text(context.t('Puzzle')),
            ),
            ButtonSegment(
              value: PuzzlePanelTab.parts,
              label: Text(context.t('Parts')),
            ),
          ],
          selected: {tab},
          onSelectionChanged: !widget.canSwitch
              ? null
              : (selected) {
                  if (selection == null) {
                    setState(() => _localTab = selected.single);
                  } else {
                    selection.select(selected.single);
                  }
                },
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            foregroundColor: sheet.ink,
            selectedBackgroundColor: sheet.ink,
            selectedForegroundColor: sheet.paper,
            textStyle: draftingLettering(12),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            shape: RoundedRectangleBorder(
              borderRadius: sheet == SheetStyle.harborWorkshop
                  ? const BorderRadius.all(Radius.circular(5))
                  : BorderRadius.zero,
            ),
          ),
        ),
        Flexible(
          child: PageStorage(
            bucket: _positions,
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              thickness: 3,
              child: KeyedSubtree(
                key: ValueKey(
                  showingParts
                      ? 'landscape-lesson-readings'
                      : 'landscape-lesson-details',
                ),
                child: _panelScroll(
                  tab,
                  showingParts ? widget.readings : widget.details,
                  showBollard: showBollard,
                ),
              ),
            ),
          ),
        ),
        if (showingParts) ?widget.leadStock,
      ],
    );
    if (!showBollard) return panel;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        panel,
        Positioned(
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: CompositedTransformFollower(
              link: _bollardAnchor,
              showWhenUnlinked: false,
              followerAnchor: Alignment.bottomRight,
              offset: const Offset(28, 22),
              child: Image.asset(
                'assets/drafting/surfaces/harbor-mooring-bollard.webp',
                key: const ValueKey('harbor-mooring-bollard'),
                width: 112,
                height: 75,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
