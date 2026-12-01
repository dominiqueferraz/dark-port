import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'sheet_style.dart';

enum ResultAction { retry, home, group, next }

List<(int, String)> optionalObjectives(
  BuildContext context,
  MachineLevel level,
) => [
  (2, context.t('Collect the data token')),
  (
    4,
    switch (level.challenge) {
      RouteThrough(:final cell) => context.t('Route a bit through {cell}', {
        'cell': '${String.fromCharCode(65 + cell.x)}${cell.y + 1}',
      }),
      FillBefore(:final first, :final second) => context.t(
        'Fill {first} before {second}',
        {
          'first': level.sinks[first].label,
          'second': level.sinks[second].label,
        },
      ),
      FinishByBeat(:final limit) => context.t('Finish by beat {n}', {
        'n': limit,
      }),
      PartBudget(:final limit, part: final part?) => context.t(
        '{part} limit · {n}',
        {'part': context.t(part.label), 'n': limit},
      ),
      PartBudget(limit: 1) => context.t('Use at most one part'),
      PartBudget(:final limit) => context.t('Use at most {n} parts', {
        'n': limit,
      }),
    },
  ),
];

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
          if (report != MachineReport.incomplete)
            for (final (mask, label) in [
              (1, ''),
              ...optionalObjectives(context, level),
            ])
              Semantics(
                checked: marks & mask != 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    spacing: 10,
                    children: [
                      Icon(
                        marks & mask != 0 ? Icons.star : Icons.star_border,
                        size: 20,
                        color: marks & mask != 0
                            ? context.sheet.approval
                            : context.sheet.faint,
                      ),
                      Expanded(
                        child: mask == 1
                            ? SinkObjective(sinks: level.sinks, fills: fills)
                            : Text(label),
                      ),
                    ],
                  ),
                ),
              ),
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
  const SinkObjective({super.key, required this.sinks, required this.fills});
  final List<Sink> sinks;
  final List<int> fills;

  @override
  Widget build(BuildContext context) {
    final sameCount = sinks.every(
      (s) => s.wants.length == sinks.first.wants.length,
    );
    final each = sameCount && sinks.length > 1;
    String withBits(String targets, int count) => context.t(
      each
          ? (count == 1
                ? '{targets} with 1 bit each'
                : '{targets} with {count} bits each')
          : (count == 1
                ? '{targets} with 1 bit'
                : '{targets} with {count} bits'),
      {'targets': targets, 'count': count},
    );
    final targets = [
      for (final (i, sink) in sinks.indexed)
        sameCount ? '{$i}' : withBits('{$i}', sink.wants.length),
    ];
    final list = targets.length == 1
        ? targets.single
        : context.t('{items} and {last}', {
            'items': targets.take(targets.length - 1).join(', '),
            'last': targets.last,
          });
    final phrase = context.t('Fill {targets}.', {
      'targets': sameCount ? withBits(list, sinks.first.wants.length) : list,
    });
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
