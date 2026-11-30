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
    child: DraftingSheet(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math
              .max(232.0, (box.maxWidth - DraftingSheetFrame.panelGap) * .30)
              .clamp(0.0, box.maxWidth * .47);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: BoardViewport(
                  awards: awards,
                  counter: counter,
                  coordinates: coordinates,
                  lessonTarget: lessonTarget,
                  child: board,
                ),
              ),
              const SizedBox(width: DraftingSheetFrame.panelGap),
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: BoardViewport.draftingMargins.top),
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
  );
}
