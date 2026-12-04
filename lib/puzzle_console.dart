import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'watercolour_rules.dart';
import 'sheet_style.dart';

class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.board,
    required this.header,
    required this.panel,
    required this.title,
    this.status,
    required this.tray,
    this.lessonTarget,
    this.trayRegionKey,
    required this.coordinates,
    required this.coordinatesFirstRow,
    required this.tools,
  });
  final String title;
  final Widget? status;
  final math.Point<int>? lessonTarget;
  final Key? trayRegionKey;
  final BoardCoordinates coordinates;
  final int coordinatesFirstRow;
  final Widget Function(bool zoomed) board;
  final Widget header, panel, tray;
  final List<Widget> tools;
  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: LayoutBuilder(
      builder: (context, safe) => DraftingSheet(
        frame: WatercolourRule(context.sheet.ink, width: .65),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: LayoutBuilder(
          builder: (context, box) {
            const tabGap = 9.0;
            final narrow = safe.maxWidth < 600;
            final gap = narrow ? 4.0 : 5.0;
            final margins = narrow
                ? BoardViewport.draftingMargins.copyWith(left: 18)
                : BoardViewport.draftingMargins;
            final target = safe.maxWidth * 2 / 3 + margins.horizontal;
            final width = math.max(
              4 * consoleButtonSize.width,
              box.maxWidth - target - gap,
            );
            final toolCount = tools.length + 1;
            final toolbarWidth = math.min(
              width,
              toolCount * consoleButtonSize.width,
            );
            return BoardViewport(
              margins: margins,
              coordinates: coordinates,
              coordinatesFirstRow: coordinatesFirstRow,
              lessonTarget: lessonTarget,
              board: board,
              layout: (viewport, zoomButton) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: viewport),
                  SizedBox(width: gap),
                  SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: margins.top),
                        header,
                        const SizedBox(height: tabGap),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, available) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: CustomScrollView(
                                    key: const ValueKey('puzzle-brief-frame'),
                                    slivers: [
                                      SliverToBoxAdapter(
                                        child: SheetSectionLabel(
                                          title,
                                          trailing: status,
                                        ),
                                      ),
                                      SliverFillRemaining(
                                        hasScrollBody: false,
                                        child: CustomPaint(
                                          foregroundPainter: WatercolourRule(
                                            context.sheet.ink,
                                            radius: 3,
                                            openTop: true,
                                          ),
                                          child: panel,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: tabGap),
                                ConstrainedBox(
                                  key: trayRegionKey,
                                  // Fit the tray before allocating the brief's
                                  // scroll viewport. Reserve room for both on
                                  // short screens with enlarged lettering.
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        available.maxHeight -
                                        math.min(
                                          88.0,
                                          available.maxHeight * .40,
                                        ),
                                  ),
                                  child: Column(
                                    key: const ValueKey('tray-frame'),
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      SheetSectionLabel(context.t('Tray')),
                                      Flexible(
                                        child: CustomPaint(
                                          foregroundPainter: WatercolourRule(
                                            context.sheet.ink,
                                            radius: 3,
                                            openTop: true,
                                          ),
                                          child: SingleChildScrollView(
                                            child: tray,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: SizedBox(
                            width: toolbarWidth,
                            height: 44,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Positioned.fill(
                                  top: tabGap,
                                  bottom: tabGap,
                                  child: CustomPaint(
                                    key: const ValueKey('edit-toolbar-frame'),
                                    painter: WatercolourRule(
                                      context.sheet.ink,
                                      columns: toolCount,
                                    ),
                                  ),
                                ),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ...tools,
                                    Expanded(child: zoomButton),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
