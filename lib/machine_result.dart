import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'sheet_style.dart';

enum MachineReport { stars, incomplete, complete }

class MachineResultDialog extends StatelessWidget {
  const MachineResultDialog({
    super.key,
    required this.report,
    required this.level,
    required this.number,
    required this.saved,
    required this.earned,
    required this.fills,
    required this.loop,
    required this.last,
  });
  final MachineReport report;
  final MachineLevel level;
  final int number, saved, earned;
  final List<int> fills;
  final bool loop, last;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final incomplete = report == MachineReport.incomplete,
        complete = report == MachineReport.complete;
    final accent = incomplete
        ? sheet.stamp
        : complete
        ? sheet.approval
        : sheet.ink;
    final title = incomplete
        ? 'Run incomplete'
        : complete
        ? 'All sinks filled'
        : 'Solution stars';
    final rows = <Widget>[];
    if (incomplete) {
      rows.add(
        Text(
          context.t(
            loop
                ? 'The bits are circulating without filling another slot.'
                : 'The last bit stopped before every sink was full.',
          ),
          style: draftingLettering(16, spacing: .25),
        ),
      );
      for (final (i, sink) in level.sinks.indexed) {
        if (fills[i] < sink.wants.length) {
          rows.add(
            _line(
              context,
              Icons.input,
              accent,
              context.t('Sink {name}', {'name': sink.label}),
              context.t('Needs {bits}', {
                'bits': sink.wants.skip(fills[i]).join(' '),
              }),
            ),
          );
        }
      }
    } else {
      for (final (mask, condition) in [
        (1, context.t('Fill every sink')),
        (2, context.t('Visit the star cell')),
        (
          4,
          level.par == 1
              ? context.t('Use at most one part')
              : context.t('Use at most {n} parts', {'n': level.par}),
        ),
      ]) {
        final savedHere = saved & mask != 0;
        final state = complete && earned & mask != 0
            ? 'This run'
            : savedHere
            ? (complete ? 'Earlier solve' : 'Earned')
            : 'Not yet earned';
        rows.add(
          _line(
            context,
            savedHere ? Icons.star : Icons.star_border,
            savedHere ? sheet.approval : sheet.faint,
            condition,
            context.t(state),
          ),
        );
      }
    }
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      constraints: const BoxConstraints(maxWidth: 390),
      backgroundColor: sheet.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: BorderSide(color: sheet.fineRule),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${context.t('SHEET')} ${number.toString().padLeft(2, '0')}   /   ${context.t(level.title)}',
              style: draftingLettering(13, color: sheet.faint, spacing: 1),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  incomplete
                      ? Icons.alt_route
                      : complete
                      ? Icons.check_circle_outline
                      : Icons.star_border,
                  color: accent,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.t(title),
                    style: draftingLettering(
                      25,
                      weight: FontWeight.w600,
                      spacing: .4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: sheet.grid),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
            Divider(height: 1, color: sheet.grid),
            const SizedBox(height: 5),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (incomplete)
                  FilledButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(context.t('Adjust machine')),
                  )
                else
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(context.t('Done')),
                  ),
                if (complete)
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(context.t(last ? 'Finish' : 'Next')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context,
    IconData icon,
    Color color,
    String label,
    String status,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 9),
        Expanded(
          flex: 3,
          child: Text(label, style: draftingLettering(17, spacing: .25)),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: Text(
            status,
            textAlign: TextAlign.end,
            style: draftingLettering(
              15,
              color: context.sheet.faint,
              spacing: .2,
            ),
          ),
        ),
      ],
    ),
  );
}
