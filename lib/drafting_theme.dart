import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'localization.dart';
import 'sheet_style.dart';

/// Drawing lettering. Without a color it inherits the sheet's ink.
TextStyle draftingLettering(
  double size, {
  Color? color,
  double spacing = 1.1,
  FontWeight weight = FontWeight.w500,
}) => TextStyle(
  fontFamily: 'DINish Condensed',
  fontFamilyFallback: const ['monospace'],
  fontSize: size,
  fontWeight: weight,
  letterSpacing: spacing,
  height: 1.2,
  color: color,
);

final draftingControlLettering = draftingLettering(14, spacing: .35);

bool usesLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) >= 17.5;

/// The style's paper behind [child], with its ink as the text colour.
class DraftingPaper extends StatelessWidget {
  const DraftingPaper({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return SheetBackground(
      style: sheet,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: sheet.ink),
        child: IconTheme.merge(
          data: IconThemeData(color: sheet.ink),
          child: child,
        ),
      ),
    );
  }
}

/// A drawing-sheet border: a thin trim line around a heavy frame line.
class DraftingSheetFrame extends CustomPainter {
  const DraftingSheetFrame(this.ink, {required this.trim});

  final Color ink;
  final Color trim;

  /// Inner edge of the heavy frame line, measured from the sheet's edge.
  static const frameEdge = 5.8;

  /// Paper kept clear on each side of the info panel in a lesson sheet:
  /// between the drawing and the panel, and between the panel and frame.
  static const panelGap = 14.0;

  /// Space between the heavy frame line and a sheet's contents.
  static const contentPadding = EdgeInsets.fromLTRB(
    13,
    13,
    frameEdge + panelGap,
    13,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds.deflate(.5),
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6,
    );
    canvas.drawRect(
      bounds.deflate(frameEdge - .8),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(DraftingSheetFrame oldDelegate) =>
      ink != oldDelegate.ink || trim != oldDelegate.trim;
}

/// A whole screen drawn as one sheet inside a frame.
class DraftingSheet extends StatelessWidget {
  const DraftingSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
    child: CustomPaint(
      painter: DraftingSheetFrame(
        context.sheet.ink,
        trim: context.sheet.fineRule,
      ),
      child: Padding(padding: DraftingSheetFrame.contentPadding, child: child),
    ),
  );
}

/// A ruled line between toolbar cells.
class DraftingCellDivider extends StatelessWidget {
  const DraftingCellDivider({super.key, this.width = .9});

  final double width;

  @override
  Widget build(BuildContext context) => VerticalDivider(
    width: width,
    thickness: width,
    color: context.sheet.fineRule,
  );
}

/// Paints [text] centred on [center] in drawing lettering.
void paintLettering(
  Canvas canvas,
  String text,
  Offset center, {
  double size = 10,
  required Color color,
}) {
  final painter = layoutDraftingLettering(text, size: size, color: color);
  painter.paint(canvas, center - painter.size.center(Offset.zero));
  painter.dispose();
}

TextPainter layoutDraftingLettering(
  String text, {
  required double size,
  required Color color,
}) => TextPainter(
  text: TextSpan(
    text: text,
    style: draftingLettering(size, color: color, spacing: .4),
  ),
  textDirection: TextDirection.ltr,
)..layout();

enum DraftingStatus {
  inProgress('IN PROGRESS'),
  approved('APPROVED'),
  failed('FAILED');

  const DraftingStatus(this.label);

  final String label;
}

/// The lesson's title block, stamped when the drawing is approved or fails.
class DraftingTitleBlock extends StatelessWidget {
  const DraftingTitleBlock({
    super.key,
    required this.title,
    required this.sheet,
    required this.status,
    this.goal,
    this.goalAction,
  });

  final String title;
  final String sheet;
  final DraftingStatus status;
  final String? goal;
  final Widget? goalAction;

  Widget _cell(
    BuildContext context,
    String? label,
    String value, {
    double size = 12,
    double spacing = .6,
  }) {
    final large = usesLargeText(context);
    final text = Text(
      value,
      textAlign: label == null ? TextAlign.center : TextAlign.start,
      style: draftingLettering(
        size,
        color: context.sheet.ink,
        spacing: spacing,
        weight: FontWeight.w600,
      ).copyWith(height: large ? 1.15 : 1),
      maxLines: large ? null : 1,
    );
    return _field(
      context,
      label,
      large
          ? text
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: text,
            ),
    );
  }

  Widget _field(
    BuildContext context,
    String? label,
    Widget value, {
    EdgeInsets? padding,
  }) {
    final large = usesLargeText(context);
    return Padding(
      padding:
          padding ??
          (large
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5)
              : const EdgeInsets.symmetric(horizontal: 5, vertical: 2)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            Text(
              label,
              style: draftingLettering(
                10,
                color: context.sheet.faint,
              ).copyWith(height: 1),
            ),
            SizedBox(height: large ? 3 : 1),
          ],
          value,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.ink;
    final approved = status == DraftingStatus.approved;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border.all(color: ink, width: 1.6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cell(
            context,
            context.t('TITLE'),
            title.toUpperCase(),
            size: 15,
            spacing: .9,
          ),
          Semantics(
            container: true,
            liveRegion: status == DraftingStatus.failed,
            label: context.t('Sheet {sheet}, {status}', {
              'sheet': sheet,
              'status': context.t(status.label).toLowerCase(),
            }),
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: context.sheet.fineRule, width: .7),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 4,
                      child: _cell(context, context.t('SHEET'), sheet),
                    ),
                    const DraftingCellDivider(width: .7),
                    Expanded(
                      flex: 3,
                      child: _cell(
                        context,
                        context.t('REV'),
                        approved ? 'B' : 'A',
                      ),
                    ),
                    const DraftingCellDivider(width: .7),
                    Expanded(
                      flex: 5,
                      child: status == DraftingStatus.inProgress
                          ? Center(
                              child: _cell(
                                context,
                                null,
                                context.t(status.label),
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Center(
                                child: SizedBox(
                                  height: usesLargeText(context) ? null : 22,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: _StatusStamp(
                                      key: ValueKey(status),
                                      label: context.t(status.label),
                                      color: approved
                                          ? context.sheet.approval
                                          : context.sheet.stamp,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (goal case final goal?) _goalRow(context, goal),
        ],
      ),
    );
  }

  Widget _goalRow(BuildContext context, String goal) => DecoratedBox(
    key: const ValueKey('puzzle-objective'),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.sheet.fineRule, width: .7)),
    ),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _field(
              context,
              context.t('GOAL'),
              Text(
                goal,
                style: draftingLettering(
                  12,
                  color: context.sheet.ink,
                  spacing: .3,
                ).copyWith(height: 1.15),
              ),
              padding: EdgeInsets.fromLTRB(
                usesLargeText(context) ? 8 : 5,
                6,
                8,
                6,
              ),
            ),
          ),
          if (goalAction case final action?) ...[
            const DraftingCellDivider(width: .7),
            Align(alignment: Alignment.topCenter, child: action),
          ],
        ],
      ),
    ),
  );
}

class _StatusStamp extends StatelessWidget {
  const _StatusStamp({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .65, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      builder: (context, scale, child) => Opacity(
        opacity: ((scale - .65) / .35).clamp(0.0, 1.0),
        child: Transform.scale(scale: scale, child: child),
      ),
      // Leave room for the rotated corners inside the status cell.
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 3),
        child: Transform.rotate(
          angle: -4 * math.pi / 180,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: usesLargeText(context) ? 6 : 4,
              vertical: usesLargeText(context) ? 2 : 1,
            ),
            decoration: BoxDecoration(border: Border.all(color: color)),
            child: Text(
              label,
              style: draftingLettering(
                11,
                color: color,
                spacing: .5,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
