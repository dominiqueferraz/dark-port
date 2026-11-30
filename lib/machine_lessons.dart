import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'machine_store.dart';
import 'sheet_style.dart';

const tokenRule =
    'Route a bit through the glowing square to collect the data token. Its cell stays reserved. Fill every sink in the same run to earn its star.';

const instructions =
    'Select a tray part and tap the board, or drag the part into place. Drag from an empty cell to aim. Tap a placed part to rotate, or drag it away to remove it.';

Future<void> showMachineControls(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => DraftingAlertDialog(
    title: context.t('How to play'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.t(instructions)),
        const SizedBox(height: 10),
        Text(context.t(tokenRule)),
        const SizedBox(height: 10),
        Text(
          context.t(
            'Earned stars stay on the sheet. When you reopen a completed sheet, press Play to run it again.',
          ),
        ),
      ],
    ),
  ),
);

String equipmentRule(MachineLevel level, String name) => switch (name) {
  'Source' => 'A source sends its digit along the arrow once per run. It blocks incoming bits.',
  'Sink' =>
    'A sink takes the digits shown from left to right. Every bit stops there.',
  'Data token' => tokenRule,
  'Wall' => 'A wall stops any bit that hits it.',
  _ => level.stock.keys.firstWhere((part) => part.label == name).rule,
};

Future<void> showMachineEquipment(
  BuildContext context,
  MachineLevel level, {
  List<String>? newItems,
}) => showDialog<void>(
  context: context,
  builder: (context) => DraftingAlertDialog(
    title: context.t(newItems == null ? 'Parts guide' : 'New on this sheet'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final name in newItems ?? [...level.equipment, 'Data token'])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              spacing: 10,
              children: [
                SizedBox.square(
                  dimension: 36,
                  child: CustomPaint(
                    painter: EquipmentDrawing(name, level, context.sheet),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t(name),
                        style: draftingLettering(18, weight: FontWeight.w600),
                      ),
                      if (newItems != null || name == 'Data token')
                        Text(context.t(equipmentRule(level, name))),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  ),
);

class BendLesson extends StatefulWidget {
  const BendLesson({
    super.key,
    required this.step,
    required this.seen,
    required this.child,
  });
  final BendStep step;
  final Set<String> seen;
  final Widget child;

  @override
  State<BendLesson> createState() => _BendLessonState();
}

class _BendLessonState extends State<BendLesson> {
  final portal = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) {
    final step = widget.step, seen = widget.seen;
    final text = switch (step) {
      BendStep.source => seen.contains('Source') ? 'Tap the marked source.' : 'Tap the source. It sends one bit along its arrow and blocks bits coming back.',
      BendStep.sink =>
        seen.contains('Sink')
            ? 'Tap sink A.'
            : 'Tap sink A. Its slot asks for a 1. Every bit stops at a sink.',
      BendStep.turn => seen.contains('Turn') ? 'Select Turn in the tray.' : 'Select Turn in the tray. Its arrow redirects the bit. Its front blocks bits coming head-on.',
      BendStep.place => 'Tap the marked spot to turn the bit toward A.',
      BendStep.watch =>
        'Tap the source to send the bit. Watch it turn toward A.',
      BendStep.finished => '',
    };
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: portal,
      child: widget.child,
      overlayChildBuilder: (context, info) {
        final anchor = MatrixUtils.transformRect(
          info.childPaintTransform,
          Offset.zero & info.childSize,
        );
        final safe = MediaQuery.paddingOf(context);
        final bounds = Rect.fromLTRB(
          safe.left + 10,
          safe.top + 8,
          info.overlaySize.width - safe.right - 10,
          info.overlaySize.height - safe.bottom - 8,
        );
        final surface = BoardViewport.surfaceBounds(this.context);
        if (surface != null && !surface.overlaps(anchor)) {
          return const SizedBox.shrink();
        }
        final leftEdge = surface == null
            ? bounds.left
            : math.max(bounds.left, surface.left + 6);
        final rightEdge = surface == null
            ? bounds.right
            : math.min(bounds.right, surface.right - 6);
        final width = math.min(236.0, rightEdge - leftEdge);
        final preferredLeft = step == BendStep.place
            ? math.max(anchor.right - width, leftEdge + 86)
            : anchor.center.dx - width / 2;
        final left = preferredLeft
            .clamp(leftEdge, math.max(leftEdge, rightEdge - width))
            .toDouble();
        final topClearance = surface == null ? bounds.top : surface.top + 35;
        final roomAbove = anchor.top - topClearance;
        final roomBelow = bounds.bottom - anchor.bottom;
        final above =
            roomAbove > roomBelow ||
            (step == BendStep.place &&
                roomAbove >= MediaQuery.textScalerOf(context).scale(85));
        final tip = (anchor.center.dx - left)
            .clamp(12.0, width - 12)
            .toDouble();
        return Positioned(
          left: left,
          width: width,
          top: above ? null : anchor.bottom + 2,
          bottom: above ? info.overlaySize.height - anchor.top + 2 : null,
          child: IgnorePointer(
            child: Semantics(
              liveRegion: true,
              child: CustomPaint(
                painter: _BubbleDrawing(above, tip, context.sheet),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    above ? 8 : 17,
                    12,
                    above ? 17 : 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.t('Tutorial · {n} of 5', {'n': step.index + 1}),
                        style: draftingLettering(
                          13,
                          color: context.sheet.approval,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        context.t(text),
                        style: draftingLettering(
                          17,
                          color: context.sheet.ink,
                          spacing: .15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BubbleDrawing extends CustomPainter {
  const _BubbleDrawing(this.above, this.tip, this.sheet);
  final bool above;
  final double tip;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTRB(
      0,
      above ? 0 : 9,
      size.width,
      above ? size.height - 9 : size.height,
    );
    final edge = above ? body.bottom : body.top;
    final tail = Path()
      ..moveTo(tip - 7, edge)
      ..lineTo(tip, above ? size.height : 0)
      ..lineTo(tip + 7, edge)
      ..close();
    final path = Path.combine(
      PathOperation.union,
      Path()..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(8))),
      tail,
    );
    canvas.drawShadow(path, sheet.ink, 3, false);
    canvas.drawPath(
      path,
      Paint()
        ..color = Color.alphaBlend(
          Colors.white.withValues(alpha: .6),
          sheet.paper,
        ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = sheet.approval
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(_BubbleDrawing old) =>
      old.above != above || old.tip != tip || old.sheet != sheet;
}
