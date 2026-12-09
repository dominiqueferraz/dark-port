import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'watercolour_icons.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';

const _toolbarDivider = DraftingCellDivider(width: .75, indent: 12);
const _sheetNumberWidth = 38.0;
const _navigationButtonCount = 4;
const _panelPadding = 6.0;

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
      return WatercolourBar(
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
                      color: context.sheet.usesFiberConsole
                          ? SheetStyle.fiberPlate
                          : context.sheet.ink,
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
                          color: Colors.white,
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

List<IconButton> puzzleTools(
  BuildContext context, {
  required VoidCallback? onPlay,
  String playLabel = 'Play',
  Widget playIcon = const SheetIcon(SheetGlyph.play),
  required int playbackSpeed,
  required ValueChanged<int> onPlaybackSpeed,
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
    color: primary && action != null ? Colors.white : color,
    icon: icon,
  );
  IconButton speedButton(String label, int speed) {
    final sheet = context.sheet;
    final active = playbackSpeed == speed;
    final accent = sheet.usesFiberConsole
        ? SheetStyle.fittingInk
        : sheet.alarmBeam;
    return IconButton(
      tooltip: context.t(label),
      padding: EdgeInsets.zero,
      isSelected: active,
      onPressed: () => onPlaybackSpeed(speed),
      style: IconButton.styleFrom(
        backgroundColor: active ? accent.withValues(alpha: .16) : null,
      ),
      icon: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$speed×',
            style: draftingLettering(
              17,
              spacing: 0,
              weight: FontWeight.w600,
              color: active ? accent : color ?? sheet.ink,
            ),
          ),
        ),
      ),
    );
  }

  return [
    button(playLabel, playIcon, onPlay, primary: true),
    speedButton('Fast (2×)', 2),
    speedButton('Faster (4×)', 4),
    button('Rewind', const SheetIcon(SheetGlyph.reset), onRewind),
    button('Undo', const SheetIcon(SheetGlyph.undo), onUndo),
    button('Redo', const SheetIcon(SheetGlyph.redo), onRedo),
    button('Erase', const SheetIcon(SheetGlyph.erase), onErase),
  ];
}

class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.board,
    this.boardColor,
    required this.header,
    this.outputReadout,
    this.playbackMessage,
    required this.title,
    this.titleMark,
    this.status,
    this.titleAccent = SheetStyle.fiberJacket,
    required this.tray,
    this.lessonTarget,
    this.cellCenter,
    this.trayRegionKey,
    required this.tools,
  });
  final String title;
  final Widget? titleMark;
  final Color? boardColor;
  final Widget? status;
  final Color titleAccent;
  final math.Point<int>? lessonTarget;
  final Offset Function(Size, math.Point<int>)? cellCenter;
  final Key? trayRegionKey;
  final Widget board;
  final Widget header, tray;
  final Widget? outputReadout, playbackMessage;
  final List<IconButton> tools;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return Scaffold(
      backgroundColor: boardColor ?? sheet.paper,
      body: LayoutBuilder(
        builder: (context, bounds) {
          final insets = MediaQuery.paddingOf(context);
          final safeWidth = bounds.maxWidth - insets.horizontal;
          // Reserve room for the compact speed labels and editing controls.
          final toolbarWidth =
              2 * (consoleButtonSize.width + _panelPadding) +
              36 * (tools.length - 2) +
              _toolbarDivider.width * (tools.length - 1);
          final width = math.min(
            safeWidth * .50,
            math.max(toolbarWidth, safeWidth / 3),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  key: const ValueKey('board-pane'),
                  fit: StackFit.expand,
                  children: [
                    if (sheet.usesWatercolourPaper)
                      WatercolourArt.paper.illustration(
                        key: const ValueKey('board-wash'),
                        fit: BoxFit.fill,
                        paperTint: Colors.black,
                      ),
                    Padding(
                      // The side panel already accounts for the right inset.
                      padding: EdgeInsets.fromLTRB(
                        insets.left,
                        insets.top,
                        0,
                        insets.bottom,
                      ),
                      child: BoardViewport(
                        key: const ValueKey('playing-area'),
                        lessonTarget: lessonTarget,
                        cellCenter: cellCenter,
                        board: board,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: width + insets.right,
                child: DecoratedBox(
                  key: const ValueKey('puzzle-info'),
                  decoration: BoxDecoration(
                    color: sheet.paper,
                    border: sheet.usesWatercolourPaper
                        ? null
                        : Border(left: BorderSide(color: sheet.fineRule)),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (sheet.usesWatercolourPaper)
                        RotatedBox(
                          quarterTurns: 1,
                          child: WatercolourArt.paper.illustration(
                            fit: BoxFit.fill,
                            paperTint: WatercolourArt.pageWashTint,
                          ),
                        ),
                      SafeArea(
                        left: false,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(color: sheet.ink),
                          child: _info(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _info(BuildContext context) {
    const gap = 8.0;
    return Padding(
      padding: const EdgeInsets.all(_panelPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: gap),
          SheetSectionLabel(
            title,
            key: const ValueKey('puzzle-title'),
            leading: titleMark,
            trailing: status,
            accent: titleAccent,
          ),
          const SizedBox(height: gap),
          Expanded(
            child: LayoutBuilder(
              builder: (context, available) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    key: trayRegionKey,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: CustomPaint(
                          key: const ValueKey('tray-frame'),
                          painter: SheetPanelFrame(context.sheet),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SheetSectionLabel(
                                context.t('Tray'),
                                inventory: true,
                                accent: SheetStyle.fittingInk,
                              ),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: SingleChildScrollView(child: tray),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (outputReadout != null || playbackMessage != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: available.maxHeight * .42,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ?outputReadout,
                            if (playbackMessage case final message?)
                              Padding(
                                padding: EdgeInsets.only(
                                  top: outputReadout == null ? 0 : 4,
                                ),
                                child: message,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: gap),
          _ToolStrip(tools: tools),
        ],
      ),
    );
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.tools});
  final List<IconButton> tools;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final playColor = sheet.usesFiberConsole
        ? SheetStyle.fittingInk
        : sheet.alarmBeam;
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
                          color: tools.first.onPressed == null
                              ? sheet.ink.withValues(alpha: .08)
                              : playColor,
                        ),
                        child: const SizedBox.square(dimension: 30),
                      ),
                      Positioned.fill(child: tools.first),
                    ],
                  ),
                ),
                for (final button in tools.sublist(1, tools.length - 1)) ...[
                  _toolbarDivider,
                  Expanded(child: button),
                ],
                _toolbarDivider,
                SizedBox(width: edge, child: tools.last),
              ],
            );
          },
        ),
      ),
    );
  }
}
