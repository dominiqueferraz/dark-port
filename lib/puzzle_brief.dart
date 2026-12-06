import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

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
    this.marks = 0,
    this.onStars,
    this.socketColor,
    this.scene = WatercolourArt.station,
  });
  final WatercolourArt scene;
  final String objective;
  final List<PuzzleReading> readings;
  final int marks;
  final VoidCallback? onStars;
  final Color? socketColor;

  @override
  Widget build(BuildContext context) {
    const masks = [1, 4, 2];
    final earned = masks.where((mask) => marks & mask != 0).length;
    final starsButton = Semantics(
      button: true,
      enabled: onStars == null ? false : null,
      label: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': 3,
      }),
      child: Tooltip(
        excludeFromSemantics: true,
        message: context.t('Solution stars'),
        child: InkWell(
          key: const ValueKey('solution-stars'),
          onTap: onStars,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 35,
                child: scene.vignette(etched: context.sheet.usesFiberConsole),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final mask in masks)
                    SolutionStar(earned: marks & mask != 0, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final hasRoles = readings.any((r) => r.role != null);
    final table = _TargetReadings(readings, hasRoles, socketColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(objective, style: draftingLettering(16, spacing: .05)),
        const SizedBox(height: 3),
        LayoutBuilder(
          builder: (context, box) {
            final minimumReadingWidth = MediaQuery.textScalerOf(context)
                .scale(hasRoles ? 126 : 50);
            if (box.maxWidth < minimumReadingWidth + 58) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [table, starsButton],
              );
            }
            return Row(
              children: [
                Expanded(child: table),
                const SizedBox(width: 4),
                starsButton,
              ],
            );
          },
        ),
      ],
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
        if (hasRoles)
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
                    spacing: 2,
                    runSpacing: 2,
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
    final ink = color ?? sheet.alarmBeam;
    final diameter = MediaQuery.textScalerOf(context).scale(18);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ink),
        color: filled ? ink : ink.withValues(alpha: .055),
        boxShadow: filled
            ? [BoxShadow(color: ink.withValues(alpha: .32), blurRadius: 4)]
            : const [],
      ),
      child: Text(
        '$digit',
        style: draftingLettering(
          13,
          spacing: 0,
          color: filled ? sheet.paper : ink,
        ),
      ),
    );
  }
}
