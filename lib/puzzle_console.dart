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

// The outer playback controls share the navigation's edge widths.
double _edgeButtonWidth(double width) => math.min(
  (width - _sheetNumberWidth) / _navigationButtonCount - _toolbarDivider.width,
  consoleButtonSize.width,
);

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
      final cellWidth = _edgeButtonWidth(box.maxWidth);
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

final _playbackSpeeds = {0.25: '¼', 0.5: '½', 1: '1', 2: '2', 4: '4'};

PuzzleTools puzzleTools(
  BuildContext context, {
  required VoidCallback? onPlay,
  String playLabel = 'Play',
  Widget playIcon = const SheetIcon(SheetGlyph.play),
  required num playbackSpeed,
  required ValueChanged<num> onPlaybackSpeedChanged,
  required VoidCallback? onRewind,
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
  final multiplier = _playbackSpeeds[playbackSpeed]!;
  final speedButton = MenuAnchor(
    consumeOutsideTap: true,
    semanticLabel: context.t('Playback speed'),
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll(sheet.paper),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    builder: (context, menu, _) => IconButton(
      tooltip: context.t('Playback speed {speed}×', {'speed': multiplier}),
      padding: EdgeInsets.zero,
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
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
    ),
    menuChildren: [
      for (final entry in _playbackSpeeds.entries)
        Semantics(
          selected: entry.key == playbackSpeed,
          child: MenuItemButton(
            onPressed: () => onPlaybackSpeedChanged(entry.key),
            leadingIcon: SizedBox.square(
              dimension: 20,
              child: entry.key == playbackSpeed
                  ? Icon(Icons.check, size: 20, color: sheet.controlInk)
                  : null,
            ),
            child: Text(
              '${entry.value}×',
              style: draftingLettering(17, color: sheet.ink),
            ),
          ),
        ),
    ],
  );

  return (
    play: button(playLabel, playIcon, onPlay, primary: true),
    actions: [
      speedButton,
      button('Rewind', const SheetIcon(SheetGlyph.reset), onRewind),
      button('Undo', const SheetIcon(SheetGlyph.undo), onUndo),
      button('Redo', const SheetIcon(SheetGlyph.redo), onRedo),
      button('Erase', const SheetIcon(SheetGlyph.erase), onErase),
    ],
  );
}

class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.board,
    required this.header,
    required this.objective,
    required this.title,
    this.titleMark,
    this.status,
    required this.tray,
    this.lessonTarget,
    this.cellCenter,
    this.trayRegionKey,
    required this.tools,
  });
  final String title;
  final Widget? titleMark;
  final Widget? status;
  final math.Point<int>? lessonTarget;
  final Offset Function(Size, math.Point<int>)? cellCenter;
  final Key? trayRegionKey;
  final Widget board;
  final Widget header, tray;
  final Widget objective;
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
              2 * (consoleButtonSize.width + _panelPadding) +
              36 * (tools.actions.length - 1) +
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
          Widget frame(Widget child) => sheet.usesEnamel
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    foregroundPainter: EnamelSignRim(sheet),
                    child: child,
                  ),
                )
              : child;
          return Padding(
            padding: EdgeInsets.symmetric(vertical: frameInset),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: insets.left),
                Expanded(
                  child: frame(
                    Padding(
                      key: const ValueKey('board-pane'),
                      // Keep the artwork centered above the home indicator.
                      padding: EdgeInsets.symmetric(vertical: boardPadding),
                      child: BoardViewport(
                        key: const ValueKey('playing-area'),
                        lessonTarget: lessonTarget,
                        cellCenter: cellCenter,
                        board: board,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _paneGap),
                SizedBox(
                  key: const ValueKey('puzzle-info'),
                  width: width,
                  child: frame(
                    DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: sheet.usesEnamel
                            ? null
                            : Border(left: BorderSide(color: sheet.fineRule)),
                      ),
                      child: ColoredBox(
                        color: sheet.paper,
                        child: SafeArea(
                          left: false,
                          right: false,
                          child: DefaultTextStyle.merge(
                            style: TextStyle(color: sheet.ink),
                            child: _info(context, safeHeight - 2 * frameInset),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: insets.right),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _info(BuildContext context, double height) {
    // On short panels the headings supply the section spacing, leaving
    // room for wrapped OUT digits and a full row of scrollable parts.
    final compact = height < 360;
    final sectionGap = compact ? 0.0 : 8.0;
    final headingPadding = EdgeInsets.fromLTRB(8, compact ? 0 : 4, 8, 4);
    final trayHeadingHeight =
        MediaQuery.textScalerOf(context).scale(20) + headingPadding.vertical;
    final trayTopGap = compact ? 6.0 : 8.0;
    final minTrayHeight = trayHeadingHeight + trayTopGap + PartsTray.tileHeight;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _panelPadding,
        vertical: compact ? 2 : _panelPadding,
      ),
      child: Column(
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
                    constraints: BoxConstraints(
                      // Reserve a full scrollable row beneath the fixed heading.
                      maxHeight: math.max(
                        0,
                        available.maxHeight - sectionGap - minTrayHeight,
                      ),
                    ),
                    child: SingleChildScrollView(
                      key: const ValueKey('puzzle-objective-scroll'),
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
                            padding: const EdgeInsets.fromLTRB(8, 3, 8, 0),
                            child: objective,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: sectionGap),
                  Expanded(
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
                            padding: headingPadding,
                          ),
                          SizedBox(height: trayTopGap),
                          Flexible(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: tray,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: sectionGap),
          _ToolStrip(tools: tools),
        ],
      ),
    );
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.tools});
  final PuzzleTools tools;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final playColor = sheet.signalInk;
    return DecoratedBox(
      key: const ValueKey('edit-toolbar-frame'),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: sheet.fineRule)),
      ),
      child: SizedBox(
        height: consoleButtonSize.height,
        child: LayoutBuilder(
          builder: (context, box) {
            final edge = _edgeButtonWidth(box.maxWidth);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: edge,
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
                        child: const SizedBox.square(dimension: 30),
                      ),
                      Positioned.fill(child: tools.play),
                    ],
                  ),
                ),
                for (final button in tools.actions.take(
                  tools.actions.length - 1,
                )) ...[
                  _toolbarDivider,
                  Expanded(child: button),
                ],
                _toolbarDivider,
                SizedBox(width: edge, child: tools.actions.last),
              ],
            );
          },
        ),
      ),
    );
  }
}
