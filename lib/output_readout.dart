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
      child: switch (digits) {
        [] => const SizedBox.shrink(),
        [final digit] => Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: PuzzleDigitSocket(digit, filled: filled > 0),
        ),
        _ => LayoutBuilder(
          builder: (context, constraints) {
            final size = MediaQuery.textScalerOf(context)
                .scale(PuzzleDigitSocket.diameter);
            final columns = (constraints.maxWidth / size)
                .clamp(1, digits.length)
                .floor();
            final line = BorderSide(color: context.sheet.faint);
            return Wrap(
              children: [
                for (final (i, digit) in digits.indexed)
                  PuzzleDigitSocket(
                    digit,
                    filled: i < filled,
                    // Each shared edge is drawn by just one cell.
                    gridBorder: Border(
                      top: i < columns ? line : BorderSide.none,
                      left: i % columns == 0 ? line : BorderSide.none,
                      right: line,
                      bottom: line,
                    ),
                  ),
              ],
            );
          },
        ),
      },
    );
  }
}

class PuzzleDigitSocket extends StatelessWidget {
  static const double diameter = 20;
  static const double _fontSize = 16;

  const PuzzleDigitSocket(
    this.digit, {
    super.key,
    required this.filled,
    this.gridBorder,
  });
  final int digit;
  final bool filled;
  final Border? gridBorder;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final fill = sheet.signalInk;
    final scaler = MediaQuery.textScalerOf(context);
    final size = scaler.scale(diameter);
    final em = scaler.scale(_fontSize);

    // DINish Condensed SemiBold uses 1024 units per em. Both bit glyphs
    // centre 353.5 units above the baseline. The tabular 1 has 29 more
    // units of bearing on the right than on the left.
    final baseline = size / 2 + em * 353.5 / 1024;
    final bearingOffset = digit == 1 ? em * 14.5 / 1024 : 0.0;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: gridBorder == null ? BoxShape.circle : BoxShape.rectangle,
          color: filled ? fill : sheet.paper,
          border:
              gridBorder ??
              Border.all(color: filled ? fill : sheet.faint, width: 1.5),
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
                  _fontSize,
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
