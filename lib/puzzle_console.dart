import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'achievements.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'endless_levels.dart';
import 'lesson_guide.dart';
import 'localization.dart';
import 'night_survey.dart';
import 'puzzle_result.dart';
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
    this.hints = const [],
    this.hintLevel = 0,
    this.onRevealHint,
    this.par,
    this.stars = const [],
    this.achievements = const [],
  });

  final String title;
  final String? sheet;
  final String? objective;
  final String? goal;
  final List<String> notes;
  final List<String> hints;
  final int hintLevel;
  final ValueChanged<int>? onRevealHint;
  final ({ParMeasure measure, int target, int? best})? par;
  final List<SolutionStar> stars;
  final List<AchievementStatus> achievements;

  bool get hasHint =>
      goal != null ||
      notes.isNotEmpty ||
      hints.isNotEmpty ||
      stars.isNotEmpty ||
      par != null;

  bool get hasMarks => stars.isNotEmpty || achievements.isNotEmpty;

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
    this.result,
    this.failureMessage,
    this.onStartLesson,
    this.onOpenSettings,
    this.circuits,
    this.panel,
  });

  final String backLabel;
  final VoidCallback onBack;
  final PuzzleAdvance? advance;
  final PuzzleResult? result;
  final String? failureMessage;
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
    final sheet = context.sheet;
    return DraftingScaffold(
      balanceVerticalInsets: true,
      backgroundFrame: sheet == SheetStyle.brass
          ? DraftingSheetFrame(sheet)
          : null,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: guide == null ? brief.title : null,
        child: _console(context, guide),
      ),
    );
  }

  double _controlWidth(BuildContext context, double width) {
    final brass = context.sheet == SheetStyle.brass;
    final available = width - (brass ? 7 : DraftingSheetFrame.panelGap);
    final reservedWidth =
        available * (brass ? .35 : _infoFlex / (_blueprintFlex + _infoFlex));
    return SheetLook.changerOf(context) == null
        ? reservedWidth
        : math.max(reservedWidth, _minSettingsToolbarWidth);
  }

  Widget _console(BuildContext context, Widget? guide) {
    final sheet = context.sheet;
    final brass = sheet == SheetStyle.brass;
    final layout = LayoutBuilder(
      builder: (context, constraints) {
        final board = KeyedSubtree(
          key: const ValueKey('landscape-viewport'),
          child: BoardViewport(
            enabled: canLeave,
            child: SurveyPlayfield(child: Builder(builder: _blueprint)),
          ),
        );
        final controls = _controls(context);
        final console = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: brass ? 7 : DraftingSheetFrame.panelGap,
          children: [
            Expanded(child: brass ? _brassRecess(sheet, board) : board),
            SizedBox(
              width: _controlWidth(context, constraints.maxWidth),
              child: brass
                  ? _brassRecess(sheet, controls, instrumentPanel: true)
                  : controls,
            ),
          ],
        );
        return _withGuide(
          console: brass
              ? Column(
                  spacing: 5,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _brassDrive(constraints),
                    Expanded(child: console),
                  ],
                )
              : console,
          guide: guide,
        );
      },
    );
    return brass
        ? CustomPaint(
            key: const ValueKey('brass-console-trim'),
            painter: const _BrassConsoleTrim(),
            child: Padding(padding: const EdgeInsets.all(10), child: layout),
          )
        : DraftingSheet(child: layout);
  }

  Widget _brassDrive(BoxConstraints constraints) => SizedBox(
    key: const ValueKey('brass-drive'),
    height: math.min(
      constraints.maxWidth * (118 / 2040),
      constraints.maxHeight * .14,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.asset(
        SheetStyle.brassDriveAsset,
        excludeFromSemantics: true,
        fit: BoxFit.fill,
      ),
    ),
  );

  Widget _brassRecess(
    SheetStyle sheet,
    Widget child, {
    bool instrumentPanel = false,
  }) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: instrumentPanel
            ? const [Color(0xff252b2d), Color(0xff13191c)]
            : const [Color(0xff283538), Color(0xff171f24)],
      ),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: sheet.fineRule, width: 1.25),
      boxShadow: const [
        BoxShadow(
          color: Color(0x77000000),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Padding(padding: const EdgeInsets.all(5), child: child),
  );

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
              final gap = context.sheet == SheetStyle.brass
                  ? 7.0
                  : DraftingSheetFrame.panelGap;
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
    final brass = sheet == SheetStyle.brass;
    final night = sheet == SheetStyle.nightSurvey;
    final failure = failureMessage ?? navigation.failureMessage;
    return Padding(
      padding: EdgeInsets.only(
        top: brass || night ? 0 : draftingGridMargins.top,
      ),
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
                  color: workshop || brass ? sheet.fineRule : sheet.ink,
                  width: 1.2,
                ),
                borderRadius: workshop
                    ? const BorderRadius.all(Radius.circular(5))
                    : brass
                    ? BorderRadius.circular(3)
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
                result: navigation.result,
                failureMessage: failure,
              )
            else ...[
              ?_objective(context),
              if (failure != null)
                PuzzleFailureRow(
                  failure,
                  key: const ValueKey('puzzle-failure-notice'),
                ),
            ],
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

  Widget? _objective(BuildContext context) {
    final objective = _objectiveText;
    if (objective == null) return null;
    return Padding(
      key: const ValueKey('puzzle-objective'),
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
      child: DraftingStampOverlay(
        stamp: navigation.result == PuzzleResult.passed
            ? const PuzzleResultStamp.approvalOverlay()
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            DraftingFieldHeading(context.t('GOAL')),
            Text(objective, style: draftingLettering(14, spacing: .3)),
          ],
        ),
      ),
    );
  }

  Widget _blueprint(BuildContext context) {
    if (!brief.hasMarks) {
      return playfield;
    }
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
          _puzzleDialogCloseButton(context, context.t('Close achievement')),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) => DecoratedBox(
    key: const ValueKey('lesson-toolbar'),
    decoration: BoxDecoration(
      color: context.sheet == SheetStyle.brass ? const Color(0xff2d251d) : null,
      gradient: context.sheet == SheetStyle.harborWorkshop
          ? const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xff101c27), Color(0xff111f2c), Color(0xff263c48)],
              stops: [0, .68, 1],
            )
          : null,
      border: Border.all(
        color:
            context.sheet == SheetStyle.harborWorkshop ||
                context.sheet == SheetStyle.brass
            ? context.sheet.fineRule
            : context.sheet.ink,
        width: .9,
      ),
      borderRadius: context.sheet == SheetStyle.harborWorkshop
          ? const BorderRadius.all(Radius.circular(5))
          : context.sheet == SheetStyle.brass
          ? BorderRadius.circular(4)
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
                enabled: navigation.result == PuzzleResult.passed && canLeave,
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

/// Decorative pressure-hull rail outside the board and control hit areas.
class _BrassConsoleTrim extends CustomPainter {
  const _BrassConsoleTrim();

  @override
  void paint(Canvas canvas, Size size) {
    final rail = (Offset.zero & size).deflate(5);
    if (rail.isEmpty) return;
    final frame = RRect.fromRectAndRadius(rail, const Radius.circular(11));
    final stroke = Paint()..style = PaintingStyle.stroke;
    canvas.drawRRect(
      frame,
      stroke
        ..color = const Color(0xff0e1619)
        ..strokeWidth = 7.5,
    );
    canvas.drawRRect(
      frame,
      stroke
        ..strokeWidth = 4.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff544231), Color(0xffb58950), Color(0xff5e4935)],
        ).createShader(rail),
    );
    canvas.drawRRect(
      frame.deflate(.9),
      stroke
        ..shader = null
        ..color = const Color(0xd9e2b477)
        ..strokeWidth = .75,
    );

    for (final edge in [rail.top, rail.bottom]) {
      for (final x in [.20, .50, .80]) {
        _collar(canvas, Offset(rail.left + rail.width * x, edge), 0);
      }
    }
    for (final edge in [rail.left, rail.right]) {
      for (final y in [.26, .74]) {
        _collar(canvas, Offset(edge, rail.top + rail.height * y), math.pi / 2);
      }
    }
  }

  void _collar(Canvas canvas, Offset position, double angle) {
    const bounds = Rect.fromLTWH(-6, -3.8, 12, 7.6);
    final sleeve = RRect.fromRectAndRadius(bounds, const Radius.circular(1.8));
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle);
    canvas.drawRRect(
      sleeve,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffd0a066), Color(0xff745036), Color(0xff35261f)],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      sleeve,
      Paint()
        ..color = const Color(0xff171412)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    final slot = Paint()
      ..color = const Color(0xffdfb27a)
      ..strokeWidth = .65;
    for (final x in [-3.6, 3.6]) {
      canvas.drawLine(Offset(x, -2.6), Offset(x, 2.2), slot);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrassConsoleTrim oldDelegate) => false;
}

class PuzzleTitleBlock extends StatelessWidget {
  const PuzzleTitleBlock({
    super.key,
    required this.brief,
    this.canHint = true,
    this.showInstructions = false,
    this.result,
    this.failureMessage,
  });

  final PuzzleBrief brief;
  final bool canHint;
  final bool showInstructions;
  final PuzzleResult? result;
  final String? failureMessage;

  @override
  Widget build(BuildContext context) {
    final objective = brief.objective ?? brief.goal;
    final instructions = showInstructions && brief.goal != objective
        ? brief.goal
        : null;
    final stamp = result == PuzzleResult.passed
        ? const PuzzleResultStamp.approvalOverlay()
        : null;
    final failure = failureMessage;
    final footer = failure == null || stamp != null
        ? null
        : PuzzleFailureRow(
            failure,
            key: const ValueKey('puzzle-failure-notice'),
          );
    final hint = objective == null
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
          );
    if (showInstructions && context.sheet == SheetStyle.nightSurvey) {
      return _notebookBrief(
        context,
        objective,
        instructions,
        hint,
        stamp,
        footer,
      );
    }
    return DraftingTitleBlock(
      title: brief.title,
      sheet: brief.sheet!,
      goal: objective,
      goalFontSize: showInstructions ? 14 : 12,
      instructions: instructions,
      goalAction: hint,
      goalStamp: stamp,
      goalFooter: footer,
    );
  }

  Widget _notebookBrief(
    BuildContext context,
    String? objective,
    String? instructions,
    Widget? hint,
    Widget? stamp,
    Widget? footer,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Row(
        spacing: 6,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.t('SHEET')} ${brief.sheet!}',
                  style: draftingLettering(10, color: context.sheet.faint),
                ),
                Text(brief.title, style: draftingLettering(22, spacing: .35)),
              ],
            ),
          ),
          if (hint != null)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: surveyNotebookRule),
                borderRadius: BorderRadius.circular(6),
              ),
              child: hint,
            ),
        ],
      ),
      if (objective != null) ...[
        const Divider(height: 1, thickness: 1, color: surveyNotebookRule),
        DraftingStampOverlay(
          key: const ValueKey('puzzle-objective'),
          stamp: stamp,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              DraftingFieldHeading(context.t('GOAL')),
              Text(objective, style: draftingLettering(14, spacing: .3)),
              if (instructions != null)
                Text(instructions, style: draftingLettering(13, spacing: .3)),
            ],
          ),
        ),
      ],
      ?footer,
    ],
  );
}

void _showPuzzleHint(BuildContext context, PuzzleBrief brief) {
  final sheet = context.sheet;
  final hasStars = brief.stars.isNotEmpty;
  final compact = hasStars || brief.hints.isNotEmpty || brief.par != null;
  final hintCount = brief.hints.isEmpty && brief.notes.isNotEmpty
      ? 1
      : brief.hints.length;
  var hintLevel = 0;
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
  Widget hintContent(BuildContext context) {
    final hasGuidance = brief.goal != null || hintLevel > 0;
    final guidance = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (brief.goal case final goal?) ...[
          heading(context.t('GOAL')),
          const SizedBox(height: 6),
          Text(goal, style: body(16)),
          if (hintLevel > 0 && brief.notes.isNotEmpty && brief.hints.isEmpty)
            const SizedBox(height: 16),
        ],
        if (hintLevel > 0 && brief.hints.isNotEmpty) ...[
          const SizedBox(height: 12),
          heading(context.t('HINT {number}', {'number': hintLevel})),
          const SizedBox(height: 6),
          Text(brief.hints[hintLevel - 1], style: body(15)),
        ] else if (hintLevel > 0 && brief.notes.isNotEmpty) ...[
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
      ],
    );
    if (!hasStars && brief.par == null) return guidance;
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasStars) ...[
          heading(context.t('SOLUTION STARS')),
          const SizedBox(height: 8),
        ],
        if (brief.par case (:final measure, :final best, :final target)) ...[
          Text(
            context.t('{measure} · Best {best} · Par {par}', {
              'measure': context.t(switch (measure) {
                ParMeasure.parts => 'Parts',
                ParMeasure.leads => 'Leads',
                ParMeasure.cable => 'Cable',
              }),
              'best': best == null
                  ? '—'
                  : formatDraftingNumber(measure.displayValue(best)),
              'par': formatDraftingNumber(measure.displayValue(target)),
            }),
            style: body(15),
          ),
          if (hasStars) const SizedBox(height: 8),
        ],
        for (final star in brief.stars)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  SolutionStarIcon(earned: star.earned, size: 18),
                  Expanded(
                    flex: 3,
                    child: Text(
                      context.t(star.kind.label),
                      style: body(15).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    flex: 8,
                    child: Text(context.t(star.condition), style: body(15)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    if (hasGuidance &&
        !usesLargeText(context) &&
        MediaQuery.sizeOf(context).width >= 540) {
      return SizedBox(
        width: 600,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            Expanded(child: guidance),
            Expanded(child: details),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasGuidance) ...[
          guidance,
          Divider(height: 20, thickness: 1, color: sheet.ink),
        ],
        details,
      ],
    );
  }

  showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        backgroundColor: sheet.paper,
        insetPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 40, vertical: 16)
            : null,
        iconPadding: compact ? const EdgeInsets.fromLTRB(24, 14, 24, 2) : null,
        contentPadding: compact
            ? const EdgeInsets.fromLTRB(24, 8, 24, 8)
            : null,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: sheet.ink, width: 1.6),
        ),
        scrollable: true,
        icon: Icon(Icons.lightbulb_outline, color: sheet.ink),
        content: hintContent(context),
        actions: [
          if (hintLevel < hintCount)
            TextButton(
              onPressed: () {
                final next = hintLevel == 0
                    ? brief.hintLevel.clamp(1, hintCount)
                    : hintLevel + 1;
                setState(() => hintLevel = next);
                if (next > brief.hintLevel) brief.onRevealHint?.call(next);
              },
              child: Text(
                context.t(hintLevel == 0 ? 'Show hint' : 'Next hint'),
              ),
            ),
          _puzzleDialogCloseButton(context, context.t('Close hint')),
        ],
      ),
    ),
  );
}

Widget _puzzleDialogCloseButton(BuildContext context, String tooltip) =>
    SizedBox.fromSize(
      size: consoleButtonSize,
      child: consoleButton(
        tooltip: tooltip,
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.close),
      ),
    );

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

  void _selectTab(PuzzlePanelTab tab) {
    final selection = widget.selection;
    if (selection == null) {
      setState(() => _localTab = tab);
    } else {
      selection.select(tab);
    }
  }

  Widget _notebookTabs(BuildContext context, PuzzlePanelTab selected) {
    final sheet = context.sheet;
    Widget tab(PuzzlePanelTab value, String label) {
      final active = value == selected;
      final paper = active ? sheet.paper : const Color(0xffeac69e);
      return Expanded(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Semantics(
              selected: active,
              child: TextButton(
                onPressed: widget.canSwitch ? () => _selectTab(value) : null,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: sheet.ink,
                  disabledForegroundColor: active ? sheet.ink : sheet.faint,
                  backgroundColor: paper,
                  disabledBackgroundColor: paper,
                  textStyle: draftingLettering(14, spacing: .4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  side: const BorderSide(color: surveyNotebookRule),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
                child: Text(context.t(label), textAlign: TextAlign.center),
              ),
            ),
            if (active)
              // The active tab continues into the page below it.
              Positioned(
                left: 1,
                right: 1,
                bottom: 0,
                height: 1,
                child: IgnorePointer(child: ColoredBox(color: paper)),
              ),
          ],
        ),
      );
    }

    return Row(
      key: const ValueKey('lesson-readings-tabs'),
      spacing: 3,
      children: [
        tab(PuzzlePanelTab.puzzle, 'Puzzle'),
        tab(PuzzlePanelTab.parts, 'Parts'),
      ],
    );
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
    final brass = sheet == SheetStyle.brass;
    final showBollard =
        sheet == SheetStyle.harborWorkshop &&
        (!showingParts || widget.leadStock == null);
    final scroll = Flexible(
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
    );
    if (sheet == SheetStyle.nightSurvey) {
      return SurveyNotebook(
        key: const ValueKey('night-survey-notebook'),
        tabs: _notebookTabs(context, tab),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            widget.actions,
            scroll,
            if (showingParts) ?widget.leadStock,
          ],
        ),
      );
    }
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
              : (selected) => _selectTab(selected.single),
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            foregroundColor: sheet.ink,
            selectedBackgroundColor: sheet.ink,
            selectedForegroundColor: sheet.paper,
            textStyle: draftingLettering(12),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            side: brass ? BorderSide(color: sheet.fineRule) : null,
            shape: RoundedRectangleBorder(
              borderRadius: sheet == SheetStyle.harborWorkshop
                  ? const BorderRadius.all(Radius.circular(5))
                  : BorderRadius.circular(brass ? 4 : 0),
            ),
          ),
        ),
        scroll,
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
