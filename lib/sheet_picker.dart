import 'dart:math' as math;

import 'package:flutter/semantics.dart' show OrdinalSortKey;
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
  (Size, double, MazeSheet)? _focusedLayout;

  void _revealFocusOnResize(Size size, double scale, MazeSheet focus) {
    final layout = (size, scale, focus);
    if (_focusedLayout == layout) return;
    _focusedLayout = layout;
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
                  if (widget.inGroup) {
                    _revealFocusOnResize(box.biggest, scale, focus);
                  }
                  if (box.maxWidth >= 680 && box.maxHeight >= 450) {
                    return widget.inGroup
                        ? _puzzlePath(context, box, scale, levels, focus, next)
                        : _groupRows(context, box, scale);
                  }
                  final side =
                      (widget.inGroup
                          ? (box.maxHeight < 350 ? 68.0 : 84.0)
                          : 116.0) *
                      scale;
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

  Widget _puzzlePath(
    BuildContext context,
    BoxConstraints box,
    double scale,
    List<MazeSheet> levels,
    MazeSheet focus,
    MazeSheet? next,
  ) {
    // Reserve space outside the captions for the two bends.
    const gutter = 28.0;
    final available = box.maxWidth - 2 * gutter;
    final preferred = levels.length <= 21 ? 7 : 8;
    final columns = (available / (86 * scale)).floor().clamp(2, preferred);
    final rows = (levels.length / columns).ceil();
    final stride = math.min(144 * scale, available / columns);
    final side = math
        .min(stride - 22, box.maxHeight / rows - 56 * scale)
        .clamp(68 * scale, 100 * scale);
    final gap = box.maxHeight > 640 ? 26.0 : 16.0;

    Widget pathRow(int index) {
      final reverse = index.isOdd;
      final entries = levels.skip(index * columns).take(columns);
      return CustomPaint(
        painter: _PuzzlePathRow(
          context.sheet,
          y: side / 2,
          reverse: reverse,
          first: index == 0,
          last: index == rows - 1,
          endInset: (columns - entries.length) * stride / 2,
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: index == rows - 1 ? 0 : gap),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: reverse ? TextDirection.rtl : TextDirection.ltr,
            children: [
              for (final level in entries)
                SizedBox(
                  key: level == focus ? focusKey : null,
                  width: stride,
                  child: _sheetCard(context, level, side, level == next),
                ),
            ],
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _RegisterGrid(context.sheet),
      child: Center(
        child: SizedBox(
          width: columns * stride + 2 * gutter,
          child: FocusTraversalGroup(
            policy: WidgetOrderTraversalPolicy(),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [for (var i = 0; i < rows; i++) pathRow(i)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _groupRows(BuildContext context, BoxConstraints box, double scale) {
    final columns = (mazeGroups.length + 1) ~/ 2;
    // Allow two lines of caption per card and a quarter-card gap between rows.
    final availableHeight = box.maxHeight - 2 * (7 + 36 * scale) - 24;
    final side = math
        .min((box.maxWidth - 32) / columns - 36, availableHeight / 2.25)
        .clamp(116.0, 204.0);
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
      order: level.slot,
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

  Widget _puzzleNumber(BuildContext context, String number, Color color) {
    const fontSize = 21.0;
    final em = MediaQuery.textScalerOf(context).scale(fontSize);
    // DINish Condensed digits span 707 of 1024 font units above the baseline.
    // Center that span in the square, independent of the line's descenders.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        height: em,
        child: Baseline(
          baseline: em / 2 + em * 353.5 / 1024,
          baselineType: TextBaseline.alphabetic,
          child: Text(
            number,
            maxLines: 1,
            style: draftingLettering(
              fontSize,
              color: color,
            ).copyWith(height: 1),
          ),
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
    int? order,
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
    final borderWidth = current ? 2.0 : 1.0;
    const cornerSize = 14.0;
    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox.square(
          dimension: cornerSize,
          child: complete ? const SheetCompletionTick(size: cornerSize) : null,
        ),
        if (scene != null)
          Text(
            number,
            style: draftingLettering(9, color: sheet.faint, spacing: .5),
          ),
        SizedBox.square(
          dimension: cornerSize,
          child: locked
              ? null
              : IconTheme.merge(
                  data: IconThemeData(
                    color: complete ? sheet.stamp : sheet.ink,
                  ),
                  child: scene == null
                      ? const SheetIcon(SheetGlyph.play, size: 13)
                      : const Icon(Icons.arrow_forward, size: 13),
                ),
        ),
      ],
    );
    final footer = locked
        ? Container(
            width: double.infinity,
            color: sheet.faint,
            padding: EdgeInsets.symmetric(
              horizontal: 3,
              vertical: scene == null ? 1 : 3,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  Icon(Icons.lock_outline, size: 12, color: sheet.paper),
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
        : awards;
    final hint = prerequisite == null
        ? null
        : context.t('Complete {sheet} to unlock', {
            'sheet': '${prerequisite.number} ${context.t(prerequisite.title)}',
          });
    return Semantics(
      button: true,
      sortKey: order == null ? null : OrdinalSortKey(order.toDouble()),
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
                      width: borderWidth,
                    ),
                  ),
                  // Ink adds the border to its padding. Keep the content fixed
                  // when the heavier outline moves to the next card.
                  padding: EdgeInsets.all(6 - borderWidth),
                  child: scene == null
                      ? Stack(
                          alignment: Alignment.center,
                          children: [
                            if (!locked)
                              Align(
                                alignment: Alignment.topCenter,
                                child: header,
                              ),
                            _puzzleNumber(
                              context,
                              number,
                              complete
                                  ? sheet.stamp
                                  : locked
                                  ? sheet.faint
                                  : sheet.ink,
                            ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: footer,
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            header,
                            Expanded(
                              child: Opacity(
                                opacity: locked ? (large ? .62 : .4) : 1,
                                child: scene,
                              ),
                            ),
                            SizedBox(height: large ? 12 : 8),
                            footer,
                          ],
                        ),
                ),
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    title.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: draftingLettering(
                      large ? 15 : 12,
                      color: sheet.ink,
                      spacing: .5,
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

/// Each row draws up to the next row's top edge. Using the laid-out height
/// keeps the turns joined even when translated captions wrap differently.
class _PuzzlePathRow extends CustomPainter {
  const _PuzzlePathRow(
    this.sheet, {
    required this.y,
    required this.reverse,
    required this.first,
    required this.last,
    required this.endInset,
  });

  final SheetStyle sheet;
  final double y, endInset;
  final bool reverse, first, last;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (reverse) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    const edge = 10.0, radius = 18.0;
    final exit = size.width - edge - endInset;
    final ink = Paint()
      ..color = sheet.ink
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final line = Path();
    if (first) {
      line.moveTo(edge, y);
    } else {
      line
        ..moveTo(edge, 0)
        ..lineTo(edge, y - radius)
        ..quadraticBezierTo(edge, y, edge + radius, y);
    }
    if (last) {
      line.lineTo(exit - 5, y);
    } else {
      line
        ..lineTo(exit - radius, y)
        ..quadraticBezierTo(exit, y, exit, y + radius)
        ..lineTo(exit, size.height);
    }
    canvas.drawPath(line, ink);
    if (first) {
      canvas.drawCircle(Offset(edge, y), 5, Paint()..color = sheet.ink);
    }
    if (last) {
      canvas.drawCircle(Offset(exit, y), 5, ink);
    } else {
      final mid = y + size.height / 2;
      final arrow = Path()
        ..moveTo(exit - 5, mid - 3)
        ..lineTo(exit, mid + 3)
        ..lineTo(exit + 5, mid - 3);
      canvas.drawPath(arrow, ink..strokeCap = StrokeCap.round);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PuzzlePathRow old) =>
      old.sheet != sheet ||
      old.y != y ||
      old.reverse != reverse ||
      old.first != first ||
      old.last != last ||
      old.endInset != endInset;
}
