import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_store.dart';
import 'sheet_style.dart';

class SheetPicker extends StatefulWidget {
  const SheetPicker({
    super.key,
    required this.levels,
    required this.progress,
    required this.onBack,
    required this.onOpen,
    this.focus,
  });
  final List<MachineLevel> levels;
  final MachineProgress progress;
  final VoidCallback onBack;
  final ValueChanged<int> onOpen;
  final int? focus;

  @override
  State<SheetPicker> createState() => _SheetPickerState();
}

class _SheetPickerState extends State<SheetPicker> {
  final scroll = ScrollController();
  final focusKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = focusKey.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .5);
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final levels = widget.levels, marks = widget.progress.stars;
    final done = levels.where((l) => (marks[l.id] ?? 0) & 1 != 0).length;
    final next = levels.indexWhere((l) => (marks[l.id] ?? 0) & 1 == 0);
    final focus = widget.focus ?? math.max(0, next);
    return DraftingScaffold(
      child: DraftingSheet(
        child: Column(
          children: [
            ConsoleHeader(
              title: context.t('Sheets').toUpperCase(),
              caption: context.t('{done} of {total} complete', {
                'done': done,
                'total': levels.length,
              }),
              onBack: widget.onBack,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = math.max(
                    1.0,
                    MediaQuery.textScalerOf(context).scale(13) / 13,
                  );
                  final side = (box.maxHeight < 350 ? 68 : 84) * scale;
                  final stride = 116 * scale, margin = 18 * scale;
                  final height = math.max(box.maxHeight, side + 78 * scale);
                  final top = (height - side - 44 * scale) * .44;
                  return SingleChildScrollView(
                    child: SizedBox(
                      height: height,
                      child: Scrollbar(
                        controller: scroll,
                        thumbVisibility: true,
                        interactive: true,
                        child: SingleChildScrollView(
                          controller: scroll,
                          scrollDirection: Axis.horizontal,
                          child: CustomPaint(
                            painter: _RegisterLine(
                              context.sheet,
                              top + side / 2,
                              margin,
                            ),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                margin,
                                top,
                                margin,
                                0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final (i, level) in levels.indexed)
                                    SizedBox(
                                      key: i == focus ? focusKey : null,
                                      width: stride,
                                      child: _card(
                                        context,
                                        level,
                                        i,
                                        side,
                                        marks[level.id] ?? 0,
                                        i == next,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    MachineLevel level,
    int i,
    double side,
    int marks,
    bool current,
  ) {
    final sheet = context.sheet;
    final complete = marks & 1 != 0;
    final resume =
        widget.progress.layouts[level.id]?.isNotEmpty == true ||
        (level.id == 'bend' && widget.progress.lessons.bend != BendStep.source);
    final status = context.t(
      complete
          ? 'Replay'
          : resume
          ? 'Resume'
          : 'Start',
    );
    final title = context.t(level.title);
    final count = [1, 2, 4].where((bit) => marks & bit != 0).length;
    void open() => widget.onOpen(i);
    return Semantics(
      button: true,
      label: '${i + 1}. $title',
      value: '$status. ${context.t('{n} of 3 earned', {'n': count})}',
      onTap: open,
      excludeSemantics: true,
      child: Tooltip(
        message: '$title · $status',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('open-${level.id}'),
            onTap: open,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Ink(
                  width: side,
                  height: side,
                  decoration: BoxDecoration(
                    color: sheet.paper,
                    border: Border.all(
                      color: sheet.ink,
                      width: current ? 2 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.t('SHEET'),
                              style: draftingLettering(
                                9,
                                color: sheet.faint,
                                spacing: .5,
                              ),
                            ),
                          ),
                          Icon(
                            complete
                                ? Icons.replay
                                : resume
                                ? Icons.play_circle_outline
                                : Icons.play_arrow,
                            size: 13,
                            color: complete ? sheet.stamp : sheet.ink,
                          ),
                        ],
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            (i + 1).toString().padLeft(2, '0'),
                            style: draftingLettering(
                              24,
                              color: complete ? sheet.stamp : sheet.ink,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 2,
                        children: [
                          for (final bit in [1, 2, 4])
                            Icon(
                              marks & bit != 0 ? Icons.star : Icons.star_border,
                              size: 14,
                              color: marks & bit != 0
                                  ? sheet.stamp
                                  : sheet.faint,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    title.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: draftingLettering(12, spacing: .5),
                  ),
                ),
                if (complete)
                  Transform.rotate(
                    angle: -.10,
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: sheet.approval),
                      ),
                      child: Text(
                        context.t('APPROVED'),
                        style: draftingLettering(
                          9,
                          color: sheet.approval,
                          spacing: .7,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterLine extends CustomPainter {
  const _RegisterLine(this.sheet, this.y, this.inset);
  final SheetStyle sheet;
  final double y, inset;
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = sheet.grid.withValues(alpha: .7);
    for (double x = 24; x < size.width; x += 24) {
      for (double row = 24; row < size.height - 24; row += 24) {
        canvas.drawCircle(Offset(x, row), .8, ink);
      }
    }
    final start = Offset(inset, y), end = Offset(size.width - inset, y);
    ink
      ..color = sheet.ink
      ..strokeWidth = 1.4;
    canvas.drawLine(start, end, ink);
    canvas.drawCircle(start, 3, ink);
    canvas.drawCircle(end, 3, ink);
  }

  @override
  bool shouldRepaint(_RegisterLine old) =>
      sheet != old.sheet || y != old.y || inset != old.inset;
}
