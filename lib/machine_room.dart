import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import 'board_history.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'parts_tray.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';

const instructions =
    'Select a tray part and tap a cell, or drag it onto the grid. Drag from an empty cell to aim. Tap a placed part to rotate, or drag it away to remove it.';
Future<void> showMachineGuide(BuildContext context, Iterable<Part> stock) =>
    showDialog<void>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: context.t('Parts guide'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t(instructions)),
            const SizedBox(height: 8),
            Text(
              context.t(
                'Each source sends one bit. Sources, walls and sinks stop incoming bits. Fill every sink in the order shown.',
              ),
            ),
            for (final part in stock)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 32,
                      child: CustomPaint(
                        painter: PieceDrawing((
                          part: part,
                          direction: 0,
                        ), context.sheet),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${context.t(part.label)} · ${context.t(part.rule)}',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('Done')),
          ),
        ],
      ),
    );

class MachineRoom extends StatefulWidget {
  const MachineRoom({
    super.key,
    required this.level,
    required this.number,
    required this.count,
    required this.initial,
    required this.stars,
    required this.pace,
    required this.onLayout,
    required this.onStars,
    required this.onPace,
    required this.onBack,
    required this.onNext,
  });
  final MachineLevel level;
  final int number, count, stars, pace;
  final Layout initial;
  final ValueChanged<Layout> onLayout;
  final ValueChanged<int> onStars, onPace;
  final VoidCallback onBack, onNext;
  @override
  State<MachineRoom> createState() => _MachineRoomState();
}

class _MachineRoomState extends State<MachineRoom>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MachineLevel get level => widget.level;
  late Layout parts;
  late MachineBeat beat;
  late Map<Cell, int> route;
  late Part tool;
  late int pace, stars;
  late Ticker clock;
  final fraction = ValueNotifier(0.0),
      history = BoardHistory<Layout>(),
      surface = GlobalKey();
  Duration? previous;
  double elapsed = 0;
  bool completed = false, showResult = false, trayOpen = true, active = true;
  Cell? origin, selectedAntenna;
  Offset? start;
  (Cell, Piece)? preview;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    parts = widget.initial;
    pace = widget.pace;
    stars = widget.stars;
    tool = level.stock.keys.first;
    restart();
    clock = createTicker(tick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    previous = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clock.dispose();
    fraction.dispose();
    super.dispose();
  }

  void restart() {
    beat = MachineBeat.start(level);
    route = traceMachine(level, parts);
    elapsed = 0;
    fraction.value = 0;
    previous = null;
    completed = false;
    showResult = false;
    preview = null;
    origin = null;
    start = null;
  }

  void tick(Duration now) {
    final last = previous;
    previous = now;
    if (!active || last == null) return;
    elapsed += math.min(.10, (now - last).inMicroseconds / 1000000);
    if (beat.bits.isEmpty) {
      if (elapsed >= .9) {
        setState(() {
          beat = MachineBeat.start(level);
          elapsed = 0;
          fraction.value = 0;
        });
      }
      return;
    }
    if (elapsed >= 1 / pace) {
      elapsed -= 1 / pace;
      setState(() => beat = beat.next(level, parts));
      if (beat.won && !completed) {
        completed = true;
        showResult = true;
        stars |= 1 | (beat.star ? 2 : 0) | (parts.length <= level.par ? 4 : 0);
        widget.onStars(stars);
        GameAudio.play(context, BoardCue.solved);
      } else if (beat.refused.isNotEmpty) {
        GameAudio.play(context, BoardCue.reject);
      }
    }
    fraction.value = (elapsed * pace).clamp(0, 1);
  }

  void edit(
    Layout next, {
    bool remember = true,
    BoardCue cue = BoardCue.place,
  }) {
    if (remember) history.record(parts);
    setState(() {
      parts = next;
      restart();
    });
    widget.onLayout(parts);
    GameAudio.play(context, cue);
  }

  MachineGrid get grid => MachineGrid(
    (surface.currentContext!.findRenderObject() as RenderBox).size,
    level,
  );
  Cell? globalCell(Offset global) {
    final context = surface.currentContext;
    if (context == null || !BoardViewport.containsPointer(context, global)) {
      return null;
    }
    final box = context.findRenderObject() as RenderBox;
    final cell = grid.cell(box.globalToLocal(global));
    return level.contains(cell) ? cell : null;
  }

  Piece aimed(Cell cell, Part part) {
    final incoming = route[cell];
    return (
      part: part,
      direction: (incoming != null && (part == Part.turn || part == Part.copy))
          ? (incoming + 1) % 4
          : 0,
    );
  }

  bool available(Cell cell, Part part) =>
      level.free(cell) && parts[cell] == null && level.left(parts, part) > 0;
  void place(Cell c, Piece p) {
    if (!available(c, p.part)) return;
    selectedAntenna = p.part == Part.antenna ? c : null;
    edit({...parts, c: p});
  }

  void tap(Cell c) {
    if (!level.free(c)) return;
    final p = parts[c];
    if (p == null) {
      place(c, aimed(c, tool));
      return;
    }
    selectedAntenna = p.part == Part.antenna ? c : null;
    if (p.part.orientations > 1) {
      edit({
        ...parts,
        c: (part: p.part, direction: (p.direction + 1) % p.part.orientations),
      }, cue: BoardCue.turn);
    }
  }

  void panStart(DragStartDetails d) {
    final c = globalCell(d.globalPosition);
    if (c == null ||
        !level.free(c) ||
        (parts[c] == null && level.left(parts, tool) == 0)) {
      return;
    }
    origin = c;
    start = d.globalPosition;
  }

  void panUpdate(DragUpdateDetails d) {
    final from = origin;
    if (from == null) return;
    final p = parts[from];
    if (p == null) {
      final delta = d.globalPosition - start!;
      final direction = delta.dx.abs() > delta.dy.abs()
          ? (delta.dx > 0 ? 0 : 2)
          : (delta.dy > 0 ? 1 : 3);
      setState(
        () => preview = (
          from,
          tool.orientations == 4
              ? (part: tool, direction: direction)
              : aimed(from, tool),
        ),
      );
    } else {
      final to = globalCell(d.globalPosition);
      setState(
        () => preview =
            to != null && level.free(to) && (parts[to] == null || to == from)
            ? (to, p)
            : null,
      );
    }
  }

  void cancel() {
    setState(() {
      origin = null;
      preview = null;
      start = null;
    });
  }

  void panEnd(DragEndDetails d) {
    final from = origin;
    if (from == null) return;
    final moved = parts[from], proposed = preview;
    final to = globalCell(d.globalPosition);
    cancel();
    if (moved == null) {
      place(from, proposed?.$2 ?? aimed(from, tool));
      return;
    }
    if (to == from || (to != null && parts.containsKey(to))) return;
    final next = {...parts}..remove(from);
    if (to != null && level.free(to)) {
      next[to] = moved;
      selectedAntenna = moved.part == Part.antenna ? to : null;
    }
    edit(next);
  }

  Widget board(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final geometry = MachineGrid(box.biggest, level);
      final reduced = MediaQuery.disableAnimationsOf(context);
      return DragTarget<Part>(
        onWillAcceptWithDetails: (details) =>
            level.stock.containsKey(details.data),
        onAcceptWithDetails: (details) {
          final cell = globalCell(details.offset);
          if (cell != null) place(cell, aimed(cell, details.data));
        },
        builder: (context, _, _) => GestureDetector(
          key: surface,
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (d) => tap(geometry.cell(d.localPosition)),
          onPanStart: panStart,
          onPanUpdate: panUpdate,
          onPanEnd: panEnd,
          onPanCancel: cancel,
          child: CustomPaint(
            painter: MachineDrawing(
              level: level,
              parts: parts,
              beat: beat,
              route: route,
              sheet: context.sheet,
              preview: preview,
              hidden: origin,
              antenna: selectedAntenna,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: MovingBits(
                          level,
                          beat,
                          context.sheet,
                          fraction,
                          reduced,
                        ),
                      ),
                    ),
                  ),
                ),
                for (var y = 0; y < level.height; y++)
                  for (var x = 0; x < level.width; x++)
                    Positioned.fromRect(
                      rect: geometry.rect(math.Point(x, y)),
                      child: Semantics(
                        key: ValueKey('cell-$x-$y'),
                        label: cellLabel(context, math.Point(x, y)),
                        button: level.free(math.Point(x, y)),
                        onTap: level.free(math.Point(x, y))
                            ? () => tap(math.Point(x, y))
                            : null,
                        child: const Listener(behavior: HitTestBehavior.opaque),
                      ),
                    ),
              ],
            ),
          ),
        ),
      );
    },
  );
  String cellLabel(BuildContext context, Cell c) {
    final item = parts[c],
        mark = level.rows[c.y][c.x],
        loc = '${String.fromCharCode(65 + c.y)}${c.x + 1}';
    if (item != null) {
      return '$loc ${context.t(item.part.label)} ${context.t(['East', 'South', 'West', 'North'][item.direction])}';
    }
    if (level.sinkIndex[c] case final i?) {
      return '$loc $mark · ${beat.fills[i]} / ${level.sinks[i].wants.length}';
    }
    return '$loc ${context.t(mark == '#'
        ? 'Wall'
        : mark != '.'
        ? 'Source'
        : c == level.star
        ? 'Star cell'
        : 'Empty')}';
  }

  Widget trayItem(BuildContext context, Part part) {
    final left = level.left(parts, part),
        symbol = PieceDrawing((part: part, direction: 0), context.sheet);
    final tile = Tooltip(
      message: context.t(part.label),
      child: Semantics(
        button: true,
        selected: tool == part,
        label: '${context.t(part.label)} ×$left',
        child: GestureDetector(
          key: ValueKey('tray-${part.code}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => tool = part),
          child: Container(
            color: tool == part
                ? context.sheet.grid.withValues(alpha: .45)
                : Colors.transparent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(painter: symbol),
                  ),
                ),
                if (level.stock.length <= 2)
                  Flexible(
                    child: Text(
                      context.t(part.label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: draftingLettering(14),
                    ),
                  ),
                Text(' ×$left', style: draftingLettering(12)),
              ],
            ),
          ),
        ),
      ),
    );
    if (left == 0) return tile;
    return Draggable<Part>(
      data: part,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () => setState(() => tool = part),
      onDragUpdate: (details) {
        final c = globalCell(details.globalPosition);
        setState(
          () => preview = c != null && available(c, part)
              ? (c, aimed(c, part))
              : null,
        );
      },
      onDragEnd: (_) {
        if (mounted) cancel();
      },
      feedback: IgnorePointer(
        child: SizedBox.square(
          dimension: 32,
          child: CustomPaint(painter: symbol),
        ),
      ),
      child: tile,
    );
  }

  void speed() {
    setState(() {
      pace = switch (pace) {
        2 => 3,
        3 => 5,
        _ => 2,
      };
      elapsed = 0;
    });
    widget.onPace(pace);
  }

  @override
  Widget build(BuildContext context) {
    final paceName = switch (pace) {
      2 => 'Slow',
      5 => 'Fast',
      _ => 'Normal',
    };
    Widget button(String key, IconData icon, VoidCallback? action) => Expanded(
      child: IconButton(
        tooltip: context.t(key),
        padding: EdgeInsets.zero,
        onPressed: action,
        icon: Icon(icon, size: 20),
      ),
    );
    final title = context.t(level.title);
    return PuzzleConsole(
      board: board(context),
      header: ConsoleHeader(
        title: title,
        backLabel: 'Machine sheets',
        onBack: widget.onBack,
      ),
      panel: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${context.t('SHEET')} ${widget.number} / ${widget.count}',
              style: draftingLettering(12, spacing: 1.4),
            ),
            Text(context.t(level.goal), style: draftingLettering(23)),
            if (level.tip.isNotEmpty)
              Text(context.t(level.tip), style: draftingLettering(15)),
            if (level.range > 0 && level.stock.containsKey(Part.antenna))
              Text(
                context.t('Antenna range · {cells} cells', {
                  'cells': level.range,
                }),
                style: draftingLettering(14),
              ),
            const Divider(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (mask, label) in [
                  (1, context.t('Finish')),
                  (2, context.t('Star cell')),
                  (4, '${context.t('Par')} ${level.par}'),
                ])
                  Semantics(
                    checked: stars & mask != 0,
                    label: label,
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          stars & mask != 0 ? Icons.star : Icons.star_border,
                          size: 15,
                          color: context.sheet.stamp,
                        ),
                        const SizedBox(width: 2),
                        Text(label, style: draftingLettering(14)),
                      ],
                    ),
                  ),
              ],
            ),
            if (showResult) ...[
              Text(
                context.t('All sinks filled'),
                style: draftingLettering(21, color: context.sheet.approval),
              ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: widget.onNext,
                    child: Text(
                      context.t(
                        widget.number == widget.count ? 'Finish' : 'Next',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => showResult = false),
                    child: Text(context.t('Done')),
                  ),
                ],
              ),
            ] else if (completed)
              TextButton(
                onPressed: widget.onNext,
                child: Text(
                  context.t(widget.number == widget.count ? 'Finish' : 'Next'),
                ),
              ),
            TextButton.icon(
              onPressed: () => showMachineGuide(context, level.stock.keys),
              icon: const Icon(Icons.menu_book_outlined, size: 17),
              label: Text(context.t('Parts guide')),
            ),
          ],
        ),
      ),
      tray: PartsTray(
        parts: [for (final part in level.stock.keys) trayItem(context, part)],
        storedCount: level.stock.values.fold(0, (a, b) => a + b) - parts.length,
        expanded: trayOpen,
        onToggle: () => setState(() => trayOpen = !trayOpen),
      ),
      tools: Row(
        children: [
          button(
            'Undo',
            Icons.undo,
            history.canUndo
                ? () => edit(history.undo(parts), remember: false)
                : null,
          ),
          button(
            'Redo',
            Icons.redo,
            history.canRedo
                ? () => edit(history.redo(parts), remember: false)
                : null,
          ),
          button(
            'Clear',
            Icons.layers_clear_outlined,
            parts.isEmpty ? null : () => edit({}),
          ),
          Expanded(
            flex: 2,
            child: TextButton(
              onPressed: speed,
              child: Text(context.t(paceName)),
            ),
          ),
        ],
      ),
    );
  }
}
