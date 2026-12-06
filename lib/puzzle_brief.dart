import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

typedef PuzzleReading = ({
  String label,
  String? role,
  String description,
  List<int> digits,
  int filled,
});

class PuzzleBrief extends StatelessWidget {
  const PuzzleBrief({
    super.key,
    required this.objective,
    required this.readings,
    this.socketColor,
  });
  final String objective;
  final List<PuzzleReading> readings;
  final Color? socketColor;

  @override
  Widget build(BuildContext context) {
    final hasRoles = readings.any((r) => r.role != null);
    final table = _TargetReadings(readings, hasRoles, socketColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(objective, style: draftingLettering(16, spacing: .05)),
        const SizedBox(height: 3),
        Padding(padding: const EdgeInsets.only(bottom: 10), child: table),
      ],
    );
  }
}

class SolutionStarsButton extends StatelessWidget {
  const SolutionStarsButton({
    super.key,
    required this.marks,
    required this.onPressed,
  });

  final int marks;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const masks = [1, 2, 4];
    final earned = masks.where((mask) => marks & mask != 0).length;
    return Semantics(
      button: true,
      label: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': 3,
      }),
      child: Tooltip(
        excludeFromSemantics: true,
        message: context.t('Solution stars'),
        child: InkWell(
          key: const ValueKey('solution-stars'),
          onTap: onPressed,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mask in masks)
                  SolutionStar(earned: marks & mask != 0, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TargetReadings extends StatelessWidget {
  const _TargetReadings(this.readings, this.hasRoles, this.socketColor);
  final List<PuzzleReading> readings;
  final bool hasRoles;
  final Color? socketColor;
  @override
  Widget build(BuildContext context) {
    final style = draftingLettering(15, spacing: .05);
    Widget label(String text, {bool terminal = false}) => ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: terminal
            ? Container(
                margin: const EdgeInsets.symmetric(vertical: 1.5),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: context.sheet.usesFiberConsole
                      ? SheetStyle.fiberPlate
                      : context.sheet.ink,
                ),
                child: Text(text, style: style.copyWith(color: Colors.white)),
              )
            : Text(text, style: style),
      ),
    );
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: {
        0: const IntrinsicColumnWidth(),
        if (hasRoles && readings.every((r) => r.digits.length == 1))
          2: FixedColumnWidth(
            MediaQuery.textScalerOf(context).scale(PuzzleDigitSocket.diameter),
          )
        else if (hasRoles)
          1: const MinColumnWidth(
            IntrinsicColumnWidth(),
            FractionColumnWidth(.58),
          ),
      },
      children: [
        for (final reading in readings)
          TableRow(
            children: [
              label(reading.label, terminal: true),
              if (hasRoles) label(reading.role ?? ''),
              Semantics(
                label: reading.description,
                value:
                    '${reading.filled} / ${reading.digits.length} · ${reading.digits.join(" → ")}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Wrap(
                    spacing: 3,
                    runSpacing: 3,
                    children: [
                      for (final (slot, digit) in reading.digits.indexed)
                        PuzzleDigitSocket(
                          digit,
                          filled: slot < reading.filled,
                          color: socketColor,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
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
