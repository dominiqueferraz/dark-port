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

  static double height({required bool expanded}) => expanded ? 42 : 27;

  static double _labelWidth(double width) => (width * .22).clamp(43.0, 70.0);

  static Rect slotBounds(Rect tray, {required int index, required int count}) {
    final label = _labelWidth(tray.width);
    final width = (tray.width - label) / count;
    return Rect.fromLTWH(
      tray.left + label + index * width,
      tray.top,
      width,
      tray.height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final title = expanded || storedCount == 0
        ? context.t('Tray')
        : context.t('Tray ({count})', {'count': storedCount});
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final labelWidth = expanded ? _labelWidth(size.width) : size.width;
        return CustomPaint(
          key: const ValueKey('parts-tray'),
          painter: _TrayDrawing(
            sheet: sheet,
            labelWidth: labelWidth,
            slots: expanded ? parts.length : 0,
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
                      rect: slotBounds(
                        Offset.zero & size,
                        index: index,
                        count: parts.length,
                      ),
                      child: part,
                    ),
            ],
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

/// A ruled title cell and clear registration corners mark the tray's slots.
class _TrayDrawing extends CustomPainter {
  const _TrayDrawing({
    required this.sheet,
    required this.labelWidth,
    required this.slots,
    required this.activeSlot,
  });

  final SheetStyle sheet;
  final double labelWidth;
  final int slots;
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

    final slotWidth = (size.width - labelWidth) / slots;
    for (var index = 0; index < slots; index++) {
      final slot = Rect.fromLTWH(
        labelWidth + index * slotWidth,
        0,
        slotWidth,
        size.height,
      ).deflate(5);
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
