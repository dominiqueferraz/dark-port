import 'package:material_ui/material_ui.dart';

import 'localization.dart';
import 'sheet_style.dart';
import 'sheet_rules.dart';

/// Drawing lettering. Without a color it inherits the sheet's ink.
TextStyle draftingLettering(
  double size, {
  Color? color,
  double spacing = 1.1,
  FontWeight weight = FontWeight.w500,
  bool fraction = false,
}) => TextStyle(
  fontFamily: 'DINish Condensed',
  fontFamilyFallback: const ['monospace'],
  fontSize: size,
  fontWeight: weight,
  letterSpacing: fraction ? 0 : spacing,
  fontFeatures: fraction ? const [FontFeature.enable('frac')] : null,
  height: 1.2,
  color: color,
);

final draftingControlLettering = draftingLettering(14, spacing: .35);

/// Stroke width for the Workshop's exposed light paths, before any contrast
/// outline. The quadratic scale keeps a half-power branch visibly finer while
/// preserving a readable minimum for cascaded splits.
double workshopBeamWidth(double strength) {
  final power = strength.clamp(0.0, 1.0);
  return 1 + 4 * power * power;
}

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
  const DraftingSheetFrame(this.sheet);

  final SheetStyle sheet;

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
    if (sheet.usesEnamel) {
      EnamelSignRim(sheet).paint(canvas, size);
      return;
    }
    if (sheet.usesFiberConsole) {
      canvas.save();
      canvas.translate(3, 3);
      SheetPanelFrame(sheet)
          .paint(canvas, Size(size.width - 6, size.height - 6));
      canvas.restore();
      return;
    }
    // The Harbor workbench artwork includes its own metal rim and fasteners.
    if (sheet == SheetStyle.harborWorkshop) return;
    final bounds = Offset.zero & size;
    if (sheet == SheetStyle.brass) {
      final hull = RRect.fromRectAndRadius(
        bounds.deflate(3),
        const Radius.circular(9),
      );
      canvas.drawRRect(
        hull,
        Paint()
          ..color = const Color(0xff10181c)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4,
      );
      canvas.drawRRect(
        hull,
        Paint()
          ..color = sheet.fineRule
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      return;
    }
    canvas.drawRect(
      bounds.deflate(.5),
      Paint()
        ..color = sheet.fineRule
        ..style = PaintingStyle.stroke
        ..strokeWidth = .6,
    );
    canvas.drawRect(
      bounds.deflate(frameEdge - .8),
      Paint()
        ..color = sheet.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(DraftingSheetFrame oldDelegate) =>
      sheet != oldDelegate.sheet;
}

/// A whole screen drawn as one sheet inside a frame.
class DraftingSheet extends StatelessWidget {
  const DraftingSheet({
    super.key,
    required this.child,
    this.contentPadding = DraftingSheetFrame.contentPadding,
    this.frame,
  });

  final Widget child;
  final EdgeInsets contentPadding;
  final CustomPainter? frame;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: 8,
      vertical: context.sheet.verticalFrameInset(
        MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical,
      ),
    ),
    child: CustomPaint(
      painter: frame ?? DraftingSheetFrame(context.sheet),
      child: SafeArea(
        left: false,
        right: false,
        minimum: contentPadding,
        child: child,
      ),
    ),
  );
}

/// A ruled line between toolbar cells.
class DraftingCellDivider extends StatelessWidget {
  const DraftingCellDivider({super.key, this.width = .9, this.indent = 0});

  final double width, indent;

  @override
  Widget build(BuildContext context) => VerticalDivider(
    width: width,
    thickness: width,
    indent: indent,
    endIndent: indent,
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
  double? maxWidth,
  FontWeight weight = FontWeight.w500,
}) {
  final painter = layoutDraftingLettering(
    text,
    size: size,
    color: color,
    weight: weight,
  );
  if (maxWidth != null && painter.width > maxWidth) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(maxWidth / painter.width);
    painter.paint(canvas, -painter.size.center(Offset.zero));
    canvas.restore();
  } else {
    painter.paint(canvas, center - painter.size.center(Offset.zero));
  }
  painter.dispose();
}

TextPainter layoutDraftingLettering(
  String text, {
  required double size,
  required Color color,
  FontWeight weight = FontWeight.w500,
}) => TextPainter(
  text: TextSpan(
    text: text,
    style: draftingLettering(size, color: color, spacing: .4, weight: weight),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// The lesson's title, sheet number and goal.
class DraftingTitleBlock extends StatelessWidget {
  const DraftingTitleBlock({
    super.key,
    required this.title,
    required this.sheet,
    this.goal,
    this.goalAction,
    this.goalStamp,
    this.goalFooter,
    this.goalFontSize = 12,
  });

  final String title;
  final String sheet;
  final String? goal;
  final Widget? goalAction;
  final Widget? goalStamp;
  final Widget? goalFooter;
  final double goalFontSize;

  Widget _cell(
    BuildContext context,
    String label,
    String value, {
    double size = 12,
    double spacing = .6,
  }) {
    final large = usesLargeText(context);
    final text = Text(
      value,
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
    String label,
    Widget value, {
    EdgeInsets? padding,
    Widget? stamp,
  }) {
    final large = usesLargeText(context);
    final field = Padding(
      padding:
          padding ??
          (large
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 5)
              : const EdgeInsets.symmetric(horizontal: 5, vertical: 2)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DraftingFieldHeading(label),
          SizedBox(height: large ? 3 : 1),
          value,
        ],
      ),
    );
    return DraftingStampOverlay(stamp: stamp, child: field);
  }

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.ink;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border.all(color: ink, width: 1.6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: _cell(
                    context,
                    context.t('TITLE'),
                    title.toUpperCase(),
                    size: 15,
                    spacing: .9,
                  ),
                ),
                const DraftingCellDivider(width: .7),
                Expanded(child: _cell(context, context.t('SHEET'), sheet)),
              ],
            ),
          ),
          if (goal case final goal?) _goalRow(context, goal),
          ?goalFooter,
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
                  goalFontSize,
                  color: context.sheet.ink,
                  spacing: .3,
                ).copyWith(height: 1.15),
              ),
              stamp: goalStamp,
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

class DraftingFieldHeading extends StatelessWidget {
  const DraftingFieldHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: draftingLettering(
      10,
      color: context.sheet.faint,
    ).copyWith(height: 1),
  );
}

class DraftingStampOverlay extends StatelessWidget {
  const DraftingStampOverlay({
    super.key,
    required this.stamp,
    required this.child,
  });

  final Widget? stamp;
  final Widget child;

  @override
  Widget build(BuildContext context) => stamp == null
      ? child
      : Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            Positioned.fill(
              child: FractionallySizedBox(
                widthFactor: .78,
                child: Center(child: stamp),
              ),
            ),
          ],
        );
}
