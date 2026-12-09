import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'maze_grid.dart' show Cell;
import 'localization.dart';
import 'output_readout.dart';
import 'sheet_style.dart';
import 'terminal_badge.dart';

/// The source and destination digits are distinct when a route flips the bit.
int _receiverDigit(MazeSheet sheet, int index) =>
    sheet.fixedReaders[sheet.dispatches[index].sink]!.part == FiberPart.receiver
    ? 1
    : 0;

class StarObjective extends StatelessWidget {
  const StarObjective(this.text, {this.delivery, super.key});
  final String text;
  final MazeSheet? delivery;

  @override
  Widget build(BuildContext context) {
    final sheet = delivery;
    // Match bit values in localized prose, keeping identifiers and beat limits intact.
    final bits = RegExp(r'\b[01]\b').allMatches(text);
    Widget socket(int digit) =>
        PuzzleDigitSocket(digit, filled: false, color: context.sheet.signalInk);
    Widget label = Text(text);
    if (bits.isNotEmpty) {
      var offset = 0;
      final spans = <InlineSpan>[];
      for (final bit in bits) {
        spans.add(TextSpan(text: text.substring(offset, bit.start)));
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: socket(int.parse(bit[0]!)),
          ),
        );
        offset = bit.end;
      }
      spans.add(TextSpan(text: text.substring(offset)));
      label = Text.rich(TextSpan(children: spans), semanticsLabel: text);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label,
        if (sheet != null && sheet.hexTargets.length > 1)
          for (final goal in sheet.hexTargets.entries)
            Text(context.t('Display {mark} goal {digit}', {
              'mark': sheet.displayMark(goal.key)!,
              'digit': hexDigit(goal.value),
            })),
        if (sheet != null)
          for (final (i, dispatch) in sheet.dispatches.indexed)
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('S${i + 1}'),
                socket(dispatch.digit),
                Text('→ R${i + 1}'),
                socket(_receiverDigit(sheet, i)),
              ],
            ),
      ],
    );
  }
}

class PuzzleObjective extends StatelessWidget {
  const PuzzleObjective(this.run, {super.key});
  final JunctionMaze run;

  @override
  Widget build(BuildContext context) {
    final sheet = run.sheet;
    final look = context.sheet;
    final style = draftingLettering(15, color: look.ink, spacing: .05);
    TableRow row(Widget badge, String label, Widget values) => TableRow(
      children: [
        Padding(padding: const EdgeInsets.only(right: 6), child: badge),
        Text(label, style: style),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: values,
        ),
      ],
    );
    Widget sockets(List<int> digits, int filled) => Semantics(
      label: digits.join(', '),
      value: context.t('{filled} of {total} recorded', {
        'filled': filled,
        'total': digits.length,
      }),
      excludeSemantics: true,
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (final (index, digit) in digits.indexed)
            PuzzleDigitSocket(
              digit,
              filled: index < filled,
              color: look.signalInk,
            ),
        ],
      ),
    );
    TableRow terminal(
      FiberPart part,
      String role,
      List<int> digits,
      int filled,
    ) => row(
      Semantics(label: part.label, child: TerminalBadge(part)),
      context.t(role),
      sockets(digits, filled),
    );
    String displayGoal(Cell at, {int? digit}) {
      final mark = sheet.displayMark(at);
      if (digit == null) {
        return mark == null
            ? context.t('Display goal')
            : context.t('Display {mark} goal', {'mark': mark});
      }
      return mark == null
          ? context.t('Display goal {digit}', {'digit': hexDigit(digit)})
          : context.t('Display {mark} goal {digit}', {
              'mark': mark,
              'digit': hexDigit(digit),
            });
    }

    final rows = [
      if (sheet.outputTarget.isNotEmpty)
        row(
          const TerminalBadge(FiberPart.output),
          context.t('Pattern'),
          OutputReadout(
            key: const ValueKey('puzzle-output-readout'),
            target: sheet.outputTarget,
            filled: run.outputFilled,
          ),
        ),
      for (final goal in sheet.hexTargets.entries)
        row(
          const TerminalBadge(FiberPart.hexDisplay),
          displayGoal(goal.key),
          Semantics(
            key: ValueKey(
              sheet.hexTargets.length == 1
                  ? 'puzzle-display-goal'
                  : 'puzzle-display-goal-${sheet.displayMark(goal.key)}',
            ),
            label: displayGoal(goal.key, digit: goal.value),
            excludeSemantics: true,
            child: Wrap(children: [DisplayGoalDigit(goal.value)]),
          ),
        ),
      if (sheet.has(FiberPart.dock))
        terminal(FiberPart.dock, 'Dock', [0], run.dockReceipt == null ? 0 : 1),
      if (sheet.tokenStations > 0)
        terminal(
          FiberPart.token,
          sheet.simpleReceiver
              ? (sheet.tokenStations == 1
                    ? 'Optional token'
                    : 'Optional tokens')
              : (sheet.tokenStations == 1 ? 'Token' : 'Tokens'),
          List.filled(sheet.tokenStations, 1),
          run.collectedTokens.length,
        ),
      if (sheet.has(FiberPart.archive))
        terminal(
          FiberPart.archive,
          run.dockReceipt == null ? 'Archive + token' : 'Archive unlocked',
          [1],
          run.ending?.won == true ? 1 : 0,
        ),
      for (final (i, dispatch) in sheet.dispatches.indexed)
        row(
          Text('S${i + 1} · ${dispatch.digit}', style: style),
          '→ R${i + 1}',
          sockets([
            _receiverDigit(sheet, i),
          ], run.litSinks.contains(dispatch.sink) ? 1 : 0),
        ),
      if (sheet.dispatches.isEmpty)
        for (final fixture in sheet.fixtures)
          if (fixture.part == FiberPart.receiver ||
              fixture.part == FiberPart.zeroReceiver)
            terminal(fixture.part, 'Receiver', [
              fixture.part == FiberPart.receiver ? 1 : 0,
            ], run.litSinks.contains(fixture.at) ? 1 : 0),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t(sheet.objective, {
            'pattern': context.t('the pattern below'),
            if (sheet.hexTargets.length == 1)
              'digit': hexDigit(sheet.hexTargets.values.single),
          }),
          style: draftingLettering(16, color: look.ink, spacing: .05),
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 7),
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: const {
              0: IntrinsicColumnWidth(),
              1: FlexColumnWidth(2),
              2: IntrinsicColumnWidth(flex: 1),
            },
            children: rows,
          ),
        ],
      ],
    );
  }
}
