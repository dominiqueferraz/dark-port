import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

class OutputReadout extends StatelessWidget {
  const OutputReadout({
    super.key,
    required this.target,
    required this.filled,
  });

  final List<int> target;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final color = sheet.usesFiberConsole ? SheetStyle.fittingInk : null;
    return Semantics(
      label: context.t('OUT target: {digits}', {'digits': target.join(', ')}),
      value: context.t('{filled} of {total} recorded', {
        'filled': filled,
        'total': target.length,
      }),
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 3,
        children: [
          Text('OUT', style: draftingLettering(15, spacing: .05)),
          for (final (i, digit) in target.indexed)
            PuzzleDigitSocket(digit, filled: i < filled, color: color),
        ],
      ),
    );
  }
}

class PuzzleDigitSocket extends StatelessWidget {
  static const double diameter = 16;

  const PuzzleDigitSocket(
    this.digit, {
    super.key,
    required this.filled,
    this.color,
  });
  final Color? color;
  final int digit;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final fill = color ?? sheet.approval;
    final scaler = MediaQuery.textScalerOf(context);
    final size = scaler.scale(diameter);
    final em = scaler.scale(13);

    // DINish Condensed SemiBold uses 1024 units per em. Both bit glyphs
    // centre 353.5 units above the baseline. The tabular 1 has 29 more
    // units of bearing on the right than on the left.
    final baseline = size / 2 + em * 353.5 / 1024;
    final bearingOffset = digit == 1 ? em * 14.5 / 1024 : 0.0;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? fill : sheet.paper,
          border: Border.all(color: filled ? fill : sheet.faint, width: 1.5),
        ),
        child: Baseline(
          baseline: baseline,
          baselineType: TextBaseline.alphabetic,
          child: Transform.translate(
            offset: Offset(bearingOffset, 0),
            child: SizedBox(
              width: size,
              child: Text(
                '$digit',
                textAlign: TextAlign.center,
                style: draftingLettering(
                  13,
                  spacing: 0,
                  weight: FontWeight.w600,
                  color: filled ? sheet.paper : sheet.ink,
                ).copyWith(
                  height: 1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
