import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// Keep the same inventory slots across sheets, including single-part lessons.
class PartsTray extends StatelessWidget {
  const PartsTray({super.key, required this.stock, required this.parts});
  final Map<String, int?> stock;
  final List<Widget> parts;
  static const tileHeight = 34.0;
  static const glyphSize = 26.0;
  static final countStyle = draftingLettering(
    13,
    spacing: 0,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static Color lockedSurface(SheetStyle sheet) =>
      Color.alphaBlend(sheet.faint.withValues(alpha: .15), sheet.paper);

  static BorderSide slotBorder(SheetStyle sheet, {required bool selected}) {
    if (sheet.usesWatercolourPaper) {
      return BorderSide(color: selected ? sheet.ink : sheet.fineRule);
    }
    return BorderSide(color: selected ? SheetStyle.fittingInk : sheet.grid);
  }

  static final labelStyle = draftingLettering(15, spacing: .05);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final measure = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      const gap = 2.0;
      const inset = 7.0;
      double minWidth = 0;
      for (final entry in stock.entries) {
        measure.text = TextSpan(
          children: [
            TextSpan(text: context.t(entry.key), style: labelStyle),
            if (entry.value != null)
              TextSpan(text: '×${entry.value}', style: countStyle),
          ],
        );
        measure.layout();
        minWidth = math.max(minWidth, glyphSize + 19 + measure.width.ceil());
      }
      measure.dispose();
      final columns = ((box.maxWidth - 2 * inset + gap) / (minWidth + gap))
          .floor()
          .clamp(1, 2);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 2),
          for (var i = 0; i < parts.length; i += columns)
            Padding(
              padding: EdgeInsets.only(
                left: inset,
                right: inset,
                bottom: i + columns < parts.length ? gap : 0,
              ),
              child: Row(
                spacing: gap,
                children: [
                  for (var j = 0; j < columns; j++)
                    Expanded(
                      child: i + j < parts.length
                          ? parts[i + j]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// The same reading order for inventory in both themes.
class TrayPartFace extends StatelessWidget {
  const TrayPartFace({
    super.key,
    required this.symbol,
    required this.name,
    required this.enabled,
    this.count,
  });
  final Widget symbol;
  final String name;
  final bool enabled;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final ink = sheet.usesFiberConsole ? SheetStyle.fiberPlate : sheet.ink;
    return Row(
      spacing: 2,
      children: [
        SizedBox.square(
          dimension: PartsTray.glyphSize,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: .055),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: enabled ? symbol : Opacity(opacity: .38, child: symbol),
              ),
              if (!enabled)
                Align(
                  alignment: Alignment.bottomRight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: sheet.faint,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.lock, size: 10, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Text(
            context.t(name),
            style: PartsTray.labelStyle.copyWith(
              color: enabled ? ink : sheet.faint,
            ),
          ),
        ),
        if (count != null)
          DecoratedBox(
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: count == 0
                    ? BorderSide(color: sheet.faint)
                    : BorderSide.none,
              ),
              color: count == 0 ? sheet.paper : ink.withValues(alpha: .11),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: Text(
                '×$count',
                style: PartsTray.countStyle.copyWith(
                  color: enabled ? ink : sheet.faint,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
