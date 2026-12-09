import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'junction_maze.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_icons.dart';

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
    final next = levels.where((s) => _marks(s) & 1 == 0).firstOrNull;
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
                      child: WatercolourArt.station.vignette(
                        etched: context.sheet.usesFiberConsole,
                      ),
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
                                            allMazeSheets.indexOf(level),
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
  int _count(int marks) => [1, 2, 4].where((mask) => marks & mask != 0).length;

  bool _groupOpen(MazeGroup group) {
    final prior = allMazeSheets.indexOf(group.sheets.first) - 1;
    return prior < 0 ||
        _marks(allMazeSheets[prior]) & 1 != 0 ||
        group.sheets.any(
          (s) => _marks(s) & 1 != 0 || widget.unlocked.contains(s.progressId),
        );
  }

  Widget _groupCard(BuildContext context, double side, MazeGroup group) {
    final members = group.sheets;
    final done = members.where((s) => _marks(s) & 1 != 0).length;
    final prior = allMazeSheets.indexOf(members.first) - 1;
    final unlocked = _groupOpen(group);
    final earned = members.fold(0, (sum, sheet) => sum + _count(_marks(sheet)));
    final total = members.length * 3;
    return _card(
      context,
      side: side,
      key: ValueKey('group-${group.number}'),
      kind: 'GROUP',
      scene: WatercolourArt.station,
      title: context.t(group.title),
      number: '${group.number}',
      status: context.t(unlocked ? 'Open' : 'Locked'),
      hint: unlocked
          ? null
          : context.t('Complete {sheet} to unlock', {
              'sheet': context.t(allMazeSheets[prior].title),
            }),
      open: unlocked ? () => widget.onGroup(group.number) : null,
      current: unlocked && done < members.length,
      complete: done == members.length,
      icon: Icon(unlocked ? Icons.arrow_forward : Icons.lock_outline, size: 13),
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
    int i,
    double side,
    bool current,
  ) {
    final marks = _marks(level);
    final complete = marks & 1 != 0;
    final unlocked =
        complete ||
        widget.unlocked.contains(level.progressId) ||
        (level.slot == 1 && _groupOpen(mazeGroups[level.group - 1])) ||
        (i > 0 && _marks(allMazeSheets[i - 1]) & 1 != 0);
    final status = context.t(
      !unlocked
          ? 'Locked'
          : complete
          ? 'Replay'
          : 'Start',
    );
    final title = context.t(level.title);
    final count = _count(marks);
    final open = unlocked ? () => widget.onOpen(level) : null;
    return _card(
      context,
      side: side,
      key: ValueKey('open-${level.progressId}'),
      kind: 'SHEET',
      title: title,
      number: level.number,
      status: status,
      hint: unlocked
          ? null
          : context.t('Complete {sheet} to unlock', {
              'sheet': context.t(allMazeSheets[i - 1].title),
            }),
      starLabel: context.t('{earned} of {total} Solution Stars', {
        'earned': count,
        'total': 3,
      }),
      open: open,
      current: current,
      complete: complete,
      icon: !unlocked
          ? const Icon(Icons.lock_outline, size: 13)
          : complete
          ? const SheetIcon(SheetGlyph.reset, size: 13)
          : const SheetIcon(SheetGlyph.play, size: 13),
      awards: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 2,
        children: [
          for (final bit in [1, 2, 4])
            SolutionStar(earned: marks & bit != 0, size: 14),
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
    required Widget icon,
    required Widget awards,
  }) {
    final sheet = context.sheet;
    return Semantics(
      button: true,
      enabled: open != null,
      hint: hint,
      label: scene == null
          ? '$number. $title'
          : "${context.t('Group {n}', {'n': number})}. $title",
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
                          IconTheme.merge(
                            data: IconThemeData(
                              color: complete ? sheet.stamp : sheet.ink,
                            ),
                            child: icon,
                          ),
                        ],
                      ),
                      Expanded(
                        child:
                            scene?.vignette(
                              etched: context.sheet.usesFiberConsole,
                            ) ??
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3,
                    children: [
                      if (complete && scene == null)
                        const SheetCompletionTick(size: 14),
                      Flexible(
                        child: Text(
                          title.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: draftingLettering(12, spacing: .5),
                        ),
                      ),
                    ],
                  ),
                ),
                if (complete && scene != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: SheetDoneBadge(),
                  )
                else if (hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: draftingLettering(12),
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
