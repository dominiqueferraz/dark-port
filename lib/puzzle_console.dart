import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'watercolour_icons.dart';
import 'localization.dart';
import 'parts_tray.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';

// Leave room for the sheet number on narrow screens. The outer playback
// controls use the same width so their centers align with the navigation.
double _edgeButtonWidth(double width) =>
    math.min((width - 38) / 4, consoleButtonSize.width);

class PuzzleNavigation extends StatelessWidget {
  const PuzzleNavigation({
    super.key,
    required this.number,
    required this.onHome,
    this.onParts,
    this.onSettings,
    this.onGroup,
    this.color,
  });
  final String number;
  final VoidCallback onHome;
  final VoidCallback? onGroup, onParts, onSettings;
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
        height: consoleButtonSize.height,
        child: IconButton(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          tooltip: context.t(label),
          onPressed: onPressed,
          color: color,
          icon: SheetIcon(icon),
        ),
      );
      return WatercolourBar(
        child: Row(
          children: [
            headerButton('Back to group', SheetGlyph.back, onGroup),
            headerButton('Home', SheetGlyph.home, onHome),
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
            headerButton('Parts guide', SheetGlyph.book, onParts),
            headerButton('Settings', SheetGlyph.settings, onSettings),
          ],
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
  String speedLabel = 'Normal',
  SheetGlyph speedIcon = SheetGlyph.normal,
  VoidCallback? onSpeed,
  String resetLabel = 'Reset',
  VoidCallback? onReset,
  VoidCallback? onUndo,
  VoidCallback? onRedo,
  VoidCallback? onErase,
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
  return [
    button(playLabel, playIcon, onPlay, primary: true),
    button(speedLabel, SheetIcon(speedIcon), onSpeed),
    button(resetLabel, const SheetIcon(SheetGlyph.reset), onReset),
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
    this.fillPlayingArea = false,
    required this.header,
    required this.panel,
    required this.title,
    this.status,
    this.titleAccent = SheetStyle.fiberJacket,
    required this.tray,
    this.lessonTarget,
    this.cellCenter,
    this.trayRegionKey,
    required this.tools,
  });
  final String title;
  final Color? boardColor;
  final bool fillPlayingArea;
  final Widget? status;
  final Color titleAccent;
  final math.Point<int>? lessonTarget;
  final Offset Function(Size, math.Point<int>)? cellCenter;
  final Key? trayRegionKey;
  final Widget Function(bool zoomed) board;
  final Widget header, panel, tray;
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
          final width = math.min(
            safeWidth * .50,
            math.max(
              safeWidth < 600 ? 4 * consoleButtonSize.width : 198.0,
              safeWidth / 3,
            ),
          );
          return BoardViewport(
            lessonTarget: lessonTarget,
            cellCenter: cellCenter,
            board: board,
            layout: (viewport, zoom) => Row(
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
                        padding: fillPlayingArea
                            ? EdgeInsets.fromLTRB(insets.left, insets.top, 0, insets.bottom)
                            : EdgeInsets.symmetric(
                                horizontal: insets.left,
                                vertical: math.max(insets.top, insets.bottom),
                              ),
                        child: viewport,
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
                            child: _info(context, zoom),
                          ),
                        ),
                      ],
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

  Widget _info(BuildContext context, Widget zoom) {
    const gap = 8.0;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: gap),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: LayoutBuilder(
                builder: (context, available) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: math.max(
                          available.maxHeight * .42,
                          // Reserve the tray heading, insets and one full touch target.
                          available.maxHeight -
                              gap -
                              MediaQuery.textScalerOf(context).scale(21) -
                              20 -
                              PartsTray.tileHeight,
                        ),
                      ),
                      child: SingleChildScrollView(
                        key: const ValueKey('puzzle-brief-frame'),
                        child: CustomPaint(
                          painter: SheetPanelFrame(context.sheet),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SheetSectionLabel(
                                title,
                                trailing: status,
                                accent: titleAccent,
                              ),
                              panel,
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: gap),
                    Expanded(
                      key: trayRegionKey,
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
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: gap),
          _ToolStrip(tools: tools, zoom: zoom),
        ],
      ),
    );
  }
}

class _ToolStrip extends StatelessWidget {
  const _ToolStrip({required this.tools, required this.zoom});
  final List<IconButton> tools;
  final Widget zoom;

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
                for (final button in tools.skip(1)) Expanded(child: button),
                SizedBox(width: edge, child: zoom),
              ],
            );
          },
        ),
      ),
    );
  }
}
