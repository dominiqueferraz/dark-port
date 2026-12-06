import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'game_audio.dart';
import 'maze_grid.dart' show Cell, headings;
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
  });
  final VoidCallback? onHome, onGroup, onSettings, onCompleted;
  final MazeSheet sheet;
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late var run = JunctionMaze(sheet: widget.sheet);
  late final layout = MazeBoardLayout(widget.sheet);
  late BuildTool selected = widget.sheet.initialTool;
  int revision = 0;
  final paintedFibers = <Object, ui.Picture>{};
  late final angle = AnimationController.unbounded(vsync: this);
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
    angle.dispose();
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
    angle.value = 0;
    travel.reset();
    previousStrand = currentStrand = null;
  }

  void advance() {
    if (angle.isAnimating) return;
    final before = run.turns;
    final incoming = run.heading;
    final lastPosition = run.position;
    run.step();
    if (context.sheet.usesFiberConsole && run.position != lastPosition) {
      final entry = (incoming + 2) % 4;
      final lane = run
          .lanesAt(run.position)!
          .firstWhere((lane) => lane.a == entry || lane.b == entry);
      final exit = lane.a == entry ? lane.b : lane.a;
      previousStrand = currentStrand;
      final path = layout.lanePath(run.position, (a: entry, b: exit));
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
    if (before != run.turns) {
      if (MediaQuery.disableAnimationsOf(context)) {
        angle.value = run.turns.toDouble();
      } else {
        angle.animateTo(
          run.turns.toDouble(),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeInOut,
        );
      }
    }
    if (run.ending != null) {
      stop();
      if (run.ending!.won) widget.onCompleted?.call();
      GameAudio.play(context, run.ending!.won ? BoardCue.solved : BoardCue.alarm);
    }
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
  bool get hasFittings =>
      run.build.tiles.isNotEmpty || run.build.readers.isNotEmpty;

  void fit(Cell cell, BuildTool tool) => setState(() {
    final fitted = run.fittedToolAt(cell);
    final removed = tool == BuildTool.lift ? fitted : null;
    if (run.fit(cell, tool)) {
      GameAudio.play(
        context,
        tool == BuildTool.lift
            ? BoardCue.disconnect
            : fitted == tool
            ? BoardCue.turn
            : BoardCue.place,
      );
      if (!hasFittings && removed != null) selected = removed;
      revision++;
    }
  });
  Widget _fitTarget(_FiberGrid grid, Cell cell) {
    final fitted = run.fittedToolAt(cell);
    final tool = run.canFit(cell, selected) ? selected : fitted!;
    return Positioned.fromRect(
      rect: Rect.fromCenter(
        center: grid.center(cell),
        width: grid.pitch,
        height: grid.pitch,
      ),
      child: Semantics(
        button: true,
        label: context.t('Fit {part} at {cell}', {
          'part': context.t(tool.label),
          'cell': '${String.fromCharCode(65 + cell.x)}${cell.y + 1}',
        }),
        child: GestureDetector(
          key: ValueKey('fit-${cell.x}-${cell.y}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => fit(cell, tool),
          onLongPress: fitted == null ? null : () => fit(cell, fitted),
        ),
      ),
    );
  }

  void guide() {
    if (playing) setState(stop);
    showDialog<void>(
      context: context,
      builder: (_) => DraftingAlertDialog(
        title: context.t('Maze help'),
        caption: context.t(widget.sheet.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final tool in [...widget.sheet.stock.keys, BuildTool.lift])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MazeToolIcon(tool),
                        const SizedBox(width: 4),
                        Flexible(child: Text(context.t(tool.label))),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                [
                  context.t(widget.sheet.guide),
                  if (context.sheet.usesWatercolourPaper)
                    context.t(
                      'The tray shows each part’s name and quantity. Press and hold a part to read its rule.',
                    ),
                  context.t(
                    'Fit routing pieces in the outlined sockets on the square grid. Follow the leads through the openings in the rim to the outside terminals. Play or Step clears the tray. Rewind shows the remaining stock. Choose Lift, marked with an up arrow on a box, then tap a fitted part to return it to the tray. Hold a fitted piece to turn it or reverse a clip. In the info panel, a solid digit socket marks a delivery. On the board, a check marks the final delivery outside the plate and a stopped pulse is marked where its route ends. Tap Step beside the beat to advance one cell.',
                  ),
                  context.t(
                    context.sheet.usesFiberConsole
                        ? 'At a crossing, the pulse stays on its strand beneath or across the raised joint. Follow the bright tip along the red core. Fixed fibers have black jackets. Fitted fibers have red jackets.'
                        : 'At a crossing, the strand with a pale highlight passes over the gap in the other strand. The pulse stays on its own strand. Teal strokes mark fixed fibers. Each fiber you fit leaves an ochre stroke.',
                  ),
                ].join('\n\n'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trayTile(BuildContext context, BuildTool tool) {
    final sheet = context.sheet;
    final chosen = selected == tool;
    final compact = sheet.usesWatercolourPaper;
    final count = tool == BuildTool.lift ? null : run.build.remaining(tool);
    final accent = compact ? sheet.ink : SheetStyle.fittingInk;
    final button = Semantics(
      selected: chosen,
      child: TextButton(
        key: ValueKey('tool-${tool.name}'),
        onPressed: () => setState(() => selected = tool),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, PartsTray.tileHeight),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          foregroundColor: sheet.ink,
          backgroundColor: chosen ? accent.withValues(alpha: .065) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: PartsTray.slotBorder(sheet, selected: chosen),
          ),
        ),
        child: TrayPartFace(
          enabled: true,
          symbol: Center(child: MazeToolIcon(tool, size: PartsTray.glyphSize)),
          name: tool.label,
          count: count,
        ),
      ),
    );
    if (!compact) return button;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
      child: button,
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
        ? context.t('Open joint at {cell}.', {
            'cell': '${String.fromCharCode(65 + gap.x)}${gap.y + 1}',
          })
        : end == null
        ? null
        : context.t(end.message);
    final status = end != null || run.beat == 0
        ? null
        : receipt != null && receipt.beat == run.beat
        ? dockStatus
        : widget.sheet.simpleReceiver
        ? context.t('Bit {digit}', {'digit': run.digit})
        : run.clockInput != null
        ? context.t(
            run.clockInput == 1
                ? 'CLK read 1. Turning to {angle}°.'
                : 'CLK read 0. Holding at {angle}°.',
            {'angle': (run.turns % 4) * 90},
          )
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
    return PuzzleConsole(
      titleAccent: SheetStyle.fiberPlate,
      boardColor: SheetStyle.mazeIvory,
      title: context.t(widget.sheet.title),
      status: Tooltip(
        message: context.t('Step'),
        child: TextButton(
          onPressed: end == null
              ? () => setState(() {
                  stop();
                  advance();
                })
              : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 32),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: accent,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.t('Beat {n}', {'n': run.beat}),
                  style: draftingLettering(13),
                ),
                const Icon(Icons.skip_next, size: 16),
              ],
            ),
          ),
        ),
      ),
      header: PuzzleNavigation(
        number: widget.sheet.number,
        helpLabel: 'Maze help',
        color: accent,
        onHome: widget.onHome ?? () => Navigator.of(context).pop(),
        onGroup: widget.onGroup,
        onParts: () {
          if (playing) setState(stop);
          showDialog<void>(
            context: context,
            builder: (_) => DraftingAlertDialog(
              title: context.t('Parts guide'),
              content: SingleChildScrollView(
                child: MazePartRules([
                  ...widget.sheet.stock.keys,
                  BuildTool.lift,
                ]),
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
        onHelp: guide,
      ),
      board: (_) => LayoutBuilder(
        builder: (context, box) {
          final grid = _FiberGrid(box.biggest, layout);
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _FiberDrawing(
                  run,
                  layout,
                  angle,
                  travel,
                  previousStrand,
                  currentStrand,
                  context.sheet,
                  selected,
                  revision,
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
                if (widget.sheet.simpleReceiver)
                  reading(
                    FiberPart.receiver,
                    'Receiver',
                    'A 1 at the receiver',
                    1,
                    end == MazeEnding.lit,
                  )
                else ...[
                  reading(
                    FiberPart.dock,
                    'Dock',
                    'A 0 at the dock',
                    0,
                    receipt != null,
                  ),
                  reading(
                    FiberPart.token,
                    'Token',
                    'Token pickup with a 1',
                    1,
                    run.token,
                  ),
                  reading(
                    FiberPart.archive,
                    'Archive + token',
                    'A 1 and the token at A',
                    1,
                    end?.won == true,
                  ),
                ],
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
        stock: {
          for (final e in widget.sheet.stock.entries) e.key.label: e.value,
          BuildTool.lift.label: null,
        },
        parts: [
          if (run.canBuild) ...[
            for (final tool in widget.sheet.stock.keys)
              if (run.build.remaining(tool) > 0) _trayTile(context, tool),
            if (hasFittings) _trayTile(context, BuildTool.lift),
          ],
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
  }
}

class MazePartRules extends StatelessWidget {
  const MazePartRules(this.tools, {super.key});
  final Iterable<BuildTool> tools;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final tool in tools)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MazeToolIcon(tool),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${context.t(tool.label)} · ${context.t(tool.rule)}',
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class MazeToolIcon extends StatelessWidget {
  const MazeToolIcon(this.tool, {super.key, this.size = 20, this.style});
  final SheetStyle? style;
  final BuildTool tool;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: tool == BuildTool.lift
          ? Center(child: Icon(Icons.unarchive_outlined, size: size))
          : CustomPaint(painter: _ToolDrawing(tool, style ?? context.sheet)),
    ),
  );
}

class _ToolDrawing extends CustomPainter {
  const _ToolDrawing(this.tool, this.sheet);
  final BuildTool tool;
  final SheetStyle sheet;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final u = size.shortestSide;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(u);
    if (tool == BuildTool.straight || tool == BuildTool.elbow) {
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
      old.tool != tool || old.sheet != sheet;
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
        size.width / MazeBoardLayout.fitSize.width,
        size.height / MazeBoardLayout.fitSize.height,
      );
  final MazeBoardLayout layout;
  final Size size;
  final double pitch;
  Offset project(Offset point) =>
      size.center(Offset.zero) + (point - layout.field.center) * pitch;
  Offset center(Cell c) => project(layout.point(c));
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
        : grid.project(grid.layout.joint(run.position, gap));
    final size = (grid.pitch * .54).clamp(12.0, 24.0);
    final icon = switch (ending) {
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
    this.angle,
    this.travel,
    this.previousStrand,
    this.currentStrand,
    this.sheet,
    this.selected,
    this.revision,
    this.paintedFibers,
  ) : beat = run.beat,
      openJoint = run.openJoint,
      super(repaint: Listenable.merge([angle, travel]));
  final JunctionMaze run;
  final MazeBoardLayout layout;
  final Animation<double> angle, travel;
  final ui.PathMetric? previousStrand, currentStrand;
  final SheetStyle sheet;
  final int beat;
  final Map<Object, ui.Picture> paintedFibers;
  final BuildTool selected;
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

    void fibers(FiberMap map, Path strands, bool onPlate) {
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
            ? layout.plateLanePath(e.key, e.value.last)
            : layout.lanePath(e.key, e.value.last);
        // The bridge sleeve occludes the lower fiber at this joint.
        shadow(bridge);
        canvas.drawPath(
          bridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .27
            ..color = painted
                ? const Color(0xff335e61)
                : SheetStyle.fiberJacket,
        );
        drawStrands((e.key, e.value.last), bridge);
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

    void drawPlate(RRect plateRect) {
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
      for (final opening in layout.rimOpenings) {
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

    final outerStrands = strandPath(board.outside, layout.lanePath);
    final innerStrands = strandPath(board.fixedPlate, layout.plateLanePath);
    final radius = (board.side - 1) / 2;
    final middle = layout.plateOrigin + Offset(radius, radius);
    void toPlateCoordinates() {
      canvas.translate(middle.dx, middle.dy);
      canvas.rotate(angle.value * math.pi / 2);
      canvas.translate(-radius, -radius);
    }

    canvas.save();
    toPlateCoordinates();
    drawPlate(layout.rim);
    if (board.rotates) {
      final corner = layout.rim.outerRect.topLeft + const Offset(.94, .09);
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy)
          ..relativeLineTo(.22, 0)
          ..relativeLineTo(-.22, .19)
          ..close(),
        pen..style = PaintingStyle.fill,
      );
    }
    canvas.restore();

    fibers(board.outside, outerStrands, false);
    canvas.save();
    toPlateCoordinates();
    for (final local in board.sockets) {
      final box = Rect.fromCenter(
        center: layout.localPoint(local),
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
    // Ferrules mark fixed strands that mate with fibers beyond the plate.
    for (final e in board.fixedPlate.entries) {
      for (final lane in e.value) {
        for (final d in [lane.a, lane.b]) {
          if (d < 0 || board.onPlate(e.key + headings[d] + board.origin)) {
            continue;
          }
          final v = vec(d),
              start = layout.localPoint(e.key) + v * .02,
              end = layout.localPoint(e.key) + v * .27;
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
    fibers(board.fixedPlate, innerStrands, true);
    // Player-laid strands follow the same lane geometry as their fixed neighbours.
    for (final e in run.build.tiles.entries) {
      final lane = e.value.single;
      final path = layout.plateLanePath(e.key, lane);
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
    canvas.restore();
    void lettering(String text, Offset c, double size, Color ink) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1 / u);
      paintLettering(canvas, text, Offset.zero, size: size * u, color: ink);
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
    }) {
      final c = layout.point(cell);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(MazeBoardLayout.deviceScale);
      canvas.translate(-c.dx, -c.dy);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: .91, height: .70),
        const Radius.circular(.15),
      );
      var face = rect.outerRect;
      if (painted) {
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
            ..strokeWidth = active ? .055 : .035,
        );
      }
      final textSize = painted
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
      for (final p in board.outside.keys) {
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
    // Draw the light beneath the fittings so it goes through each clip.
    final head = !painted && currentStrand != null
        ? _drawTravelLight(canvas, currentStrand!)
        : null;
    device(board.source, board.sourceHeading, '1', SheetStyle.mazeIvory, ink);
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      final active = run.build.readers.containsKey(d.at);
      final lit = switch (d.part) {
        FiberPart.receiver => run.ending == MazeEnding.lit,
        FiberPart.archive => run.ending?.won == true,
        _ => false,
      };
      device(
        d.at,
        d.heading,
        d.part.label,
        lit
            ? targetInk
            : active
            ? (painted ? fittingInk : SheetStyle.fittingInk)
            : SheetStyle.mazeIvory,
        lit ? SheetStyle.mazeIvory : ink,
        active: active,
        terminal: d.part == FiberPart.receiver,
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
      old.revision != revision ||
      old.sheet != sheet;
}
