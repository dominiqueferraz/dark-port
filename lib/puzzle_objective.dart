import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_theme.dart';
import 'fitting_face.dart';
import 'junction_maze.dart';
import 'maze_grid.dart' show Cell;
import 'localization.dart';
import 'output_readout.dart';
import 'sheet_icons.dart';
import 'sheet_style.dart';
import 'terminal_badge.dart';

/// The source and destination digits are distinct when a route flips the bit.
int _receiverDigit(MazeSheet sheet, int index) =>
    sheet.fixedReaders[sheet.dispatches[index].sink]!.part == FiberPart.receiver
    ? 1
    : 0;

class _DeliveryArrow extends StatelessWidget {
  const _DeliveryArrow();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '→',
    child: IconTheme.merge(
      data: IconThemeData(color: context.sheet.ink),
      child: SheetIcon(
        SheetGlyph.next,
        size: MediaQuery.textScalerOf(context).scale(15),
      ),
    ),
  );
}

class StarObjective extends StatelessWidget {
  const StarObjective(this.text, {this.delivery, super.key});
  final String text;
  final MazeSheet? delivery;

  @override
  Widget build(BuildContext context) {
    final sheet = delivery;
    // Match bit values in localized prose, keeping identifiers and beat limits intact.
    final bits = RegExp(r'\b[01](?: [01])*\b').allMatches(text);
    Widget socket(int digit) => PuzzleDigitSocket(digit, filled: false);
    Widget label = Text(text);
    if (bits.isNotEmpty) {
      var offset = 0;
      final spans = <InlineSpan>[];
      for (final bit in bits) {
        spans.add(TextSpan(text: text.substring(offset, bit.start)));
        final digits = bit[0]!.split(' ').map(int.parse).toList();
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GoalBits(digits, filled: 0),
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
                const _DeliveryArrow(),
                Text('R${i + 1}'),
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
    final scaler = MediaQuery.textScalerOf(context);
    const badgeHeight = PuzzleDigitSocket.diameter;
    Widget badgeCell(Widget badge) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 1.5, 6, 1.5),
      child: Center(child: badge),
    );
    TableRow row(Widget badge, Widget label, Widget values) => TableRow(
      children: [
        badgeCell(badge),
        Padding(padding: const EdgeInsets.fromLTRB(0, 1.5, 6, 1.5), child: label),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: scaler.scale(badgeHeight)),
            child: Align(alignment: Alignment.centerLeft, child: values),
          ),
        ),
      ],
    );
    TableRow terminal(
      FiberPart part,
      String role,
      List<int> digits,
      int filled,
    ) => row(
      Semantics(
        label: part.label,
        child: TerminalBadge(part, height: badgeHeight),
      ),
      Text(context.t(role), style: style),
      GoalBits(digits, filled: filled),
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

    TableRow dispatchRow(int i, Dispatch dispatch) {
      final sent = run.beat > 0 && i <= run.sourceIndex;
      final requiredBit = _receiverDigit(sheet, i);
      return row(
        Semantics(
          label: context.t('S{n} sends {bit}', {
            'n': i + 1,
            'bit': dispatch.digit,
          }),
          value: context.t(sent ? 'Sent' : 'Waiting'),
          child: TerminalBadge.source(dispatchNumber: i + 1, height: badgeHeight),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExcludeSemantics(
              child: PuzzleDigitSocket(dispatch.digit, filled: sent),
            ),
            const _DeliveryArrow(),
            Semantics(
              label: context.t('R{n} requires {bit}', {
                'n': i + 1,
                'bit': requiredBit,
              }),
              child: TerminalBadge(
                sheet.fixedReaders[dispatch.sink]!.part,
                dispatchNumber: i + 1,
                height: badgeHeight,
              ),
            ),
          ],
        ),
        GoalBits([
          requiredBit,
        ], filled: run.litSinks.contains(dispatch.sink) ? 1 : 0),
      );
    }

    final rows = [
      for (final goal in sheet.hexTargets.entries)
        row(
          const TerminalBadge(FiberPart.hexDisplay, height: badgeHeight),
          Text(displayGoal(goal.key), style: style),
          Semantics(
            key: ValueKey(
              sheet.hexTargets.length == 1
                  ? 'puzzle-display-goal'
                  : 'puzzle-display-goal-${sheet.displayMark(goal.key)}',
            ),
            label: displayGoal(goal.key, digit: goal.value),
            value: context.t(
              run.hexValue(goal.key) == goal.value ? 'Matched' : 'Waiting',
            ),
            excludeSemantics: true,
            child: DisplayGoalDigit(
              goal.value,
              matched: run.hexValue(goal.key) == goal.value,
            ),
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
          'Archive + token',
          [1],
          run.ending?.won == true ? 1 : 0,
        ),
      for (final (i, dispatch) in sheet.dispatches.indexed)
        dispatchRow(i, dispatch),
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
            'pattern': context.t('these bits'),
            if (sheet.hexTargets.length == 1)
              'digit': hexDigit(sheet.hexTargets.values.single),
          }),
          style: draftingLettering(16, color: look.ink, spacing: .05),
        ),
        if (rows.isNotEmpty || sheet.outputTarget.isNotEmpty) ...[
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final badgeWidth = math.min(
                scaler.scale(badgeHeight) * FittingFace.capsule.aspectRatio + 6,
                width * .39,
              );
              final labelWidth = math.min(scaler.scale(100) + 6, width * .44);
              Widget table(List<TableRow> children) => Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {
                  0: FixedColumnWidth(badgeWidth),
                  1: FixedColumnWidth(labelWidth),
                  2: const FlexColumnWidth(),
                },
                children: children,
              );

              final pattern = sheet.outputTarget;
              if (pattern.isEmpty) return table(rows);

              final readout = OutputReadout(
                key: const ValueKey('puzzle-output-readout'),
                target: pattern,
                filled: run.outputFilled,
              );
              final readoutWidth = scaler.scale(badgeHeight) * pattern.length;
              final fitsBesideBadge = readoutWidth <= width - badgeWidth;
              final output = Row(
                children: [
                  SizedBox(
                    width: badgeWidth,
                    child: badgeCell(
                      const TerminalBadge(FiberPart.output, height: badgeHeight),
                    ),
                  ),
                  if (fitsBesideBadge) Expanded(child: readout),
                ],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  output,
                  if (!fitsBesideBadge)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 2, 0, 2),
                      child: readout,
                    ),
                  if (rows.isNotEmpty) table(rows),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
