import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_store.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

class SheetPicker extends StatefulWidget {
  const SheetPicker({
    super.key,
    required this.levels,
    required this.progress,
    required this.onBack,
    required this.onOpen,
    required this.group,
    required this.onGroup,
    this.focus,
  });
  final List<MachineLevel> levels;
  final MachineProgress progress;
  final VoidCallback onBack;
  final ValueChanged<int> onOpen;
  final int? focus;
  final String? group;
  final ValueChanged<String> onGroup;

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
    final group = widget.group;
    final visible = levels.indexed
        .where((e) => group == null || e.$2.group == group)
        .toList();
    final done = visible.where((e) => (marks[e.$2.id] ?? 0) & 1 != 0).length;
    final next = visible
        .where((e) => (marks[e.$2.id] ?? 0) & 1 == 0)
        .firstOrNull
        ?.$1;
    final focus =
        widget.focus != null && visible.any((e) => e.$1 == widget.focus)
        ? widget.focus!
        : next ?? visible.first.$1;
    return DraftingScaffold(
      child: DraftingSheet(
        child: Column(
          children: [
            ConsoleHeader(
              title: context.t(group ?? 'Endless Mode').toUpperCase(),
              backLabel: group == null
                  ? 'Return to title'
                  : 'Back to Endless Mode',
              caption: context.t('{done} of {total} complete', {
                'done': done,
                'total': visible.length,
              }),
              onBack: widget.onBack,
              action: group == null
                  ? null
                  : SizedBox(
                      width: 94,
                      height: 46,
                      child: WatercolourArt.groupScene(group).vignette(),
                    ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = math.max(
                    1.0,
                    MediaQuery.textScalerOf(context).scale(13) / 13,
                  );
                  final side =
                      (group == null
                          ? 116
                          : box.maxHeight < 350
                          ? 68
                          : 84) *
                      scale;
                  final stride = (group == null ? 148 : 116) * scale,
                      margin = 18 * scale;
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
                                  if (group == null)
                                    for (final (n, name)
                                        in levels.groups.indexed)
                                      SizedBox(
                                        width: stride,
                                        key: name == levels[focus].group
                                            ? focusKey
                                            : null,
                                        child: _groupCard(
                                          context,
                                          name,
                                          n + 1,
                                          side,
                                          next != null &&
                                              levels[next].group == name,
                                        ),
                                      )
                                  else
                                    for (final (i, level) in visible)
                                      SizedBox(
                                        key: i == focus ? focusKey : null,
                                        width: stride,
                                        child: _sheetCard(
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

  Widget _groupCard(
    BuildContext context,
    String name,
    int number,
    double side,
    bool current,
  ) {
    final levels = widget.levels;
    final members = levels.indexed.where((e) => e.$2.group == name);
    final unlocked = members.any(
      (e) => widget.progress.isUnlocked(levels, e.$1),
    );
    final earned = members
        .expand(
          (e) => [
            1,
            2,
            4,
          ].where((bit) => (widget.progress.stars[e.$2.id] ?? 0) & bit != 0),
        )
        .length;
    final total = members.length * 3;
    return _card(
      context,
      side: side,
      key: ValueKey('group-$name'),
      kind: 'GROUP',
      scene: WatercolourArt.groupScene(name),
      title: context.t(name),
      number: '$number',
      status: context.t(unlocked ? 'Open' : 'Locked'),
      hint: unlocked ? null : _lockHint(context, members.first.$1),
      open: unlocked ? () => widget.onGroup(name) : null,
      current: current,
      complete: members.every(
        (e) => (widget.progress.stars[e.$2.id] ?? 0) & 1 != 0,
      ),
      icon: unlocked ? Icons.arrow_forward : Icons.lock_outline,
      starLabel: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': total,
      }),
      awards: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star, size: 13, color: context.sheet.stamp),
          Text(' $earned / $total', style: draftingLettering(12)),
        ],
      ),
    );
  }

  String _lockHint(BuildContext context, int index) => context.t(
    'Complete {sheet} to unlock',
    {'sheet': context.t(widget.levels[index - 1].title)},
  );

  Widget _sheetCard(
    BuildContext context,
    MachineLevel level,
    int i,
    double side,
    int marks,
    bool current,
  ) {
    final sheet = context.sheet;
    final complete = marks & 1 != 0;
    final unlocked = widget.progress.isUnlocked(widget.levels, i);
    final resume =
        widget.progress.layouts[level.id]?.isNotEmpty == true ||
        (level.id == 'bend' && widget.progress.lessons.bend != BendStep.source);
    final status = context.t(
      !unlocked
          ? 'Locked'
          : complete
          ? 'Replay'
          : resume
          ? 'Resume'
          : 'Start',
    );
    final title = context.t(level.title);
    final count = [1, 2, 4].where((bit) => marks & bit != 0).length;
    final open = unlocked ? () => widget.onOpen(i) : null;
    return _card(
      context,
      side: side,
      key: ValueKey('open-${level.id}'),
      kind: 'SHEET',
      title: title,
      number: widget.levels.sheetNumber(i),
      status: status,
      hint: unlocked ? null : _lockHint(context, i),
      starLabel: context.t('{n} of 3 earned', {'n': count}),
      open: open,
      current: current,
      complete: complete,
      icon: !unlocked
          ? Icons.lock_outline
          : complete
          ? Icons.replay
          : resume
          ? Icons.play_circle_outline
          : Icons.play_arrow,
      awards: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 2,
        children: [
          for (final bit in [1, 2, 4])
            Icon(
              marks & bit != 0 ? Icons.star : Icons.star_border,
              size: 14,
              color: marks & bit != 0 ? sheet.stamp : sheet.faint,
            ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required double side,
    required Key key,
    required String kind,
    WatercolourArt? scene,
    required String title,
    required String number,
    required String status,
    required String? hint,
    required String starLabel,
    required VoidCallback? open,
    required bool current,
    required bool complete,
    required IconData icon,
    required Widget awards,
  }) {
    final sheet = context.sheet;
    return Semantics(
      button: true,
      enabled: open != null,
      hint: hint,
      label: '$number. $title',
      value: '$status. $starLabel',
      onTap: open,
      excludeSemantics: true,
      child: Tooltip(
        message: hint ?? '$title · $status',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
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
                              scene == null
                                  ? context.t(kind)
                                  : context.t('GROUP {number}', {
                                      'number': number,
                                    }),
                              style: draftingLettering(
                                9,
                                color: sheet.faint,
                                spacing: .5,
                              ),
                            ),
                          ),
                          Icon(
                            icon,
                            size: 13,
                            color: complete ? sheet.stamp : sheet.ink,
                          ),
                        ],
                      ),
                      Expanded(
                        child:
                            scene?.vignette() ??
                            Center(
                              child: Text(
                                number,
                                style: draftingLettering(
                                  24,
                                  color: complete ? sheet.stamp : sheet.ink,
                                ),
                              ),
                            ),
                      ),
                      awards,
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
