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
  String launchSocket = 'Y';
  late var run = JunctionMaze(socket: launchSocket);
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
    run = JunctionMaze(socket: launchSocket);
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
  void select(String name) => setState(() {
    if (run.beat == 0) launchSocket = name;
    run.patch(name);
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
              'Bends guide the pulse. At a crossing it stays on its own strand. The arrow on each inline reader marks its input direction. NOT flips the bit. T loads the token on a 1. Patch X, Y or Z to the turntable. A matching 1 clocks the entire plate one quarter-turn and continues unchanged. A 0 or a pulse going the other way passes through. B holds a matching 0 and opens A. While B holds the pulse, move the clock input to another socket. Release continues forward. A takes a 1 carrying the token.',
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
    final status = end != null
        ? context.t(end.message)
        : run.inDock
        ? context.t('B holds 0. Patch the clock, then release forward.')
        : run.beat == 0
        ? context.t('Patch the turntable to a socket that will see a 1.')
        : run.clockInput != null
        ? context.t(
            run.clockInput == 1
                ? '{socket} read 1. Turning to {angle}°.'
                : '{socket} read 0. Holding at {angle}°.',
            {'socket': run.socket, 'angle': (run.turns % 4) * 90},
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
              CustomPaint(painter: _FiberDrawing(run, angle, context.sheet)),
              for (final d in JunctionMaze.devices)
                if (d.socket != null && run.canPatch)
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: grid.center(d.at),
                      width: grid.pitch * 1.4,
                      height: grid.pitch * 1.4,
                    ),
                    child: Semantics(
                      button: true,
                      label: context.t('Socket {cell}', {'cell': d.socket!}),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => select(d.socket!),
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
        child: Row(
          children: [
            Text('CLK 1', style: draftingLettering(14)),
            for (final s in JunctionMaze.sockets)
              Expanded(
                child: Semantics(
                  selected: run.socket == s,
                  child: TextButton(
                    key: ValueKey('patch-$s'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: run.socket == s
                          ? context.sheet.approval.withValues(alpha: .17)
                          : null,
                    ),
                    onPressed: run.canPatch ? () => select(s) : null,
                    child: Text(s),
                  ),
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
              ? (run.checkpoint != null ? 'Retry transfer' : 'Replay')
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
  _FiberDrawing(this.run, this.angle, this.sheet)
    : beat = run.beat,
      socket = run.socket,
      held = run.inDock,
      super(repaint: angle);
  final JunctionMaze run;
  final Animation<double> angle;
  final SheetStyle sheet;
  final int beat;
  final String socket;
  final bool held;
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
    // Brass ferrules identify the eight places where a moving strand mates
    // with the stationary fiber. They rotate with the cassette.
    for (final e in JunctionMaze.plate.entries) {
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
    fibers(JunctionMaze.plate, true);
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

    device(JunctionMaze.source, 0, '1', sheet.paper, sheet.ink);
    for (final d in JunctionMaze.devices) {
      final active = d.socket == run.socket;
      final label = switch (d.part) {
        FiberPart.clock => d.socket!,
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
    final c = point(run.position);
    if (run.beat > 0) {
      final shift = JunctionMaze.receivers.containsKey(run.position)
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
      old.socket != socket ||
      old.held != held ||
      old.sheet != sheet;
}
