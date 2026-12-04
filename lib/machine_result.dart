import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'machine_objectives.dart';
import 'sheet_style.dart';

enum ResultAction { retry, home, group, next }

List<(int, String)> awardObjectives(BuildContext context, MachineLevel level) {
  final challenge = challengeObjective(level, translateTerm: context.t);
  return [
    (1, context.t('Complete the objective')),
    (4, context.t(challenge.message, challenge.values)),
    (2, context.t('Collect the data token')),
  ];
}

enum MachineReport { stars, incomplete, complete }

class MachineResultDialog extends StatelessWidget {
  const MachineResultDialog({
    super.key,
    required this.report,
    required this.level,
    required this.number,
    required this.marks,
    required this.fills,
    required this.loop,
    required this.last,
  });
  final MachineReport report;
  final MachineLevel level;
  final String number;
  final int marks;
  final List<int> fills;
  final bool loop, last;

  @override
  Widget build(BuildContext context) {
    final complete = report == MachineReport.complete;
    return DraftingAlertDialog(
      title: context.t(switch (report) {
        MachineReport.incomplete => 'Run incomplete',
        MachineReport.complete => 'All sinks filled',
        MachineReport.stars => 'Solution stars',
      }),
      caption: '${context.t('SHEET')} $number   /   ${context.t(level.title)}',
      actions: [
        if (complete) ...[
          DraftingDialogButton(
            context.t('Retry'),
            Icons.replay,
            () => Navigator.pop(context, ResultAction.retry),
          ),
          DraftingDialogButton(
            context.t('Home'),
            Icons.home_outlined,
            () => Navigator.pop(context, ResultAction.home),
          ),
          DraftingDialogButton(
            context.t('Group'),
            Icons.view_list_outlined,
            () => Navigator.pop(context, ResultAction.group),
          ),
          DraftingDialogButton(
            context.t('Next'),
            Icons.arrow_forward,
            last ? null : () => Navigator.pop(context, ResultAction.next),
            primary: true,
          ),
        ],
      ],
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (report == MachineReport.incomplete)
            for (final (i, sink) in level.sinks.indexed)
              if (fills[i] < sink.wants.length)
                failure(context, sink, fills[i]),
          if (report != MachineReport.incomplete) ...[
            SinkObjective(level: level, fills: fills),
            const SizedBox(height: 6),
            for (final (mask, label) in awardObjectives(context, level))
              Semantics(
                checked: marks & mask != 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    spacing: 10,
                    children: [
                      SolutionStar(earned: marks & mask != 0, size: 20),
                      Expanded(child: Text(label)),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget failure(BuildContext context, Sink sink, int filled) {
    final message = context.t(
      loop
          ? 'The bits keep circulating, and sink {sink} still needs {bits}.'
          : 'When the last bit stopped, sink {sink} still needed {bits}.',
      {'bits': sink.wants.skip(filled).join(' → ')},
    );
    final halves = message.split('{sink}');
    return Semantics(
      label: message.replaceFirst('{sink}', sink.label),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: halves.first),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: SizedBox.square(
                dimension: MediaQuery.textScalerOf(context).scale(34),
                child: CustomPaint(
                  painter: SinkDrawing(sink, context.sheet, filled: filled),
                ),
              ),
            ),
            TextSpan(text: halves.last),
          ],
        ),
      ),
    );
  }
}

class SinkObjective extends StatelessWidget {
  const SinkObjective({super.key, required this.level, required this.fills});
  final MachineLevel level;
  final List<int> fills;

  @override
  Widget build(BuildContext context) {
    final sinks = level.sinks;
    final targets = [for (final (i, _) in sinks.indexed) '{$i}'];
    final list = targets.length == 1
        ? targets.single
        : context.t('{items} and {last}', {
            'items': targets.take(targets.length - 1).join(', '),
            'last': targets.last,
          });
    final phrase = context.t(level.goal, {'targets': list});
    final style = draftingLettering(15, spacing: .1);
    final names = [
      for (final sink in sinks) context.t('sink {name}', {'name': sink.label}),
    ];
    final spans = <InlineSpan>[];
    final markers = RegExp(r'\{(\d+)\}');
    int start = 0;
    for (final match in markers.allMatches(phrase)) {
      spans.add(TextSpan(text: phrase.substring(start, match.start)));
      final i = int.parse(match[1]!);
      // Treat the ink symbol and its name as one word when the line wraps.
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          // The separate label paragraph paints a pixel below the surrounding ink.
          child: Transform.translate(
            offset: const Offset(0, -1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 21,
                  child: CustomPaint(
                    painter: SinkDrawing(
                      sinks[i],
                      context.sheet,
                      filled: fills[i],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    names[i],
                    style: style,
                    textScaler: TextScaler.noScaling,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: phrase.substring(start)));
    return Semantics(
      label: phrase.replaceAllMapped(markers, (m) => names[int.parse(m[1]!)]),
      value: [
        for (final (i, sink) in sinks.indexed)
          '${sink.label} · ${fills[i]} / ${sink.wants.length} · ${sink.wants.join(' → ')}',
      ].join('. '),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.start,
        style: style,
      ),
    );
  }
}

/// Live delivery readings on the sheet. The full award conditions are in the report.
class MachineBrief extends StatelessWidget {
  const MachineBrief({
    super.key,
    required this.level,
    required this.fills,
    required this.marks,
    required this.onStars,
  });
  final MachineLevel level;
  final List<int> fills;
  final int marks;
  final VoidCallback onStars;

  @override
  Widget build(BuildContext context) {
    final names = level.sinks.map((sink) => sink.label).toList();
    final targets = names.length == 1
        ? names.single
        : context.t('{items} and {last}', {
            'items': names.take(names.length - 1).join(', '),
            'last': names.last,
          });
    const masks = [1, 4, 2];
    final earned = masks.where((mask) => marks & mask != 0).length;
    final starsButton = Semantics(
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
          onTap: onStars,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final mask in masks)
                  SolutionStar(earned: marks & mask != 0, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
    final readings = _SinkReadings(level, fills);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t(level.brief, {'targets': targets}),
          style: draftingLettering(16, spacing: .05),
        ),
        const SizedBox(height: 3),
        LayoutBuilder(
          builder: (context, box) {
            final minimumReadingWidth = MediaQuery.textScalerOf(context)
                .scale(level.sinkRoles.isEmpty ? 38 : 88);
            if (box.maxWidth < minimumReadingWidth + 58) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [readings, starsButton],
              );
            }
            return Row(
              children: [
                Expanded(child: readings),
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

class _SinkReadings extends StatelessWidget {
  const _SinkReadings(this.level, this.fills);

  final MachineLevel level;
  final List<int> fills;

  @override
  Widget build(BuildContext context) {
    final style = draftingLettering(15, spacing: .05);
    Widget label(String text) => ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Text(text, style: style),
      ),
    );
    final hasRoles = level.sinkRoles.isNotEmpty;
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: {
        0: const IntrinsicColumnWidth(),
        if (hasRoles) 1: const IntrinsicColumnWidth(),
      },
      children: [
        for (final (index, sink) in level.sinks.indexed)
          TableRow(
            children: [
              label(sink.label),
              if (hasRoles) label(context.t(level.sinkRoles[sink.label] ?? '')),
              Semantics(
                label: [
                  context.t('sink {name}', {'name': sink.label}),
                  if (level.sinkRoles[sink.label] case final role?)
                    context.t(role),
                ].join(', '),
                value:
                    '${fills[index]} / ${sink.wants.length} · ${sink.wants.join(" → ")}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Wrap(
                    spacing: 2,
                    runSpacing: 2,
                    children: [
                      for (final (slot, digit) in sink.wants.indexed)
                        _DigitSocket(digit, filled: slot < fills[index]),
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

class _DigitSocket extends StatelessWidget {
  const _DigitSocket(this.digit, {required this.filled});
  final int digit;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final diameter = MediaQuery.textScalerOf(context).scale(16);
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: sheet.alarmBeam),
        color: filled ? sheet.alarmBeam : null,
      ),
      child: Text(
        '$digit',
        style: draftingLettering(
          13,
          spacing: 0,
          color: filled ? sheet.paper : sheet.alarmBeam,
        ),
      ),
    );
  }
}
