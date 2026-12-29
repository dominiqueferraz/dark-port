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
        child: GoalLettering(
          '$digit',
          color: filled ? sheet.paper : sheet.ink,
          // The previous cell owns the shared rule.
          offset: Offset(
            gridBorder?.left == BorderSide.none ? -.5 : 0,
            gridBorder?.top == BorderSide.none ? -.5 : 0,
          ),
        ),
      ),
    );
  }
}

/// Align the visible capitals and figures across a whole objective row.
class GoalLettering extends StatelessWidget {
  const GoalLettering(
    this.label, {
    required this.color,
    this.offset = Offset.zero,
    super.key,
  });

  final String label;
  final Color color;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.textScalerOf(context)
        .scale(PuzzleDigitSocket.diameter);
    final em = side * .8;
    // DINish Condensed SemiBold has 707-unit capitals on a 1024-unit em.
    // Its proportional 1 has 21 more units of bearing on the right.
    final bearing = label == '1' ? em * 10.5 / 1024 : 0.0;
    return Transform.translate(
      offset: offset + Offset(bearing, 0),
      child: Baseline(
        baseline: side / 2 + em * 353.5 / 1024,
        baselineType: TextBaseline.alphabetic,
        child: SizedBox(
          width: double.infinity,
          child: Text(
            label,
            textAlign: TextAlign.center,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: draftingLettering(
              em,
              spacing: 0,
              weight: FontWeight.w600,
              color: color,
            ).copyWith(height: 1),
          ),
        ),
      ),
    );
  }
}
