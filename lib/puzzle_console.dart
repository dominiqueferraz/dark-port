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
    required this.tray,
    required this.counter,
    this.lessonTarget,
    required this.coordinates,
    required this.tools,
  });
  final Widget counter;
  final math.Point<int>? lessonTarget;
  final BoardCoordinates coordinates;
  final Widget board, awards, header, panel, tray, tools;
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
                      SizedBox(
                        height: width < 180
                            ? 4
                            : BoardViewport.draftingMargins.top,
                      ),
                      header,
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(child: panel),
                      ),
                      Divider(height: 1, color: context.sheet.fineRule),
                      Expanded(
                        flex: 6,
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
