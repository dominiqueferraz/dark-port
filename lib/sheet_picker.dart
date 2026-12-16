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
                key: const ValueKey('register'),
                builder: (context, box) {
                  final scale = math.max(
                    1.0,
                    MediaQuery.textScalerOf(context).scale(13) / 13,
                  );
                  if (!widget.inGroup &&
                      box.maxWidth >= 680 &&
                      box.maxHeight >= 450) {
                    return _groupRows(context, box, scale);
                  }
                  final side = (widget.inGroup
                      ? (box.maxHeight < 350 ? 68.0 : 84.0)
                      : 116.0) * scale;
                  final height = math.max(box.maxHeight, side + 120 * scale);
                  return SingleChildScrollView(
                    child: Scrollbar(
                      controller: scroll,
                      thumbVisibility: true,
                      interactive: true,
                      child: SingleChildScrollView(
                        controller: scroll,
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: box.maxWidth,
                            minHeight: height,
                          ),
                          child: CustomPaint(
                            painter: _RegisterGrid(context.sheet),
                            child: Center(
                              child: _registerRow(
                                context,
                                side: side,
                                margin: 18 * scale,
                                cards: [
                                  if (!widget.inGroup)
                                    for (final item in mazeGroups)
                                      SizedBox(
                                        width: 148 * scale,
                                        child: _groupCard(context, side, item),
                                      )
                                  else
                                    for (final level in levels)
                                      SizedBox(
                                        key: level == focus ? focusKey : null,
                                        width: 116 * scale,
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupRows(BuildContext context, BoxConstraints box, double scale) {
    final columns = (mazeGroups.length + 1) ~/ 2;
    // Allow two lines of caption per card and a quarter-card gap between rows.
    final availableHeight = box.maxHeight - 2 * (7 + 36 * scale) - 24;
    final side = math.min(
      (box.maxWidth - 32) / columns - 36,
      availableHeight / 2.25,
    ).clamp(116.0, 204.0);
    Widget row(Iterable<MazeGroup> groups) => _registerRow(
      context,
      side: side,
      margin: 12,
      cards: [
        for (final item in groups)
          SizedBox(
            width: side + 36,
            child: _groupCard(context, side, item, large: true),
          ),
      ],
    );

    return CustomPaint(
      painter: _RegisterGrid(context.sheet),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: side / 4,
            children: [
              row(mazeGroups.take(columns)),
              row(mazeGroups.skip(columns)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _registerRow(
    BuildContext context, {
    required double side,
    required double margin,
    required List<Widget> cards,
  }) => CustomPaint(
    painter: _RegisterLine(context.sheet, side / 2, margin),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: margin),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: cards,
      ),
    ),
  );

  int _marks(MazeSheet sheet) => widget.stars[sheet.progressId] ?? 0;

  Widget _groupIllustration(BuildContext context, MazeGroup group) {
    final theme = context.sheet.playerTheme.id;
    return Image.asset(
      'assets/groups/$theme/${group.illustrationId}.webp',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }

  Widget _groupCard(
    BuildContext context,
    double side,
    MazeGroup group, {
    bool large = false,
  }) {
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
      large: large,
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
    bool large = false,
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
                            ? Opacity(
                                opacity: locked ? (large ? .62 : .4) : 1,
                                child: scene,
                              )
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
                      if (scene != null) SizedBox(height: large ? 12 : 8),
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
                          style: draftingLettering(large ? 15 : 12, spacing: .5),
                        ),
                      ),
                      if (complete) const SheetCompletionTick(size: 14),
                    ],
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

class _RegisterGrid extends CustomPainter {
  const _RegisterGrid(this.sheet);
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = sheet.grid.withValues(alpha: .7);
    for (double x = 24; x < size.width; x += 24) {
      for (double row = 24; row < size.height - 24; row += 24) {
        canvas.drawCircle(Offset(x, row), .8, ink);
      }
    }
  }

  @override
  bool shouldRepaint(_RegisterGrid old) => sheet != old.sheet;
}

class _RegisterLine extends CustomPainter {
  const _RegisterLine(this.sheet, this.y, this.inset);
  final SheetStyle sheet;
  final double y, inset;
  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(inset, y), end = Offset(size.width - inset, y);
    final ink = Paint()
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
