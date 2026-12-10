import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

class OutputReadout extends StatelessWidget {
  const OutputReadout({super.key, required this.target, required this.filled});

  final List<int> target;
  final int filled;

  @override
  Widget build(BuildContext context) {
    return GoalBits(
      target,
      filled: filled,
      label: context.t('OUT target: {digits}', {'digits': target.join(', ')}),
    );
  }
}

class GoalBits extends StatelessWidget {
  const GoalBits(this.digits, {super.key, required this.filled, this.label});
  final List<int> digits;
  final int filled;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label ?? digits.join(', '),
      value: context.t('{filled} of {total} recorded', {
        'filled': filled,
        'total': digits.length,
      }),
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final (i, digit) in digits.indexed)
            PuzzleDigitSocket(digit, filled: i < filled),
        ],
      ),
    );
  }
}

class PuzzleDigitSocket extends StatelessWidget {
  static const double diameter = 16;

  const PuzzleDigitSocket(this.digit, {super.key, required this.filled});
  final int digit;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final fill = sheet.signalInk;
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
