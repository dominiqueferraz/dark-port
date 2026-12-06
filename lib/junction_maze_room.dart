import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'game_audio.dart';
import 'maze_grid.dart' show Cell, headings, cellLabel;
import 'maze_board_layout.dart';
import 'parts_tray.dart';
import 'puzzle_console.dart';
import 'puzzle_brief.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_icons.dart';

class JunctionMazeRoom extends StatefulWidget {
  const JunctionMazeRoom({
    super.key,
    required this.sheet,
    this.onHome,
    this.onGroup,
    this.onSettings,
    this.onCompleted,
    this.marks = 0,
  });
  final VoidCallback? onHome, onGroup, onSettings;
  final ValueChanged<int>? onCompleted;
  final int marks;
  final MazeSheet sheet;
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late var run = JunctionMaze(sheet: widget.sheet);
  late final layout = MazeBoardLayout(widget.sheet);
  late BuildTool selected = widget.sheet.initialTool;
  final boardKey = GlobalKey();
  Cell? dragging;
  int revision = 0;
  late var contacts = rotationContacts(run.build);
  final paintedFibers = <Object, ui.Picture>{};
  late final angles = [
    for (final _ in run.rotations) AnimationController.unbounded(vsync: this),
  ];
  static const beatDuration = Duration(milliseconds: 115);
  late final travel = AnimationController(vsync: this, duration: beatDuration);
  ui.PathMetric? previousStrand;
  ui.PathMetric? currentStrand;
  Timer? clock;
  bool get playing => clock != null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop();
    for (final angle in angles) {
      angle.dispose();
    }
    travel.dispose();
    for (final fiber in paintedFibers.values) {
      fiber.dispose();
    }
    super.dispose();
  }

  void stop() {
    clock?.cancel();
    clock = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && playing) setState(stop);
  }

  void rewind() {
    stop();
    run = JunctionMaze.fromBuild(run.build);
    for (final (i, angle) in angles.indexed) {
      angle.value = run.rotations[i].toDouble();
    }
    travel.reset();
    previousStrand = currentStrand = null;
  }

  void advance() {
    if (angles.any((a) => a.isAnimating)) {
      if (!run.canBuild) return;
      // Play accepts the chosen settings even during the last tap's turn.
      for (final (i, angle) in angles.indexed) {
        angle.value = run.rotations[i].toDouble();
      }
    }
    final incoming = run.heading;
    final lastPosition = run.position;
    run.step();
    if (run.justLaunched) {
      travel.reset();
      previousStrand = currentStrand = null;
    } else if (context.sheet.usesFiberConsole && run.position != lastPosition) {
      final entry = (incoming + 2) % 4;
      final lane = run
          .lanesAt(run.position)!
          .firstWhere((lane) => lane.a == entry || lane.b == entry);
      final exit = lane.a == entry ? lane.b : lane.a;
      previousStrand = currentStrand;
      final path = layout.lanePath(
        run.position,
        (a: entry, b: exit),
        run: run,
        rotatingTip: run.sheet.onPlate(run.position),
      );
      if (previousStrand == null) {
        final launch = layout.lanePath(lastPosition, (a: -1, b: incoming));
        launch.extendWithPath(path, Offset.zero);
        currentStrand = launch.computeMetrics().first;
      } else {
        currentStrand = path.computeMetrics().first;
      }
      if (MediaQuery.disableAnimationsOf(context)) {
        travel.value = 1;
      } else {
        travel.forward(from: 0);
      }
    }
    if (run.clockInput == 1) {
      final angle = angles[run.clockTarget];
      final turns = run.rotations[run.clockTarget];
      if (MediaQuery.disableAnimationsOf(context)) {
        angle.value = turns.toDouble();
      } else {
        angle.animateTo(
          turns.toDouble(),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOut,
        );
      }
    }
    if (run.ending != null) {
      stop();
      if (run.ending!.won) widget.onCompleted?.call(run.solutionStars);
      GameAudio.play(
        context,
        run.ending!.won ? BoardCue.solved : BoardCue.alarm,
      );
    }
  }

  void showStars() {
    if (playing) setState(stop);
    final marks = widget.marks | run.solutionStars;
    final goal = widget.sheet.routeGoal;
    showDialog<void>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: context.t('Solution stars'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (mask, title, text) in [
              (
                1,
                'Delivery',
                widget.sheet.has(FiberPart.dock)
                    ? 'Register a 0 at B0 before delivering a 1 to R1.'
                    : 'Deliver the 1 to R1.',
              ),
              (2, goal.title, goal.description),
              (4, 'Token Run', 'Collect T1 and deliver the token to R1.'),
            ])
              Semantics(
                label: context.t(marks & mask != 0 ? 'Earned' : 'Unearned'),
                child: HelpEntry(
                  title: title,
                  description: text,
                  leading: SolutionStar(earned: marks & mask != 0, size: 20),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void play() => setState(() {
    if (playing) {
      stop();
      return;
    }
    if (run.ending != null) {
      rewind();
      return;
    }
    advance();
    if (run.ending == null) {
      clock = Timer.periodic(beatDuration, (_) => setState(advance));
    }
  });
  void fit(Cell cell, BuildTool tool) => setState(() {
    final fitted = run.fittedToolAt(cell);
    if (run.fit(cell, tool)) {
      GameAudio.play(context, fitted == tool ? BoardCue.turn : BoardCue.place);
      contacts = rotationContacts(run.build);
      revision++;
    }
  });

  void drop(Cell from, Cell? to) => setState(() {
    final tool = run.fittedToolAt(from);
    dragging = null;
    if (tool == null || !run.dropFitting(from, to)) return;
    final moved = to != null && run.fittedToolAt(to) == tool;
    GameAudio.play(context, moved ? BoardCue.place : BoardCue.disconnect);
    if (!moved && run.build.remaining(selected) == 0) selected = tool;
    contacts = rotationContacts(run.build);
    revision++;
  });

  Cell? cellAtDrop(Offset global) {
    final board = boardKey.currentContext!;
    if (!BoardViewport.containsPointer(board, global)) return null;
    final box = board.findRenderObject()! as RenderBox;
    final point = box.globalToLocal(global);
    final grid = _FiberGrid(box.size, layout);
    for (var y = 0; y < widget.sheet.height; y++) {
      for (var x = 0; x < widget.sheet.width; x++) {
        final cell = Cell(x, y);
        if (grid.bounds(cell).contains(point)) return cell;
      }
    }
    return null;
  }

  Widget _fitTarget(_FiberGrid grid, Cell cell) {
    final fitted = run.fittedToolAt(cell);
    final tool = run.canFit(cell, selected) ? selected : fitted!;
    final lanes = run.build.tiles[widget.sheet.socketAt(cell)];
    final pairing = fitted == BuildTool.junction
        ? run.junctionSetting(cell)
        : null;
    final target = Semantics(
      button: true,
      label: context.t('Fit {part} at {cell}', {
        'part': context.t(tool.label),
        'cell': cellLabel(cell),
      }),
      value: pairing == null ? null : context.t(junctionSettingNames[pairing]),
      customSemanticsActions: fitted == null
          ? null
          : {
              CustomSemanticsAction(label: context.t('Return to tray')): () =>
                  drop(cell, null),
            },
      child: GestureDetector(
        key: ValueKey('fit-${cell.x}-${cell.y}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => fit(cell, tool),
        onLongPress: fitted == null ? null : () => fit(cell, fitted),
      ),
    );
    return Positioned.fromRect(
      key: ValueKey(cell),
      rect: grid.bounds(cell),
      child: fitted == null
          ? target
          : Draggable<Cell>(
              data: cell,
              maxSimultaneousDrags: dragging == null ? 1 : 0,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: FractionalTranslation(
                translation: const Offset(-.5, -.5),
                child: RotatedBox(
                  quarterTurns:
                      run.build.readers[cell]?.heading ??
                      lanes?.singleOrNull?.a ??
                      0,
                  child: MazeToolIcon(
                    fitted,
                    junctionSetting: pairing ?? 0,
                    size: math.max(28, grid.pitch),
                    style: context.sheet,
                  ),
                ),
              ),
              onDragStarted: () => setState(() => dragging = cell),
              onDragEnd: (_) {
                if (dragging == cell) setState(() => dragging = null);
              },
              child: target,
            ),
    );
  }

  Widget _junctionTarget(_FiberGrid grid, Cell cell) => Positioned.fromRect(
    rect: Rect.fromCenter(
      center: grid.center(cell),
      width: grid.pitch,
      height: grid.pitch,
    ),
    child: Semantics(
      button: true,
      label: context.t('Set junction at {cell}', {'cell': cellLabel(cell)}),
      value: context.t(junctionSettingNames[run.junctionSetting(cell)]),
      child: GestureDetector(
        key: ValueKey('junction-${cell.x}-${cell.y}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          run.turnJunction(cell);
          revision++;
        }),
      ),
    ),
  );

  Widget _rotorTarget(_FiberGrid grid, int index, Rotor rotor) {
    final sheet = run.sheet;
    final target = sheet.plates.length + index;
    final mark = sheet.targetMark(target);
    return Positioned.fromRect(
      rect: Rect.fromCenter(
        center: grid.center(run.worldCell(rotor.center, rotor.plate)),
        width: 3 * grid.pitch,
        height: 3 * grid.pitch,
      ),
      child: Semantics(
        button: true,
        label: context.t('Turn insert {mark}', {'mark': mark}),
        child: GestureDetector(
          key: ValueKey('rotor-$mark'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            if (!run.turnRotor(index)) return;
            revision++;
            final angle = run.rotations[target].toDouble();
            if (MediaQuery.disableAnimationsOf(context)) {
              angles[target].value = angle;
            } else {
              angles[target].animateTo(
                angle,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
              );
            }
          }),
        ),
      ),
    );
  }

  Widget _trayTile(BuildContext context, BuildTool tool) {
    final sheet = context.sheet;
    final chosen = selected == tool;
    final count = run.build.remaining(tool);
    final accent = sheet.usesWatercolourPaper ? sheet.ink : SheetStyle.fittingInk;
    return Semantics(
      selected: chosen,
      child: TextButton(
        key: ValueKey('tool-${tool.name}'),
        onPressed: () => setState(() => selected = tool),
        onLongPress: () {
          showDialog<void>(
            context: context,
            builder: (context) => DraftingAlertDialog(
              title: context.t(tool.label),
              content: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MazeToolIcon(tool),
                  const SizedBox(width: 10),
                  Expanded(child: Text(context.t(tool.rule))),
                ],
              ),
            ),
          );
        },
        style: TextButton.styleFrom(
          minimumSize: const Size(0, PartsTray.tileHeight),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          foregroundColor: sheet.ink,
          backgroundColor: chosen ? accent.withValues(alpha: .14) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: TrayPartFace(
          enabled: true,
          symbol: Center(
            child: MazeToolIcon(
              tool,
              size: tool == BuildTool.junction ? 18 : PartsTray.glyphSize,
            ),
          ),
          name: tool.label,
          count: count,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final end = run.ending;
    final gap = run.openJoint;
    final receipt = run.dockReceipt;
    final dockStatus = receipt == null
        ? null
        : context.t(
            receipt.token
                ? 'B received a 0 with the token'
                : 'B received a 0 without the token',
          );
    final resultLabel = gap != null
        ? context.t('Open joint at {cell}.', {'cell': cellLabel(gap)})
        : end == null
        ? null
        : context.t(end.message);
    final status = end != null || run.beat == 0
        ? null
        : receipt != null && receipt.beat == run.beat
        ? dockStatus
        : run.clockInput != null
        ? (run.clockTarget < widget.sheet.plates.length
                  ? ''
                  : '${widget.sheet.targetMark(run.clockTarget)} · ') +
              context.t(
                run.clockInput == 1
                    ? 'CLK read 1. Turning to {angle}°.'
                    : 'CLK read 0. Holding at {angle}°.',
                {'angle': (run.rotations[run.clockTarget] % 4) * 90},
              )
        : widget.sheet.simpleReceiver
        ? (widget.sheet.dispatches.isEmpty
                  ? ''
                  : 'S${run.sourceIndex + 1} · ') +
              context.t('Bit {digit}', {'digit': run.digit})
        : context.t(
            run.token
                ? 'Bit {digit} · carrying token'
                : 'Bit {digit} · empty carrier',
            {'digit': run.digit},
          );
    final sheet = context.sheet;
    final accent = sheet.usesFiberConsole ? SheetStyle.fittingInk : sheet.ink;
    PuzzleReading reading(
      FiberPart part,
      String role,
      String description,
      int digit,
      bool complete,
    ) => (
      label: part.label,
      role: context.t(role),
      description: part == FiberPart.dock && dockStatus != null
          ? dockStatus
          : context.t(description),
      digits: [digit],
      filled: complete ? 1 : 0,
    );
    final console = PuzzleConsole(
      titleAccent: SheetStyle.fiberPlate,
      boardColor: SheetStyle.mazeIvory,
      title: context.t(widget.sheet.title),
      status: SizedBox(
        width: 48,
        height: 44,
        child: playing
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.t('Beat {n}', {'n': run.beat}),
                  style: draftingLettering(13, color: accent),
                ),
              )
            : SolutionStarsButton(
                marks: widget.marks | run.solutionStars,
                onPressed: showStars,
              ),
      ),
      header: PuzzleNavigation(
        number: widget.sheet.number,
        color: accent,
        onHome: widget.onHome ?? () => Navigator.of(context).pop(),
        onGroup: widget.onGroup,
        onParts: () {
          if (playing) setState(stop);
          showDialog<void>(
            context: context,
            builder: (_) => DraftingAlertDialog(
              title: context.t('Parts guide'),
              content: MazePartRules(
                {
                  ...widget.sheet.stock.keys,
                  if (widget.sheet.has(FiberPart.clock)) BuildTool.clock,
                },
                junctions: widget.sheet.junctions.isNotEmpty,
                rotating: widget.sheet.plates.any((p) => p.rotates),
                outerSockets: widget.sheet.outsideSockets.isNotEmpty,
                paired: widget.sheet.east != null,
                inserts: widget.sheet.rotors.isNotEmpty,
                dispatches: widget.sheet.dispatches.isNotEmpty,
              ),
            ),
          );
        },
        onSettings: widget.onSettings == null
            ? null
            : () {
                if (playing) setState(stop);
                widget.onSettings!();
              },
      ),
      board: (_) => LayoutBuilder(
        builder: (context, box) {
          final grid = _FiberGrid(box.biggest, layout);
          return Stack(
            key: boardKey,
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _FiberDrawing(
                  run,
                  layout,
                  angles,
                  travel,
                  previousStrand,
                  currentStrand,
                  context.sheet,
                  selected,
                  dragging,
                  revision,
                  contacts,
                  paintedFibers,
                ),
              ),
              if (end != null)
                _MazeResultMark(
                  grid: grid,
                  run: run,
                  ending: end,
                  label: resultLabel!,
                ),
              if (run.canBuild)
                for (var y = 0; y < widget.sheet.height; y++)
                  for (var x = 0; x < widget.sheet.width; x++)
                    if (run.canFit(Cell(x, y), selected) ||
                        run.fittedToolAt(Cell(x, y)) != null)
                      _fitTarget(grid, Cell(x, y)),
              if (run.canBuild)
                for (final cell in widget.sheet.junctions.keys)
                  _junctionTarget(grid, cell),
              if (run.canBuild)
                for (final (i, rotor) in run.sheet.rotors.indexed)
                  _rotorTarget(grid, i, rotor),
            ],
          );
        },
      ),
      panel: Padding(
        padding: const EdgeInsets.fromLTRB(7, 1, 7, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PuzzleBrief(
              objective: context.t(widget.sheet.objective),
              socketColor: sheet.usesFiberConsole ? accent : null,
              readings: [
                if (widget.sheet.has(FiberPart.dock))
                  reading(
                    FiberPart.dock,
                    'Dock',
                    'A 0 at the dock',
                    0,
                    receipt != null,
                  ),
                if (widget.sheet.has(FiberPart.token))
                  reading(
                    FiberPart.token,
                    widget.sheet.simpleReceiver ? 'Optional token' : 'Token',
                    'Token pickup with a 1',
                    1,
                    run.token,
                  ),
                if (widget.sheet.has(FiberPart.archive))
                  reading(
                    FiberPart.archive,
                    'Archive + token',
                    'A 1 and the token at A',
                    1,
                    end?.won == true,
                  ),
                for (final (i, dispatch) in widget.sheet.dispatches.indexed)
                  (
                    label: 'S${i + 1} · ${dispatch.digit}',
                    role: '→ R${i + 1}',
                    description: context.t(
                      'Source {n} sends a {bit} to receiver {n}',
                      {'n': i + 1, 'bit': dispatch.digit},
                    ),
                    digits: [
                      widget.sheet.fixedReaders[dispatch.sink]!.part ==
                              FiberPart.receiver
                          ? 1
                          : 0,
                    ],
                    filled: run.litSinks.contains(dispatch.sink) ? 1 : 0,
                  ),
                if (widget.sheet.dispatches.isEmpty &&
                    widget.sheet.has(FiberPart.receiver))
                  reading(
                    FiberPart.receiver,
                    'Receiver',
                    'A 1 at the receiver',
                    1,
                    end == MazeEnding.lit,
                  ),
                if (widget.sheet.dispatches.isEmpty &&
                    widget.sheet.has(FiberPart.zeroReceiver))
                  reading(
                    FiberPart.zeroReceiver,
                    'Receiver',
                    'A 0 at the receiver',
                    0,
                    end == MazeEnding.lit,
                  ),
              ],
            ),
            if (status != null) ...[
              Divider(
                height: 9,
                thickness: .7,
                color: accent.withValues(alpha: .25),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.timeline, size: 15, color: accent),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(status, style: TextStyle(color: sheet.ink)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      tray: PartsTray(
        stock: widget.sheet.stock.values,
        parts: [
          if (run.canBuild)
            for (final tool in widget.sheet.stock.keys)
              if (run.build.remaining(tool) > 0) _trayTile(context, tool),
        ],
      ),
      tools: puzzleTools(
        context,
        onPlay: play,
        playLabel: playing
            ? 'Pause'
            : end != null
            ? 'Edit launch build'
            : 'Play',
        playIcon: playing
            ? const Icon(Icons.pause, size: 20)
            : end != null
            ? const SheetIcon(SheetGlyph.reset)
            : const SheetIcon(SheetGlyph.play),
        resetLabel: 'Rewind',
        onReset: run.canBuild ? null : () => setState(rewind),
        color: sheet.usesFiberConsole ? SheetStyle.fiberPlate : null,
      ),
    );
    return DragTarget<Cell>(
      onAcceptWithDetails: (details) =>
          drop(details.data, cellAtDrop(details.offset)),
      builder: (_, _, _) =>
          IgnorePointer(ignoring: dragging != null, child: console),
    );
  }
}

const moveFittingRule =
    'Drag a fitted piece or clip to a compatible spot to move it. Drop it anywhere it cannot fit to return it to the tray.';
const clockTargetRule =
    'A clock acts when the bit reaches it in the direction of its arrow. If the plate turns too early or too late, the bit stops at the first gap.';

const junctionSettingNames = [
  'Straight crossing',
  'East to south',
  'East to north',
];
const junctionRule =
    'Tap a four-port junction before Play to pair its fibers. It can carry two straight strands or two elbows. Trace both passages. A side passage can return to the maze or end blind.';

const rotationContactRule =
    'A small dot marks a fiber end that can connect as a plate turns. When two ends align, their dots meet. The triangle in a plate’s corner turns with the plate.';

const insertRule =
    'Tap a lettered disc before launch to turn its two passages together. During play a matching CLK turns only that disc on a 1.';
const dispatchRule =
    'Sources launch in number order. Send S1 to R1, S2 to R2, and so on with the required digits. Each source inherits the switch positions left by the previous pulse.';

class MazePartRules extends StatelessWidget {
  const MazePartRules(
    this.tools, {
    super.key,
    this.junctions = true,
    this.outerSockets = false,
    this.paired = false,
    this.inserts = false,
    this.rotating = false,
    this.dispatches = false,
  });
  final bool junctions, outerSockets, paired, inserts, rotating, dispatches;
  final Iterable<BuildTool> tools;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (outerSockets)
        const HelpEntry(
          title: 'Outer sockets',
          description: 'Fit a fiber piece in an outlined socket. Pieces outside the plate stay in place when it turns.',
        ),
      if (junctions)
        const HelpEntry(title: 'Four-port junction', description: junctionRule),
      if (rotating || inserts)
        const HelpEntry(
          title: 'Rotating contacts',
          description: rotationContactRule,
        ),
      if (inserts)
        const HelpEntry(title: 'Turning inserts', description: insertRule),
      if (dispatches)
        const HelpEntry(
          title: 'Numbered deliveries',
          description: dispatchRule,
        ),
      if (paired)
        const HelpEntry(title: 'Clock targets', description: clockTargetRule),
      const HelpEntry(
        title: 'Move or remove a part',
        description: moveFittingRule,
      ),
      for (final tool in tools)
        HelpEntry(
          title: tool.label,
          description: tool.rule,
          leading: MazeToolIcon(tool),
        ),
    ],
  );
}

class MazeToolIcon extends StatelessWidget {
  const MazeToolIcon(
    this.tool, {
    super.key,
    this.size = 20,
    this.style,
    this.junctionSetting = 0,
  });
  final SheetStyle? style;
  final BuildTool tool;
  final double size;
  final int junctionSetting;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ToolDrawing(tool, style ?? context.sheet, junctionSetting),
      ),
    ),
  );
}

class _ToolDrawing extends CustomPainter {
  const _ToolDrawing(this.tool, this.sheet, this.junctionSetting);
  final int junctionSetting;
  final BuildTool tool;
  final SheetStyle sheet;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final u = size.shortestSide;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(u);
    if (tool == BuildTool.junction) {
      _paintJunction(
        canvas,
        Offset.zero,
        junctionSetting,
        sheet.usesWatercolourPaper,
        SheetStyle.fittingRed,
        (lane) {
          Offset tip(int side) =>
              Offset(headings[side].x * .46, headings[side].y * .46);
          final a = tip(lane.a), b = tip(lane.b);
          return Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(0, 0, b.dx, b.dy);
        },
        (_, path) {
          if (sheet.usesWatercolourPaper) {
            WatercolourArt.copy.paintFiber(canvas, path);
          } else {
            _drawFiber(
              canvas,
              path,
              jacket: SheetStyle.fittingRed,
              core: SheetStyle.fiberCore,
              fitted: true,
            );
          }
        },
      );
    } else if (tool == BuildTool.straight || tool == BuildTool.elbow) {
      // Centre the occupied extent of the elbow in the same slot as the straight.
      final straight = tool == BuildTool.straight;
      final start = straight ? const Offset(-.40, 0) : const Offset(-.30, .30);
      final end = straight ? const Offset(.40, 0) : const Offset(.30, -.30);
      final path = Path()..moveTo(start.dx, start.dy);
      if (straight) {
        path.lineTo(end.dx, end.dy);
      } else {
        path.quadraticBezierTo(-.30, -.30, end.dx, end.dy);
      }
      if (sheet.usesWatercolourPaper) {
        WatercolourArt.copy.paintFiber(canvas, path);
      } else {
        _drawFiber(
          canvas,
          path,
          jacket: SheetStyle.fittingRed,
          core: SheetStyle.fiberCore,
          fitted: true,
        );
      }
    } else {
      final art = tool == BuildTool.clock
          ? WatercolourArt.turn
          : WatercolourArt.invert;
      final slot = Rect.fromCenter(
        center: Offset.zero,
        width: .90,
        height: .78,
      );
      if (sheet.usesWatercolourPaper) {
        art.paintIn(canvas, slot);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(art.faceIn(slot), const Radius.circular(.12)),
          Paint()..color = SheetStyle.fittingInk,
        );
      }
      final mark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = .075
        ..color = sheet.usesFiberConsole ? Colors.white : sheet.ink;
      if (tool == BuildTool.clock) {
        canvas.drawPath(
          Path()
            ..moveTo(-.22, .12)
            ..lineTo(-.05, .12)
            ..lineTo(-.05, -.12)
            ..lineTo(.22, -.12),
          mark,
        );
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(-.18, -.13)
            ..lineTo(.05, 0)
            ..lineTo(-.18, .13)
            ..close(),
          mark,
        );
        canvas.drawCircle(const Offset(.13, 0), .07, mark);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ToolDrawing old) =>
      old.tool != tool ||
      old.sheet != sheet ||
      old.junctionSetting != junctionSetting;
}

void _paintJunction(
  Canvas canvas,
  Offset center,
  int setting,
  bool painted,
  Color fittingInk,
  Path Function(FiberLane) pathFor,
  void Function(FiberLane, Path) drawLane,
) {
  final pen = Paint();
  final body = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: .94, height: .94),
    const Radius.circular(.23),
  );
  canvas.drawRRect(
    body,
    pen
      ..style = PaintingStyle.fill
      ..color = painted ? const Color(0xffffe9b4) : const Color(0xffffdcc7),
  );
  canvas.drawRRect(
    body,
    pen
      ..style = PaintingStyle.stroke
      ..strokeWidth = .065
      ..color = fittingInk,
  );
  for (final (i, lane) in junctionPassages[setting].indexed) {
    final path = pathFor(lane);
    if (i == 1 && setting == 0) {
      canvas.drawPath(
        path,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .26
          ..color = SheetStyle.mazeIvory,
      );
    }
    drawLane(lane, path);
  }
}

// Stroke widths are in cells so the core scales with its jacket.
void _drawFiber(
  Canvas canvas,
  Path path, {
  required Color jacket,
  required Color core,
  bool fitted = false,
}) {
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = jacket
    ..strokeWidth = fitted ? .205 : .195;
  canvas.drawPath(path, pen);
  canvas.drawPath(
    path,
    pen
      ..color = core
      ..strokeWidth = fitted ? .13 : .125,
  );
  // A fine reflection keeps the fiber legible before the pulse reaches it.
  canvas.drawPath(
    path,
    pen
      ..color = const Color(0x5cfff0de)
      ..strokeWidth = .027,
  );
}

Offset _point(Cell cell) => Offset(cell.x.toDouble(), cell.y.toDouble());

class _FiberGrid {
  _FiberGrid(this.size, this.layout)
    : pitch = math.min(
        size.width / layout.field.width,
        size.height / layout.field.height,
      );
  final MazeBoardLayout layout;
  final Size size;
  final double pitch;
  Offset project(Offset point) =>
      size.center(Offset.zero) + (point - layout.field.center) * pitch;
  Offset center(Cell c) => project(layout.point(c));
  Rect bounds(Cell c) =>
      Rect.fromCenter(center: center(c), width: pitch, height: pitch);
}

class _MazeResultMark extends StatelessWidget {
  const _MazeResultMark({
    required this.grid,
    required this.run,
    required this.ending,
    required this.label,
  });
  final _FiberGrid grid;
  final JunctionMaze run;
  final MazeEnding ending;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cell = grid.center(run.position);
    final gap = run.openJoint;
    final center = gap == null
        ? cell + Offset(.40, run.position.y == 0 ? .42 : -.42) * grid.pitch
        : grid.project(grid.layout.joint(run.position, gap, run: run));
    final size = (grid.pitch * .54).clamp(12.0, 24.0);
    final icon = switch (ending) {
      MazeEnding.allLit ||
      MazeEnding.lit ||
      MazeEnding.escorted ||
      MazeEnding.recovered => Icons.check,
      MazeEnding.orbit => Icons.loop,
      MazeEnding.locked => Icons.lock_outline,
      MazeEnding.missingToken => Icons.diamond_outlined,
      _ => Icons.close,
    };
    final color = ending.won
        ? SheetStyle.paperSheet.approval
        : SheetStyle.paperSheet.stamp;
    return Positioned(
      left: (center.dx - size / 2).clamp(
        0.0,
        math.max(0.0, grid.size.width - size),
      ),
      top: (center.dy - size / 2).clamp(
        0.0,
        math.max(0.0, grid.size.height - size),
      ),
      width: size,
      height: size,
      child: Semantics(
        key: const ValueKey('maze-board-result'),
        liveRegion: true,
        label: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: SheetStyle.mazeIvory, width: 1.2),
          ),
          child: Icon(icon, size: size * .72, color: Colors.white),
        ),
      ),
    );
  }
}

class _FiberDrawing extends CustomPainter {
  _FiberDrawing(
    this.run,
    this.layout,
    this.angles,
    this.travel,
    this.previousStrand,
    this.currentStrand,
    this.sheet,
    this.selected,
    this.dragging,
    this.revision,
    this.contacts,
    this.paintedFibers,
  ) : beat = run.beat,
      openJoint = run.openJoint,
      super(repaint: Listenable.merge([...angles, travel]));
  final JunctionMaze run;
  final MazeBoardLayout layout;
  final List<Animation<double>> angles;
  final Animation<double> travel;
  final ui.PathMetric? previousStrand, currentStrand;
  final SheetStyle sheet;
  final int beat;
  final List<RotationContacts> contacts;
  final Map<Object, ui.Picture> paintedFibers;
  final BuildTool selected;
  final Cell? dragging;
  final int revision;
  final Cell? openJoint;
  @override
  void paint(Canvas canvas, Size size) {
    final board = run.sheet;
    final grid = _FiberGrid(size, layout), u = grid.pitch;
    // Draw in cell units so the spinning assembly is physically square on every screen.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final painted = sheet.usesWatercolourPaper;
    const field = SheetStyle.paperSheet;
    final ink = painted ? SheetStyle.mazeInk : Colors.black;
    final targetInk = painted ? field.approval : SheetStyle.fittingInk;
    if (!painted) canvas.drawColor(SheetStyle.mazeIvory, BlendMode.srcOver);

    canvas.translate(
      grid.project(Offset.zero).dx,
      grid.project(Offset.zero).dy,
    );
    canvas.scale(u);
    final plateInk = painted ? const Color(0xffc5d9ce) : SheetStyle.fiberPlate;
    final fittingInk = painted
        ? const Color(0xff99582f)
        : SheetStyle.fittingRed;
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset vec(int d) => _point(headings[d]);

    void paintedStrand(Object key, Path path, WatercolourArt pigment) {
      final picture = paintedFibers.putIfAbsent(key, () {
        final recorder = ui.PictureRecorder();
        pigment.paintFiber(Canvas(recorder), path);
        return recorder.endRecording();
      });
      canvas.drawPicture(picture);
    }

    Path strandPath(FiberMap map, Path Function(Cell, FiberLane) pathFor) {
      final strands = Path();
      for (final e in map.entries) {
        for (final lane in e.value) {
          strands.addPath(pathFor(e.key, lane), Offset.zero);
        }
      }
      return strands;
    }

    final contactShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = .22
      ..color = const Color(0x48000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .035);
    void shadow(Path path) {
      canvas.drawPath(path.shift(const Offset(.025, .055)), contactShadow);
    }

    void fibers(
      FiberMap map,
      Path strands,
      bool onPlate,
      MazeBoardLayout drawing,
    ) {
      void drawStrands(Object key, Path path) {
        if (painted) {
          paintedStrand(key, path, WatercolourArt.turn);
        } else {
          _drawFiber(
            canvas,
            path,
            jacket: onPlate ? Colors.black : SheetStyle.fiberJacket,
            core: SheetStyle.fiberRedCore,
          );
        }
      }

      final crossings = map.entries.where((e) => e.value.length > 1);
      Offset centerOf(Cell cell) =>
          onPlate ? layout.localPoint(cell) : layout.point(cell);
      canvas.save();
      if (painted && crossings.isNotEmpty) {
        // Expose the original plate wash on either side of the upper strand.
        final strandMask = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(strands.getBounds().inflate(1));
        for (final crossing in crossings) {
          strandMask.addOval(
            Rect.fromCircle(center: centerOf(crossing.key), radius: .33),
          );
        }
        canvas.clipPath(strandMask);
      }
      shadow(strands);
      drawStrands(map, strands);
      canvas.restore();
      for (final e in crossings) {
        final center = centerOf(e.key);
        canvas.save();
        canvas.clipRect(Rect.fromCenter(center: center, width: .7, height: .7));
        final bridge = onPlate
            ? drawing.plateLanePath(e.key, e.value.last)
            : layout.lanePath(e.key, e.value.last);
        // The bridge sleeve occludes the lower fiber at this joint.
        shadow(bridge);
        canvas.drawPath(
          bridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .27
            ..color = painted
                ? SheetStyle.watercolourFiberInk
                : SheetStyle.fiberJacket,
        );
        drawStrands((drawing.plate, e.key, e.value.last), bridge);
        if (painted) {
          // A short brush highlight follows the raised strand through the gap.
          final axis = vec(e.value.last.a);
          final glint = center + Offset(-axis.dy, axis.dx) * .042;
          canvas.drawLine(
            glint - axis * .21,
            glint + axis * .21,
            Paint()
              ..color = const Color(0xb3e9f1db)
              ..strokeWidth = .044
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.restore();
      }
    }

    void drawPlate(RRect plateRect, MazeBoardLayout drawing) {
      canvas.drawRRect(
        plateRect,
        pen
          ..style = PaintingStyle.fill
          ..color = plateInk,
      );
      if (painted) {
        canvas.save();
        canvas.clipRRect(plateRect);
        WatercolourArt.paintPlateWash(canvas, plateRect.outerRect);
        canvas.restore();
      }
      canvas.save();
      for (final opening in drawing.rimOpenings) {
        canvas.clipRect(opening, clipOp: ui.ClipOp.difference);
      }
      canvas.drawRRect(
        plateRect,
        pen
          ..style = PaintingStyle.stroke
          ..color = fittingInk
          ..strokeWidth = painted ? .065 : .045,
      );
      canvas.restore();
    }

    void lettering(String text, Offset c, double size, Color ink) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1 / u);
      paintLettering(canvas, text, Offset.zero, size: size * u, color: ink);
      canvas.restore();
    }

    void drawJunction(Cell cell, int owner, MazeBoardLayout drawing) {
      final local = owner < 0 ? cell : cell - board.plates[owner].origin;
      final center = owner < 0 ? layout.point(cell) : drawing.localPoint(local);
      _paintJunction(
        canvas,
        center,
        run.junctionSetting(cell),
        painted,
        fittingInk,
        (lane) => owner < 0
            ? layout.lanePath(cell, lane)
            : drawing.plateLanePath(local, lane),
        (lane, path) {
          if (painted) {
            paintedStrand(('junction', cell, lane), path, WatercolourArt.copy);
          } else {
            _drawFiber(
              canvas,
              path,
              jacket: SheetStyle.fittingRed,
              core: SheetStyle.fiberCore,
              fitted: true,
            );
          }
        },
      );
    }

    void drawSocket(Offset center) {
      final box = Rect.fromCenter(
        center: center,
        width: MazeBoardLayout.socketWidth,
        height: MazeBoardLayout.socketWidth,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(.13)),
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .035
          ..color = fittingInk.withValues(alpha: run.canBuild ? .66 : .22),
      );
    }

    // Player-laid strands follow the same lane geometry as their fixed neighbours.
    void drawFitted(
      int index,
      MazeBoardLayout drawing,
      Path Function(Cell, FiberLane) lanePath,
    ) {
      for (final e in run.build.tiles.entries) {
        if (e.key.plate != index) continue;
        final cell = index < 0
            ? e.key.local
            : board.plates[index].origin + e.key.local;
        if (cell == dragging && !run.build.readers.containsKey(cell)) continue;
        if (run.build.toolAt(e.key) == BuildTool.junction) {
          drawJunction(cell, index, drawing);
          continue;
        }
        final lane = e.value.single;
        final path = lanePath(e.key.local, lane);
        shadow(path);
        if (painted) {
          paintedStrand(
            (e.key, lane, WatercolourArt.copy),
            path,
            WatercolourArt.copy,
          );
        } else {
          _drawFiber(
            canvas,
            path,
            jacket: fittingInk,
            core: SheetStyle.fiberCore,
            fitted: true,
          );
        }
      }
    }

    void drawContact(FiberTip tip, Offset joint) {
      if (tip.cell == dragging && !run.build.readers.containsKey(tip.cell)) {
        return;
      }
      canvas.drawCircle(
        joint,
        .17,
        pen
          ..style = PaintingStyle.fill
          ..color = painted
              ? SheetStyle.watercolourFiberInk
              : SheetStyle.fiberJacket,
      );
    }

    final outerStrands = strandPath(board.outside, layout.lanePath);
    fibers(board.outside, outerStrands, false, layout);
    for (final cell in board.outsideSockets) {
      drawSocket(layout.point(cell));
    }
    drawFitted(-1, layout, layout.lanePath);
    for (final cell in board.junctions.keys.where((p) => !board.onPlate(p))) {
      drawJunction(cell, -1, layout);
    }
    for (final (index, plate) in board.plates.indexed) {
      final drawing = layout.forPlate(plate);
      final innerStrands = strandPath(plate.fixedPlate, drawing.plateLanePath);
      final radius = (plate.side - 1) / 2;
      final middle = drawing.plateOrigin + Offset(radius, radius);
      Offset plateJoint(FiberTip tip) => drawing.joint(
        tip.cell,
        tip.cell + headings[tip.direction],
        rotatingTip: true,
      );
      for (final tip in contacts[index].stationary) {
        drawContact(tip, plateJoint(tip));
      }
      canvas.save();
      canvas.translate(middle.dx, middle.dy);
      canvas.rotate(angles[index].value * math.pi / 2);
      canvas.translate(-radius, -radius);
      drawPlate(drawing.rim, drawing);
      if (plate.rotates) {
        final corner = drawing.rim.outerRect.topLeft + const Offset(.12, .12);
        canvas.drawPath(
          Path()
            ..moveTo(corner.dx, corner.dy)
            ..relativeLineTo(.22, 0)
            ..relativeLineTo(-.22, .19)
            ..close(),
          pen..style = PaintingStyle.fill,
        );
      }

      for (final local in plate.sockets) {
        drawSocket(drawing.localPoint(local));
      }
      if (!plate.rotates) {
        for (final e in plate.fixedPlate.entries) {
          for (final lane in e.value) {
            for (final d in [lane.a, lane.b]) {
              if (d < 0 || plate.contains(e.key + headings[d] + plate.origin)) {
                continue;
              }
              final v = vec(d),
                  start = drawing.localPoint(e.key) + v * .02,
                  end = drawing.localPoint(e.key) + v * .27;
              canvas.drawLine(
                start,
                end,
                pen
                  ..color = fittingInk
                  ..strokeCap = StrokeCap.butt
                  ..strokeWidth = .36,
              );
            }
          }
        }
        pen.strokeCap = StrokeCap.round;
      }
      fibers(plate.fixedPlate, innerStrands, true, drawing);
      for (final (i, rotor) in board.rotors.indexed) {
        if (rotor.plate != index) continue;
        final axle = drawing.localPoint(rotor.center);
        final target = board.plates.length + i;
        canvas.save();
        canvas.translate(axle.dx, axle.dy);
        canvas.drawCircle(
          Offset.zero,
          1.48,
          pen
            ..style = PaintingStyle.fill
            ..color = painted
                ? const Color(0xffdad9bc)
                : const Color(0xff536775),
        );
        canvas.drawCircle(
          Offset.zero,
          1.48,
          pen
            ..style = PaintingStyle.stroke
            ..strokeWidth = .07
            ..color = fittingInk,
        );
        Offset insertJoint(FiberTip tip) =>
            drawing.localPoint(tip.cell - plate.origin - rotor.center) +
            vec(tip.direction) * .5;
        for (final tip in contacts[target].stationary) {
          drawContact(tip, insertJoint(tip));
        }
        canvas.rotate(angles[target].value * math.pi / 2);
        final passages = strandPath(rotorFibers, (cell, lane) {
          final center = drawing.localPoint(cell);
          final a = center + vec(lane.a) * .5, b = center + vec(lane.b) * .5;
          return Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
        });
        if (painted) {
          paintedStrand(rotorFibers, passages, WatercolourArt.turn);
        } else {
          _drawFiber(
            canvas,
            passages,
            jacket: Colors.black,
            core: SheetStyle.fiberRedCore,
          );
        }
        for (final tip in contacts[target].moving) {
          drawContact(tip, insertJoint(tip));
        }
        canvas.restore();
        lettering(
          board.targetMark(target),
          axle,
          .74,
          painted ? ink : SheetStyle.mazeIvory,
        );
      }
      for (final cell in board.junctions.keys.where(plate.contains)) {
        drawJunction(cell, index, drawing);
      }
      drawFitted(index, drawing, drawing.plateLanePath);
      for (final tip in contacts[index].moving) {
        drawContact(tip, plateJoint(tip) - drawing.plateOrigin);
      }
      canvas.restore();
    }
    void device(
      Cell cell,
      int direction,
      String label,
      Color fill,
      Color ink, {
      bool active = false,
      bool terminal = false,
      bool numbered = false,
    }) {
      final c = layout.point(cell);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(MazeBoardLayout.deviceScale);
      canvas.translate(-c.dx, -c.dy);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c,
          width: numbered ? 1.48 : .91,
          height: numbered ? 1.02 : .70,
        ),
        Radius.circular(numbered && !terminal ? .52 : .15),
      );
      var face = rect.outerRect;
      if (painted && !numbered) {
        final art = switch (label) {
          '1' => WatercolourArt.source,
          'T1' => WatercolourArt.token,
          'CLK' => WatercolourArt.turn,
          'NOT' => WatercolourArt.invert,
          _ => WatercolourArt.sink,
        };
        face = art.faceIn(face);
        final backing = Paint()
          ..color = fill == targetInk ? fill : SheetStyle.mazeIvory;
        if (art == WatercolourArt.token) {
          canvas.drawPath(
            Path()..addPolygon([
              face.topCenter,
              face.centerRight,
              face.bottomCenter,
              face.centerLeft,
            ], true),
            backing,
          );
        } else {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              face.deflate(.015),
              Radius.circular(face.height / 2),
            ),
            backing,
          );
        }
        art.paintIn(canvas, rect.outerRect);
      } else {
        canvas.drawRRect(
          rect,
          pen
            ..style = PaintingStyle.fill
            ..color = fill,
        );
        canvas.drawRRect(
          rect,
          pen
            ..style = PaintingStyle.stroke
            ..color = ink
            ..strokeWidth = numbered
                ? .075
                : active
                ? .055
                : .035,
        );
      }
      final textSize = numbered
          ? .78
          : painted
          ? math.min(
              .46,
              math.min(face.height * .90, face.width / (label.length * .62)),
            )
          : .46;
      lettering(
        label,
        face.center,
        textSize,
        !painted && (active || fill == targetInk) ? Colors.white : ink,
      );
      if (terminal) {
        canvas.restore();
        return;
      }
      final v = vec(direction), n = Offset(-v.dy, v.dx);
      final halfExtent = (direction.isEven ? face.width : face.height) / 2;
      final reach = halfExtent + .17;
      final tip = c + v * reach;
      const length = .18;
      const halfWidth = .12;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            (tip - v * length + n * halfWidth).dx,
            (tip - v * length + n * halfWidth).dy,
          )
          ..lineTo(
            (tip - v * length - n * halfWidth).dx,
            (tip - v * length - n * halfWidth).dy,
          )
          ..close(),
        pen
          ..color = ink
          ..style = PaintingStyle.fill,
      );
      canvas.restore();
    }

    if (run.canBuild &&
        (selected == BuildTool.clock || selected == BuildTool.invert)) {
      for (final p in {...board.outside.keys, ...?board.clockSites?.keys}) {
        if (run.canFit(p, selected)) {
          canvas.drawCircle(
            layout.point(p),
            .17,
            pen
              ..style = PaintingStyle.fill
              ..color = SheetStyle.mazeIvory,
          );
          canvas.drawCircle(
            layout.point(p),
            .14,
            pen
              ..style = PaintingStyle.stroke
              ..strokeWidth = .06
              ..color = targetInk,
          );
        }
      }
    }
    if (board.rotors.isNotEmpty) {
      for (final site in (board.clockSites ?? const <Cell, int>{}).entries) {
        if (site.value < board.plates.length) continue;
        final lane = run.lanesAt(site.key)?.singleOrNull;
        final labelOffset = lane != null && lane.a.isOdd
            ? const Offset(.5, 0)
            : const Offset(0, -.56);
        lettering(
          board.targetMark(site.value),
          layout.point(site.key) + labelOffset,
          .52,
          !painted && board.onPlate(site.key) ? SheetStyle.mazeIvory : ink,
        );
      }
    }
    // Draw the light beneath the fittings so it goes through each clip.
    final head = !painted && currentStrand != null
        ? _drawTravelLight(canvas, currentStrand!)
        : null;
    if (board.dispatches.isEmpty) {
      device(board.source, board.sourceHeading, '1', SheetStyle.mazeIvory, ink);
    } else {
      for (final (i, dispatch) in board.dispatches.indexed) {
        device(
          dispatch.source,
          dispatch.heading,
          'S${i + 1}',
          SheetStyle.mazeIvory,
          ink,
          numbered: true,
        );
      }
    }
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      final active = run.build.readers.containsKey(d.at);
      if (active && d.at == dragging) continue;
      final lit = switch (d.part) {
        FiberPart.receiver ||
        FiberPart.zeroReceiver => run.litSinks.contains(d.at),
        FiberPart.archive => run.ending?.won == true,
        _ => false,
      };
      final receiver = board.dispatches.indexWhere((s) => s.sink == d.at);
      device(
        d.at,
        d.heading,
        receiver < 0 ? d.part.label : 'R${receiver + 1}',
        lit
            ? targetInk
            : active
            ? (painted ? fittingInk : SheetStyle.fittingInk)
            : SheetStyle.mazeIvory,
        lit ? SheetStyle.mazeIvory : ink,
        active: active,
        numbered: receiver >= 0,
        terminal:
            d.part == FiberPart.receiver || d.part == FiberPart.zeroReceiver,
      );
    }
    final c = layout.point(run.position);
    if (run.beat > 0 && run.ending?.won != true) {
      final shift = run.readerAt(run.position) != null
          ? vec(run.heading) * .35
          : Offset.zero;
      final pos = head == null
          ? c + shift
          : head +
                Offset(
                  0,
                  (run.position.y == 0 ? 1 : -1) *
                      (run.readerAt(run.position) == null ? .31 : .56),
                );
      canvas.drawCircle(
        pos,
        painted ? .245 : .197,
        pen
          ..style = PaintingStyle.fill
          ..color = SheetStyle.mazeIvory,
      );
      canvas.drawCircle(
        pos,
        painted ? .2 : .17,
        pen..color = painted ? field.beam : SheetStyle.fittingInk,
      );
      lettering(
        '${run.digit}',
        pos,
        painted ? .32 : .29,
        painted ? SheetStyle.mazeIvory : Colors.white,
      );
    }
    canvas.restore();
  }

  Offset _drawTravelLight(Canvas canvas, ui.PathMetric strand) {
    final distance = strand.length * travel.value;
    final head = strand.getTangentForOffset(distance)!.position;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    void streak(double length, double width, Color color) {
      final start = distance - length;
      pen
        ..strokeWidth = width
        ..color = color;
      final previous = previousStrand;
      if (start < 0 && previous != null) {
        canvas.drawPath(
          previous.extractPath(previous.length + start, previous.length),
          pen,
        );
      }
      canvas.drawPath(strand.extractPath(math.max(0, start), distance), pen);
    }

    streak(1.05, .145, const Color(0xbfff403c));
    streak(.72, .10, const Color(0xffff9890));
    streak(.38, .065, const Color(0xfffff2df));
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        head,
        .32,
        const [Color(0xffffe7d2), Color(0xaaff5145), Color(0x00ff5145)],
        const [0, .35, 1],
      );
    canvas.drawCircle(head, .32, glow);
    canvas.drawCircle(head, .066, Paint()..color = Colors.white);
    return head;
  }

  @override
  bool shouldRepaint(_FiberDrawing old) =>
      old.run != run ||
      old.beat != beat ||
      old.openJoint != openJoint ||
      old.selected != selected ||
      old.dragging != dragging ||
      old.revision != revision ||
      old.sheet != sheet;
}
