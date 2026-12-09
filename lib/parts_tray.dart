import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// Measure against the initial inventory so returning parts keep the same column widths.
class PartsTray extends StatelessWidget {
  const PartsTray({super.key, required this.stock, required this.parts});
  final Iterable<int> stock;
  final List<Widget> parts;
  static const tileHeight = 44.0;
  static const glyphSize = 22.0;
  static const tilePadding = 2.0;
  static const countGap = 2.0;
  static final countStyle = draftingLettering(
    13,
    spacing: 0,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 2.0;
      const inset = 3.0;
      final scaler = MediaQuery.textScalerOf(context);
      final digits = stock.fold(0, math.max<int>).toString().length;
      // Allow half an em for each condensed count character, including ×.
      final countWidth = (digits + 1) * scaler.scale(countStyle.fontSize!) / 2;
      final minWidth = math.max(
        tileHeight,
        2 * tilePadding + glyphSize + countGap + countWidth,
      );
      final columns = ((box.maxWidth - 2 * inset + gap) / (minWidth + gap))
          .floor()
          .clamp(1, 4);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 2),
          // Keep a shallow drop target when the last tile leaves the tray.
          if (parts.isEmpty) const SizedBox(height: 34),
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
    this.selected = false,
  });
  final Widget symbol;
  final String name;
  final bool enabled, selected;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final ink = sheet.usesFiberConsole ? SheetStyle.fiberPlate : sheet.ink;
    final enamelSelection = sheet.usesEnamel && selected;
    return Semantics(
      label: context.t(name),
      value: count?.toString(),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: PartsTray.countGap,
        children: [
          SizedBox.square(
            dimension: PartsTray.glyphSize,
            child: enabled ? symbol : Opacity(opacity: .38, child: symbol),
          ),
          if (count != null)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '×$count',
                  style: PartsTray.countStyle.copyWith(
                    color: enamelSelection ? sheet.paper : enabled ? ink : sheet.faint,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
