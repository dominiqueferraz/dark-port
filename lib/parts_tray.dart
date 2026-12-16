import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// Measure against the initial inventory so returning parts keep the same column widths.
class PartsTray extends StatelessWidget {
  const PartsTray({
    super.key,
    required this.stock,
    required this.parts,
    required this.belowBoard,
  });
  final bool belowBoard;
  final Iterable<int> stock;
  final List<Widget> parts;
  static const tileHeight = 44.0;
  static const _gap = 2.0;
  static const _inset = 3.0;
  static const _maxRows = 3;

  /// Leave enough room for the full opening inventory at 44 points per tile.
  static double minimumLowerWidth(int count) =>
      2 * _inset +
      ((count + _maxRows - 1) ~/ _maxRows) * (tileHeight + _gap) -
      _gap;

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
      final scaler = MediaQuery.textScalerOf(context);
      final digits = stock.fold(0, math.max<int>).toString().length;
      // Allow half an em for each condensed count character, including ×.
      final countWidth = (digits + 1) * scaler.scale(countStyle.fontSize!) / 2;
      final minWidth = math.max(
        tileHeight,
        2 * tilePadding + glyphSize + countGap + countWidth,
      );
      final available = box.maxWidth - 2 * _inset + _gap;
      final capacity = (available / (minWidth + _gap)).floor();
      final twoRows = (stock.length + 1) ~/ 2;
      // Balance a crowded lower tray over three rows. The console reserves
      // space for full touch targets even when enlarged counts need to fit.
      final columns = belowBoard
          ? math.max(
              4,
              twoRows <= capacity
                  ? twoRows
                  : (stock.length + _maxRows - 1) ~/ _maxRows,
            )
          : capacity.clamp(1, 4);
      final grid = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: belowBoard ? 1 : _gap,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (parts.isEmpty) const SizedBox(height: 34),
          for (var i = 0; i < parts.length; i += columns)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _inset),
              child: Row(
                spacing: _gap,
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
      if (belowBoard) return grid;
      return SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.only(bottom: 7),
        child: grid,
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
    final ink = sheet.headingInk;
    final enamelSelection = sheet.usesEnamel && selected && !sheet.isDark;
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
            child: enabled
                ? symbol
                : Opacity(opacity: sheet.isDark ? .58 : .38, child: symbol),
          ),
          if (count != null)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '×$count',
                  style: PartsTray.countStyle.copyWith(
                    color: enamelSelection
                        ? sheet.paper
                        : enabled
                        ? ink
                        : sheet.faint,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
