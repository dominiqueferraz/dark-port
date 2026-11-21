import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'drafting_annotations.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// The shared drafting-sheet tray for loose puzzle parts.
class PartsTray extends StatelessWidget {
  const PartsTray({
    super.key,
    required this.parts,
    required this.expanded,
    required this.onToggle,
    required this.storedCount,
    this.previewSlot,
  });

  final List<Widget?> parts;
  final bool expanded;
  final VoidCallback? onToggle;
  final int storedCount;
  final int? previewSlot;

  @override
  Widget build(BuildContext context) {
    if (parts.isEmpty) return const SizedBox.shrink();
    final sheet = context.sheet;
    final title = expanded || storedCount == 0
        ? context.t('Tray')
        : context.t('Tray ({count})', {'count': storedCount});
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final labelWidth = expanded ? (width * .22).clamp(43.0, 70.0) : width;
        final columnsThatFit = ((width - labelWidth) / 36).floor().clamp(
          1,
          parts.length,
        );
        final rows = (parts.length / columnsThatFit).ceil();
        final columns = (parts.length / rows).ceil();
        final size = Size(width, expanded ? (rows == 1 ? 42 : rows * 32) : 27);
        return SizedBox.fromSize(
          size: size,
          child: CustomPaint(
            key: const ValueKey('parts-tray'),
            painter: _TrayDrawing(
              sheet: sheet,
              labelWidth: labelWidth,
              slots: expanded ? parts.length : 0,
              columns: columns,
              rows: rows,
              activeSlot: previewSlot,
            ),
            child: Stack(
              children: [
                SizedBox(
                  width: labelWidth,
                  height: size.height,
                  child: Semantics(
                    expanded: expanded,
                    child: Tooltip(
                      message: context.t(
                        expanded ? 'Collapse tray' : 'Expand tray',
                      ),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          alignment: expanded
                              ? Alignment.center
                              : Alignment.centerLeft,
                          foregroundColor: sheet.ink,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const RoundedRectangleBorder(),
                        ),
                        onPressed: onToggle,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 2,
                            children: [
                              Text(
                                title,
                                style: draftingLettering(12, spacing: .7),
                              ),
                              Icon(
                                expanded
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_up,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (expanded)
                  for (final (index, part) in parts.indexed)
                    if (part != null)
                      Positioned.fromRect(
                        key: ValueKey(index),
                        rect: _slotBounds(
                          size,
                          labelWidth,
                          rows,
                          columns,
                          index,
                        ),
                        child: part,
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TrayPart extends StatelessWidget {
  const TrayPart({
    super.key,
    required this.name,
    required this.reference,
    required this.symbol,
    this.onPlace,
  });

  final String name;
  final String reference;
  final Widget symbol;
  final VoidCallback? onPlace;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${context.t(name)} $reference',
    value: context.t('In tray'),
    customSemanticsActions: onPlace == null
        ? null
        : {CustomSemanticsAction(label: context.t('Place on board')): onPlace!},
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 42,
            height: 24,
            child: CustomPaint(
              painter: _TrayReference(context.sheet, reference),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox.square(dimension: 23, child: symbol),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Rect _slotBounds(
  Size size,
  double labelWidth,
  int rows,
  int columns,
  int index,
) {
  final width = (size.width - labelWidth) / columns;
  final height = size.height / rows;
  return Rect.fromLTWH(
    labelWidth + index % columns * width,
    index ~/ columns * height,
    width,
    height,
  );
}

/// A ruled title cell and clear registration corners mark the tray's slots.
class _TrayDrawing extends CustomPainter {
  const _TrayDrawing({
    required this.sheet,
    required this.labelWidth,
    required this.slots,
    required this.columns,
    required this.rows,
    required this.activeSlot,
  });

  final SheetStyle sheet;
  final double labelWidth;
  final int slots;
  final int columns;
  final int rows;
  final int? activeSlot;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = (Offset.zero & size).deflate(.6);
    final fill = Paint()..color = sheet.ink.withValues(alpha: .045);
    final rule = Paint()
      ..color = sheet.fineRule
      ..strokeWidth = .7
      ..style = PaintingStyle.stroke;
    canvas.drawRect(frame, fill);

    final title = Rect.fromLTRB(
      frame.left,
      frame.top,
      labelWidth,
      frame.bottom,
    );
    canvas.drawRect(title, fill..color = sheet.ink.withValues(alpha: .055));
    final preview = activeSlot != null;
    canvas.drawRect(frame, rule..color = preview ? sheet.ink : sheet.fineRule);
    if (slots == 0) return;
    canvas.drawLine(title.topRight, title.bottomRight, rule);

    for (var index = 0; index < slots; index++) {
      final slot = _slotBounds(
        size,
        labelWidth,
        rows,
        columns,
        index,
      ).deflate(4);
      if (slot.isEmpty) continue;
      final active = activeSlot == index;
      if (active) {
        canvas.drawRect(slot, fill..color = sheet.ink.withValues(alpha: .11));
      }
      rule
        ..color = active ? sheet.ink : sheet.fineRule.withValues(alpha: .65)
        ..strokeWidth = active ? 1.15 : .7;
      for (final (corner, dx, dy) in [
        (slot.topLeft, 1.0, 1.0),
        (slot.topRight, -1.0, 1.0),
        (slot.bottomLeft, 1.0, -1.0),
        (slot.bottomRight, -1.0, -1.0),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(corner.dx, corner.dy + 4 * dy)
            ..lineTo(corner.dx, corner.dy)
            ..lineTo(corner.dx + 4 * dx, corner.dy),
          rule,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrayDrawing old) =>
      sheet != old.sheet ||
      labelWidth != old.labelWidth ||
      slots != old.slots ||
      columns != old.columns ||
      rows != old.rows ||
      activeSlot != old.activeSlot;
}

class _TrayReference extends CustomPainter {
  const _TrayReference(this.sheet, this.reference);

  final SheetStyle sheet;
  final String reference;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    paintPartReference(
      canvas,
      label: reference,
      anchor: Offset(11.5, y),
      center: Offset(size.width - 7.5, y),
      reach: 11.5,
      radius: 6.5,
      sheet: sheet,
    );
  }

  @override
  bool shouldRepaint(_TrayReference old) =>
      sheet != old.sheet || reference != old.reference;
}
