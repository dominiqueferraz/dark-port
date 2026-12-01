import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import 'board_history.dart';
import 'board_viewport.dart';
import 'watercolour_rules.dart';
import 'watercolour_icons.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'machine_result.dart';
import 'machine_lessons.dart';
import 'how_to_play.dart';
import 'machine_store.dart';
import 'parts_tray.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';

class MachineRoom extends StatefulWidget {
  const MachineRoom({
    super.key,
    required this.level,
    required this.number,
    required this.sheetNumber,
    required this.count,
    required this.initial,
    this.previouslyStarted = false,
    required this.history,
    required this.stars,
    required this.pace,
    required this.lessons,
    required this.onLessonChanged,
    required this.onLayout,
    required this.onStars,
    required this.onPace,
    required this.onBack,
    required this.onSettings,
    required this.onNext,
    required this.onHome,
  });
  final MachineLessons lessons;
  final VoidCallback onLessonChanged;
  final MachineLevel level;
  final int number, count, stars, pace;
  final String sheetNumber;
  final Layout initial;
  final bool previouslyStarted;
  final BoardHistory<Layout> history;
  final ValueChanged<Layout> onLayout;
  final ValueChanged<int> onStars, onPace;
  final VoidCallback onBack, onSettings, onNext, onHome;
  @override
  State<MachineRoom> createState() => _MachineRoomState();
}

class _MachineRoomState extends State<MachineRoom>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  MachineLevel get level => widget.level;
  late Layout parts;
  late MachineBeat beat;
  final activePulses = <MachineBeat, double>{};
  late Map<Cell, int> route;
  late Part tool;
  late final bool startedOnEntry;
  late int pace, stars;
  late Ticker clock;
  final boardTime = ValueNotifier(0.0), surface = GlobalKey();
  Duration? previous;
  double beatStarted = 0, elapsed = 0;
  late double beatDuration;
  bool completed = false, active = true;
  bool pendingCompletion = false,
      reportOpen = false,
      failureReported = false,
      draggingFromTray = false;
  int exhaustedRuns = 0, beatNumber = 0;
  // Compare full beat states at doubling intervals to recognize a repeating
  // machine without retaining its entire run.
  MachineBeat? cycleStart;
  int cycleLength = 0, cycleWindow = 1;
  bool repeating = false;
  int attempt = 0;
  Cell? origin;
  Offset? start;
  (Cell, Piece)? preview;
  BendStep get step =>
      level.id == 'bend' ? widget.lessons.bend : BendStep.finished;
  bool get guided => step != BendStep.finished;
  Cell get bend => math.Point(level.sinks.first.at.x, level.sources.first.at.y);
  bool get awaitingTutorialPlay => step == BendStep.watch && !clock.isActive;
  Cell? get target => switch (step) {
    BendStep.source => level.sources.first.at,
    BendStep.watch => awaitingTutorialPlay ? bend : level.tokenCell,
    BendStep.sink => level.sinks.first.at,
    BendStep.place => bend,
    _ => null,
  };

  void advance(BendStep next, [String? learned]) {
    setState(() {
      widget.lessons.bend = next;
      if (learned != null) widget.lessons.seen.add(learned);
    });
    widget.onLessonChanged();
  }

  Future<void> introduce() async {
    if (!mounted || guided) return;
    final items = level.equipment
        .where((name) => !widget.lessons.seen.contains(name))
        .toList();
    if (items.isEmpty) return;
    await showNewEquipment(context, level, items);
    if (!mounted) return;
    widget.lessons.seen.addAll(items);
    widget.onLessonChanged();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    parts = widget.initial;
    pace = widget.pace;
    stars = widget.stars;
    startedOnEntry = widget.previouslyStarted;
    tool = level.stock.keys.first;
    restart();
    WidgetsBinding.instance.addPostFrameCallback((_) => introduce());
    clock = createTicker(tick);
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
    boardTime.dispose();
    super.dispose();
  }

  void restart() {
    activePulses.clear();
    beat = MachineBeat.start(level);
    route = traceMachine(level, parts);
    beatStarted = 0;
    elapsed = 0;
    beatDuration = 1 / pace;
    beatNumber = 0;
    boardTime.value = 0;
    previous = null;
    completed = false;
    pendingCompletion = false;
    failureReported = false;
    exhaustedRuns = 0;
    resetCycle();
    preview = null;
    origin = null;
    start = null;
  }

  void resetCycle() {
    cycleStart = beat;
    cycleWindow = 1;
    cycleLength = 0;
    repeating = false;
  }

  void observeCycle() {
    final start = cycleStart;
    if (start == null || repeating || failureReported || parts.isEmpty) return;
    cycleLength++;
    repeating =
        listEquals(start.bits, beat.bits) &&
        listEquals(start.fills, beat.fills);
    if (cycleLength == cycleWindow) {
      cycleStart = beat;
      cycleWindow *= 2;
      cycleLength = 0;
    }
  }

  Future<void> report(MachineReport kind) async {
    if (reportOpen || ModalRoute.isCurrentOf(context) != true) return;
    setState(() => reportOpen = true);
    final action = await showDialog<ResultAction>(
      context: context,
      builder: (_) => MachineResultDialog(
        report: kind,
        level: level,
        number: widget.sheetNumber,
        marks: stars,
        fills: List.of(beat.fills),
        loop: repeating,
        last: widget.number == widget.count,
      ),
    );
    if (!mounted) return;
    setState(() => reportOpen = false);
    switch (action) {
      case ResultAction.retry:
        resetBoard();
      case ResultAction.home:
        widget.onHome();
      case ResultAction.group:
        widget.onBack();
      case ResultAction.next:
        widget.onNext();
      case null:
        break;
    }
  }

  bool get canReport =>
      !reportOpen &&
      origin == null &&
      !draggingFromTray &&
      ModalRoute.isCurrentOf(context) == true;

  bool get runEnded => completed || failureReported;

  void tick(Duration now) {
    final last = previous;
    previous = now;
    if (!active || last == null || (guided && step != BendStep.watch)) return;
    if (!runEnded && (reportOpen || ModalRoute.isCurrentOf(context) != true)) {
      return;
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    elapsed += math.min(.10, (now - last).inMicroseconds / 1000000);
    boardTime.value = beatStarted + elapsed;
    final nowSeconds = boardTime.value;
    final lifetime = reduced
        ? RadioTiming.reducedLifetime
        : RadioTiming.lifetime;
    if (activePulses.isNotEmpty &&
        nowSeconds - activePulses.values.first >= lifetime) {
      setState(
        () => activePulses.removeWhere(
          (_, start) => nowSeconds - start >= lifetime,
        ),
      );
    }
    if (runEnded) {
      if (pendingCompletion && canReport) {
        pendingCompletion = false;
        report(MachineReport.complete);
      }
      if (!pendingCompletion && activePulses.isEmpty) clock.stop();
      return;
    }
    if (parts.isNotEmpty && (exhaustedRuns >= 2 || repeating)) {
      // Preserve the terminal sink readings until the current gesture finishes.
      if (canReport) {
        failureReported = true;
        report(MachineReport.incomplete);
      }
      return;
    }

    if (beat.bits.isEmpty) {
      if (elapsed >= .9) {
        setState(() {
          beat = MachineBeat.start(level);
          beatNumber = 0;
          resetCycle();
          beatStarted = nowSeconds;
          elapsed = 0;
          beatDuration = 1 / pace;
        });
      }
      return;
    }
    if (elapsed >= beatDuration) {
      elapsed -= beatDuration;
      setState(() {
        beat = beat.next(level, parts);
        beatStarted += beatDuration;
        beatDuration = RadioTiming.beatDuration(
          beat,
          level.range,
          pace,
          reduced,
        );
        if (beat.antennaHits.isNotEmpty) activePulses[beat] = beatStarted;
        beatNumber++;
      });
      if (beat.won) {
        stars |= beat.earnedStars(level, layout: parts);
        completed = true;
        if (guided) widget.lessons.bend = BendStep.finished;
        widget.onStars(stars);
        GameAudio.play(context, BoardCue.solved);
        if (canReport) {
          report(MachineReport.complete);
        } else {
          pendingCompletion = true;
        }
      }
      if (beat.bits.isEmpty && !beat.won) exhaustedRuns++;
      if (!beat.won && beat.bits.isNotEmpty) observeCycle();
      if (beat.refused.isNotEmpty) GameAudio.play(context, BoardCue.reject);
    }
  }

  bool get solving => !completed && !reportOpen;

  bool get canPlay =>
      parts.isNotEmpty &&
      (!guided || step == BendStep.watch) &&
      (!clock.isActive || runEnded) &&
      !reportOpen;

  void play() {
    setState(() {
      restart();
      if (!clock.isActive) clock.start();
    });
  }

  void resetBoard() {
    attempt++;
    widget.history.clear();
    tool = level.stock.keys.first;
    if (guided) widget.lessons.bend = BendStep.source;
    edit({}, remember: false);
  }

  void erasePart(Cell cell) {
    if (solving && parts.containsKey(cell)) {
      edit({...parts}..remove(cell));
    }
  }

  void edit(
    Layout next, {
    bool remember = true,
    BoardCue cue = BoardCue.place,
  }) {
    if (remember) widget.history.record(parts);
    setState(() {
      parts = next;
      if (step == BendStep.place || step == BendStep.watch) {
        widget.lessons.bend = parts.containsKey(bend)
            ? BendStep.watch
            : BendStep.place;
      }
      if (step == BendStep.watch) widget.lessons.seen.add('Data token');
      restart();
      if (parts.isEmpty) {
        clock.stop();
      } else if (!clock.isActive) {
        clock.start();
      }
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
    final direction =
        incoming != null && (part == Part.turn || part == Part.copy)
        ? (incoming + 1) % 4
        : 0;
    if (part == Part.copy) {
      final choices = incoming == null
          ? const [0, 1, 2, 3]
          : [direction, (incoming + 3) % 4, incoming];
      for (final heading in choices) {
        final exit = cell + headings[heading];
        if (level.passable(exit) || level.sinkIndex.containsKey(exit)) {
          return (part: part, direction: heading);
        }
      }
    }
    return (part: part, direction: direction);
  }

  bool available(Cell cell, Part part) =>
      (!guided || (step == BendStep.place && cell == bend)) &&
      level.allowsPart(cell) &&
      parts[cell] == null &&
      level.left(parts, part) > 0;
  void place(Cell c, Piece p) {
    if (!available(c, p.part)) return;
    if (guided) widget.lessons.seen.add('Turn');
    edit({...parts, c: guided ? aimed(c, p.part) : p});
  }

  void tap(Cell c) {
    if (!canTap(c)) return;
    final p = parts[c];
    if (p == null) {
      place(c, aimed(c, tool));
      return;
    }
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
        (guided && (step != BendStep.place || c != target)) ||
        !level.allowsPart(c) ||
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
          !guided && tool.orientations == 4
              ? (part: tool, direction: direction)
              : aimed(from, tool),
        ),
      );
    } else {
      final to = globalCell(d.globalPosition);
      setState(
        () => preview =
            to != null &&
                level.allowsPart(to) &&
                (parts[to] == null || to == from)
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
    if (to == from || to == level.tokenCell || parts.containsKey(to)) return;
    final next = {...parts}..remove(from);
    if (to != null && level.allowsPart(to)) {
      next[to] = moved;
    }
    edit(next);
  }

  Widget board(bool zoomed) => LayoutBuilder(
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
        builder: (context, _, _) => Stack(
          key: surface,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MachineGridDrawing(level, context.sheet.ink),
                ),
              ),
            ),
            for (final pulse in activePulses.entries)
              Positioned.fill(
                key: ObjectKey(pulse.key),
                child: RepaintBoundary(
                  child: AntennaRangePulse(
                    level: level,
                    hits: pulse.key.antennaHits,
                    time: boardTime,
                    started: pulse.value,
                    sheet: context.sheet,
                    reduced: reduced,
                  ),
                ),
              ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MachineDrawing(
                    level: level,
                    parts: parts,
                    beat: beat,
                    sheet: context.sheet,
                    preview: preview,
                    hidden: origin,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: MovingBits(
                      level,
                      beat,
                      context.sheet,
                      boardTime,
                      beatStarted,
                      beatDuration,
                      reduced,
                    ),
                  ),
                ),
              ),
            ),
            if (target case final cell?)
              Positioned.fromRect(
                rect: geometry.rect(cell).deflate(1),
                child: BendLesson(
                  step: step,
                  awaitingPlay: awaitingTutorialPlay,
                  onNext: switch (step) {
                    BendStep.source => () => advance(BendStep.sink, 'Source'),
                    BendStep.sink => () => advance(BendStep.place, 'Sink'),
                    _ => null,
                  },
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.sheet.approval.withValues(alpha: .08),
                        border: Border.all(
                          color: context.sheet.approval,
                          width: 1.8,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),
            for (var y = 0; y < level.height; y++)
              for (var x = 0; x < level.width; x++)
                Positioned.fromRect(
                  rect: geometry.rect(math.Point(x, y)),
                  child: cellGestures(context, Cell(x, y), zoomed),
                ),
          ],
        ),
      );
    },
  );

  Widget cellGestures(BuildContext context, Cell cell, bool zoomed) {
    final placed = parts.containsKey(cell);
    final draggable = placed || !zoomed;
    final removable = solving && placed;
    final onTap = canTap(cell) ? () => tap(cell) : null;
    return Semantics(
      key: ValueKey('cell-${cell.x}-${cell.y}'),
      label: cellLabel(context, cell),
      button: onTap != null,
      onTap: onTap,
      customSemanticsActions: removable
          ? {
              CustomSemanticsAction(label: context.t('Remove part')): () =>
                  erasePart(cell),
            }
          : null,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onTap: onTap,
        onDoubleTap: removable ? () => erasePart(cell) : null,
        onPanStart: draggable ? panStart : null,
        onPanUpdate: draggable ? panUpdate : null,
        onPanEnd: draggable ? panEnd : null,
        onPanCancel: draggable ? cancel : null,
      ),
    );
  }

  bool canTap(Cell cell) {
    if (guided) return step == BendStep.place && cell == bend;
    final piece = parts[cell];
    return piece == null ? available(cell, tool) : piece.part.orientations > 1;
  }

  String cellLabel(BuildContext context, Cell c) {
    final item = parts[c],
        mark = level.rows[c.y][c.x],
        loc = '${String.fromCharCode(65 + c.x)}${c.y + 1}';
    final tokenHere = c == level.tokenCell && !beat.hasDataToken;
    if (item != null) {
      return [
        '$loc ${context.t(item.part.label)} ${context.t(['East', 'South', 'West', 'North'][item.direction])}',
        ?equipmentRatingLabel(context, level, item.part.label),
      ].join(', ');
    }
    if (level.sinkIndex[c] case final i?) {
      return '$loc ${context.t('Sink {name}', {'name': mark})} · ${beat.fills[i]} / ${level.sinks[i].wants.length}';
    }
    final name = mark == '#'
        ? 'Wall'
        : mark != '.'
        ? 'Source'
        : tokenHere
        ? 'Data token'
        : c == level.tokenCell
        ? 'Reserved cell'
        : 'Empty';
    return [
      '$loc ${context.t(name)}',
      ?equipmentRatingLabel(context, level, name),
    ].join(', ');
  }

  Widget trayItem(BuildContext context, Part part) {
    final left = level.left(parts, part),
        symbol = PieceDrawing(
          (part: part, direction: 0),
          context.sheet,
          rating: level.equipmentRating(part.label)?.cells,
        );
    final rating = equipmentRatingLabel(context, level, part.label);
    final tile = Tooltip(
      message: context.t(part.label),
      child: Semantics(
        button: true,
        selected: tool == part,
        label: ['${context.t(part.label)} ×$left', ?rating].join(', '),
        child: GestureDetector(
          key: ValueKey('tray-${part.code}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => tool = part),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            decoration: BoxDecoration(
              color: tool == part
                  ? context.sheet.ink.withValues(alpha: .07)
                  : context.sheet.paper.withValues(alpha: .5),
              border: Border.all(
                color: tool == part ? context.sheet.ink : context.sheet.grid,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox.square(
                      dimension: 26,
                      child: CustomPaint(painter: symbol),
                    ),
                    Text(
                      '×$left',
                      style: draftingLettering(
                        13,
                        color: context.sheet.faint,
                        spacing: 0,
                      ),
                    ),
                  ],
                ),
                Text(context.t(part.label), style: PartsTray.labelStyle),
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
      onDragStarted: () {
        setState(() {
          tool = part;
          draggingFromTray = true;
        });
      },
      onDragUpdate: (details) {
        final c = globalCell(details.globalPosition);
        setState(
          () => preview = c != null && available(c, part)
              ? (c, aimed(c, part))
              : null,
        );
      },
      onDragEnd: (_) {
        draggingFromTray = false;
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
      if (beat.radioOrigins.isEmpty) {
        beatStarted = boardTime.value;
        elapsed = 0;
        beatDuration = 1 / pace;
      }
    });
    widget.onPace(pace);
  }

  @override
  Widget build(BuildContext context) {
    const beatStyle = TextStyle(
      fontFamily: 'DINish Condensed',
      fontSize: 14,
      height: 1.2,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    final showPlaceHint =
        parts.isEmpty && step != BendStep.source && step != BendStep.sink;
    final counterLabel = showPlaceHint
        ? context.t('Place to start')
        : context.t('Beat {n}', {'n': beatNumber});
    final done = stars & 1 != 0;
    final (paceName, paceIcon) = switch (pace) {
      2 => ('Slow', SheetGlyph.slow),
      5 => ('Fast', SheetGlyph.fast),
      _ => ('Normal', SheetGlyph.normal),
    };
    Widget button(String key, SheetGlyph icon, VoidCallback? action) =>
        Expanded(
          child: IconButton(
            tooltip: context.t(key),
            padding: EdgeInsets.zero,
            onPressed: action,
            icon: SheetIcon(icon),
          ),
        );
    final title = context.t(level.title);
    return PuzzleConsole(
      key: ValueKey(attempt),
      lessonTarget: target,
      coordinates: (size) {
        final grid = MachineGrid(size, level);
        return (
          columns: [
            for (var x = 0; x < level.width; x++) grid.at(math.Point(x, 0)).dx,
          ],
          rows: [
            for (var y = 0; y < level.height; y++) grid.at(math.Point(0, y)).dy,
          ],
        );
      },
      board: board,
      awards: Semantics(
        label: context.t('Solution stars'),
        value: context.t('{n} of 3 earned', {
          'n': [1, 2, 4].where((mask) => stars & mask != 0).length,
        }),
        button: true,
        child: TextButton(
          onPressed: () => report(MachineReport.stars),
          key: const ValueKey('puzzle-solution-stars'),
          style: TextButton.styleFrom(
            foregroundColor: context.sheet.stamp,
            minimumSize: const Size(84, 44),
            padding: const EdgeInsets.symmetric(horizontal: 7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              for (final mask in [1, 2, 4])
                Icon(
                  stars & mask != 0 ? Icons.star : Icons.star_border,
                  size: 17,
                ),
            ],
          ),
        ),
      ),
      counter: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Reserve the localized label and three fixed-width digits.
            Opacity(
              opacity: 0,
              child: Text(
                context.t('Beat {n}', {'n': '888'}),
                style: beatStyle,
              ),
            ),
            Text(
              counterLabel,
              key: const ValueKey('beat-counter'),
              style: beatStyle,
            ),
          ],
        ),
      ),
      header: LayoutBuilder(
        builder: (context, box) {
          final cellWidth = math.min(
            (box.maxWidth - 38) / 5,
            consoleButtonSize.width,
          );
          Widget headerButton(
            String label,
            SheetGlyph icon,
            VoidCallback onPressed,
          ) => SizedBox(
            width: cellWidth,
            height: consoleButtonSize.height,
            child: IconButton(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              tooltip: context.t(label),
              onPressed: onPressed,
              icon: SheetIcon(icon),
            ),
          );
          return WatercolourBar(
            iconCellWidth: cellWidth,
            child: Row(
              children: [
                headerButton('Back to group', SheetGlyph.back, widget.onBack),
                headerButton('Home', SheetGlyph.home, widget.onHome),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.sheetNumber,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: draftingLettering(
                        15,
                        weight: FontWeight.w600,
                        color: context.sheet.ink,
                      ),
                    ),
                  ),
                ),
                headerButton(
                  'How to play',
                  SheetGlyph.help,
                  () => showMachineControls(context),
                ),
                headerButton(
                  'Parts guide',
                  SheetGlyph.book,
                  () => showPartsGuide(context, level, {
                    ...widget.lessons.seen,
                    ...switch (step) {
                      BendStep.source => ['Source'],
                      BendStep.sink => ['Sink'],
                      BendStep.place => ['Turn'],
                      BendStep.watch => ['Data token'],
                      _ => <String>[],
                    },
                  }),
                ),
                headerButton(
                  'Settings',
                  SheetGlyph.settings,
                  widget.onSettings,
                ),
              ],
            ),
          );
        },
      ),
      title: title,
      status: done
          ? const Align(
              alignment: Alignment.centerRight,
              child: SheetDoneBadge(fontSize: 13),
            )
          : startedOnEntry
          ? Text(
              context.t('In progress'),
              textAlign: TextAlign.right,
              style: draftingLettering(
                13,
                color: context.sheet.ink,
                weight: FontWeight.w600,
              ),
            )
          : null,
      panel: Padding(
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SinkObjective(level: level, fills: beat.fills),
                SizedBox(
                  height: 12,
                  child: CustomPaint(
                    painter: _DashedRule(context.sheet.fineRule),
                  ),
                ),
                for (final (mask, label) in optionalObjectives(
                  context,
                  level,
                ).reversed)
                  Semantics(
                    checked: stars & mask != 0,
                    child: Row(
                      spacing: 4,
                      children: [
                        Icon(
                          stars & mask != 0 ? Icons.star : Icons.star_border,
                          size: 13,
                          color: stars & mask != 0
                              ? context.sheet.alarmBeam
                              : context.sheet.faint,
                        ),
                        Expanded(
                          child: Text(
                            label,
                            style: draftingLettering(15, spacing: .1),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (completed && !reportOpen)
              TextButton(
                onPressed: widget.onNext,
                child: Text(
                  context.t(widget.number == widget.count ? 'Finish' : 'Next'),
                ),
              ),
          ],
        ),
      ),
      tray: PartsTray(
        parts: [for (final part in level.stock.keys) trayItem(context, part)],
      ),
      tools: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          button('Play', SheetGlyph.play, canPlay ? play : null),
          button(paceName, paceIcon, speed),
          button('Reset', SheetGlyph.reset, resetBoard),
          button(
            'Undo',
            SheetGlyph.undo,
            solving && widget.history.canUndo
                ? () => edit(widget.history.undo(parts), remember: false)
                : null,
          ),
          button(
            'Redo',
            SheetGlyph.redo,
            solving && widget.history.canRedo
                ? () => edit(widget.history.redo(parts), remember: false)
                : null,
          ),
          button(
            'Erase',
            SheetGlyph.erase,
            solving && parts.isNotEmpty ? () => edit({}) : null,
          ),
        ],
      ),
    );
  }
}

class _DashedRule extends CustomPainter {
  const _DashedRule(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 4, size.width), y),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRule old) => old.color != color;
}
