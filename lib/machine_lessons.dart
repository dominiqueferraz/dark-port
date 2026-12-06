import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'machine_objectives.dart';
import 'machine_store.dart';
import 'sheet_style.dart';

String equipmentRule(String name, SheetStyle sheet) => switch (name) {
  'Source' => 'At the start of each run, every source sends the digit inside its red ring along the arrow. Sources block incoming bits.',
  'Sink' => 'Read the slots inside the amber outline from left to right. Each arriving bit stops there. In the info panel, outlined digits are waiting and solid sockets show accepted bits. Fill every sink to finish.',
  'Data token' => 'Route a bit through the green diamond to collect the token. Its cell stays reserved. Finish the sheet to earn the token star.',
  'Wall' when sheet.usesFiberConsole =>
    'A wall is a striped metal plate. It stops any bit that hits it.',
  'Wall' => 'A wall is a blue-grey square with diagonal lines. It stops any bit that hits it.',
  _ => Part.values.firstWhere((part) => part.label == name).rule,
};

String? equipmentRatingLabel(
  BuildContext context,
  MachineLevel level,
  String name,
) {
  final rating = level.equipmentRating(name);
  return rating == null
      ? null
      : context.t(rating.label, {'cells': rating.cells});
}

class _EquipmentList extends StatelessWidget {
  const _EquipmentList(this.names, this.level);
  static const symbolSize = 36.0;
  final Iterable<String> names;
  final MachineLevel level;
  @override
  Widget build(BuildContext context) {
    final gateNames = Part.values
        .where((part) => part.gate != null)
        .map((part) => part.label);
    final firstGate = names.where(gateNames.contains).firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final name in names)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                SizedBox.square(
                  dimension: symbolSize,
                  child: CustomPaint(
                    painter: EquipmentDrawing(name, level, context.sheet),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: symbolSize,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          heightFactor: 1,
                          child: Text(
                            context.t(name),
                            style: draftingLettering(
                              18,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (equipmentRatingLabel(context, level, name)
                          case final rating? when name != Part.antenna.label)
                        Text(
                          rating,
                          style: draftingLettering(15, weight: FontWeight.w600),
                        ),
                      Text(context.t(equipmentRule(name, context.sheet))),
                      if (name == firstGate) Text(context.t(gatePorts)),
                      if (sinkChallengeHelp(level.challenge) case final help?
                          when name == 'Sink')
                        Text(context.t(help)),
                      if (name == 'Antenna' && level.challenge is TransmitFrom)
                        Text(context.t(transmitChallengeHelp)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> showTrayEquipment(
  BuildContext context,
  MachineLevel level,
  Part part,
) => showDialog<void>(
  context: context,
  builder: (context) => DraftingAlertDialog(
    title: context.t('Parts guide'),
    content: _EquipmentList([part.label], level),
  ),
);

Future<void> showNewEquipment(
  BuildContext context,
  MachineLevel level,
  List<String> items,
) => showDialog<void>(
  context: context,
  builder: (context) => DraftingAlertDialog(
    title: context.t('New on this sheet'),
    content: _EquipmentList(items, level),
  ),
);

Future<void> showPartsGuide(
  BuildContext context,
  MachineLevel level,
  Set<String> revealed,
) {
  const categories = {
    'Board': ['Source', 'Sink', 'Wall', 'Data token'],
    'Routing': ['Turn', 'Copy', 'Mirror', 'Toggle', 'Sorter'],
    'Memory': ['Register', 'Buffer', 'Queue'],
    'Signals': [
      'NOT',
      'Repeater',
      'Antenna',
      'Relay',
      'Edge Detector',
      'Delay',
    ],
    'Logic': ['AND', 'OR', 'XOR', 'Coincidence Gate'],
  };
  final tabs = [
    for (final category in categories.entries)
      if (category.value.any(revealed.contains))
        (category.key, category.value.where(revealed.contains).toList()),
  ];
  return showDialog<void>(
    context: context,
    builder: (context) {
      if (tabs.isEmpty) {
        return DraftingAlertDialog(
          fixedFrame: true,
          title: context.t('Parts guide'),
          content: Text(context.t('Parts appear here as you discover them.')),
        );
      }
      return DefaultTabController(
        length: tabs.length,
        child: Builder(
          builder: (context) {
            final controller = DefaultTabController.of(context);
            return DraftingAlertDialog(
              fixedFrame: true,
              title: context.t('Parts guide'),
              tabs: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: context.sheet.ink,
                labelColor: context.sheet.ink,
                labelStyle: draftingLettering(16, weight: FontWeight.w600),
                tabs: [for (final tab in tabs) Tab(text: context.t(tab.$1))],
              ),
              content: AnimatedBuilder(
                animation: controller,
                builder: (_, _) {
                  final (category, names) = tabs[controller.index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (category == 'Board')
                        Text(
                          context.t(
                            'Tap the stars beside the sink readings to review awards. Earned stars are red. Speed and Zoom are below the tray.',
                          ),
                        )
                      else
                        Text(
                          context.t(
                            'Parts start as shown in the tray. Tap to rotate. Drag a part onto the tray to return it.',
                          ),
                        ),
                      if (context.sheet.usesWatercolourPaper)
                        Text(
                          context.t(
                            'The tray shows each part’s name and quantity. Press and hold a part to read its rule.',
                          ),
                        ),
                      _EquipmentList(names, level),
                    ],
                  );
                },
              ),
            );
          },
        ),
      );
    },
  );
}

class BendLesson extends StatefulWidget {
  const BendLesson({
    super.key,
    required this.step,
    required this.needsRotation,
    this.onNext,
    required this.child,
  });
  final BendStep step;
  final bool needsRotation;
  final VoidCallback? onNext;
  final Widget child;

  @override
  State<BendLesson> createState() => _BendLessonState();
}

class _BendLessonState extends State<BendLesson> {
  final portal = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final text = switch (step) {
      BendStep.source =>
        'The 1 waits at the source. When the run starts, it follows the arrow.',
      BendStep.sink =>
        'Sink A has one slot marked 1. It fills when a 1 arrives.',
      BendStep.place =>
        'Tap the outlined cell to place Turn with its arrow pointing right.',
      BendStep.watch when widget.needsRotation => 'Tap Turn until it points down toward A to start. A bit collects the token if it crosses its cell.',
      BendStep.watch => 'Tap Play below the tray to start. A bit collects the token if it crosses its cell.',
      BendStep.finished => '',
    };
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: portal,
      child: widget.child,
      overlayChildBuilder: (context, info) {
        if (widget.onNext == null ||
            ModalRoute.isCurrentOf(this.context) != true) {
          return const SizedBox.shrink();
        }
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
        final width = math.min(280.0, rightEdge - leftEdge);
        final left = (anchor.center.dx - width / 2)
            .clamp(leftEdge, math.max(leftEdge, rightEdge - width))
            .toDouble();
        final roomAbove = anchor.top - bounds.top;
        final roomBelow = bounds.bottom - anchor.bottom;
        final above = roomAbove > roomBelow;
        final tip = (anchor.center.dx - left)
            .clamp(12.0, width - 12)
            .toDouble();
        return Positioned(
          left: left,
          width: width,
          top: above ? null : anchor.bottom + 2,
          bottom: above ? info.overlaySize.height - anchor.top + 2 : null,
          child: Semantics(
            liveRegion: true,
            child: CustomPaint(
              painter: _BubbleDrawing(above, tip, context.sheet),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(0, (above ? roomAbove : roomBelow) - 2),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    above ? 10 : 19,
                    14,
                    above ? 19 : 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          key: ValueKey(step),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('Tutorial · {n} of {total}', {
                                  'n': step.index + 1,
                                  'total': BendStep.finished.index,
                                }),
                                style: draftingLettering(
                                  13,
                                  color: context.sheet.approval,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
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
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: OutlinedButton(
                          onPressed: widget.onNext,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.sheet.ink,
                            side: BorderSide(color: context.sheet.approval),
                            minimumSize: const Size(64, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: draftingControlLettering,
                          ),
                          child: Text(context.t('Next')),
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
