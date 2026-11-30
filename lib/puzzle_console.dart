import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';

/// Shared landscape layout. The camera transforms only the board.
class PuzzleConsole extends StatelessWidget {
  const PuzzleConsole({
    super.key,
    required this.board,
    required this.header,
    required this.panel,
    required this.tray,
    required this.tools,
  });
  final Widget board, header, panel, tray, tools;
  @override
  Widget build(BuildContext context) => DraftingScaffold(
    balanceVerticalInsets: true,
    child: DraftingSheet(
      child: LayoutBuilder(
        builder: (context, box) {
          final panelWidth = math
              .max(218.0, box.maxWidth * .31)
              .clamp(0.0, box.maxWidth * .47);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DraftingSheetFrame.panelGap,
            children: [
              Expanded(child: BoardViewport(child: board)),
              SizedBox(
                width: panelWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Expanded(child: SingleChildScrollView(child: panel)),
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
