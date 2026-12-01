import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'sheet_style.dart';

class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.board,
    required this.awards,
    required this.header,
    required this.panel,
    required this.vignette,
    required this.tray,
    required this.counter,
    this.lessonTarget,
    required this.coordinates,
    required this.tools,
  });
  final Widget counter;
  final math.Point<int>? lessonTarget;
  final BoardCoordinates coordinates;
  final Widget board, awards, header, panel, vignette, tray, tools;
  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: LayoutBuilder(
      builder: (context, safe) => DraftingSheet(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow = safe.maxWidth < 600;
            final gap = narrow ? 7.0 : 10.0;
            final margins = narrow
                ? BoardViewport.draftingMargins.copyWith(left: 18)
                : BoardViewport.draftingMargins;
            final target = safe.maxWidth * 2 / 3 + margins.horizontal;
            final width = math.max(
              narrow ? 132.0 : 152.0,
              box.maxWidth - target - gap,
            );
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
                    child: board,
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 4),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: context.sheet.fineRule,
                            width: .8,
                          ),
                        ),
                        child: header,
                      ),
                      const SizedBox(height: 3),
                      Expanded(
                        flex: 9,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: context.sheet.fineRule,
                              width: .8,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: CustomScrollView(
                            slivers: [
                              SliverToBoxAdapter(child: panel),
                              SliverLayoutBuilder(
                                builder: (context, box) {
                                  final spare =
                                      box.viewportMainAxisExtent -
                                      box.precedingScrollExtent;
                                  return SliverToBoxAdapter(
                                    child: spare < 32
                                        ? const SizedBox.shrink()
                                        : SizedBox(
                                            height: math.min(spare, 100),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    6,
                                                    3,
                                                    6,
                                                    3,
                                                  ),
                                              child: vignette,
                                            ),
                                          ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(child: tray),
                      ),
                      Divider(height: 1, color: context.sheet.fineRule),
                      tools,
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
