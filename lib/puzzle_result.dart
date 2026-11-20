import 'dart:math' as math;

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
  const PuzzleResultStamp(this.result, {super.key}) : _opaqueBacking = false;

  const PuzzleResultStamp.approvalOverlay({super.key})
    : result = PuzzleResult.passed,
      _opaqueBacking = true;

  final PuzzleResult result;
  final bool _opaqueBacking;

  static const _labelInset = EdgeInsets.symmetric(horizontal: 9, vertical: 3);
  static const _iconSize = 14.0;
  static const _iconGap = 5.0;

  static EdgeInsets _clearance(bool printed) =>
      EdgeInsets.symmetric(horizontal: 3, vertical: printed ? 6 : 2);

  static bool _isPrinted(SheetStyle sheet) =>
      sheet != SheetStyle.glass &&
      sheet != SheetStyle.brass &&
      sheet != SheetStyle.harborWorkshop;

  TextStyle _labelStyle(SheetStyle sheet) => draftingLettering(
    _opaqueBacking ? 18 : 15,
    color: result == PuzzleResult.passed ? sheet.approval : sheet.stamp,
    spacing: 1.25,
    weight: FontWeight.w600,
  );

  Size _sizeAtWidth(BuildContext context, double maxWidth) {
    final printed = _isPrinted(context.sheet);
    final painter = _textPainter(
      context,
      context.t(result.label),
      _labelStyle(context.sheet),
    )..layout();
    final content = Size(
      painter.width +
          _labelInset.horizontal +
          (printed ? 0 : _iconSize + _iconGap),
      math.max(painter.height, printed ? 0.0 : _iconSize) +
          _labelInset.vertical,
    );
    painter.dispose();
    final clearance = _clearance(printed);
    final width = math.min(maxWidth, content.width + clearance.horizontal);
    final scale = math.max(0, width - clearance.horizontal) / content.width;
    return Size(width, content.height * scale + clearance.vertical);
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final passed = result == PuzzleResult.passed;
    final ink = passed ? sheet.approval : sheet.stamp;
    final glass = sheet == SheetStyle.glass;
    final hardware =
        sheet == SheetStyle.brass || sheet == SheetStyle.harborWorkshop;
    final printed = _isPrinted(sheet);
    final tint = glass ? ink.withValues(alpha: .10) : Colors.transparent;
    return Padding(
      // Leave room for the tilted corners of the ink stamp.
      padding: _clearance(printed),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Transform.rotate(
          angle: printed ? -.07 : 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _opaqueBacking
                  ? Color.alphaBlend(tint, sheet.paper)
                  : tint,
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
              padding: _labelInset,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: _iconGap,
                children: [
                  if (!printed)
                    ExcludeSemantics(
                      child: Icon(
                        passed ? Icons.check : Icons.close,
                        size: _iconSize,
                        color: ink,
                      ),
                    ),
                  Text(context.t(result.label), style: _labelStyle(sheet)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PuzzleFailureRow extends StatelessWidget {
  const PuzzleFailureRow(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final explanation = context.t(message);
    final style = draftingLettering(13, color: sheet.ink, spacing: .3);
    return Semantics(
      liveRegion: true,
      label: '${context.t(PuzzleResult.failed.label)}. $explanation',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: sheet.fineRule, width: .7)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(usesLargeText(context) ? 8 : 5, 4, 8, 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const stamp = PuzzleResultStamp(PuzzleResult.failed);
              const gap = 6.0;
              final size = stamp._sizeAtWidth(
                context,
                constraints.maxWidth * .43,
              );
              final besideWidth = constraints.maxWidth - size.width - gap;
              final split = _endBesideStamp(
                context,
                explanation,
                style,
                width: besideWidth,
                height: size.height,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: gap,
                    children: [
                      Expanded(
                        child: Text(
                          explanation.substring(0, split).trimRight(),
                          style: style,
                        ),
                      ),
                      SizedBox(width: size.width, child: stamp),
                    ],
                  ),
                  if (split < explanation.length)
                    Text(explanation.substring(split).trimLeft(), style: style),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// Measure at the width beside the stamp, then let the remaining lines use the
// whole row. Split at Flutter's line boundary so words and glyphs stay intact.
int _endBesideStamp(
  BuildContext context,
  String text,
  TextStyle style, {
  required double width,
  required double height,
}) {
  final painter = _textPainter(context, text, style)..layout(maxWidth: width);
  final line = painter.computeLineMetrics().lastWhere(
    (line) => line.baseline - line.ascent < height,
  );
  final position = painter.getPositionForOffset(Offset(0, line.baseline));
  final end = painter.getLineBoundary(position).end;
  painter.dispose();
  return end;
}

TextPainter _textPainter(BuildContext context, String text, TextStyle style) {
  final defaults = DefaultTextStyle.of(context);
  return TextPainter(
    text: TextSpan(text: text, style: defaults.style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
    textHeightBehavior: defaults.textHeightBehavior,
    textWidthBasis: defaults.textWidthBasis,
  );
}
