import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

enum PuzzleResult {
  passed('APPROVED', 'Puzzle solved'),
  failed('FAILED', 'Puzzle failed');

  const PuzzleResult(this.label, this.announcement);

  final String label;
  final String announcement;
}

/// An ink stamp on a drawing or notebook, and a status plate on a console.
class PuzzleResultStamp extends StatelessWidget {
  const PuzzleResultStamp(this.result, {super.key});

  final PuzzleResult result;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final passed = result == PuzzleResult.passed;
    final ink = passed ? sheet.approval : sheet.stamp;
    final glass = sheet == SheetStyle.glass;
    final hardware =
        sheet == SheetStyle.brass || sheet == SheetStyle.harborWorkshop;
    final printed = !glass && !hardware;
    return Padding(
      // Leave room for the tilted corners of the ink stamp.
      padding: EdgeInsets.symmetric(horizontal: 3, vertical: printed ? 6 : 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Transform.rotate(
          angle: printed ? -.07 : 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: glass ? ink.withValues(alpha: .10) : null,
              gradient: hardware
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.alphaBlend(
                          sheet.fineRule.withValues(alpha: .22),
                          sheet.paper,
                        ),
                        sheet.paper,
                      ],
                    )
                  : null,
              border: Border.all(
                color: hardware ? sheet.fineRule : ink,
                width: printed ? 1.4 : 1,
              ),
              borderRadius: printed ? null : BorderRadius.circular(3),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  if (!printed)
                    ExcludeSemantics(
                      child: Icon(
                        passed ? Icons.check : Icons.close,
                        size: 14,
                        color: ink,
                      ),
                    ),
                  Text(
                    context.t(result.label),
                    style: draftingLettering(
                      15,
                      color: ink,
                      spacing: 1.25,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
