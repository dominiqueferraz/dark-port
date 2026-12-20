import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'sheet_icons.dart';
import 'localization.dart';
import 'parts_tray.dart';
import 'sheet_style.dart';
import 'sheet_rules.dart';

const _toolbarDivider = DraftingCellDivider(width: .75, indent: 12);
const _sheetNumberWidth = 38.0;
const _navigationButtonCount = 4;
const _panelPadding = 6.0;
const _paneGap = 8.0;

// With 232 points for buttons, Play gets 56 and each other control gets 35.
const _minButtonRowWidth = 232.0;

class PuzzleNavigation extends StatelessWidget {
  const PuzzleNavigation({
    super.key,
    required this.number,
    this.onParts,
    this.onSettings,
    this.onGroup,
    this.onNext,
    this.color,
  });
  final String number;
  final VoidCallback? onGroup, onNext, onParts, onSettings;
  final Color? color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cellWidth = math.min(
        (box.maxWidth - _sheetNumberWidth) / _navigationButtonCount -
            _toolbarDivider.width,
        consoleButtonSize.width,
      );
      Widget headerButton(
        String label,
        SheetGlyph icon,
        VoidCallback? onPressed,
      ) => SizedBox(
        width: cellWidth,
        child: IconButton(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          tooltip: context.t(label),
          onPressed: onPressed,
          color: color,
          icon: SheetIcon(icon),
        ),
      );
      return SheetBar(
        child: SizedBox(
          height: consoleButtonSize.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              headerButton('Back to group', SheetGlyph.puzzleGroup, onGroup),
              _toolbarDivider,
              headerButton('Parts guide', SheetGlyph.book, onParts),
              _toolbarDivider,
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: context.sheet.headingInk,
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      child: Text(
                        number,
                        maxLines: 1,
                        style: draftingLettering(
                          16,
                          weight: FontWeight.w600,
                          color: context.sheet.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _toolbarDivider,
              headerButton('Next puzzle', SheetGlyph.next, onNext),
              _toolbarDivider,
              headerButton('Settings', SheetGlyph.settings, onSettings),
            ],
          ),
        ),
      );
    },
  );
}

typedef PuzzleTools = ({IconButton play, List<Widget> actions});

const _playbackSpeeds = [(0.25, '¼'), (0.5, '½'), (1, '1'), (2, '2'), (4, '4')];

PuzzleTools puzzleTools(
  BuildContext context, {
  required VoidCallback? onPlay,
  String playLabel = 'Play',
  required Widget playIcon,
  required num playbackSpeed,
  required ValueChanged<num> onPlaybackSpeedChanged,
  required VoidCallback? onRewind,
  bool reviewing = false,
  VoidCallback? onPreviousBeat,
  VoidCallback? onNextBeat,
  required VoidCallback? onUndo,
  required VoidCallback? onRedo,
  required VoidCallback? onErase,
  Color? color,
}) {
  IconButton button(
    String label,
    Widget icon,
    VoidCallback? action, {
    bool primary = false,
  }) => IconButton(
    tooltip: context.t(label),
    padding: EdgeInsets.zero,
    onPressed: action,
    color: primary && action != null ? context.sheet.onAccent : color,
    icon: icon,
  );
  final sheet = context.sheet;
  final index = _playbackSpeeds.indexWhere(
    (entry) => entry.$1 == playbackSpeed,
  );
  final multiplier = _playbackSpeeds[index].$2;
  final speedButton = IconButton(
    tooltip: context.t('Playback speed {speed}×', {'speed': multiplier}),
    // Lift the multiplier's printed digits onto the icons' center line.
    padding: const EdgeInsets.only(bottom: 2),
    onPressed: () {
      final next = (index + 1) % _playbackSpeeds.length;
      onPlaybackSpeedChanged(_playbackSpeeds[next].$1);
    },
    icon: ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$multiplier×',
          style: draftingLettering(
            17,
            spacing: 0,
            weight: FontWeight.w600,
            color: playbackSpeed == 1 ? color ?? sheet.ink : sheet.signalInk,
          ),
        ),
      ),
    ),
  );

  return (
    play: button(playLabel, playIcon, onPlay, primary: true),
    actions: [
      speedButton,
      button('Rewind', const SheetIcon(SheetGlyph.reset), onRewind),
      if (reviewing) ...[
        button('Previous beat', const Icon(Icons.skip_previous), onPreviousBeat),
        button('Next beat', const Icon(Icons.skip_next), onNextBeat),
      ] else ...[
        button('Undo', const SheetIcon(SheetGlyph.undo), onUndo),
        button('Redo', const SheetIcon(SheetGlyph.redo), onRedo),
      ],
      button('Erase', const SheetIcon(SheetGlyph.erase), onErase),
    ],
  );
}

class BeatTimeline extends StatelessWidget {
  static const height = 26.0;
  const BeatTimeline({
    super.key,
    required this.beat,
    required this.last,
    required this.onSeek,
  });

  final int beat;
  final int last;
  final ValueChanged<int> onSeek;

  @override
  Widget build(BuildContext context) {
    String label(int n) => context.t('Beat {n}', {'n': n});
    final ink = context.sheet.controlInk;
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: context.t('Review beats'),
              child: Slider(
                key: const ValueKey('beat-timeline'),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                activeColor: ink,
                value: beat.toDouble(),
                min: 1,
                max: math.max(2, last).toDouble(),
                divisions: math.max(1, last - 1),
                semanticFormatterCallback: (value) => label(value.round()),
                onChanged: last < 2 ? null : (value) => onSeek(value.round()),
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label(beat), style: draftingLettering(15, color: ink)),
            ),
          ),
        ],
      ),
    );
  }
}

class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.fieldSize,
    required this.boardBuilder,
    required this.header,
    required this.objective,
    required this.title,
    this.titleMark,
    this.status,
    required this.stock,
    required this.partBuilder,
    this.lessonTarget,
    this.cellCenter,
    this.trayRegionKey,
    this.trayStatus,
    required this.tools,
  });
  final String title;
  final Widget? titleMark;
  final Widget? status;
  final math.Point<int>? lessonTarget;
  final Offset Function(Size, math.Point<int>)? cellCenter;
  final Key? trayRegionKey;

  /// Natural board dimensions, before extending any stationary leads.
  final Size fieldSize;
  final Widget Function({required bool limitSpacing}) boardBuilder;
  final Iterable<int> stock;
  final List<Widget> Function(bool belowBoard) partBuilder;
  final Widget header;
  final Widget objective;
  final Widget? trayStatus;
  final PuzzleTools tools;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return Scaffold(
      backgroundColor: sheet.boardPaper,
      body: LayoutBuilder(
        builder: (context, bounds) {
          final insets = MediaQuery.paddingOf(context);
          final safeHeight = bounds.maxHeight - insets.vertical;
          final frameInset = sheet.verticalFrameInset(safeHeight);
          final safeWidth = bounds.maxWidth - insets.horizontal;
          // Reserve room for the speed button and editing controls.
          final toolbarWidth =
              2 * _panelPadding +
              _minButtonRowWidth +
              _toolbarDivider.width * tools.actions.length;
          final width = math.min(
            safeWidth * .50,
            math.max(toolbarWidth, safeWidth / 3),
          );
          // The outer margin already supplies part of the hardware clearance.
          final boardPadding = math.max(
            0.0,
            math.max(insets.top, insets.bottom) - frameInset,
          );
          // Compare cell pitch at Fit, using the same safe areas and frame
          // clearances as the panes below. Ignore edits, zoom and current stock.
          const dividerWidth = 18.0;
          const boardInset = 3.0;
          final top = math.max(insets.top, frameInset);
          final bottom = math.max(insets.bottom, frameInset);
          final height = bounds.maxHeight - top - bottom;
          final minTrayWidth = PartsTray.minimumLowerWidth(stock.length);
          final columnSpace = safeWidth - 2 * _panelPadding - dividerWidth;
          final minToolbar = toolbarWidth - 2 * _panelPadding;
          final adaptive =
              bounds.maxHeight >= 450 &&
              height >= 400 &&
              columnSpace >= minToolbar + math.max(minToolbar, minTrayWidth);
          // Allow a two-line objective above three terminal readings. Keep three
          // tray rows and the playback strip visible even with enlarged labels.
          final textExtra = math.max(
            0.0,
            MediaQuery.textScalerOf(context).scale(20) - 20,
          );
          final panelHeight = 224.0 + textExtra;
          double pitch(double w, double h) =>
              math.min(w / fieldSize.width, h / fieldSize.height);
          final below =
              adaptive &&
              pitch(
                    safeWidth - 2 * boardInset,
                    height - panelHeight - _paneGap - 2 * boardInset,
                  ) >
                  pitch(
                    safeWidth - width - _paneGap,
                    bounds.maxHeight - 2 * (boardPadding + frameInset),
                  );
          Widget frame(Widget child) => sheet.usesEnamel
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    foregroundPainter: EnamelSignRim(sheet),
                    child: child,
                  ),
                )
              : child;
          final info = _info(
            context,
            below: below,
            height: below ? panelHeight : safeHeight - 2 * frameInset,
            dividerWidth: dividerWidth,
            trayWidth: math.max(columnSpace / 2, minTrayWidth),
          );
          final rule = BorderSide(color: sheet.fineRule);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              insets.left,
              below ? top : frameInset,
              insets.right,
              below ? bottom : frameInset,
            ),
            child: Flex(
              direction: below ? Axis.vertical : Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: frame(
                    Padding(
                      key: const ValueKey('board-pane'),
                      padding: below
                          ? const EdgeInsets.all(boardInset)
                          : EdgeInsets.symmetric(vertical: boardPadding),
                      child: BoardViewport(
                        key: const ValueKey('playing-area'),
                        lessonTarget: lessonTarget,
                        cellCenter: cellCenter,
                        board: boardBuilder(limitSpacing: adaptive),
                      ),
                    ),
                  ),
                ),
                const SizedBox.square(dimension: _paneGap),
                SizedBox(
                  key: const ValueKey('puzzle-info'),
                  width: below ? null : width,
                  height: below ? panelHeight : null,
                  child: frame(
                    DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: sheet.usesEnamel
                            ? null
                            : below
                            ? Border(top: rule)
                            : Border(left: rule),
                      ),
                      child: ColoredBox(
                        color: sheet.paper,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(color: sheet.ink),
                          child: below
                              ? info
                              : SafeArea(
                                  left: false,
                                  right: false,
                                  child: info,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _info(
    BuildContext context, {
    required bool below,
    required double height,
    required double dividerWidth,
    required double trayWidth,
  }) {
    final compact = height < 360;
    final sectionGap = compact ? 0.0 : 8.0;
    final headingPadding = below
        ? const EdgeInsets.fromLTRB(8, 2, 8, 3)
        : compact
        ? const EdgeInsets.fromLTRB(8, 0, 8, 3)
        : const EdgeInsets.fromLTRB(8, 4, 8, 4);
    final controlGap = compact ? 4.0 : 8.0;
    final goals = SingleChildScrollView(
      key: const ValueKey('puzzle-objective-scroll'),
      primary: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetSectionLabel(
            title,
            key: const ValueKey('puzzle-title'),
            padding: headingPadding.copyWith(right: 7),
            labelMark: titleMark,
            trailing: status,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(8, compact && !below ? 2 : 3, 8, 0),
            child: objective,
          ),
        ],
      ),
    );
    final inventory = Expanded(
      key: trayRegionKey,
      child: Align(
        alignment: Alignment.topCenter,
        child: Column(
          key: const ValueKey('tray-frame'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetSectionLabel(
              context.t('Tray'),
              inventory: true,
              trailing: trayStatus,
              padding: headingPadding,
            ),
            SizedBox(height: controlGap),
            Flexible(
              child: PartsTray(
                belowBoard: below,
                stock: stock,
                parts: partBuilder(below),
              ),
            ),
          ],
        ),
      ),
    );
    final controls = _ToolStrip(tools: tools, topGap: controlGap);
    final trayHeadingHeight = math.max(
      MediaQuery.textScalerOf(context).scale(20) + headingPadding.vertical,
      trayStatus == null ? 0.0 : BeatTimeline.height,
    );
    final minTrayHeight = trayHeadingHeight + controlGap + PartsTray.tileHeight;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _panelPadding,
        vertical: compact && !below ? 2 : _panelPadding,
      ),
      child: below
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      Expanded(child: goals),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: dividerWidth,
                  thickness: 1,
                  color: context.sheet.fineRule,
                ),
                SizedBox(
                  width: trayWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [inventory, controls],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                SizedBox(height: sectionGap),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, available) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          // Reserve a full scrollable row beneath the fixed heading.
                          constraints: BoxConstraints(
                            maxHeight: math.max(
                              0,
                              available.maxHeight - sectionGap - minTrayHeight,
                            ),
                          ),
                          child: goals,
                        ),
                        SizedBox(height: sectionGap),
                        inventory,
                      ],
                    ),
                  ),
                ),
                controls,
              ],
            ),
    );
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.tools, required this.topGap});
  final PuzzleTools tools;
  final double topGap;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final playColor = sheet.signalInk;
    return DecoratedBox(
      key: const ValueKey('edit-toolbar-frame'),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: sheet.fineRule)),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topGap),
        child: SizedBox(
          height: consoleButtonSize.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 8,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tools.play.onPressed == null
                            ? sheet.ink.withValues(alpha: .08)
                            : playColor,
                      ),
                      child: const SizedBox.square(dimension: 36),
                    ),
                    Positioned.fill(child: tools.play),
                  ],
                ),
              ),
              for (final button in tools.actions) ...[
                _toolbarDivider,
                Expanded(flex: 5, child: button),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
