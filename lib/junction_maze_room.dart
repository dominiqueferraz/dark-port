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
import 'terminal_badge.dart';
import 'watercolour_art.dart';
import 'watercolour_icons.dart';

typedef _PartDrag = ({BuildTool tool, Cell? from});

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
  late final baseLayout = MazeBoardLayout(widget.sheet);
  late var layout = baseLayout;
  Size? fittedSize;
  late BuildTool selected = widget.sheet.initialTool;
  final boardKey = GlobalKey();
  _PartDrag? dragging;
  Cell? inspectedClock;
  int revision = 0;
  late var contacts = rotationContacts(run.build);
  final paintedFibers = <Object, ui.Picture>{};
  late final angles = [
    for (final turns in run.rotations)
      AnimationController.unbounded(vsync: this, value: turns.toDouble()),
  ];
  static const beatDuration = Duration(milliseconds: 115);
  late final travel = AnimationController(vsync: this, duration: beatDuration);
  Map<MazePulse, ui.PathMetric> previousStrands = {};
  Map<MazePulse, ui.PathMetric> currentStrands = {};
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
    previousStrands = {};
    currentStrands = {};
  }

  void erase() => setState(() {
    run = JunctionMaze(sheet: widget.sheet);
    selected = widget.sheet.initialTool;
    inspectedClock = null;
    contacts = rotationContacts(run.build);
    revision++;
    GameAudio.play(context, BoardCue.disconnect);
  });

  void advance() {
    if (angles.any((a) => a.isAnimating)) {
      if (!run.canBuild) return;
      // Play accepts the chosen settings even during the last tap's turn.
      for (final (i, angle) in angles.indexed) {
        angle.value = run.rotations[i].toDouble();
      }
    }
    final launching = run.canBuild || run.justLaunched;
    final source = run.position;
    final launchHeading = run.heading;
    run.step();
    previousStrands = currentStrands;
    currentStrands = {};
    if (context.sheet.usesFiberConsole &&
        !run.justLaunched &&
        run.ending == null) {
      for (final pulse in run.pulses) {
        final entry = (pulse.incoming! + 2) % 4;
        var path = layout.lanePath(
          pulse.position,
          (a: entry, b: pulse.heading),
          run: run,
          rotatingTip: run.sheet.onPlate(pulse.position),
        );
        if (launching) {
          final launch = layout.lanePath(source, (a: -1, b: launchHeading));
          launch.extendWithPath(path, Offset.zero);
          path = launch;
        }
        currentStrands[pulse] = path.computeMetrics().first;
      }
      if (MediaQuery.disableAnimationsOf(context)) {
        travel.value = 1;
      } else {
        travel.forward(from: 0);
      }
    }
    for (final target
        in run.clockReads
            .where((r) => r.input == 1)
            .map((r) => r.target)
            .toSet()) {
      final angle = angles[target];
      final turns = run.rotations[target];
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
              (1, 'Delivery', widget.sheet.objective),
              (2, goal.title, goal.description),
              if (widget.sheet.coverageStar)
                (4, 'Full Coverage', 'Complete the delivery and carry a pulse through every cell.')
              else
                (4, 'Token Run', widget.sheet.tokenGoal),
            ])
              Semantics(
                label: context.t(marks & mask != 0 ? 'Earned' : 'Unearned'),
                child: HelpEntry(
                  title: title,
                  description: context.t(text, {
                    'beats': widget.sheet.parBeats ?? 0,
                  }),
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
    if (run.ending != null) rewind();
    advance();
    if (run.ending == null) {
      clock = Timer.periodic(beatDuration, (_) => setState(advance));
    }
  });
  void fit(Cell cell, BuildTool tool) => setState(() {
    final fitted = run.fittedToolAt(cell);
    if (run.fit(cell, tool)) {
      if (inspectedClock != cell) inspectedClock = null;
      GameAudio.play(context, fitted == tool ? BoardCue.turn : BoardCue.place);
      contacts = rotationContacts(run.build);
      revision++;
    }
  });

  void drop(Cell from, Cell? to) => setState(() {
    final tool = run.fittedToolAt(from);
    if (tool == null || !run.dropFitting(from, to)) return;
    inspectedClock = null;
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

  Widget _draggablePart({
    required BuildTool tool,
    required Widget child,
    Cell? from,
    int quarterTurns = 0,
    int junctionSetting = 0,
    double size = PartsTray.glyphSize,
  }) {
    final part = (tool: tool, from: from);
    return Draggable<_PartDrag>(
      data: part,
      maxSimultaneousDrags: dragging == null ? 1 : 0,
      // Leave vertical swipes available to the scrollable tray.
      affinity: from == null ? Axis.horizontal : null,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: FractionalTranslation(
        translation: const Offset(-.5, -.5),
        child: RotatedBox(
          quarterTurns: quarterTurns,
          child: MazeToolIcon(
            tool,
            junctionSetting: junctionSetting,
            size: size,
            style: context.sheet,
          ),
        ),
      ),
      onDragStarted: () => setState(() => dragging = part),
      onDragEnd: (_) {
        if (dragging == part) setState(() => dragging = null);
      },
      child: child,
    );
  }

  Widget _fitTarget(_FiberGrid grid, Cell cell) {
    final fitted = run.fittedToolAt(cell);
    final tool = fitted == BuildTool.clock || !run.canFit(cell, activeTool)
        ? fitted!
        : activeTool;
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
      hint: tool == BuildTool.clock || fitted == BuildTool.clock
          ? context.t('Turns {mark} clockwise on 1', {
              'mark': run.sheet.targetMark(run.clockTargetAt(cell)),
            })
          : null,
      value: switch ((run.build.readers[cell], pairing)) {
        (final clip?, _) when clip.part == FiberPart.copy => context.t(
          [
            'Copies east',
            'Copies south',
            'Copies west',
            'Copies north',
          ][clip.heading],
        ),
        (final clip?, _) => context.t(clipDirectionNames[clip.heading]),
        (_, final setting?) => context.t(junctionSettingNames[setting]),
        _ => null,
      },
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
          : _draggablePart(
              tool: fitted,
              from: cell,
              quarterTurns:
                  run.build.readers[cell]?.heading ?? lanes?.singleOrNull?.a ?? 0,
              junctionSetting: pairing ?? 0,
              size: math.max(28, grid.pitch),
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

  Widget _rotorLabel(_FiberGrid grid, int index, Rotor rotor) {
    final sheet = run.sheet;
    final target = sheet.plates.length + index;
    final mark = sheet.targetMark(target);
    return Positioned.fromRect(
      rect: Rect.fromCenter(
        center: grid.center(run.worldCell(rotor.center, rotor.plate)),
        width: 3 * grid.pitch,
        height: 3 * grid.pitch,
      ),
      child: IgnorePointer(
        child: Semantics(
          key: ValueKey('rotor-$mark'),
          label: context.t('Insert {mark}', {'mark': mark}),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _trayTile(BuildContext context, BuildTool tool) {
    final sheet = context.sheet;
    final chosen = activeTool == tool;
    final count = run.build.remaining(tool);
    final accent = sheet.usesWatercolourPaper ? sheet.ink : SheetStyle.fittingInk;
    final tile = Semantics(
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
    return _draggablePart(tool: tool, child: tile);
  }

  BuildTool get activeTool => dragging?.tool ?? selected;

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
        ? (widget.sheet.has(FiberPart.archive)
              ? context.t('B0 registered a 0. A1 is unlocked.')
              : dockStatus)
        : run.clockInput != null
        ? context.t(
            run.clockInput == 1
                ? '{mark} · CLK read 1. Turning to {angle}°.'
                : '{mark} · CLK read 0. Holding at {angle}°.',
            {
              'mark': widget.sheet.targetMark(run.clockTarget),
              'angle': (run.rotations[run.clockTarget] % 4) * 90,
            },
          )
        : run.pulses.length > 1
        ? context.t('{n} pulses in flight', {'n': run.pulses.length})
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
      badge: TerminalBadge(part),
      label: part.label,
      role: context.t(role),
      description: part == FiberPart.dock && dockStatus != null
          ? dockStatus
          : context.t(description),
      digits: [digit],
      filled: complete ? 1 : 0,
    );
    final stockTiles = [
      if (run.canBuild)
        for (final tool in widget.sheet.stock.keys)
          if (run.build.remaining(tool) > 0) _trayTile(context, tool),
    ];
    final clocks = [
      for (final reader in [...widget.sheet.fixtures, ...run.build.readers.values])
        if (reader.part == FiberPart.clock) reader,
    ]..sort((a, b) {
      final row = a.at.y.compareTo(b.at.y);
      return row == 0 ? a.at.x.compareTo(b.at.x) : row;
    });
    String clockTargetName(FiberReceiver clock) {
      final target = run.clockTargetAt(clock.at);
      final mark = widget.sheet.targetMark(target);
      if (target >= widget.sheet.plates.length) {
        return context.t('Insert {mark}', {'mark': mark});
      }
      if (widget.sheet.plates.length == 1) return context.t('Plate');
      return context.t(switch (mark) {
        'W' => 'West plate',
        'M' => 'Middle plate',
        _ => 'East plate',
      });
    }

    final console = PuzzleConsole(
      fillPlayingArea: widget.sheet.fillPlayingArea,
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
                  for (final fixture in widget.sheet.fixtures)
                    ?fixture.part.clipTool,
                },
                junctions: widget.sheet.junctions.isNotEmpty,
                rotating: widget.sheet.plates.any((p) => p.rotates),
                outerSockets: widget.sheet.outsideSockets.isNotEmpty,
                crossingMounts: widget.sheet.crossingMounts.isNotEmpty,
                paired: widget.sheet.east != null,
                clipMountRule: widget.sheet.clipMountRule,
                inserts: widget.sheet.rotors.isNotEmpty,
                dispatches: widget.sheet.dispatches.isNotEmpty,
                output: widget.sheet.outputTarget.isNotEmpty,
                archive: widget.sheet.has(FiberPart.archive),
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
      board: LayoutBuilder(
        builder: (context, box) {
          if (widget.sheet.fillPlayingArea && fittedSize != box.biggest) {
            fittedSize = box.biggest;
            layout = baseLayout.fittedTo(box.biggest);
            for (final fiber in paintedFibers.values) {
              fiber.dispose();
            }
            paintedFibers.clear();
            previousStrands.clear();
            currentStrands.clear();
          }
          final grid = _FiberGrid(box.biggest, layout);
          return Stack(
            key: boardKey,
            fit: StackFit.expand,
            children: [
              CustomPaint(
                key: const ValueKey('maze-fibers'),
                painter: _FiberDrawing(
                  run,
                  layout,
                  angles,
                  travel,
                  previousStrands,
                  currentStrands,
                  context.sheet,
                  activeTool,
                  dragging?.from,
                  inspectedClock,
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
                  onRewind: end.won ? null : () => setState(rewind),
                ),
              if (run.canBuild)
                for (var y = 0; y < widget.sheet.height; y++)
                  for (var x = 0; x < widget.sheet.width; x++)
                    if (run.canFit(Cell(x, y), activeTool) ||
                        run.fittedToolAt(Cell(x, y)) != null)
                      _fitTarget(grid, Cell(x, y)),
              if (run.canBuild)
                for (final cell in widget.sheet.junctions.keys)
                  _junctionTarget(grid, cell),
              for (final (i, rotor) in run.sheet.rotors.indexed)
                _rotorLabel(grid, i, rotor),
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
                if (widget.sheet.outputTarget.isNotEmpty)
                  (
                    badge: const TerminalBadge(FiberPart.output),
                    label: FiberPart.output.label,
                    role: context.t('Output'),
                    description: context.t('Bits recorded at OUT'),
                    digits: widget.sheet.outputTarget,
                    filled: run.outputFilled,
                  ),
                if (widget.sheet.has(FiberPart.dock))
                  reading(
                    FiberPart.dock,
                    'Dock',
                    'A 0 at the dock',
                    0,
                    receipt != null,
                  ),
                if (widget.sheet.tokenStations > 1)
                  (
                    badge: const TerminalBadge(FiberPart.token),
                    label: 'T1',
                    role: context.t(
                      widget.sheet.simpleReceiver ? 'Optional tokens' : 'Tokens',
                    ),
                    description: context.t(
                      'Distinct token stations visited with a 1',
                    ),
                    digits: List.filled(widget.sheet.tokenStations, 1),
                    filled: run.collectedTokens.length,
                  )
                else if (widget.sheet.has(FiberPart.token))
                  reading(
                    FiberPart.token,
                    widget.sheet.simpleReceiver ? 'Optional token' : 'Token',
                    'Token pickup with a 1',
                    1,
                    run.collectedTokens.isNotEmpty,
                  ),
                if (widget.sheet.has(FiberPart.archive))
                  reading(
                    FiberPart.archive,
                    receipt != null && end == null
                        ? 'Archive unlocked'
                        : 'Archive + token',
                    'A 1 and the token at A',
                    1,
                    end?.won == true,
                  ),
                for (final (i, dispatch) in widget.sheet.dispatches.indexed)
                  (
                    badge: null,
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
      tray: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stockTiles.isNotEmpty || clocks.isEmpty)
            PartsTray(stock: widget.sheet.stock.values, parts: stockTiles),
          if (clocks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Clock targets'), style: draftingControlLettering),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final clock in clocks)
                        TextButton(
                          onPressed: () => setState(() {
                            inspectedClock = inspectedClock == clock.at ? null : clock.at;
                          }),
                          style: TextButton.styleFrom(
                            foregroundColor: sheet.ink,
                            backgroundColor: inspectedClock == clock.at
                                ? accent.withValues(alpha: .14)
                                : null,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: const Size(0, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Row(
                            spacing: 4,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RotatedBox(
                                quarterTurns: clock.heading,
                                child: const MazeToolIcon(BuildTool.clock, size: 19),
                              ),
                              Text(cellLabel(clock.at), style: draftingControlLettering),
                              Icon(Icons.arrow_right_alt, size: 16, color: sheet.faint),
                              Flexible(
                                child: Text(clockTargetName(clock), style: draftingControlLettering),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
      tools: puzzleTools(
        context,
        onPlay: play,
        playLabel: playing
            ? 'Pause'
            : end != null
            ? 'Replay'
            : 'Play',
        playIcon: playing
            ? const Icon(Icons.pause, size: 20)
            : end != null
            ? const Icon(Icons.replay, size: 20)
            : const SheetIcon(SheetGlyph.play),
        editing: run.canBuild,
        onEraseOrRewind: !run.canBuild
            ? () => setState(rewind)
            : run.build.hasEdits
            ? erase
            : null,
        color: sheet.usesFiberConsole ? SheetStyle.fiberPlate : null,
      ),
    );
    return DragTarget<_PartDrag>(
      onAcceptWithDetails: (details) {
        final to = cellAtDrop(details.offset);
        final (:tool, :from) = details.data;
        if (from != null) {
          drop(from, to);
        } else if (to != null && run.fittedToolAt(to) == null && run.canFit(to, tool)) {
          selected = tool;
          fit(to, tool);
        }
      },
      builder: (_, _, _) =>
          IgnorePointer(ignoring: dragging != null, child: console),
    );
  }
}

const outputRule =
    'Bring the bits to OUT in the order shown, one per beat. Follow the inlet arrows. If the fiber continues beyond OUT, the pulse follows it. A wrong digit or two arrivals on the same beat ends the run.';
const dockRule =
    'B0 records the first 0 that follows its arrow. An inline dock passes the bit on. At a fiber end, B0 takes the 0 and the other bits keep moving.';
const archiveRule =
    'A1 accepts a 1 carrying the token after B0 has registered a 0 on an earlier beat.';
const tokenRule =
    'Each T1 gives one token to the first 1 that follows its arrow. A diamond around a moving digit marks its token. At Copy, the original keeps its tokens and the duplicate starts empty. For Token Run, collect every token and complete the delivery.';
const fitAndTurnRule =
    'Drag a tray part to an empty compatible spot, or select it and tap the spot. Tap the fitted part with the same tool selected, or hold it, to turn it.';
const boardGestureRule =
    'Spread two fingers to zoom in. Pinch them together to see the whole board again. While zoomed in, drag the board background to pan.';
const moveFittingRule =
    'Drag a fitted piece or clip to a compatible spot to move it. Drop it anywhere it cannot fit to return it to the tray. While editing, Erase returns all fitted parts to the tray and restores the printed junction settings.';
const copyClockRule =
    'All pulses use the plate positions at the start of the beat. A 1 that reaches an aligned CLK turns its plate for the next beat.';
const clockTargetRule =
    'Tap the fitted CLK on the board to change its setting. Each target has two input directions. The tray shows the current setting. Tap its tray entry to locate the clock and its target.';

const clipDirectionNames = [
  'Reads east',
  'Reads south',
  'Reads west',
  'Reads north',
];
const junctionSettingNames = [
  'Straight crossing',
  'East to south',
  'East to north',
];
const junctionRule =
    'Tap a four-port junction before Play to pair its fibers. It can carry two straight strands or two elbows. Trace both passages. A side passage can return to the maze or end blind.';

const rotationContactRule =
    'At every quarter-turn, dots meet on both sides of the rim. Trace the passage from the inlet to its exit or to a crossbar marking a blind end. The outlined triangle moves with the plate or disc and shows its current orientation.';

const insertRule =
    'A 1 following the arrow on a matching CLK turns the lettered disc a quarter-turn clockwise. A 0 holds it still. Rewind restores the printed starting position.';
const dispatchRule =
    'Sources launch in number order. Send S1 to R1, S2 to R2, and so on with the required digits. Each source inherits the switch positions left by the previous pulse.';

class MazePartRules extends StatelessWidget {
  const MazePartRules(
    this.tools, {
    super.key,
    this.junctions = true,
    this.outerSockets = false,
    this.crossingMounts = false,
    this.paired = false,
    this.clipMountRule,
    this.inserts = false,
    this.rotating = false,
    this.dispatches = false,
    this.output = false,
    this.archive = false,
  });
  final bool archive;
  final bool junctions, outerSockets, crossingMounts, paired, inserts, rotating, dispatches, output;
  final String? clipMountRule;
  final Iterable<BuildTool> tools;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (archive) ...const [
        HelpEntry(
          title: 'B0 · Dock',
          description: dockRule,
          leading: TerminalBadge(FiberPart.dock),
        ),
        HelpEntry(
          title: 'A1 · Archive',
          description: archiveRule,
          leading: TerminalBadge(FiberPart.archive),
        ),
      ],
      if (output)
        const HelpEntry(
          title: 'Output',
          description: outputRule,
          leading: TerminalBadge(FiberPart.output),
        ),
      if (archive || tools.contains(BuildTool.copy))
        const HelpEntry(
          title: 'T1 · Token',
          description: tokenRule,
          leading: TerminalBadge(FiberPart.token),
        ),
      if (outerSockets)
        const HelpEntry(
          title: 'Outer sockets',
          description: 'Fit a fiber piece in an outlined socket. Pieces outside the plate stay in place when it turns.',
        ),
      if (crossingMounts)
        const HelpEntry(
          title: 'Crossing mounts',
          description: 'An outlined crossing carries both fibers straight through. Fit a Crossing and tap it to pair the four leads differently. Removing it restores the straight paths.',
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
        HelpEntry(
          title: 'Numbered deliveries',
          description: !tools.contains(BuildTool.toggle) && !tools.contains(BuildTool.clock)
              ? 'Connect each source to its matching receiver. Trace the pairs in any order. The connections stay fixed throughout the run.'
              : dispatchRule,
        ),
      if (clipMountRule != null)
        HelpEntry(title: 'Clock targets', description: clipMountRule!)
      else if (tools.contains(BuildTool.copy) &&
          tools.contains(BuildTool.clock))
        const HelpEntry(title: 'Clock targets', description: copyClockRule)
      else if (paired && tools.contains(BuildTool.clock))
        const HelpEntry(title: 'Clock targets', description: clockTargetRule),
      const HelpEntry(title: 'Fit and turn', description: fitAndTurnRule),
      const HelpEntry(
        title: 'Move or remove a part',
        description: moveFittingRule,
      ),
      const HelpEntry(title: 'Zoom and pan', description: boardGestureRule),
      const HelpEntry(
        title: 'Part directions',
        description: 'CLK accepts entry only from behind its arrow. NOT flips a bit travelling with its arrow. A straight, elbow or crossing carries the pulse either way along each connected passage.',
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
    if (tool.part != null) {
      _paintClip(canvas, tool, sheet, 0);
    } else {
      // A loose fiber shows the ports it connects on the first tap. Center
      // the visible quarter-turn within the tray slot.
      canvas.scale(tool == BuildTool.junction ? 1.0 : .86);
      if (tool == BuildTool.elbow) canvas.translate(-.25, -.25);
      Offset tip(int side) => _point(headings[side]) * .5;
      _paintRoutingPiece(
        canvas,
        Offset.zero,
        tool == BuildTool.junction
            ? junctionPassages[junctionSetting]
            : [tool.laneAt(0)],
        sheet,
        (lane) => fiberPassage(Offset.zero, tip(lane.a), tip(lane.b)),
        (lane, path) => WatercolourArt.copy.paintFiber(canvas, path),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ToolDrawing old) =>
      old.tool != tool ||
      old.sheet != sheet ||
      old.junctionSetting != junctionSetting;
}

// Clip artwork is drawn facing east. Both the mark and its arrow rotate
// together with the heading used by the simulation.
void _paintClip(
  Canvas canvas,
  BuildTool tool,
  SheetStyle sheet,
  int heading, {
  bool nextRight = false,
}) {
  canvas.save();
  canvas.rotate(heading * math.pi / 2);
  if (tool.routing) {
    final ink = sheet.usesWatercolourPaper ? sheet.ink : Colors.white;
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-.43, -.41, .86, .82),
      const Radius.circular(.10),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = sheet.usesWatercolourPaper
            ? SheetStyle.mazeIvory
            : SheetStyle.fittingInk,
    );
    final pen = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = .045;
    canvas.drawRRect(body, pen);
    canvas.drawLine(const Offset(-.48, 0), const Offset(.42, 0), pen);
    if (tool == BuildTool.turn) {
      canvas.drawLine(const Offset(0, -.4), const Offset(0, .4), pen);
    } else {
      canvas.drawLine(Offset.zero, const Offset(0, .42), pen);
      if (tool == BuildTool.sorter) {
        paintLettering(
          canvas,
          '0',
          const Offset(.22, -.18),
          size: .27,
          color: ink,
        );
        paintLettering(
          canvas,
          '1',
          const Offset(-.18, .23),
          size: .27,
          color: ink,
        );
      }
      _paintDirectionArrow(
        canvas,
        const Offset(0, .5),
        1,
        tool == BuildTool.toggle && !nextRight
            ? ink.withValues(alpha: .40)
            : ink,
      );
    }
    _paintDirectionArrow(
      canvas,
      const Offset(.5, 0),
      0,
      tool == BuildTool.toggle && nextRight ? ink.withValues(alpha: .40) : ink,
    );
    canvas.restore();
    return;
  }
  final clock = tool == BuildTool.clock;
  final slot = Rect.fromCenter(center: Offset.zero, width: .82, height: .74);
  final painted = sheet.usesWatercolourPaper;
  if (tool == BuildTool.copy) {
    final face = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: .68, height: .65),
      const Radius.circular(.09),
    );
    canvas.drawRRect(
      face,
      Paint()..color = painted ? SheetStyle.mazeIvory : SheetStyle.fittingInk,
    );
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .045
        ..color = sheet.ink,
    );
  } else {
    (clock ? WatercolourArt.turn : WatercolourArt.invert).paintSymbolFace(
      canvas,
      slot,
      painted: painted,
      fill: painted ? SheetStyle.mazeIvory : SheetStyle.fittingInk,
    );
  }

  final mark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = .065
    ..color = painted ? sheet.ink : Colors.white;
  if (tool == BuildTool.copy) {
    canvas.drawLine(const Offset(0, -.21), const Offset(0, .21), mark);
    canvas.drawLine(Offset.zero, const Offset(.21, 0), mark);
  } else if (clock) {
    // In canvas coordinates a positive sweep turns clockwise.
    canvas.drawArc(
      const Rect.fromLTWH(-.22, -.18, .36, .36),
      math.pi * .48,
      math.pi * 1.52,
      false,
      mark,
    );
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(.03, -.025),
        Offset(.25, -.025),
        Offset(.14, .145),
      ], true),
      Paint()..color = mark.color,
    );
  } else {
    canvas.drawPath(
      Path()
        ..moveTo(-.19, -.13)
        ..lineTo(.045, 0)
        ..lineTo(-.19, .13)
        ..close(),
      mark,
    );
    canvas.drawCircle(const Offset(.12, 0), .07, mark);
  }
  _paintDirectionArrow(canvas, const Offset(.50, 0), 0, sheet.ink);
  canvas.restore();
}

void _paintDirectionArrow(Canvas canvas, Offset tip, int heading, Color color) {
  final forward = _point(headings[heading]);
  final side = Offset(-forward.dy, forward.dx) * .115;
  final base = tip - forward * .18;
  final arrow = Path()..addPolygon([tip, base + side, base - side], true);
  canvas.drawPath(
    arrow,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = .035
      ..color = SheetStyle.mazeIvory,
  );
  canvas.drawPath(arrow, Paint()..color = color);
}

void _paintRoutingPiece(
  Canvas canvas,
  Offset center,
  List<FiberLane> lanes,
  SheetStyle sheet,
  Path Function(FiberLane) pathFor,
  void Function(FiberLane, Path) paintPigment,
) {
  final painted = sheet.usesWatercolourPaper;
  final junction = lanes.length == 2;
  final pen = Paint();
  if (junction) {
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: .94, height: .94),
      const Radius.circular(.23),
    );
    canvas.drawRRect(
      body,
      pen..color = painted ? const Color(0xffffe9b4) : const Color(0xffffdcc7),
    );
    canvas.drawRRect(
      body,
      pen
        ..style = PaintingStyle.stroke
        ..strokeWidth = .065
        ..color = painted ? const Color(0xff99582f) : SheetStyle.fittingRed,
    );
  }
  for (final (i, lane) in lanes.indexed) {
    final path = pathFor(lane);
    if (i == 1 && lane.b == (lane.a + 2) % 4) {
      canvas.drawPath(
        path,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .26
          ..color = SheetStyle.mazeIvory,
      );
    }
    if (painted) {
      paintPigment(lane, path);
    } else {
      _drawFiber(
        canvas,
        path,
        jacket: SheetStyle.fittingRed,
        core: SheetStyle.fiberCore,
        fitted: true,
      );
    }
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
    required this.onRewind,
  });
  final _FiberGrid grid;
  final JunctionMaze run;
  final MazeEnding ending;
  final String label;
  final VoidCallback? onRewind;

  @override
  Widget build(BuildContext context) {
    final cell = grid.center(run.position);
    final gap = run.openJoint;
    final center = gap == null
        ? cell + Offset(.40, run.position.y == 0 ? .42 : -.42) * grid.pitch
        : grid.project(grid.layout.joint(run.position, gap, run: run));
    final size = (grid.pitch * .54).clamp(12.0, 24.0);
    final icon = switch (ending) {
      MazeEnding.outputFull ||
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
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: SheetStyle.mazeIvory, width: 1.2),
      ),
      child: Icon(icon, size: size * .72, color: Colors.white),
    );
    final bounds = Rect.fromLTWH(
      (center.dx - size / 2).clamp(0.0, math.max(0.0, grid.size.width - size)),
      (center.dy - size / 2).clamp(0.0, math.max(0.0, grid.size.height - size)),
      size,
      size,
    );
    return Positioned.fromRect(
      rect: onRewind == null
          ? bounds
          : bounds.inflate((kMinInteractiveDimension - size) / 2),
      child: Semantics(
        key: const ValueKey('maze-board-result'),
        liveRegion: true,
        label: label,
        hint: onRewind == null ? null : context.t('Rewind'),
        child: onRewind == null
            ? badge
            : IconButton(
                onPressed: onRewind,
                padding: EdgeInsets.zero,
                icon: badge,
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
    this.previousStrands,
    this.currentStrands,
    this.sheet,
    this.selected,
    this.dragging,
    this.inspectedClock,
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
  final Map<MazePulse, ui.PathMetric> previousStrands, currentStrands;
  final SheetStyle sheet;
  final int beat;
  final List<RotationContacts> contacts;
  final Map<Object, ui.Picture> paintedFibers;
  final BuildTool selected;
  final Cell? dragging, inspectedClock;
  final int revision;
  final Cell? openJoint;
  @override
  void paint(Canvas canvas, Size size) {
    final board = run.sheet;
    final targetIndex = inspectedClock == null ? null : run.clockTargetAt(inspectedClock!);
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
      MazeBoardLayout drawing, {
      Path Function(Cell, FiberLane)? passagePath,
    }) {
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

      final crossings = map.entries.where(
        (e) =>
            e.value.length == 2 &&
            e.value.every((lane) => lane.b == (lane.a + 2) % 4),
      );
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
      // A transverse cap marks the closed end at the simulation's stopping cell.
      final cap = Paint()
        ..color = painted
            ? SheetStyle.watercolourFiberInk
            : SheetStyle.fiberJacket
        ..strokeWidth = painted ? .12 : .20
        ..strokeCap = StrokeCap.square;
      final capFace = Paint()
        ..color = SheetStyle.mazeIvory
        ..strokeWidth = .065;
      for (final e in map.entries) {
        final lane = e.value.singleOrNull;
        if (lane == null || lane.b >= 0) continue;
        final cell = onPlate ? drawing.plate.origin + e.key : e.key;
        if (cell == board.source ||
            board.outsideSockets.contains(cell) ||
            board.fixedReaders.containsKey(cell) ||
            board.dispatches.any((d) => d.source == cell)) {
          continue;
        }
        final center = centerOf(e.key);
        final side = vec((lane.a + 1) % 4) * .18;
        canvas.drawLine(center - side, center + side, cap);
        if (!painted) {
          canvas.drawLine(center - side, center + side, capFace);
        }
      }
      for (final e in crossings) {
        final center = centerOf(e.key);
        canvas.save();
        canvas.clipRect(Rect.fromCenter(center: center, width: .7, height: .7));
        final pathFor =
            passagePath ?? (onPlate ? drawing.plateLanePath : layout.lanePath);
        final bridge = pathFor(e.key, e.value.last);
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
        drawStrands((map, e.key, e.value.last), bridge);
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
          ..color = drawing.plate.rotates ? fittingInk : sheet.fineRule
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

    void orientationMark(Offset corner) {
      final side = painted ? .21 : .39;
      final mark = Path()
        ..moveTo(corner.dx, corner.dy)
        ..relativeLineTo(side, 0)
        ..relativeLineTo(-side, side)
        ..close();
      canvas.drawPath(
        mark,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = painted ? .035 : .09
          ..color = SheetStyle.mazeIvory,
      );
      canvas.drawPath(mark, Paint()..color = painted ? SheetStyle.mazeInk : fittingInk);
    }

    void targetBadge(int target, Offset center, {double counterTurn = 0}) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-counterTurn);
      final badge = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: .57, height: .56),
        const Radius.circular(.10),
      );
      canvas.drawRRect(badge, Paint()..color = SheetStyle.mazeIvory);
      canvas.drawRRect(
        badge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .04
          ..color = ink,
      );
      lettering(board.targetMark(target), Offset.zero, .48, ink);
      canvas.restore();
    }

    void drawRoutingPiece(
      Cell cell,
      int owner,
      MazeBoardLayout drawing,
      List<FiberLane> lanes,
    ) {
      final local = owner < 0 ? cell : cell - board.plates[owner].origin;
      final center = owner < 0 ? layout.point(cell) : drawing.localPoint(local);
      Path pathFor(FiberLane lane) => owner < 0
          ? layout.lanePath(cell, lane)
          : drawing.plateLanePath(local, lane);
      if (lanes.length == 1) shadow(pathFor(lanes.single));
      _paintRoutingPiece(canvas, center, lanes, sheet, pathFor, (lane, path) {
        paintedStrand(
          (cell, lane, WatercolourArt.copy),
          path,
          WatercolourArt.copy,
        );
      });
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
    void drawFitted(int index, MazeBoardLayout drawing) {
      for (final e in run.build.tiles.entries) {
        if (e.key.plate != index) continue;
        final cell = index < 0
            ? e.key.local
            : board.plates[index].origin + e.key.local;
        if (cell == dragging && !run.build.readers.containsKey(cell)) continue;
        drawRoutingPiece(cell, index, drawing, e.value);
      }
    }

    void drawContact(FiberTip tip, Offset joint) {
      if (tip.cell == dragging && !run.build.readers.containsKey(tip.cell)) {
        return;
      }
      canvas.drawCircle(
        joint,
        MazeBoardLayout.contactRadius,
        pen
          ..style = PaintingStyle.fill
          ..color = painted
              ? SheetStyle.watercolourFiberInk
              : SheetStyle.fiberJacket,
      );
    }

    final outerStrands = strandPath(board.outerField, (cell, lane) {
      if (!board.outsideSockets.contains(cell)) {
        return layout.lanePath(cell, lane);
      }
      final rim = layout.joint(cell, cell + headings[lane.a]);
      final edge =
          layout.point(cell) + vec(lane.a) * (MazeBoardLayout.socketWidth / 2);
      return Path()
        ..moveTo(rim.dx, rim.dy)
        ..lineTo(edge.dx, edge.dy);
    });
    fibers(board.outerField, outerStrands, false, layout);
    for (final mount in board.mountFibers.entries) {
      if (run.fittedToolAt(mount.key) == null || dragging == mount.key) {
        fibers(mount.value, strandPath(mount.value, layout.lanePath), false, layout);
        drawSocket(layout.point(mount.key));
      }
    }
    for (final cell in board.outsideSockets) {
      drawSocket(layout.point(cell));
    }
    drawFitted(-1, layout);
    for (final cell in board.junctions.keys.where((p) => !board.onPlate(p))) {
      drawRoutingPiece(
        cell,
        -1,
        layout,
        junctionPassages[run.junctionSetting(cell)],
      );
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
      // Print the bearing on the surface, beneath all fittings and fibers.
      if (plate.rotates) {
        final inset = painted ? .08 : .12;
        orientationMark(drawing.rim.outerRect.topLeft + Offset(inset, inset));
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
                  ..color = sheet.fineRule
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
        Path insertPassage(Cell cell, FiberLane lane) {
          final center = drawing.localPoint(cell);
          final a = center + vec(lane.a) * .5, b = center + vec(lane.b) * .5;
          return Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
        }

        orientationMark(painted ? const Offset(-.52, -1.35) : const Offset(-.62, -1.25));
        final strands = rotor.pattern.fibers;
        fibers(
          strands,
          strandPath(strands, insertPassage),
          true,
          drawing,
          passagePath: insertPassage,
        );
        for (final tip in contacts[target].moving) {
          drawContact(tip, insertJoint(tip));
        }
        if (targetIndex == target) {
          targetBadge(
            target,
            const Offset(.5, -.5),
            counterTurn: (angles[index].value + angles[target].value) * math.pi / 2,
          );
        }
        canvas.restore();
      }
      for (final cell in board.junctions.keys.where(plate.contains)) {
        drawRoutingPiece(
          cell,
          index,
          drawing,
          junctionPassages[run.junctionSetting(cell)],
        );
      }
      drawFitted(index, drawing);
      for (final tip in contacts[index].moving) {
        drawContact(tip, plateJoint(tip) - drawing.plateOrigin);
      }
      if (plate.rotates && targetIndex == index) {
        targetBadge(
          index,
          drawing.rim.outerRect.topLeft - const Offset(.14, .14),
          counterTurn: angles[index].value * math.pi / 2,
        );
      }
      canvas.restore();
    }
    void device(
      Cell cell,
      int direction,
      Color fill,
      Color ink, {
      FiberPart? part,
      String? numberedLabel,
    }) {
      final c = layout.point(cell);
      final terminal =
          part == FiberPart.receiver || part == FiberPart.zeroReceiver;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(MazeBoardLayout.deviceScale);
      final Size face;
      if (numberedLabel != null) {
        face = const Size(1.48, 1.02);
        final body = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: face.width,
            height: face.height,
          ),
          Radius.circular(terminal ? .15 : .52),
        );
        canvas.drawRRect(body, Paint()..color = fill);
        canvas.drawRRect(
          body,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = .075,
        );
        lettering(numberedLabel, Offset.zero, .78, ink);
      } else {
        // Lay out the terminal lettering in logical pixels.
        canvas.save();
        canvas.scale(1 / u);
        face =
            paintTerminalBadge(
              canvas,
              part,
              sheet,
              u,
              fill: fill,
              ink: ink,
            ).size /
            u;
        canvas.restore();
      }
      final inlets = run.readerAt(cell)?.inlets ?? const <int>[];
      for (final d in inlets.isEmpty ? [direction] : inlets) {
        final halfExtent = (d.isEven ? face.width : face.height) / 2;
        // A receiver's arrow enters its face. Through stations and sources
        // show their working direction at the outgoing edge.
        final tip =
            vec(d) *
            (terminal || inlets.isNotEmpty ? -halfExtent : halfExtent + .17);
        _paintDirectionArrow(canvas, tip, d, sheet.ink);
      }
      canvas.restore();
    }

    if (run.canBuild && selected.part != null) {
      for (final p in {
        ...board.outside.keys,
        ...board.routingSites,
        ...?board.inverterSites,
        ...?board.clockSites?.keys,
      }) {
        if (run.canFit(p, selected)) {
          if (selected == BuildTool.clock && run.readerAt(p) != null) continue;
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
    final heads = {
      if (!painted)
        for (final e in currentStrands.entries)
          e.key: _drawTravelLight(canvas, e.value, previousStrands[e.key]),
    };
    if (board.dispatches.isEmpty) {
      device(board.source, board.sourceHeading, SheetStyle.mazeIvory, ink);
    } else {
      for (final (i, dispatch) in board.dispatches.indexed) {
        device(
          dispatch.source,
          dispatch.heading,
          SheetStyle.mazeIvory,
          ink,
          numberedLabel: 'S${i + 1}',
        );
      }
    }
    for (final cell in board.routingSites) {
      if (run.readerAt(cell) == null || cell == dragging) {
        drawSocket(layout.point(cell));
      }
    }
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      if (d.at == dragging && run.build.readers.containsKey(d.at)) continue;
      if (d.part.clipTool case final tool?) {
        final center = layout.point(d.at);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.scale(MazeBoardLayout.deviceScale);
        _paintClip(
          canvas,
          tool,
          sheet,
          d.heading,
          nextRight: run.turnedToggles.contains(d.at),
        );
        canvas.restore();
        if (tool == BuildTool.clock && inspectedClock == d.at) {
          final offset = d.heading.isOdd
              ? Offset(d.at.x == board.width - 1 ? -.70 : .70, 0)
              : Offset(0, d.at.y == 0 ? .70 : -.70);
          targetBadge(run.clockTargetAt(d.at), center + offset);
        }
        continue;
      }
      final lit = switch (d.part) {
        FiberPart.receiver ||
        FiberPart.zeroReceiver => run.litSinks.contains(d.at),
        FiberPart.output => run.lastWriteBeat == run.beat,
        FiberPart.archive => run.ending?.won == true,
        _ => false,
      };
      final receiver = board.dispatches.indexWhere((s) => s.sink == d.at);
      device(
        d.at,
        d.heading,
        lit ? targetInk : SheetStyle.mazeIvory,
        lit ? SheetStyle.mazeIvory : ink,
        part: d.part,
        numberedLabel: receiver < 0 ? null : 'R${receiver + 1}',
      );
    }
    if (run.beat > 0 && run.ending?.won != true) {
      for (final pulse in run.visiblePulses) {
        final c = layout.point(pulse.position);
        final head = heads[pulse];
        final shift = run.readerAt(pulse.position) != null
            ? vec(pulse.heading) * .35
            : Offset.zero;
        final pos = head == null
            ? c + shift
            : head +
                  Offset(
                    0,
                    (pulse.position.y == 0 ? 1 : -1) *
                        (run.readerAt(pulse.position) == null ? .31 : .56),
                  );
        final pulseInk = painted ? field.beam : SheetStyle.fittingInk;
        if (pulse.tokens > 0) {
          WatercolourArt.token.paintSymbolFace(
            canvas,
            Rect.fromCenter(center: pos, width: .62, height: .62),
            painted: false,
            fill: pulseInk,
            outline: SheetStyle.mazeIvory,
            strokeWidth: .045,
          );
        } else {
          canvas.drawCircle(
            pos,
            .245,
            pen
              ..style = PaintingStyle.fill
              ..color = SheetStyle.mazeIvory,
          );
          canvas.drawCircle(pos, .2, pen..color = pulseInk);
        }
        lettering(
          '${pulse.digit}',
          pos,
          .32,
          painted ? SheetStyle.mazeIvory : Colors.white,
        );
      }
    }
    canvas.restore();
  }

  Offset _drawTravelLight(
    Canvas canvas,
    ui.PathMetric strand,
    ui.PathMetric? previous,
  ) {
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
      old.layout != layout ||
      old.run != run ||
      old.beat != beat ||
      old.openJoint != openJoint ||
      old.selected != selected ||
      old.dragging != dragging ||
      old.inspectedClock != inspectedClock ||
      old.revision != revision ||
      old.sheet != sheet;
}
