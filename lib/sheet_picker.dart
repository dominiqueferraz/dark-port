import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'junction_maze.dart';
import 'maze_store.dart';
import 'sheet_style.dart';
import 'sheet_icons.dart';

class SheetPicker extends StatefulWidget {
  const SheetPicker({
    super.key,
    required this.stars,
    required this.inGroup,
    required this.onBack,
    required this.onOpen,
    required this.onGroup,
    this.focus,
    this.unlocked = const {},
    this.groupNumber = 1,
  });
  final Map<String, int> stars;
  final bool inGroup;
  final VoidCallback onBack;
  final ValueChanged<int> onGroup;
  final int groupNumber;
  final ValueChanged<MazeSheet> onOpen;
  final MazeSheet? focus;
  final Set<String> unlocked;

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
    final group = mazeGroups[widget.groupNumber - 1];
    final levels = widget.inGroup ? group.sheets : allMazeSheets;
    final done = levels.where((s) => _marks(s) & 1 != 0).length;
    final next = levels
        .where(
          (s) =>
              _marks(s) & 1 == 0 &&
              isMazeSheetOpen(s, widget.stars, widget.unlocked),
        )
        .firstOrNull;
    final focus = widget.focus ?? next ?? levels.first;
    return DraftingScaffold(
      child: DraftingSheet(
        child: Column(
          children: [
            ConsoleHeader(
              title: context
                  .t(widget.inGroup ? group.title : 'Endless Mode')
                  .toUpperCase(),
              backLabel: !widget.inGroup
                  ? 'Return to title'
                  : 'Back to Endless Mode',
              caption: context.t('{done} of {total} complete', {
                'done': done,
                'total': levels.length,
              }),
              onBack: widget.onBack,
              action: !widget.inGroup
                  ? null
                  : SizedBox(
                      width: 94,
                      height: 46,
                      child: _groupIllustration(context, group),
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
                      (!widget.inGroup
                          ? 116
                          : box.maxHeight < 350
                          ? 68
                          : 84) *
                      scale;
                  final stride = (!widget.inGroup ? 148 : 116) * scale,
                      margin = 18 * scale;
                  final height = math.max(box.maxHeight, side + 120 * scale);
                  final top = (height - side - 44 * scale) * .44;
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: height),
                      child: Scrollbar(
                        controller: scroll,
                        thumbVisibility: true,
                        interactive: true,
                        child: SingleChildScrollView(
                          controller: scroll,
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minWidth: box.maxWidth),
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
                                    if (!widget.inGroup)
                                      for (final item in mazeGroups)
                                        SizedBox(
                                          width: stride,
                                          child: _groupCard(
                                            context,
                                            side,
                                            item,
                                          ),
                                        )
                                    else
                                      for (final level in levels)
                                        SizedBox(
                                          key: level == focus ? focusKey : null,
                                          width: stride,
                                          child: _sheetCard(
                                            context,
                                            level,
                                            side,
                                            level == next,
                                          ),
                                        ),
                                  ],
                                ),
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

  int _marks(MazeSheet sheet) => widget.stars[sheet.progressId] ?? 0;

  Widget _groupIllustration(BuildContext context, MazeGroup group) {
    final theme = context.sheet.playerTheme.id;
    return Image.asset(
      'assets/groups/$theme/${group.illustrationId}.webp',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }

  Widget _groupCard(BuildContext context, double side, MazeGroup group) {
    final members = group.sheets;
    final done = members.where((s) => _marks(s) & 1 != 0).length;
    final unlocked = isMazeGroupOpen(group, widget.stars, widget.unlocked);
    final earned = members.fold(
      0,
      (sum, sheet) => sum + sheet.earnedStars(_marks(sheet)),
    );
    final total = members.fold(0, (sum, sheet) => sum + sheet.starBits.length);
    return _card(
      context,
      side: side,
      key: ValueKey('group-${group.number}'),
      scene: _groupIllustration(context, group),
      title: context.t(group.title),
      number: '${group.number}',
      status: context.t(unlocked ? 'Open' : 'Locked'),
      prerequisite: unlocked ? null : prerequisiteFor(members.first),
      open: unlocked ? () => widget.onGroup(group.number) : null,
      current: unlocked && done < members.length,
      complete: done == members.length,
      starLabel: context.t('{earned} of {total} Solution Stars', {
        'earned': earned,
        'total': total,
      }),
      awards: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SolutionStar(earned: earned == total, size: 13),
            Text(' $earned / $total', style: draftingLettering(12)),
          ],
        ),
      ),
    );
  }

  Widget _sheetCard(
    BuildContext context,
    MazeSheet level,
    double side,
    bool current,
  ) {
    final marks = _marks(level);
    final complete = marks & 1 != 0;
    final unlocked = isMazeSheetOpen(level, widget.stars, widget.unlocked);
    final status = context.t(
      !unlocked
          ? 'Locked'
          : complete
          ? 'Play Again'
          : 'Start',
    );
    final title = context.t(level.title);
    final count = level.earnedStars(marks);
    final open = unlocked ? () => widget.onOpen(level) : null;
    return _card(
      context,
      side: side,
      key: ValueKey('open-${level.progressId}'),
      title: title,
      number: level.number,
      status: status,
      prerequisite: unlocked ? null : prerequisiteFor(level),
      starLabel: context.t('{earned} of {total} Solution Stars', {
        'earned': count,
        'total': level.starBits.length,
      }),
      open: open,
      current: current,
      complete: complete,
      awards: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            for (final bit in level.starBits)
              SolutionStar(earned: marks & bit != 0, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required double side,
    required Key key,
    Widget? scene,
    required String title,
    required String number,
    required String status,
    required MazeSheet? prerequisite,
    required String starLabel,
    required VoidCallback? open,
    required bool current,
    required bool complete,
    required Widget awards,
  }) {
    final sheet = context.sheet;
    final locked = open == null;
    final hint = prerequisite == null
        ? null
        : context.t('Complete {sheet} to unlock', {
            'sheet': '${prerequisite.number} ${context.t(prerequisite.title)}',
          });
    return Semantics(
      button: true,
      enabled: !locked,
      label: scene == null
          ? '$number. $title'
          : "${context.t('Group {n}', {'n': number})}. $title",
      value: [
        status,
        if (complete && scene != null) context.t('Done'),
        hint ?? starLabel,
      ].join('. '),
      onTap: open,
      excludeSemantics: true,
      child: Tooltip(
        message: hint ?? '$title · $status',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            onTap: open,
            autofocus:
                open != null &&
                (scene != null || widget.focus?.number == number),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Ink(
                  width: side,
                  height: side,
                  decoration: BoxDecoration(
                    color: locked
                        ? Color.alphaBlend(
                            sheet.ink.withValues(alpha: .06),
                            sheet.paper,
                          )
                        : sheet.paper,
                    border: Border.all(
                      color: locked ? sheet.faint : sheet.ink,
                      width: current ? 2 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: Column(
                    children: [
                      if (scene != null || !locked)
                        Row(
                          children: [
                            if (scene != null)
                              Text(
                                number,
                                style: draftingLettering(
                                  9,
                                  color: sheet.faint,
                                  spacing: .5,
                                ),
                              ),
                            const Spacer(),
                            if (!locked)
                              IconTheme.merge(
                                data: IconThemeData(
                                  color: complete ? sheet.stamp : sheet.ink,
                                ),
                                child: scene == null
                                    ? const SheetIcon(SheetGlyph.play, size: 13)
                                    : const Icon(Icons.arrow_forward, size: 13),
                              ),
                          ],
                        ),
                      Expanded(
                        child: scene != null
                            ? Opacity(opacity: locked ? .4 : 1, child: scene)
                            : Center(
                                child: Text(
                                  number,
                                  style: draftingLettering(
                                    24,
                                    color: complete
                                        ? sheet.stamp
                                        : locked
                                        ? sheet.faint
                                        : sheet.ink,
                                  ),
                                ),
                              ),
                      ),
                      if (scene != null) const SizedBox(height: 8),
                      if (locked)
                        Container(
                          width: double.infinity,
                          color: sheet.faint,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 3,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 3,
                              children: [
                                Icon(
                                  Icons.lock_outline,
                                  size: 12,
                                  color: sheet.paper,
                                ),
                                Text(
                                  status.toUpperCase(),
                                  style: draftingLettering(
                                    11,
                                    color: sheet.paper,
                                    spacing: .4,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        awards,
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3,
                    children: [
                      Flexible(
                        child: Text(
                          title.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: draftingLettering(12, spacing: .5),
                        ),
                      ),
                      if (complete) const SheetCompletionTick(size: 14),
                    ],
                  ),
                ),
                if (prerequisite != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(3, 3, 3, 0),
                    child: Text(
                      context.t('Complete {sheet}', {
                        'sheet': prerequisite.number,
                      }),
                      textAlign: TextAlign.center,
                      style: draftingLettering(12, color: sheet.faint),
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
