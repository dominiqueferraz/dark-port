import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'machine.dart' show Cell, headings;
import 'parts_tray.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_icons.dart';
import 'watercolour_rules.dart';

class JunctionMazeRoom extends StatefulWidget {
  const JunctionMazeRoom({super.key, required this.sheet});
  final MazeSheet sheet;
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late var run = JunctionMaze(sheet: widget.sheet);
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
      final path = _lanePath(run.position, (a: entry, b: exit));
      if (previousStrand == null) {
        final launch = _lanePath(lastPosition, (a: -1, b: incoming));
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
    if (run.ending != null) stop();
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
  void fit(Cell cell) => setState(() {
    if (run.fit(cell, selected)) {
      revision++;
    }
  });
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
                  for (final tool in widget.sheet.stock.keys)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MazeToolIcon(tool),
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
                    'Match each target label to the board. A check marks a target you reached. Group navigation and stars are disabled in the maze prototype.',
                  ),
                  context.t(
                    context.sheet.usesFiberConsole
                        ? 'Follow the bright tip along the red core. Fixed fibers have black jackets. Fitted fibers have red jackets.'
                        : 'Teal strokes mark fixed fibers. Each fiber you fit leaves an ochre stroke.',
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
        onPressed: run.canBuild ? () => setState(() => selected = tool) : null,
        style: TextButton.styleFrom(
          minimumSize: Size(0, compact ? 44 : PartsTray.tileHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          foregroundColor: sheet.ink,
          backgroundColor: chosen ? accent.withValues(alpha: .065) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: BorderSide(
              color: chosen
                  ? accent
                  : compact
                  ? Colors.transparent
                  : sheet.grid,
            ),
          ),
        ),
        child: TrayPartFace(
          symbol: Center(child: _MazeToolIcon(tool)),
          name: tool.label,
          count: count,
        ),
      ),
    );
    if (!compact) return button;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () {
        if (playing) setState(stop);
        showDialog<void>(
          context: context,
          builder: (context) => DraftingAlertDialog(
            title: context.t(tool.label),
            content: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MazeToolIcon(tool),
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

  Widget tool(String name, IconData icon, VoidCallback? action) => Expanded(
    child: IconButton(
      tooltip: context.t(name),
      padding: EdgeInsets.zero,
      onPressed: action,
      color: context.sheet.usesFiberConsole ? SheetStyle.fiberPlate : null,
      icon: Icon(icon, size: 20),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final end = run.ending;
    final gap = run.openJoint;
    final status = gap != null
        ? context.t('Open joint at {cell}.', {
            'cell': '${String.fromCharCode(65 + gap.x)}${gap.y + 1}',
          })
        : end != null
        ? context.t(end.message)
        : run.beat == 0
        ? null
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
    return PuzzleConsole(
      titleAccent: SheetStyle.fiberPlate,
      boardColor: SheetStyle.mazeIvory,
      title: context.t(widget.sheet.title),
      status: Text(
        context.t('Beat {n}', {'n': run.beat}),
        style: draftingLettering(13, color: accent),
      ),
      header: WatercolourBar(
        child: Row(
          children: [
            IconButton(
              tooltip: context.t('Back'),
              onPressed: () => Navigator.of(context).pop(),
              color: accent,
              icon: const SheetIcon(SheetGlyph.back),
            ),
            Expanded(child: _MazeProgress(number: widget.sheet.number)),
            IconButton(
              tooltip: context.t('Maze help'),
              onPressed: guide,
              color: accent,
              icon: const SheetIcon(SheetGlyph.help),
            ),
          ],
        ),
      ),
      board: (_) => LayoutBuilder(
        builder: (context, box) {
          final grid = _FiberGrid(box.biggest, widget.sheet);
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _FiberDrawing(
                  run,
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
              if (run.canBuild)
                for (var y = 0; y < widget.sheet.height; y++)
                  for (var x = 0; x < widget.sheet.width; x++)
                    if (run.canFit(Cell(x, y), selected))
                      Positioned.fromRect(
                        rect: Rect.fromCenter(
                          center: grid.center(Cell(x, y)),
                          width: grid.pitch,
                          height: grid.pitch,
                        ),
                        child: Semantics(
                          button: true,
                          label: context.t('Fit {part} at {cell}', {
                            'part': context.t(selected.label),
                            'cell': '${String.fromCharCode(65 + x)}${y + 1}',
                          }),
                          child: GestureDetector(
                            key: ValueKey('fit-$x-$y'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => fit(Cell(x, y)),
                          ),
                        ),
                      ),
            ],
          );
        },
      ),
      panel: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.t(widget.sheet.objective),
              style: draftingLettering(17, weight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            if (widget.sheet.simpleReceiver)
              _MazeTarget(
                FiberPart.receiver,
                'A 1 at the receiver',
                end == MazeEnding.lit,
              )
            else ...[
              _MazeTarget(
                FiberPart.dock,
                run.dockReceipt == null
                    ? 'A 0 at the dock'
                    : run.dockReceipt!.token
                    ? 'B received a 0 with the token'
                    : 'B received a 0 without the token',
                run.dockReceipt != null,
              ),
              _MazeTarget(FiberPart.token, 'Token pickup with a 1', run.token),
              _MazeTarget(
                FiberPart.archive,
                'A 1 and the token at A',
                end?.won == true,
              ),
            ],
            if (status != null) ...[
              Divider(
                height: 9,
                thickness: .7,
                color: accent.withValues(alpha: .25),
              ),
              Semantics(
                liveRegion: end != null,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        end != null
                            ? (end.won
                                  ? Icons.check_circle_outline
                                  : Icons.error_outline)
                            : Icons.timeline,
                        size: 15,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        status,
                        style: TextStyle(
                          color: end == null
                              ? sheet.ink
                              : end.won
                              ? accent
                              : sheet.stamp,
                        ),
                      ),
                    ),
                  ],
                ),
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
          for (final tool in [...widget.sheet.stock.keys, BuildTool.lift])
            _trayTile(context, tool),
        ],
      ),
      tools: [
        tool(
          playing
              ? 'Pause'
              : end != null
              ? 'Edit launch build'
              : 'Play',
          playing
              ? Icons.pause
              : end != null
              ? Icons.replay
              : Icons.play_arrow,
          play,
        ),
        tool(
          'Step',
          Icons.skip_next,
          end != null
              ? null
              : () => setState(() {
                  stop();
                  advance();
                }),
        ),
        tool(
          'Rewind',
          Icons.fast_rewind,
          run.beat == 0 ? null : () => setState(rewind),
        ),
      ],
    );
  }
}

class _MazeProgress extends StatelessWidget {
  const _MazeProgress({required this.number});
  final String number;

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.faint;
    final label = context.t('Group {n}', {'n': number.split('.').first});
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  number,
                  maxLines: 1,
                  style: draftingLettering(16, weight: FontWeight.w600),
                ),
              ),
            ),
            Semantics(
              key: const ValueKey('maze-stars'),
              label: context.t('Solution stars'),
              button: true,
              enabled: false,
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    const SolutionStar(earned: false, size: 16),
                ],
              ),
            ),
          ],
        ),
        Semantics(
          key: const ValueKey('maze-group'),
          label: label,
          button: true,
          enabled: false,
          excludeSemantics: true,
          child: Row(
            children: [
              Icon(Icons.layers_outlined, color: ink, size: 13),
              const SizedBox(width: 3),
              Flexible(
                child: Text(label, style: draftingLettering(12, color: ink)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MazeTarget extends StatelessWidget {
  const _MazeTarget(this.part, this.instruction, this.complete);
  final FiberPart part;
  final String instruction;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final accent = sheet.usesFiberConsole ? SheetStyle.fiberPlate : sheet.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 27),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: accent, width: .8),
              color: complete ? accent : SheetStyle.mazeIvory,
            ),
            child: Text(
              part.label,
              style: draftingLettering(
                13,
                weight: FontWeight.w600,
                color: complete ? Colors.white : accent,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(context.t(instruction))),
          if (complete)
            Icon(
              Icons.check,
              size: 16,
              color: accent,
              semanticLabel: context.t('Complete'),
            ),
        ],
      ),
    );
  }
}

class _MazeToolIcon extends StatelessWidget {
  const _MazeToolIcon(this.tool);
  final BuildTool tool;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 20,
      child: tool == BuildTool.lift
          ? const Center(child: Icon(Icons.remove_circle_outline, size: 16))
          : CustomPaint(painter: _ToolDrawing(tool, context.sheet)),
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
          RRect.fromRectAndRadius(slot, const Radius.circular(.12)),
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
Path _lanePath(Cell cell, FiberLane lane) {
  final center = _point(cell);
  Offset end(int side) =>
      side < 0 ? center : center + _point(headings[side]) * .502;
  final start = end(lane.a), finish = end(lane.b);
  return Path()
    ..moveTo(start.dx, start.dy)
    ..quadraticBezierTo(center.dx, center.dy, finish.dx, finish.dy);
}

class _FiberGrid {
  _FiberGrid(this.size, this.board)
    : pitch = math.min(size.width / board.width, size.height / board.height);
  final MazeSheet board;
  final Size size;
  final double pitch;
  Offset center(Cell c) => Offset(
    (size.width - pitch * board.width) / 2 + (c.x + .5) * pitch,
    (size.height - pitch * board.height) / 2 + (c.y + .5) * pitch,
  );
}

class _FiberDrawing extends CustomPainter {
  _FiberDrawing(
    this.run,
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
    final grid = _FiberGrid(size, board), u = grid.pitch;
    // Draw in cell units so the spinning assembly is physically square on every screen.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final painted = sheet.usesWatercolourPaper;
    const field = SheetStyle.paperSheet;
    final ink = painted ? SheetStyle.mazeInk : Colors.black;
    final targetInk = painted ? field.approval : SheetStyle.fittingInk;
    if (!painted) canvas.drawColor(SheetStyle.mazeIvory, BlendMode.srcOver);

    canvas.translate(
      grid.center(const Cell(0, 0)).dx,
      grid.center(const Cell(0, 0)).dy,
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

    Rect? fixedBounds;
    void fibers(FiberMap map, bool onPlate) {
      final strands = Path();
      for (final e in map.entries) {
        for (final lane in e.value) {
          strands.addPath(_lanePath(e.key, lane), Offset.zero);
        }
      }
      void coat(Path p, Color c, double width) => canvas.drawPath(
        p,
        pen
          ..style = PaintingStyle.stroke
          ..color = c
          ..strokeWidth = width,
      );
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

      drawStrands(map, strands);
      for (final e in map.entries.where((e) => e.value.length > 1)) {
        canvas.save();
        canvas.clipRect(
          Rect.fromCenter(center: _point(e.key), width: .7, height: .7),
        );
        final bridge = _lanePath(e.key, e.value.last);
        if (painted) {
          WatercolourArt.turn.paint(canvas, _point(e.key), .61);
        }
        coat(
          bridge,
          onPlate || (fixedBounds?.contains(_point(e.key)) ?? false)
              ? plateInk
              : SheetStyle.mazeIvory,
          .39,
        );
        drawStrands((e.key, e.value.last), bridge);
        canvas.restore();
      }
    }

    void drawPlate(Rect bounds) {
      final plateRect = RRect.fromRectAndRadius(
        bounds,
        const Radius.circular(.23),
      );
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
      canvas.drawRRect(
        plateRect,
        pen
          ..style = PaintingStyle.stroke
          ..color = fittingInk
          ..strokeWidth = painted ? .065 : .045,
      );
    }

    final localRim = Rect.fromLTWH(
      -.49,
      -.49,
      board.side - .02,
      board.side - .02,
    );
    final rim = localRim.shift(_point(board.origin));
    final components = [
      board.source,
      for (final fixture in board.fixtures) fixture.at,
      ...run.build.readers.keys,
    ];
    if (board.rotates) {
      // Stationary mounts meet the aligned rim. The fibers and device faces
      // are drawn over them and the turntable still sweeps past them.
      for (final cell in components) {
        final c = _point(cell);
        final contact = Offset(
          c.dx.clamp(rim.left, rim.right).toDouble(),
          c.dy.clamp(rim.top, rim.bottom).toDouble(),
        );
        final delta = contact - c;
        if ((delta.dx == 0 || delta.dy == 0) &&
            delta.distance <= .52 &&
            delta != Offset.zero) {
          canvas.drawLine(
            c,
            contact,
            Paint()
              ..color = fittingInk
              ..strokeWidth = .22,
          );
        }
      }
    } else {
      // The fixed plate supports the lead fibers up to the component faces.
      var bounds = rim;
      for (final cell in components) {
        final c = _point(cell);
        bounds = bounds.expandToInclude(Rect.fromPoints(c, c));
      }
      fixedBounds = bounds;
      drawPlate(bounds);
    }
    fibers(board.outside, false);
    canvas.save();
    final radius = (board.side - 1) / 2;
    final middle = _point(board.origin) + Offset(radius, radius);
    canvas.translate(middle.dx, middle.dy);
    canvas.rotate(angle.value * math.pi / 2);
    canvas.translate(-radius, -radius);
    if (board.rotates) drawPlate(localRim);
    for (final local in board.sockets) {
      final box = Rect.fromCenter(
        center: _point(local),
        width: .89,
        height: .89,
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
              start = _point(e.key) + v * .22,
              end = _point(e.key) + v * .47;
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
    fibers(board.fixedPlate, true);
    // Player-laid strands follow the same lane geometry as their fixed neighbours.
    for (final e in run.build.tiles.entries) {
      final lane = e.value.single;
      final path = _lanePath(e.key, lane);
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
    if (board.rotates) {
      canvas.drawPath(
        Path()
          ..moveTo(-.24, -.22)
          ..lineTo(.45, -.22)
          ..lineTo(-.24, .46)
          ..close(),
        pen
          ..style = PaintingStyle.fill
          ..color = fittingInk,
      );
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
      final c = _point(cell);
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
      if (terminal) return;
      final v = vec(direction), n = Offset(-v.dy, v.dx);
      final halfExtent = (direction.isEven ? face.width : face.height) / 2;
      final tip = c + v * (painted ? halfExtent + .24 : .75);
      final length = painted ? .22 : .25, halfWidth = painted ? .13 : .16;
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
    }

    if (run.canBuild &&
        (selected == BuildTool.clock || selected == BuildTool.invert)) {
      for (final p in board.outside.keys) {
        if (run.canFit(p, selected)) {
          canvas.drawCircle(
            _point(p),
            .17,
            pen
              ..style = PaintingStyle.fill
              ..color = SheetStyle.mazeIvory,
          );
          canvas.drawCircle(
            _point(p),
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
    device(board.source, 0, '1', SheetStyle.mazeIvory, ink);
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      final active = run.build.readers.containsKey(d.at);
      final lit = d.part == FiberPart.receiver && run.ending == MazeEnding.lit;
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
    if (openJoint case final gap?) {
      final joint = (_point(gap) + _point(run.position)) * .5;
      canvas.drawCircle(
        joint,
        .29,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .09
          ..color = field.stamp,
      );
    }
    final c = _point(run.position);
    if (run.beat > 0 && run.ending != MazeEnding.lit) {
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
