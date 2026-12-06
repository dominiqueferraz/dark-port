import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'machine.dart' show Cell, headings;
import 'puzzle_console.dart';
import 'sheet_style.dart';

class JunctionMazeRoom extends StatefulWidget {
  const JunctionMazeRoom({super.key});
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  var launchBuild = MazeBuild();
  var run = JunctionMaze();
  BuildTool selected = BuildTool.elbow;
  int revision = 0;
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
    run = JunctionMaze(build: launchBuild);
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
    if (run.ending != null || run.inDock) stop();
  }

  void play() => setState(() {
    if (playing) {
      stop();
      return;
    }
    if (run.ending != null) {
      if (run.checkpoint != null) {
        run.retry();
        angle.value = run.turns.toDouble();
        return;
      }
      rewind();
      return;
    }
    if (run.inDock) run.release();
    advance();
    if (run.ending == null && !run.inDock) {
      clock = Timer.periodic(
        const Duration(milliseconds: 115),
        (_) => setState(advance),
      );
    }
  });
  void fit(Cell cell) => setState(() {
    if (run.fit(cell, selected)) {
      revision++;
      if (run.beat == 0) launchBuild = run.build.copy();
    }
  });
  void guide() {
    if (playing) setState(stop);
    showDialog<void>(
      context: context,
      builder: (_) => DraftingAlertDialog(
        title: context.t('Parts guide'),
        caption: context.t('Fiber turntable'),
        content: SingleChildScrollView(
          child: Text(
            context.t(
              'Build the missing fibers on the brass plate with straights and elbows. Choose a part, then tap a marked cell to fit it. Tap the same piece again to turn it. Lift returns it to the tray. Fit one directional NOT and one CLK on straight outer fibers. Tap either clip again to reverse its arrow, or tap another straight to move it. NOT flips the passing bit. CLK copies it to the plate and a 1 turns the entire assembly. Pulses arriving against an arrow continue unchanged. B holds a 0 while you rebuild. Release continues forward. T loads a token on 1. A needs the token and a 1 after B. Rewind restores your launch build.',
            ),
          ),
        ),
      ),
    );
  }

  Widget tool(String name, IconData icon, VoidCallback? action) => Expanded(
    child: IconButton(
      padding: EdgeInsets.zero,
      tooltip: context.t(name),
      onPressed: action,
      icon: Icon(icon),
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
        : run.inDock
        ? context.t('B holds 0. Refit your circuit, then release.')
        : run.beat == 0
        ? context.t('Choose a part and tap to fit it. Tap again to turn it.')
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
      title: context.t('Switchback'),
      status: Text(
        context.t('Beat {n}', {'n': run.beat}),
        style: draftingLettering(13),
      ),
      coordinatesFirstRow: 1,
      coordinates: (s) {
        final g = _FiberGrid(s);
        return (
          columns: List.generate(
            JunctionMaze.width,
            (i) => g.center(Cell(i, 0)).dx,
          ),
          rows: List.generate(
            JunctionMaze.height,
            (i) => g.center(Cell(0, i)).dy,
          ),
        );
      },
      header: Row(
        children: [
          IconButton(
            tooltip: context.t('Back'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(context.t('Maze 1'), style: draftingLettering(16)),
          ),
          IconButton(
            tooltip: context.t('Parts guide'),
            onPressed: guide,
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      board: (_) => LayoutBuilder(
        builder: (context, box) {
          final grid = _FiberGrid(box.biggest);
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
                ),
              ),
              if (run.canBuild)
                for (var y = 0; y < JunctionMaze.height; y++)
                  for (var x = 0; x < JunctionMaze.width; x++)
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
            Text(
              context.t(
                run.checkpoint == null
                    ? '1 · Dock a 0 at B'
                    : run.checkpoint!.token
                    ? 'B received a 0 with the token'
                    : 'B received a 0 without the token',
              ),
            ),
            Text(context.t('2 · Archive a 1 with the token at A')),
            const SizedBox(height: 4),
            Semantics(
              liveRegion: run.inDock || end != null,
              child: Text(
                status,
                style: TextStyle(
                  color: end == null
                      ? null
                      : end.won
                      ? context.sheet.approval
                      : context.sheet.stamp,
                ),
              ),
            ),
          ],
        ),
      ),
      tray: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Wrap(
          alignment: WrapAlignment.start,
          children: [
            for (final tool in BuildTool.values)
              Semantics(
                selected: tool == selected,
                child: TextButton(
                  key: ValueKey('tool-${tool.name}'),
                  onPressed: run.canBuild
                      ? () => setState(() => selected = tool)
                      : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(46, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    backgroundColor: tool == selected
                        ? context.sheet.approval.withValues(alpha: .18)
                        : null,
                  ),
                  child: Text(switch (tool) {
                    BuildTool.straight || BuildTool.elbow =>
                      '${context.t(tool.label)} ×${run.build.remaining(tool)}',
                    _ => context.t(tool.label),
                  }),
                ),
              ),
          ],
        ),
      ),
      tools: [
        tool(
          playing
              ? 'Pause'
              : end != null
              ? (run.checkpoint != null
                    ? 'Edit docked build'
                    : 'Edit launch build')
              : run.inDock
              ? 'Release'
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
                  if (run.inDock) run.release();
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

class _FiberGrid {
  _FiberGrid(this.size)
    : pitch = math.min(
        size.width / JunctionMaze.width,
        size.height / JunctionMaze.height,
      );
  final Size size;
  final double pitch;
  Offset center(Cell c) => Offset(
    (size.width - pitch * JunctionMaze.width) / 2 + (c.x + .5) * pitch,
    (size.height - pitch * JunctionMaze.height) / 2 + (c.y + .5) * pitch,
  );
}

class _FiberDrawing extends CustomPainter {
  _FiberDrawing(this.run, this.angle, this.sheet, this.selected, this.revision)
    : beat = run.beat,
      openJoint = run.openJoint,
      held = run.inDock,
      super(repaint: angle);
  final JunctionMaze run;
  final Animation<double> angle;
  final SheetStyle sheet;
  final int beat;
  final BuildTool selected;
  final int revision;
  final bool held;
  final Cell? openJoint;
  @override
  void paint(Canvas canvas, Size size) {
    final grid = _FiberGrid(size), u = grid.pitch;
    // Draw in cell units so the spinning assembly is physically square on every screen.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(sheet.paper, BlendMode.srcOver);
    canvas.translate(
      grid.center(const Cell(0, 0)).dx,
      grid.center(const Cell(0, 0)).dy,
    );
    canvas.scale(u);
    const plateInk = Color(0xff24545a),
        jacket = Color(0xff245456),
        glass = Color(0xffc0f0dc),
        copper = Color(0xffdcac68);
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
      coat(strands, moving ? const Color(0xff122f34) : jacket, .23);
      coat(strands, moving ? glass : const Color(0xff8ad6c2), .10);
      for (final e in map.entries.where((e) => e.value.length > 1)) {
        canvas.save();
        canvas.clipRect(
          Rect.fromCenter(center: point(e.key), width: .7, height: .7),
        );
        final bridge = lanePath(e.key, e.value.last);
        coat(bridge, moving ? plateInk : sheet.paper, .39);
        coat(bridge, moving ? const Color(0xff122f34) : jacket, .23);
        coat(bridge, moving ? glass : const Color(0xff8ad6c2), .10);
        canvas.restore();
      }
    }

    fibers(JunctionMaze.outside, false);
    final middle = point(JunctionMaze.origin) + const Offset(3, 3);
    canvas.save();
    canvas.translate(middle.dx, middle.dy);
    canvas.rotate(angle.value * math.pi / 2);
    canvas.translate(-3, -3);
    final plateRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-.49, -.49, 6.98, 6.98),
      const Radius.circular(.23),
    );
    canvas.drawRRect(
      plateRect,
      pen
        ..style = PaintingStyle.fill
        ..color = plateInk,
    );
    canvas.drawRRect(
      plateRect,
      pen
        ..style = PaintingStyle.stroke
        ..color = copper
        ..strokeWidth = .065,
    );
    // The recessed grid marks the area that stays editable as the plate turns.
    for (var y = 1; y <= 5; y++) {
      for (var x = 1; x <= 5; x++) {
        final local = Cell(x, y);
        if (JunctionMaze.fixedPlate.containsKey(local)) continue;
        final box = Rect.fromCenter(
          center: point(local),
          width: .89,
          height: .89,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(.13)),
          pen
            ..style = PaintingStyle.stroke
            ..strokeWidth = .035
            ..color = copper.withValues(alpha: run.canBuild ? .66 : .22),
        );
      }
    }
    // Brass ferrules identify the eight places where a moving strand mates
    // with the stationary fiber. They rotate with the cassette.
    for (final e in JunctionMaze.fixedPlate.entries) {
      for (final lane in e.value) {
        for (final d in [lane.a, lane.b]) {
          if (JunctionMaze.onPlate(e.key + headings[d] + JunctionMaze.origin)) {
            continue;
          }
          final v = vec(d),
              start = point(e.key) + v * .22,
              end = point(e.key) + v * .47;
          canvas.drawLine(
            start,
            end,
            pen
              ..color = copper
              ..strokeCap = StrokeCap.butt
              ..strokeWidth = .36,
          );
        }
      }
    }
    pen.strokeCap = StrokeCap.round;
    fibers(JunctionMaze.fixedPlate, true);
    // Player-laid strands use a copper jacket and the same optical core.
    for (final e in run.build.tiles.entries) {
      final path = lanePath(e.key, e.value.single);
      canvas.drawPath(
        path,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .25
          ..color = copper,
      );
      canvas.drawPath(
        path,
        pen
          ..strokeWidth = .105
          ..color = glass,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(-.24, -.22)
        ..lineTo(.45, -.22)
        ..lineTo(-.24, .46)
        ..close(),
      pen
        ..style = PaintingStyle.fill
        ..color = copper,
    );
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
    }) {
      final c = point(cell);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: .91, height: .70),
        const Radius.circular(.15),
      );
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
      lettering(label, c, .46, ink);
      final v = vec(direction), n = Offset(-v.dy, v.dx), tip = c + v * .75;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo((tip - v * .25 + n * .16).dx, (tip - v * .25 + n * .16).dy)
          ..lineTo((tip - v * .25 - n * .16).dx, (tip - v * .25 - n * .16).dy)
          ..close(),
        pen
          ..color = ink
          ..style = PaintingStyle.fill,
      );
    }

    if (run.canBuild &&
        (selected == BuildTool.clock || selected == BuildTool.invert)) {
      for (final p in JunctionMaze.outside.keys) {
        if (run.canFit(p, selected)) {
          canvas.drawCircle(
            point(p),
            .17,
            pen
              ..style = PaintingStyle.fill
              ..color = sheet.paper,
          );
          canvas.drawCircle(
            point(p),
            .14,
            pen
              ..style = PaintingStyle.stroke
              ..strokeWidth = .06
              ..color = sheet.approval,
          );
        }
      }
    }
    device(JunctionMaze.source, 0, '1', sheet.paper, sheet.ink);
    for (final d in [...JunctionMaze.fixtures, ...run.build.readers.values]) {
      final active = run.build.readers.containsKey(d.at);
      final label = switch (d.part) {
        FiberPart.clock => 'CLK',
        FiberPart.invert => 'NOT',
        FiberPart.dock => 'B0',
        FiberPart.archive => 'A1',
        FiberPart.token => 'T1',
      };
      device(
        d.at,
        d.heading,
        label,
        active ? copper : sheet.paper,
        active ? const Color(0xff4b3016) : sheet.ink,
        active: active,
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
          ..color = sheet.stamp,
      );
    }
    final c = point(run.position);
    if (run.beat > 0) {
      final shift = run.readerAt(run.position) != null
          ? vec(run.heading) * .35
          : Offset.zero;
      final pos = c + shift;
      canvas.drawCircle(
        pos,
        .245,
        pen
          ..style = PaintingStyle.fill
          ..color = sheet.paper,
      );
      canvas.drawCircle(pos, .2, pen..color = sheet.beam);
      lettering('${run.digit}', pos, .32, sheet.paper);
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
      old.held != held ||
      old.sheet != sheet;
}
