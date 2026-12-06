import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';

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
  final List<Widget> tools;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final fiber = sheet.usesFiberConsole;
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
                  Expanded(child: SafeArea(right: false, child: viewport)),
                  SizedBox(
                    width: width + insets.right,
                    child: DecoratedBox(
                      key: const ValueKey('puzzle-info'),
                      decoration: BoxDecoration(
                        color: fiber
                            ? sheet.paper
                            : sheet.paper.withValues(alpha: .93),
                        border: Border(left: BorderSide(color: sheet.fineRule)),
                      ),
                      child: SafeArea(
                        left: false,
                        child: DefaultTextStyle.merge(
                          style: TextStyle(color: sheet.ink),
                          child: _info(context, zoom),
                        ),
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
    final toolCount = tools.length + 1;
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
                        available.maxHeight -
                            gap -
                            MediaQuery.textScalerOf(context).scale(25) -
                            (context.sheet.usesWatercolourPaper ? 52 : 44),
                      ),
                    ),
                    child: SingleChildScrollView(
                      key: const ValueKey('puzzle-brief-frame'),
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
                  const SizedBox(height: gap),
                  Expanded(
                    key: trayRegionKey,
                    child: Column(
                      key: const ValueKey('tray-frame'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SheetSectionLabel(
                          context.t('Tray'),
                          accent: SheetStyle.fittingInk,
                        ),
                        Flexible(child: SingleChildScrollView(child: tray)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: SizedBox(
              width: toolCount * consoleButtonSize.width,
              height: 44,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    top: 9,
                    bottom: 9,
                    child: ColoredBox(
                      color: context.sheet.usesFiberConsole
                          ? SheetStyle.fiberPanel
                          : Colors.transparent,
                      child: CustomPaint(
                        key: const ValueKey('edit-toolbar-frame'),
                        painter: SheetRule(context.sheet, columns: toolCount),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...tools,
                      Expanded(child: zoom),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperGrain extends CustomPainter {
  const _PaperGrain();

  @override
  void paint(Canvas canvas, Size size) =>
      WatercolourArt.paintPaperGrain(canvas, Offset.zero & size);

  @override
  bool shouldRepaint(_PaperGrain oldDelegate) => false;
}
