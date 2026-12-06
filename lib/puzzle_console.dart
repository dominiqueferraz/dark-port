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

class PuzzleNavigation extends StatelessWidget {
  const PuzzleNavigation({
    super.key,
    required this.number,
    required this.onHome,
    required this.onHelp,
    this.onParts,
    this.onSettings,
    this.onGroup,
    this.helpLabel = 'How to play',
    this.color,
  });
  final String number, helpLabel;
  final VoidCallback onHome, onHelp;
  final VoidCallback? onGroup, onParts, onSettings;
  final Color? color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cellWidth = math.min(
        (box.maxWidth - 38) / 5,
        consoleButtonSize.width,
      );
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
            headerButton(helpLabel, SheetGlyph.help, onHelp),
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
      body: CustomPaint(
        painter: sheet.usesWatercolourPaper ? const _PaperGrain() : null,
        child: LayoutBuilder(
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
                    child: SafeArea(
                      right: false,
                      // Balance the device insets around the board's centre.
                      // The info panel owns the physical right edge.
                      minimum: EdgeInsets.symmetric(
                        horizontal: insets.left,
                        vertical: math.max(insets.top, insets.bottom),
                      ),
                      child: viewport,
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
                                paperTint: const Color(0xff726c60),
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
      ),
    );
  }

  Widget _info(BuildContext context, Widget zoom) {
    const gap = 5.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: gap),
          Expanded(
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
                        painter: _ConsoleFrame(context.sheet),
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
                        painter: _ConsoleFrame(context.sheet),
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
    final count = tools.length + 1;
    final playColor = sheet.usesFiberConsole
        ? SheetStyle.fittingInk
        : sheet.alarmBeam;
    return Center(
      child: SizedBox(
        width: count * consoleButtonSize.width,
        height: 44,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final cell = bounds.maxWidth / count;
            final diameter = math.min(32.0, cell);
            // The cap centres coincide with the centres of the first and last touch targets.
            final inset = (cell - diameter) / 2;
            Widget cap(Color color) => Container(
              width: diameter - 6,
              height: diameter - 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            );
            return Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: SizedBox(
                    key: const ValueKey('edit-toolbar-frame'),
                    height: diameter,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: sheet.ink.withValues(alpha: .045),
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: sheet.fineRule.withValues(
                              alpha: sheet.usesWatercolourPaper ? .48 : 1,
                            ),
                            width: .7,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            cap(
                              tools.first.onPressed == null
                                  ? sheet.ink.withValues(alpha: .08)
                                  : playColor,
                            ),
                            cap(sheet.ink.withValues(alpha: .09)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final button in tools) Expanded(child: button),
                    Expanded(child: zoom),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The first contact and its angled track are taken from the board's fiber geometry.
class _ConsoleFrame extends CustomPainter {
  const _ConsoleFrame(this.sheet);
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.6);
    if (rect.shortestSide < 20) return;
    if (sheet.usesWatercolourPaper) {
      final band = Rect.fromLTWH(
        rect.left,
        rect.top,
        rect.width,
        math.min(32, rect.height),
      );
      WatercolourArt.paintTabWash(canvas, band);
      // Pale, broken pigment anchors the foot of the section to the paper.
      final foot = Path()
        ..moveTo(rect.left + 3, rect.bottom - 1)
        ..quadraticBezierTo(
          rect.center.dx,
          rect.bottom + .1,
          rect.right - 4,
          rect.bottom - 1.4,
        );
      final wash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .8)
        ..shader = LinearGradient(
          colors: [
            sheet.alarmBeam.withValues(alpha: .04),
            sheet.alarmBeam.withValues(alpha: .30),
            sheet.alarmBeam.withValues(alpha: .10),
            sheet.alarmBeam.withValues(alpha: 0),
          ],
        ).createShader(rect);
      canvas.drawPath(foot, wash);
      return;
    }
    const ink = SheetStyle.fittingInk;
    final outline = Path()
      ..moveTo(rect.left + 8, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - 8)
      ..lineTo(rect.right - 8, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + 8)
      ..close();
    final paint = Paint()..color = ink.withValues(alpha: .035);
    canvas.drawPath(outline, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = ink.withValues(alpha: .35);
    canvas.drawPath(outline, paint);
    final lead = Path()
      ..moveTo(rect.left, rect.top + 17)
      ..lineTo(rect.left, rect.top + 8)
      ..lineTo(rect.left + 8, rect.top)
      ..lineTo(rect.left + 32, rect.top);
    paint
      ..color = ink
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(lead, paint);
    canvas.drawCircle(
      Offset(rect.left + 32, rect.top),
      2,
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(_ConsoleFrame old) => sheet != old.sheet;
}

class _PaperGrain extends CustomPainter {
  const _PaperGrain();

  @override
  void paint(Canvas canvas, Size size) =>
      WatercolourArt.paintPaperGrain(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_PaperGrain oldDelegate) => false;
}
