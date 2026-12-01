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
    required this.awards,
    required this.header,
    required this.panel,
    required this.title,
    required this.tray,
    required this.counter,
    this.lessonTarget,
    required this.coordinates,
    required this.tools,
  });
  final Widget counter;
  final String title;
  final math.Point<int>? lessonTarget;
  final BoardCoordinates coordinates;
  final Widget Function(bool zoomed) board;
  final Widget awards, header, panel, tray, tools;
  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: LayoutBuilder(
      builder: (context, safe) => DraftingSheet(
        frame: WatercolourRule(context.sheet.ink, width: .65),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow = safe.maxWidth < 600;
            final gap = narrow ? 4.0 : 5.0;
            final margins = narrow
                ? BoardViewport.draftingMargins.copyWith(left: 18)
                : BoardViewport.draftingMargins;
            final target = safe.maxWidth * 2 / 3 + margins.horizontal;
            final toolbarWidth = 4 * consoleButtonSize.width;
            final width = math.max(toolbarWidth, box.maxWidth - target - gap);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: BoardViewport(
                    margins: margins,
                    awards: awards,
                    counter: counter,
                    coordinates: coordinates,
                    lessonTarget: lessonTarget,
                    board: board,
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: BoardViewport.frameInset),
                      header,
                      const SizedBox(height: 16),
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
                                      child: SheetSectionLabel(title),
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
                              const SizedBox(height: 8),
                              ConstrainedBox(
                                // Fit the tray before allocating the brief's
                                // scroll viewport. Reserve room for both on
                                // short screens with enlarged lettering.
                                constraints: BoxConstraints(
                                  maxHeight:
                                      available.maxHeight -
                                      math.min(
                                        100.0,
                                        available.maxHeight * .45,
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
                                top: 9,
                                bottom: 9,
                                child: CustomPaint(
                                  key: const ValueKey('edit-toolbar-frame'),
                                  painter: WatercolourRule(
                                    context.sheet.ink,
                                    columns: 4,
                                  ),
                                ),
                              ),
                              tools,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
