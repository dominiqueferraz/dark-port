import 'package:flutter/material.dart';

import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

String formatDraftingNumber(num value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

String powerReading(num units, {String? target}) {
  final value = formatDraftingNumber(units).replaceFirst('-', '−');
  return target == null ? '$value u' : '$value / $target u';
}

/// The ruled parts list shared by every puzzle console.
class DraftingPartsList extends StatelessWidget {
  const DraftingPartsList({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DraftingPartRow.header(),
        for (final (index, row) in rows.indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: index == 0
                      ? context.sheet.ink
                      : context.sheet.fineRule,
                  width: index == 0 ? .9 : .55,
                ),
              ),
            ),
            child: row,
          ),
      ],
    ),
  );
}

/// What a parts-list row's state is reporting, so the style can colour it.
enum PartTone { plain, lit, alarmLit, warning }

/// One row of a drawing's parts list.
class DraftingPartRow extends StatelessWidget {
  const DraftingPartRow({
    super.key,
    required this.reference,
    required this.name,
    required this.state,
    required this.symbol,
    this.tone = PartTone.plain,
    this.status,
    this.compact = false,
  }) : header = false;

  const DraftingPartRow.header({super.key})
    : reference = 'REF.',
      name = 'PART',
      state = 'READING',
      symbol = null,
      status = null,
      tone = PartTone.plain,
      compact = false,
      header = true;

  final String reference;
  final String name;
  final String state;
  final PartTone tone;
  final Widget? symbol;
  final String? status;
  final bool header;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final large = usesLargeText(context);
    final size = header ? 10.0 : 11.0;
    final color = header ? sheet.faint : sheet.ink;
    const tracking = .35;
    final stateColor = header
        ? sheet.faint
        : switch (tone) {
            PartTone.plain => sheet.ink,
            PartTone.lit => sheet.beam,
            PartTone.alarmLit => sheet.alarmBeam,
            PartTone.warning => sheet.stamp,
          };
    final textStyle = draftingLettering(
      size,
      color: color,
      spacing: tracking,
    ).copyWith(height: large ? 1.15 : 1);
    final stateText = Text(
      header ? context.t(state) : state,
      textAlign: TextAlign.right,
      style: textStyle.copyWith(color: stateColor, fontWeight: FontWeight.w600),
    );
    final status = this.status;
    final symbolHeight = header
        ? 12.0
        : compact && !large
        ? 18.0
        : 20.0;
    return Padding(
      padding: large
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
          : EdgeInsets.symmetric(horizontal: 6, vertical: header ? 2 : 0),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            SizedBox(
              width: large ? MediaQuery.textScalerOf(context).scale(21) : 21,
              child: Text(
                header ? context.t(reference) : reference,
                style: textStyle,
              ),
            ),
            SizedBox(width: 24, height: symbolHeight, child: symbol),
            const SizedBox(width: 3),
            Expanded(
              child: Text(
                header ? context.t(name) : name,
                maxLines: large ? null : 2,
                overflow: large ? null : TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .55),
              child: status == null
                  ? stateText
                  : Tooltip(message: status, child: stateText),
            ),
          ],
        ),
      ),
    );
  }
}
