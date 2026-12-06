import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'sheet_style.dart';
import 'watercolour_art.dart';

/// Translucent pigment with narrow dry patches where the paper shows through.
class SheetRule extends CustomPainter {
  const SheetRule(
    this.sheet, {
    this.tint,
    this.width = .7,
    this.iconCellWidth,
    this.columns = 1,
    this.radius = 0,
    this.bottomOnly = false,
    this.openTop = false,
  });

  final SheetStyle sheet;
  final Color? tint;
  Color get ink => tint ?? sheet.ink;
  final int columns;
  final double radius;
  final bool bottomOnly, openTop;
  final double width;
  final double? iconCellWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(width / 2);
    if (bounds.isEmpty) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = sheet.usesFiberConsole ? (tint ?? sheet.fineRule) : ink;
    if (!sheet.usesFiberConsole) {
      pen.shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(62, 33),
        [
          for (final opacity in [.69, .53, .3, .46, .64, .34, .60])
            ink.withValues(alpha: opacity),
        ],
        const [0, .21, .27, .34, .65, .82, 1],
        TileMode.mirror,
      );
    }
    if (bottomOnly) {
      canvas.drawLine(bounds.bottomLeft, bounds.bottomRight, pen);
      return;
    }
    if (openTop) {
      final r = radius;
      final path = Path()
        ..moveTo(bounds.left, 0)
        ..lineTo(bounds.left, bounds.bottom - r)
        ..quadraticBezierTo(
          bounds.left,
          bounds.bottom,
          bounds.left + r,
          bounds.bottom,
        )
        ..lineTo(bounds.right - r, bounds.bottom)
        ..quadraticBezierTo(
          bounds.right,
          bounds.bottom,
          bounds.right,
          bounds.bottom - r,
        )
        ..lineTo(bounds.right, 0);
      canvas.drawPath(path, pen);
      return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, Radius.circular(radius)),
      pen,
    );
    final dividers = switch (iconCellWidth) {
      final cell? => [
        cell,
        2 * cell,
        size.width - 3 * cell,
        size.width - 2 * cell,
        size.width - cell,
      ],
      null => [for (var i = 1; i < columns; i++) size.width * i / columns],
    };
    pen.strokeWidth = .55;
    for (final x in dividers) {
      canvas.drawLine(Offset(x, bounds.top), Offset(x, bounds.bottom), pen);
    }
  }

  @override
  bool shouldRepaint(SheetRule old) =>
      sheet != old.sheet ||
      tint != old.tint ||
      width != old.width ||
      columns != old.columns ||
      radius != old.radius ||
      bottomOnly != old.bottomOnly ||
      openTop != old.openTop ||
      iconCellWidth != old.iconCellWidth;
}

/// A ruled strip of painted paper with the lettering and controls in fresh ink.
class WatercolourBar extends StatelessWidget {
  const WatercolourBar({super.key, required this.child, this.iconCellWidth});

  final Widget child;
  final double? iconCellWidth;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: SheetRule(
      context.sheet,
      iconCellWidth: iconCellWidth,
      bottomOnly: iconCellWidth == null,
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: context.sheet.usesFiberConsole
              ? const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xfff5f9f5), SheetStyle.fiberPanel],
                    ),
                  ),
                )
              : Opacity(
                  opacity: iconCellWidth == null ? .32 : .10,
                  child: WatercolourArt.tabWash.illustration(fit: BoxFit.fill),
                ),
        ),
        child,
      ],
    ),
  );
}
