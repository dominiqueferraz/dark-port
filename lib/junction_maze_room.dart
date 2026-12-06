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
import 'watercolour_rules.dart';

class JunctionMazeRoom extends StatefulWidget {
  const JunctionMazeRoom({super.key, required this.sheet});
  final MazeSheet sheet;
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late var run = JunctionMaze(sheet: widget.sheet);
  late BuildTool selected = widget.sheet.initialTool;
  int revision = 0;
  final paintedFibers = <Object, ui.Picture>{};
  late final angle = AnimationController.unbounded(vsync: this);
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
  }

  void advance() {
    if (angle.isAnimating) return;
    final before = run.turns;
    run.step();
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
      clock = Timer.periodic(
        const Duration(milliseconds: 115),
        (_) => setState(advance),
      );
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
        title: context.t('Parts guide'),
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
                    context.t('Press and hold a tray symbol to read its rule.'),
                  context.t(
                    'The info panel shows the goal and current beat. Group navigation and star awards are disabled in the maze prototype.',
                  ),
                  context.t(
                    context.sheet.usesFiberConsole
                        ? 'Fixed fibers have an aqua core. Fitted fibers carry a pearl-white core through silver collars.'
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
      label: compact ? context.t(tool.label) : null,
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
      icon: Icon(icon, size: 20),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final end = run.ending;
    final gap = run.openJoint;
    final status = gap != null
        ? context.t('Open joint at {cell}. Check the fiber ends.', {
            'cell': '${String.fromCharCode(65 + gap.x)}${gap.y + 1}',
          })
        : end != null
        ? context.t(end.message)
        : run.beat == 0
        ? context.t(
            widget.sheet.simpleReceiver
                ? 'Choose a part and tap a gap. Tap again to turn it.'
                : 'Build before Play. Tap a fitted part again to turn it.',
          )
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
    return PuzzleConsole(
      boardColor: SheetStyle.mazeIvory,
      title: context.t(widget.sheet.title),
      status: Text(
        context.t('Beat {n}', {'n': run.beat}),
        style: draftingLettering(13),
      ),
      header: WatercolourBar(
        child: Row(
          children: [
            IconButton(
              tooltip: context.t('Back'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(widget.sheet.number, style: draftingLettering(16)),
            ),
            IconButton(
              tooltip: context.t('Parts guide'),
              onPressed: guide,
              icon: const Icon(Icons.help_outline),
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
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MazeProgress(group: widget.sheet.number.split('.').first),
            const SizedBox(height: 6),
            if (widget.sheet.simpleReceiver)
              Text(context.t('Join the gaps to light receiver R1.'))
            else ...[
              Text(
                context.t(
                  run.dockReceipt == null
                      ? '1 · Send a 0 through B'
                      : run.dockReceipt!.token
                      ? 'B received a 0 with the token'
                      : 'B received a 0 without the token',
                ),
              ),
              Text(context.t('2 · Archive a 1 with the token at A')),
            ],
            Divider(height: 10, thickness: .7, color: context.sheet.grid),
            Semantics(
              liveRegion: end != null,
              child: Text(
                status,
                style: TextStyle(
                  color: end == null
                      ? context.sheet.faint
                      : end.won
                      ? context.sheet.approval
                      : context.sheet.stamp,
                ),
              ),
            ),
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
  const _MazeProgress({required this.group});
  final String group;

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.faint;
    final label = context.t('Group {n}', {'n': group});
    return Row(
      children: [
        Expanded(
          child: Semantics(
            key: const ValueKey('maze-group'),
            label: label,
            button: true,
            enabled: false,
            excludeSemantics: true,
            child: Row(
              children: [
                Icon(Icons.layers_outlined, color: ink, size: 15),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(label, style: draftingLettering(13, color: ink)),
                ),
              ],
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
        final collars = Path();
        _addCollar(collars, start, horizontal: straight);
        _addCollar(collars, end, horizontal: true);
        _drawOpticalFiber(canvas, path, collars: collars);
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
          Paint()..color = SheetStyle.fittingSilver,
        );
      }
      final mark = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = .075
        ..color = sheet.usesFiberConsole ? SheetStyle.fittingInk : sheet.ink;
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

// A ferrule sits across the cable. Drawing the light through it keeps
// neighbouring fitted pieces continuous at their shared port.
void _addCollar(Path collars, Offset center, {required bool horizontal}) {
  final normal = horizontal ? const Offset(0, .16) : const Offset(.16, 0);
  final a = center - normal, b = center + normal;
  collars.moveTo(a.dx, a.dy);
  collars.lineTo(b.dx, b.dy);
}

void _drawOpticalFiber(Canvas canvas, Path path, {Path? collars}) {
  final fitted = collars != null;
  final light = fitted ? const Color(0xffeefcf5) : SheetStyle.fiberCore;
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  void stroke(Path shape, Color color, double width) {
    canvas.drawPath(
      shape,
      pen
        ..color = color
        ..strokeWidth = width,
    );
  }

  // Keep the soft spill close enough to preserve a visible gap at crossings.
  pen.maskFilter = const MaskFilter.blur(BlurStyle.normal, .055);
  stroke(path, light.withValues(alpha: .46), .34);
  pen.maskFilter = null;
  stroke(path, fitted ? SheetStyle.fittingInk : SheetStyle.fiberJacket, .265);
  if (collars != null) {
    pen.strokeCap = StrokeCap.butt;
    stroke(collars, SheetStyle.fittingInk, .12);
    stroke(collars, SheetStyle.fittingSilver, .065);
    pen.strokeCap = StrokeCap.round;
  }
  stroke(
    path,
    fitted ? const Color(0xffa6bbb7) : const Color(0xff55b6a7),
    .176,
  );
  stroke(path, light, .116);
  stroke(path, const Color(0xfff4fff9), fitted ? .065 : .043);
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
    this.sheet,
    this.selected,
    this.revision,
    this.paintedFibers,
  ) : beat = run.beat,
      openJoint = run.openJoint,
      super(repaint: angle);
  final JunctionMaze run;
  final Animation<double> angle;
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
    if (!painted) canvas.drawColor(SheetStyle.mazeIvory, BlendMode.srcOver);

    canvas.translate(
      grid.center(const Cell(0, 0)).dx,
      grid.center(const Cell(0, 0)).dy,
    );
    canvas.scale(u);
    final plateInk = painted ? const Color(0xffc5d9ce) : SheetStyle.fiberPlate;
    final fittingInk = painted
        ? const Color(0xff99582f)
        : SheetStyle.fittingSilver;
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset point(Cell p) => Offset(p.x.toDouble(), p.y.toDouble());
    Offset vec(int d) => point(headings[d]);
    Path lanePath(Cell p, FiberLane lane) {
      final c = point(p);
      final start = lane.a < 0 ? c : c + vec(lane.a) * .502;
      final finish = lane.b < 0 ? c : c + vec(lane.b) * .502;
      return Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(c.dx, c.dy, finish.dx, finish.dy);
    }

    void paintedStrand(Object key, Path path, WatercolourArt pigment) {
      final picture = paintedFibers.putIfAbsent(key, () {
        final recorder = ui.PictureRecorder();
        pigment.paintFiber(Canvas(recorder), path);
        return recorder.endRecording();
      });
      canvas.drawPicture(picture);
    }

    void fibers(FiberMap map, bool moving) {
      final strands = Path();
      for (final e in map.entries) {
        for (final lane in e.value) {
          strands.addPath(lanePath(e.key, lane), Offset.zero);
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
          _drawOpticalFiber(canvas, path);
        }
      }

      drawStrands(map, strands);
      for (final e in map.entries.where((e) => e.value.length > 1)) {
        canvas.save();
        canvas.clipRect(
          Rect.fromCenter(center: point(e.key), width: .7, height: .7),
        );
        final bridge = lanePath(e.key, e.value.last);
        if (painted) {
          WatercolourArt.turn.paint(canvas, point(e.key), .61);
        }
        coat(
          bridge,
          moving ? plateInk : SheetStyle.mazeIvory,
          painted ? .39 : .48,
        );
        drawStrands((e.key, e.value.last), bridge);
        canvas.restore();
      }
    }

    fibers(board.outside, false);
    canvas.save();
    if (board.hasPlate) {
      final radius = (board.side - 1) / 2;
      final middle = point(board.origin) + Offset(radius, radius);
      canvas.translate(middle.dx, middle.dy);
      canvas.rotate(angle.value * math.pi / 2);
      canvas.translate(-radius, -radius);
      final plateRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-.49, -.49, board.side - .02, board.side - .02),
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
          ..strokeWidth = .065,
      );
    }
    for (final local in board.sockets) {
      final box = Rect.fromCenter(
        center: point(local),
        width: .89,
        height: .89,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(.13)),
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = board.hasPlate ? .035 : .055
          ..color = (board.hasPlate ? fittingInk : SheetStyle.mazeInk)
              .withValues(alpha: run.canBuild ? .66 : .22),
      );
    }
    // Ferrules identify the eight places where a moving strand mates
    // with the stationary fiber. They rotate with the cassette.
    for (final e in board.fixedPlate.entries) {
      for (final lane in e.value) {
        for (final d in [lane.a, lane.b]) {
          if (board.onPlate(e.key + headings[d] + board.origin)) {
            continue;
          }
          final v = vec(d),
              start = point(e.key) + v * .22,
              end = point(e.key) + v * .47;
          canvas.drawLine(
            start,
            end,
            pen
              ..color = fittingInk
              ..strokeCap = StrokeCap.butt
              ..strokeWidth = painted ? .36 : .22,
          );
        }
      }
    }
    pen.strokeCap = StrokeCap.round;
    fibers(board.fixedPlate, true);
    // Player-laid strands follow the same lane geometry as their fixed neighbours.
    final fitted = Path(), collars = Path();
    for (final e in run.build.tiles.entries) {
      final lane = e.value.single;
      final path = lanePath(e.key, lane);
      if (painted) {
        paintedStrand(
          (e.key, lane, WatercolourArt.copy),
          path,
          WatercolourArt.copy,
        );
      } else {
        fitted.addPath(path, Offset.zero);
        for (final d in [lane.a, lane.b]) {
          _addCollar(collars, point(e.key) + vec(d) * .5, horizontal: d.isEven);
        }
      }
    }
    if (!painted && run.build.tiles.isNotEmpty) {
      _drawOpticalFiber(canvas, fitted, collars: collars);
    }
    if (board.hasPlate) {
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
      final c = point(cell);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: .91, height: .70),
        Radius.circular(painted ? .15 : .06),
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
          ..color = fill == field.approval ? fill : SheetStyle.mazeIvory;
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
            ..strokeWidth = active ? .085 : .045,
        );
      }
      final textSize = math.min(
        .46,
        math.min(face.height * .90, face.width / (label.length * .62)),
      );
      lettering(label, face.center, textSize, ink);
      if (terminal) return;
      final v = vec(direction), n = Offset(-v.dy, v.dx);
      final halfExtent = (direction.isEven ? face.width : face.height) / 2;
      final tip = c + v * (halfExtent + .24);
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo((tip - v * .22 + n * .13).dx, (tip - v * .22 + n * .13).dy)
          ..lineTo((tip - v * .22 - n * .13).dx, (tip - v * .22 - n * .13).dy)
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
            point(p),
            .17,
            pen
              ..style = PaintingStyle.fill
              ..color = SheetStyle.mazeIvory,
          );
          canvas.drawCircle(
            point(p),
            .14,
            pen
              ..style = PaintingStyle.stroke
              ..strokeWidth = .06
              ..color = field.approval,
          );
        }
      }
    }
    device(board.source, 0, '1', SheetStyle.mazeIvory, SheetStyle.mazeInk);
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      final active = run.build.readers.containsKey(d.at);
      final label = switch (d.part) {
        FiberPart.receiver => 'R1',
        FiberPart.clock => 'CLK',
        FiberPart.invert => 'NOT',
        FiberPart.dock => 'B0',
        FiberPart.archive => 'A1',
        FiberPart.token => 'T1',
      };
      final lit = d.part == FiberPart.receiver && run.ending == MazeEnding.lit;
      device(
        d.at,
        d.heading,
        label,
        lit
            ? field.approval
            : active
            ? fittingInk
            : SheetStyle.mazeIvory,
        lit
            ? SheetStyle.mazeIvory
            : active && !painted
            ? SheetStyle.fittingInk
            : SheetStyle.mazeInk,
        active: active,
        terminal: d.part == FiberPart.receiver,
      );
    }
    if (openJoint case final gap?) {
      final joint = (point(gap) + point(run.position)) * .5;
      canvas.drawCircle(
        joint,
        .29,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .09
          ..color = field.stamp,
      );
    }
    final c = point(run.position);
    if (run.beat > 0 && run.ending != MazeEnding.lit) {
      final shift = run.readerAt(run.position) != null
          ? vec(run.heading) * .35
          : Offset.zero;
      final pos = c + shift;
      if (!painted) {
        canvas.drawCircle(
          pos,
          .42,
          Paint()
            ..shader = ui.Gradient.radial(
              pos,
              .42,
              [
                SheetStyle.fiberCore,
                SheetStyle.fiberCore.withValues(alpha: .52),
                SheetStyle.fiberCore.withValues(alpha: 0),
              ],
              const [0, .46, 1],
            ),
        );
      }
      canvas.drawCircle(
        pos,
        .245,
        pen
          ..style = PaintingStyle.fill
          ..color = SheetStyle.mazeIvory,
      );
      canvas.drawCircle(
        pos,
        .2,
        pen..color = painted ? field.beam : SheetStyle.fiberCore,
      );
      lettering(
        '${run.digit}',
        pos,
        .32,
        painted ? SheetStyle.mazeIvory : SheetStyle.mazeInk,
      );
    }
    canvas.restore();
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
