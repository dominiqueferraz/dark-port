import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'sheet_style.dart';

enum ResultAction { retry, home, next }

List<(int, String)> optionalObjectives(
  BuildContext context,
  MachineLevel level,
) => [
  (2, context.t('Collect the data token')),
  (
    4,
    level.par == 1
        ? context.t('Use at most one part')
        : context.t('Use at most {n} parts', {'n': level.par}),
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
  final int number, marks;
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
      caption:
          '${context.t('SHEET')} ${number.toString().padLeft(2, '0')}   /   ${context.t(level.title)}',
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
              (1, context.t('Fill every sink')),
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
                      Expanded(child: Text(label)),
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
