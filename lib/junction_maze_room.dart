import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_drawing.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';

class JunctionMazeRoom extends StatefulWidget {
  const JunctionMazeRoom({super.key});

  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

const _arrows = ['→', '↓', '←', '↑'];
const _names = ['East', 'South', 'West', 'North'];
String _label(Cell c) => '${String.fromCharCode(65 + c.x)}${c.y}';

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with WidgetsBindingObserver {
  final setup = [2, 0, 3];
  late var run = JunctionMaze(setup);
  final wins = <MazeEnding>{};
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

  void advance() {
    run.step();
    if (run.ending case final end?) {
      stop();
      if (end.won) wins.add(end);
    }
  }

  void play() => setState(() {
    if (playing) {
      stop();
      return;
    }
    if (run.ending != null) run = JunctionMaze(setup);
    clock = Timer.periodic(
      const Duration(milliseconds: 190),
      (_) => setState(advance),
    );
    advance();
  });

  void aim(int i) => setState(() {
    stop();
    setup[i] = (setup[i] + 1) % 4;
    run = JunctionMaze(setup);
  });

  void guide() {
    if (playing) setState(stop);
    showDialog<void>(
      context: context,
      builder: (_) => DraftingAlertDialog(
        title: context.t('Parts guide'),
        caption: context.t('Rotating junction'),
        content: Text(
          context.t(
            'The arrow shows the next exit. Each arriving bit takes that exit, then turns the arrow clockwise. On a return trip the same junction sends the bit somewhere new. Set the three ringed junctions before launching. NOT flips the digit on every pass. Pick up the token on the outer return. The source and the waste chute end the run.',
          ),
        ),
      ),
    );
  }

  Widget tool(String label, IconData icon, VoidCallback? onPressed) => Expanded(
    child: IconButton(
      padding: EdgeInsets.zero,
      tooltip: context.t(label),
      icon: Icon(icon),
      onPressed: onPressed,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final end = run.ending;
    return PuzzleConsole(
      coordinates: (s) => (
        columns: List.generate(
          JunctionMaze.width,
          (i) => (i + .5) * s.width / JunctionMaze.width,
        ),
        rows: List.generate(
          JunctionMaze.height,
          (i) => (i + .5) * s.height / JunctionMaze.height,
        ),
      ),
      coordinatesFirstRow: 1,
      title: context.t('Switchback'),
      status: Text(
        context.t('Beat {n}', {'n': run.beat}),
        style: draftingLettering(13),
      ),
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
          final w = box.maxWidth / JunctionMaze.width,
              h = box.maxHeight / JunctionMaze.height;
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _MazeDrawing(run, context.sheet)),
              for (final (i, c) in JunctionMaze.controls.indexed)
                Positioned(
                  left: c.x * w,
                  top: (c.y - 1) * h,
                  width: w,
                  height: h,
                  child: Semantics(
                    button: true,
                    label: context.t('Set junction {cell}', {
                      'cell': _label(c),
                    }),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => aim(i),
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
              context.t('Reach either exit'),
              style: draftingLettering(16, weight: FontWeight.w600),
            ),
            Text(
              '${wins.contains(MazeEnding.archived) ? "✓ " : ""}${context.t("A · Archive a 1 with the token")}',
            ),
            Text(
              '${wins.contains(MazeEnding.docked) ? "✓ " : ""}${context.t("B · Dock a 0")}',
            ),
            const SizedBox(height: 4),
            if (end != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  context.t(end.message),
                  style: TextStyle(
                    color: end.won
                        ? context.sheet.approval
                        : context.sheet.stamp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else if (run.beat == 0)
              Text(
                context.t(
                  'Set the ringed arrows, then press Play. Each visit turns a junction clockwise.',
                ),
              )
            else
              Text(
                context.t(
                  run.hasToken
                      ? 'Bit {digit} · carrying token'
                      : 'Bit {digit} · empty carrier',
                  {'digit': run.digit},
                ),
              ),
          ],
        ),
      ),
      tray: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        child: Row(
          children: [
            for (final (i, c) in JunctionMaze.controls.indexed)
              Expanded(
                child: TextButton(
                  key: ValueKey('aim-${_label(c)}'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => aim(i),
                  child: Text(
                    '${_label(c)} ${_arrows[setup[i]]}',
                    semanticsLabel:
                        '${context.t("Set junction {cell}", {"cell": _label(c)})}, ${context.t(_names[setup[i]])}',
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
              ? 'Replay'
              : 'Play',
          playing ? Icons.pause : Icons.play_arrow,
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
          Icons.replay,
          run.beat == 0
              ? null
              : () => setState(() {
                  stop();
                  run = JunctionMaze(setup);
                }),
        ),
      ],
    );
  }
}

class _MazeDrawing extends CustomPainter {
  _MazeDrawing(this.run, this.sheet) : beat = run.beat;
  final JunctionMaze run;
  final int beat;
  final SheetStyle sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = Size(
      size.width / JunctionMaze.width,
      size.height / JunctionMaze.height,
    );
    final u = cell.shortestSide;
    Offset center(Cell c) =>
        Offset((c.x + .5) * cell.width, (c.y - .5) * cell.height);
    final track = Path();
    for (final entry in JunctionMaze.rails.entries) {
      final p = center(entry.key);
      for (final d in entry.value.where((d) => d < 2)) {
        final next = center(entry.key + headings[d]);
        track.moveTo(p.dx, p.dy);
        track.lineTo(next.dx, next.dy);
      }
    }
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawColor(sheet.grid.withValues(alpha: .32), BlendMode.srcOver);
    canvas.drawPath(
      track,
      brush
        ..color = sheet.faint
        ..strokeWidth = u * .61,
    );
    canvas.drawPath(
      track,
      brush
        ..color = sheet.paper
        ..strokeWidth = u * .53,
    );
    final trace = Path()..addPolygon(run.trail.map(center).toList(), false);
    canvas.drawPath(
      trace,
      brush
        ..color = sheet.beam.withValues(alpha: .65)
        ..strokeWidth = u * .09,
    );
    drawSource(canvas, center(JunctionMaze.source), u, (
      at: JunctionMaze.source,
      direction: 0,
      value: 1,
    ), sheet);
    for (final (c, id, digit, win) in [
      (JunctionMaze.archive, 'A', 1, MazeEnding.archived),
      (JunctionMaze.dock, 'B', 0, MazeEnding.docked),
    ]) {
      drawSink(
        canvas,
        center(c),
        u,
        (at: c, label: id, wants: [digit]),
        sheet,
        filled: run.ending == win ? 1 : 0,
      );
    }
    final drain = center(JunctionMaze.drain);
    canvas.drawCircle(drain, u * .28, Paint()..color = sheet.stamp);
    paintLettering(canvas, '×', drain, size: u * .42, color: sheet.paper);
    drawPiece(canvas, center(JunctionMaze.inverter), u, (
      part: Part.invert,
      direction: 0,
    ), sheet);
    if (!run.hasToken) {
      drawDataToken(canvas, center(JunctionMaze.token), u, sheet);
    }
    for (final entry in run.arrows.entries) {
      final p = center(entry.key);
      if (JunctionMaze.controls.contains(entry.key)) {
        canvas.drawCircle(
          p,
          u * .44,
          brush
            ..color = sheet.approval
            ..strokeWidth = u * .045,
        );
      }
      drawPiece(canvas, p, u * .94, (
        part: Part.turn,
        direction: entry.value,
      ), sheet);
    }
    if (beat > 0) {
      var p = center(run.position);
      // Show the bit at the exit just taken, clear of the arrow for the next visit.
      if (run.arrows.containsKey(run.position)) {
        final d = headings[run.direction];
        p += Offset(d.x.toDouble(), d.y.toDouble()) * u * .37;
      } else if (run.ending != null) {
        // Keep the destination and its acceptance slot visible underneath.
        p += Offset(u * .28, u * .29);
      }
      canvas.drawCircle(p, u * .22, Paint()..color = sheet.paper);
      canvas.drawCircle(p, u * .185, Paint()..color = sheet.beam);
      paintLettering(
        canvas,
        '${run.digit}',
        p,
        size: u * .30,
        color: sheet.paper,
      );
    }
  }

  @override
  bool shouldRepaint(_MazeDrawing old) =>
      old.run != run || old.beat != beat || old.sheet != sheet;
}
