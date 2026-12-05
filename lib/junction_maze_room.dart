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
  final setup = [2, 0, 1];
  late var run = JunctionMaze(setup);
  Cell? selected;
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
    if (run.ending != null || run.inDock) stop();
  }

  void play() => setState(() {
    if (playing) {
      stop();
      return;
    }
    if (run.ending != null && run.checkpoint != null) {
      run.retryTransfer();
      selected = null;
      return;
    }
    if (run.ending != null) run = JunctionMaze(setup);
    if (run.inDock) run.release();
    clock = Timer.periodic(
      const Duration(milliseconds: 190),
      (_) => setState(advance),
    );
    advance();
  });

  bool get canAim => run.beat == 0 || run.inDock;

  void choose(Cell source) => setState(() {
    if (run.inDock) {
      selected = selected == source ? null : source;
    } else if (run.beat == 0) {
      final i = JunctionMaze.controls.indexOf(source);
      setup[i] = (setup[i] + 1) % 4;
      run = JunctionMaze(setup);
    }
  });

  void place(Cell from, Cell to) => setState(() {
    run.moveJunction(from, to);
    selected = null;
  });

  void rewind() => setState(() {
    stop();
    selected = null;
    run = JunctionMaze(setup);
  });

  Widget sourceButton(Cell c, Widget child) {
    if (!run.inDock) return child;
    final heading = run.checkpoint!.arrows[c]!;
    return Draggable<Cell>(
      data: c,
      feedback: Material(
        shape: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(_arrows[heading]),
        ),
      ),
      child: child,
    );
  }

  Widget mountTarget(Cell to, Widget child) => DragTarget<Cell>(
    onWillAcceptWithDetails: (d) =>
        run.inDock && JunctionMaze.controls.contains(d.data),
    onAcceptWithDetails: (d) => place(d.data, to),
    builder: (context, candidates, rejected) => ColoredBox(
      color: candidates.isEmpty
          ? Colors.transparent
          : context.sheet.approval.withValues(alpha: .3),
      child: child,
    ),
  );

  String get prompt {
    if (run.inDock) {
      if (selected case final c?) {
        return context.t('Move {cell} to a square socket.', {
          'cell': _label(c),
        });
      }
      if (run.transfer case final move?) {
        return context.t('{from} moved to {to}. Release the bit.', {
          'from': _label(move.from),
          'to': _label(move.to),
        });
      }
      return context.t(
        'Dock holding 0. Move one ringed junction, then release.',
      );
    }
    if (run.beat == 0) {
      return context.t(
        'Set the rings, then play. Each visit turns the arrow clockwise.',
      );
    }
    return context.t(
      run.hasToken
          ? 'Bit {digit} · carrying token'
          : 'Bit {digit} · empty carrier',
      {'digit': run.digit},
    );
  }

  void guide() {
    if (playing) setState(stop);
    showDialog<void>(
      context: context,
      builder: (_) => DraftingAlertDialog(
        title: context.t('Parts guide'),
        caption: context.t('Rotating junction'),
        content: Text(
          context.t(
            'Set the ringed junctions before launch. Each junction sends the bit along its arrow, then turns clockwise. At a fork the bit goes straight if it can, then tries right, then left. A blind alley stops it. NOT flips the digit. Dock B holds a 0 and unlocks A. While docked, tap or drag one ringed junction to a square socket. It keeps its current arrow and leaves a straight crossing behind. Release sends the same bit back along the dock spur. Bring A a 1 with the token. Retry transfer restores the docked board. Rewind starts over.',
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

  Widget objective(String message, bool met) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (met)
        Icon(
          Icons.check,
          size: 17,
          color: context.sheet.approval,
          semanticLabel: context.t('Done'),
        ),
      Expanded(child: Text(context.t(message))),
    ],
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
              CustomPaint(painter: _MazeDrawing(run, context.sheet, selected)),
              for (final c in JunctionMaze.controls)
                if (canAim && run.transfer?.from != c)
                  Positioned(
                    left: c.x * w,
                    top: (c.y - 1) * h,
                    width: w,
                    height: h,
                    child: sourceButton(
                      c,
                      Semantics(
                        button: true,
                        label: context.t('Set junction {cell}', {
                          'cell': _label(c),
                        }),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => choose(c),
                        ),
                      ),
                    ),
                  ),
              if (run.inDock)
                for (final dest in JunctionMaze.mounts)
                  Positioned(
                    left: dest.x * w,
                    top: (dest.y - 1) * h,
                    width: w,
                    height: h,
                    child: mountTarget(
                      dest,
                      Semantics(
                        button: true,
                        label: context.t('Socket {cell}', {
                          'cell': _label(dest),
                        }),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: selected != null
                              ? () => place(selected!, dest)
                              : run.transfer?.to == dest
                              ? () => choose(run.transfer!.from)
                              : null,
                        ),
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
            objective(switch (run.checkpoint?.token) {
              true => 'B received a 0 with the token',
              false => 'B received a 0 without the token',
              null => '1 · Dock a 0 at B',
            }, run.checkpoint != null),
            objective('2 · Archive a 1 with the token at A', end?.won == true),
            const SizedBox(height: 4),
            Semantics(
              liveRegion: run.inDock || end != null,
              child: Text(
                end == null ? prompt : context.t(end.message),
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
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        child: Row(
          children: [
            if (selected != null && run.inDock) ...[
              IconButton(
                onPressed: () => setState(() => selected = null),
                tooltip: context.t('Cancel'),
                icon: const Icon(Icons.close),
              ),
              for (final dest in JunctionMaze.mounts)
                Expanded(
                  child: mountTarget(
                    dest,
                    TextButton(
                      key: ValueKey('mount-${_label(dest)}'),
                      onPressed: () => place(selected!, dest),
                      child: Text(_label(dest)),
                    ),
                  ),
                ),
            ] else
              for (final (i, c) in JunctionMaze.controls.indexed)
                Expanded(
                  child: sourceButton(
                    c,
                    TextButton(
                      key: ValueKey('aim-${_label(c)}'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: canAim ? () => choose(c) : null,
                      child: Builder(
                        builder: (context) {
                          final place = run.transfer?.from == c
                              ? run.transfer!.to
                              : c;
                          final heading = run.arrows[place] ?? setup[i];
                          return Text(
                            '${_label(place)} ${_arrows[heading]}',
                            semanticsLabel:
                                '${_label(place)}, ${context.t(_names[heading])}',
                          );
                        },
                      ),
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
          selected == null ? play : null,
        ),
        tool(
          'Step',
          Icons.skip_next,
          end != null || selected != null
              ? null
              : () => setState(() {
                  stop();
                  if (run.inDock) run.release();
                  advance();
                }),
        ),
        tool('Rewind', Icons.fast_rewind, run.beat == 0 ? null : rewind),
      ],
    );
  }
}

class _MazeDrawing extends CustomPainter {
  _MazeDrawing(this.run, this.sheet, this.selected)
    : beat = run.beat,
      transfer = run.transfer,
      inDock = run.inDock;
  final Cell? selected;
  final ({Cell from, Cell to})? transfer;
  final bool inDock;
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
    // Odd bands are walkable cell interiors. Even bands are the walls between
    // them. Draw the masonry itself so adjoining passages share a single wall.
    final halfWall = u * .075;
    double edge(int band, double pitch) =>
        (band ~/ 2) * pitch + (band.isOdd ? halfWall : -halfWall);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(sheet.paper, BlendMode.srcOver);
    final masonry = Path();
    for (final (y, row) in JunctionMaze.floorPlan.indexed) {
      final top = edge(y, cell.height), bottom = edge(y + 1, cell.height);
      var x = 0;
      while (x < row.length) {
        if (row[x] == '.') {
          x++;
          continue;
        }
        final start = x;
        while (x < row.length && row[x] == '#') {
          x++;
        }
        masonry.addRect(
          Rect.fromLTRB(
            edge(start, cell.width),
            top,
            edge(x, cell.width),
            bottom,
          ),
        );
      }
    }
    final wallPaint = Paint()..isAntiAlias = false;
    canvas.drawPath(
      masonry.shift(Offset(u * .045, u * .055)),
      wallPaint..color = sheet.grid,
    );
    canvas.drawPath(masonry, wallPaint..color = sheet.ink);
    canvas.restore();
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dockBeat = run.checkpoint?.beat;
    void trace(Iterable<Cell> cells, Color color) {
      canvas.drawPath(
        Path()..addPolygon(cells.map(center).toList(), false),
        brush
          ..color = color
          ..strokeWidth = u * .09,
      );
    }

    if (dockBeat == null) {
      trace(run.trail, sheet.beam.withValues(alpha: .72));
    } else {
      trace(run.trail.take(dockBeat + 1), sheet.faint.withValues(alpha: .48));
      trace(run.trail.skip(dockBeat), sheet.beam.withValues(alpha: .86));
    }
    drawSource(
      canvas,
      center(JunctionMaze.source) - Offset(0, u * .025),
      u * .80,
      (at: JunctionMaze.source, direction: 0, value: 1),
      sheet,
    );
    for (final (c, id, digit, filled) in [
      (JunctionMaze.archive, 'A', 1, run.ending?.won == true),
      (JunctionMaze.dock, 'B', 0, run.checkpoint != null),
    ]) {
      drawSink(
        canvas,
        center(c) + Offset(0, u * .055),
        u * .80,
        (at: c, label: id, wants: [digit]),
        sheet,
        filled: filled ? 1 : 0,
      );
    }
    // Archive shutter is across its entrance and retracts when B accepts a 0.
    final gate = center(JunctionMaze.archive) + Offset(0, cell.height * .48);
    for (final sign in [-1.0, 1.0]) {
      canvas.drawLine(
        gate + Offset(sign * (cell.width / 2 - halfWall), 0),
        gate +
            Offset(
              sign *
                  (dockBeat == null
                      ? 0.0
                      : cell.width / 2 - halfWall - u * .08),
              0,
            ),
        brush
          ..color = dockBeat == null ? sheet.stamp : sheet.approval
          ..strokeWidth = u * .085,
      );
    }
    for (final mount in JunctionMaze.mounts) {
      canvas.drawRect(
        Rect.fromCenter(center: center(mount), width: u * .84, height: u * .84),
        brush
          ..color = run.inDock ? sheet.approval : sheet.faint
          ..strokeWidth = u * (selected != null ? .075 : .04),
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
      if (JunctionMaze.controls.contains(entry.key) ||
          transfer?.to == entry.key) {
        canvas.drawCircle(
          p,
          u * .44,
          brush
            ..color = sheet.approval
            ..strokeWidth = u * (selected == entry.key ? .11 : .045),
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
      } else if (run.ending != null || run.inDock) {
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
      old.run != run ||
      old.beat != beat ||
      old.sheet != sheet ||
      old.selected != selected ||
      old.transfer != transfer ||
      old.inDock != inDock;
}
