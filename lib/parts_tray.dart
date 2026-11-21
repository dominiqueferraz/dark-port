import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'drafting_annotations.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'sheet_style.dart';

const _trayHeaderHeight = 27.0;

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
        final columnsThatFit = (width / 32).floor().clamp(1, parts.length);
        final rows = (parts.length / columnsThatFit).ceil();
        final columns = (parts.length / rows).ceil();
        final size = Size(
          width,
          _trayHeaderHeight + (expanded ? rows * 28 : 0),
        );
        return SizedBox.fromSize(
          size: size,
          child: CustomPaint(
            key: const ValueKey('parts-tray'),
            painter: _TrayDrawing(
              sheet: sheet,
              slots: expanded ? parts.length : 0,
              columns: columns,
              rows: rows,
              activeSlot: previewSlot,
            ),
            child: Stack(
              children: [
                SizedBox(
                  width: width,
                  height: _trayHeaderHeight,
                  child: Semantics(
                    expanded: expanded,
                    child: Tooltip(
                      message: context.t(
                        expanded ? 'Collapse tray' : 'Expand tray',
                      ),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: sheet.ink,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: const RoundedRectangleBorder(),
                        ),
                        onPressed: onToggle,
                        child: Row(
                          spacing: 4,
                          children: [
                            Icon(
                              expanded
                                  ? Icons.keyboard_arrow_down
                                  : Icons.chevron_right,
                              size: 17,
                            ),
                            Expanded(
                              child: FittedBox(
                                alignment: Alignment.centerLeft,
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  title,
                                  style: draftingLettering(12, spacing: .7),
                                ),
                              ),
                            ),
                            Text(
                              context.t(expanded ? 'Hide' : 'Show'),
                              style: draftingLettering(12, spacing: .5),
                            ),
                          ],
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
                        rect: _slotBounds(size, rows, columns, index),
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

Rect _slotBounds(Size size, int rows, int columns, int index) {
  final width = size.width / columns;
  final height = (size.height - _trayHeaderHeight) / rows;
  return Rect.fromLTWH(
    index % columns * width,
    _trayHeaderHeight + index ~/ columns * height,
    width,
    height,
  );
}

/// A ruled header and registration corners mark the tray’s slots.
class _TrayDrawing extends CustomPainter {
  const _TrayDrawing({
    required this.sheet,
    required this.slots,
    required this.columns,
    required this.rows,
    required this.activeSlot,
  });

  final SheetStyle sheet;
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

    final header = Rect.fromLTRB(
      frame.left,
      frame.top,
      frame.right,
      _trayHeaderHeight.clamp(frame.top, frame.bottom),
    );
    canvas.drawRect(header, fill..color = sheet.ink.withValues(alpha: .07));
    final preview = activeSlot != null;
    canvas.drawRect(frame, rule..color = preview ? sheet.ink : sheet.fineRule);
    if (slots == 0) return;
    canvas.drawLine(header.bottomLeft, header.bottomRight, rule);

    for (var index = 0; index < slots; index++) {
      final slot = _slotBounds(size, rows, columns, index).deflate(4);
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
