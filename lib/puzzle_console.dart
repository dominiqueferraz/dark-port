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
    required this.trayExpanded,
    required this.tools,
  });
  final bool trayExpanded;
  final Widget board, awards, header, panel, tray, tools;
  @override
  Widget build(BuildContext context) => DraftingScaffold(
    child: DraftingSheet(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math
              .max(214.0, box.maxWidth * .35)
              .clamp(0.0, box.maxWidth * .46);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BoardViewport(child: board),
                    Positioned(top: 2, left: 2, child: awards),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: context.sheet.grid,
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(child: panel),
                    ),
                    if (trayExpanded)
                      Expanded(
                        flex: 6,
                        child: SingleChildScrollView(child: tray),
                      )
                    else
                      tray,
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
