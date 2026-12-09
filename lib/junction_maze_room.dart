import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import 'board_artwork.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'localization.dart';
import 'game_audio.dart';
import 'maze_grid.dart' show Cell, headings, cellLabel;
import 'maze_board_layout.dart';
import 'parts_tray.dart';
import 'output_readout.dart';
import 'solution_stars.dart';
import 'puzzle_console.dart';
import 'puzzle_lesson.dart';
import 'sheet_style.dart';
import 'terminal_badge.dart';
import 'watercolour_art.dart';
import 'watercolour_icons.dart';

part 'puzzle_help_widgets.dart';

typedef _PartDrag = ({BuildTool tool, Cell? from});

class JunctionMazeRoom extends StatefulWidget {
  static Duration beatDurationFor(MazeSheet sheet) {
    const slowest = 180;
    const fastest = 115;
    const shortRoute = 25;
    final beats =
        sheet.parBeats ??
        sheet.routeGoal.beatLimit ??
        sheet.referenceBeats ??
        shortRoute;
    final speedup = (beats - shortRoute).clamp(0, slowest - fastest);
    return Duration(milliseconds: slowest - speedup);
  }

  const JunctionMazeRoom({
    super.key,
    required this.sheet,
    this.onGroup,
    this.onNext,
    this.onSettings,
    this.onCompleted,
    this.introductions = const [],
    this.onAcknowledge,
    this.marks = 0,
  });
  final VoidCallback? onGroup, onNext, onSettings;
  final ValueChanged<int>? onCompleted;
  final List<PuzzleLesson> introductions;
  final ValueChanged<Iterable<PuzzleLesson>>? onAcknowledge;
  final int marks;
  final MazeSheet sheet;
  @override
  State<JunctionMazeRoom> createState() => _JunctionMazeRoomState();
}

class _JunctionMazeRoomState extends State<JunctionMazeRoom>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late var run = JunctionMaze(sheet: widget.sheet);
  final undoBuilds = <MazeBuild>[];
  final redoBuilds = <MazeBuild>[];
  late final baseLayout = MazeBoardLayout(widget.sheet);
  late var layout = baseLayout;
  Size? fittedSize;
  Object? artworkFitKey;
  Future<Offset>? artworkFit;
  Offset artworkOffset = Offset.zero;
  final lessonArtworkOffset = ValueNotifier(Offset.zero);
  late BuildTool selected = widget.sheet.initialTool;
  final boardKey = GlobalKey();
  final trayKeys = <BuildTool, GlobalKey>{};
  _PartDrag? dragging;
  final dragPosition = ValueNotifier(Offset.zero);
  Cell? inspectedRadio;
  int revision = 0;
  late var contacts = rotationContacts(run.build);
  final paintedFibers = <Object, ui.Picture>{};
  late var angles = platePositions();
  late var previousAngles = angles;
  late final normalBeatDuration = JunctionMazeRoom.beatDurationFor(widget.sheet);
  int playbackSpeed = 1;
  Duration get beatDuration => normalBeatDuration ~/ playbackSpeed;
  late final travel = AnimationController(
    vsync: this,
    duration: beatDuration,
    animationBehavior: AnimationBehavior.preserve,
  );
  late final fittingPulses = _FittingPulses(this);
  final pendingRadioPulses = <Cell>{};

  void pulseReachedReceivers() {
    if (pendingRadioPulses.isEmpty) return;
    final reached = pendingRadioPulses
        .where((cell) => layout.radioArrivedAt(run, cell, travel.value))
        .toList();
    fittingPulses.trigger(reached);
    pendingRadioPulses.removeAll(reached);
  }

  Map<MazePulse, ui.PathMetric> previousStrands = {};
  Map<MazePulse, ui.PathMetric> currentStrands = {};
  Timer? clock;
  bool get playing => clock != null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    travel.addListener(pulseReachedReceivers);
    final pages = PuzzleLesson.introPages(widget.introductions);
    if (pages.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        revealLesson(pages.first.first);
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          useSafeArea: false,
          barrierColor: Colors.black26,
          builder: (_) => ListenableBuilder(
            listenable: lessonArtworkOffset,
            builder: (_, _) => _LessonBubble(
              pages: pages,
              target: lessonTarget,
              onPresent: revealLesson,
              onAcknowledge: widget.onAcknowledge,
            ),
          ),
        );
      });
    }
  }

  void revealLesson(PuzzleLesson lesson) {
    final tile = trayKeys[lesson.tool]?.currentContext;
    if (tile != null) Scrollable.ensureVisible(tile, alignment: .5);
  }

  Offset lessonTarget(PuzzleLesson lesson) {
    final sheet = widget.sheet;
    final tool = lesson.tool;
    if (tool != null && sheet.stock.containsKey(tool)) {
      final tile =
          trayKeys[tool]?.currentContext?.findRenderObject() as RenderBox?;
      if (tile != null && tile.hasSize) {
        return tile.localToGlobal(tile.size.center(Offset.zero));
      }
    }
    final box = boardKey.currentContext!.findRenderObject()! as RenderBox;
    final grid = _FiberGrid(box.size, layout, artworkOffset);
    if (lesson == PuzzleLesson.fixedFrame || lesson == PuzzleLesson.rotating) {
      final moving = lesson == PuzzleLesson.rotating;
      final plate = sheet.plates.firstWhere((p) => p.rotates == moving && p.railOffset == null);
      final drawing = layout.forPlate(plate);
      final rim = drawing.rim.outerRect;
      final point = moving ? rim.topLeft + const Offset(.20, .20) : rim.topCenter;
      return box.localToGlobal(grid.project(drawing.plateOrigin + point));
    }
    final cell = switch (lesson) {
      PuzzleLesson.sliding => sheet.plates.firstWhere((p) => p.railOffset != null).origin,
      PuzzleLesson.introduction =>
        sheet.outsideSockets.firstOrNull ?? sheet.source,
      PuzzleLesson.interference =>
        sheet.radioMounts.entries.firstWhere((e) => !e.value.transmits).key,
      PuzzleLesson.transceiver => sheet.radioMounts.keys.first,
      PuzzleLesson.omniAntenna || PuzzleLesson.directionalAntenna =>
        sheet.radioMounts.entries
            .firstWhere(
              (entry) =>
                  entry.value.antenna ==
                  (lesson == PuzzleLesson.omniAntenna
                      ? RadioAntenna.omni
                      : RadioAntenna.directional),
            )
            .key,
      PuzzleLesson.fixedJunction => sheet.junctions.keys.first,
      PuzzleLesson.insert =>
        sheet.plates[sheet.rotors.first.plate].origin +
            sheet.rotors.first.center,
      _ =>
        sheet.fixtures
                .where(
                  (f) =>
                      f.part == lesson.terminal ||
                      (tool != null && f.part.clipTool == tool),
                )
                .firstOrNull
                ?.at ??
            sheet.source,
    };
    return box.localToGlobal(grid.center(cell));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop();
    travel.dispose();
    fittingPulses.clock.dispose();
    dragPosition.dispose();
    lessonArtworkOffset.dispose();
    clearPaintedFibers();
    super.dispose();
  }

  void clearPaintedFibers() {
    for (final fiber in paintedFibers.values) {
      fiber.dispose();
    }
    paintedFibers.clear();
  }

  void stop() {
    if (playing && run.ending == null) travel.stop();
    clock?.cancel();
    clock = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && playing) setState(stop);
  }

  void rewind() => restoreBuild(run.build);

  void restoreBuild(MazeBuild build) {
    stop();
    clearPaintedFibers();
    run = JunctionMaze.fromBuild(build);
    inspectedRadio = null;
    contacts = rotationContacts(run.build);
    revision++;
    angles = previousAngles = platePositions();
    travel.removeListener(radioAlarmAtCapture);
    pendingRadioPulses.clear();
    fittingPulses.clear();
    travel.reset();
    previousStrands = {};
    currentStrands = {};
  }

  void rememberEdit(MazeBuild previous) {
    undoBuilds.add(previous);
    redoBuilds.clear();
  }

  void restoreEdit(List<MazeBuild> from, List<MazeBuild> to) => setState(() {
    to.add(run.build);
    restoreBuild(from.removeLast());
  });

  void erase() => setState(() {
    if (run.build.hasEdits) rememberEdit(run.build);
    restoreBuild(MazeBuild(widget.sheet));
    selected = widget.sheet.initialTool;
    GameAudio.play(context, BoardCue.disconnect);
  });

  List<int> platePositions() => [
    for (final (index, turns) in run.rotations.indexed)
      run.shiftedPlates.contains(index) ? 1 : turns,
  ];

  void advance() {
    final launching = run.canBuild || run.justLaunched;
    final source = run.position;
    final launchHeading = run.heading;
    // A fast beat can finish between two painted radio frames.
    fittingPulses.trigger(pendingRadioPulses);
    pendingRadioPulses.clear();
    run.step();
    if (!MediaQuery.disableAnimationsOf(context)) {
      pendingRadioPulses.addAll(run.radioHops.map((hop) => hop.to));
      pendingRadioPulses.removeAll(run.radioCollisions);
    }
    fittingPulses.trigger(
      run.activatedFittings.where((cell) => !pendingRadioPulses.contains(cell)),
    );
    previousAngles = angles;
    angles = platePositions();
    previousStrands = currentStrands;
    currentStrands = {};
    if (context.sheet.usesFiberConsole &&
        !run.justLaunched &&
        run.ending == null) {
      for (final pulse in run.pulses) {
        // RX launches a new pulse at its mount without an incoming fiber.
        if (pulse.incoming == null) continue;
        final entry = (pulse.incoming! + 2) % 4;
        var path = layout.lanePath(
          pulse.position,
          (a: entry, b: pulse.heading),
          run: run,
          rotatingTip: run.sheet.onPlate(pulse.position),
        );
        final previous = pulse.position + headings[entry];
        if (launching || widget.sheet.radioMounts[previous]?.transmits == false) {
          final launch = layout.lanePath(
            launching ? source : previous,
            (a: -1, b: launching ? launchHeading : pulse.incoming!),
          );
          launch.extendWithPath(path, Offset.zero);
          path = launch;
        }
        currentStrands[pulse] = path.computeMetrics().first;
      }
    }
    // Fiber, radio and moving plates all use this beat's progress.
    travel.forward(from: 0);
    if (run.ending != null) {
      stop();
      if (run.ending!.won) widget.onCompleted?.call(run.solutionStars);
      if (run.ending == MazeEnding.radioCollision &&
          !MediaQuery.disableAnimationsOf(context) &&
          !layout.radioArrivedAt(run, run.position, travel.value)) {
        travel.addListener(radioAlarmAtCapture);
      } else {
        GameAudio.play(
          context,
          run.ending!.won ? BoardCue.solved : BoardCue.alarm,
        );
      }
    }
  }

  void radioAlarmAtCapture() {
    if (!layout.radioArrivedAt(run, run.position, travel.value)) return;
    travel.removeListener(radioAlarmAtCapture);
    GameAudio.play(context, BoardCue.alarm);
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
              if (widget.sheet.bonusGoal case final bonus?)
                (4, bonus.title, bonus.description)
              else if (widget.sheet.coverageStar)
                (4, 'Full Coverage', 'Visit every cell in one delivery. Copies can cover separate passages. A radio hop counts only its two stations.')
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
    resumePlayback();
  });

  void changePlaybackSpeed(int speed) => setState(() {
    final wasPlaying = playing;
    if (wasPlaying) stop();
    playbackSpeed = playbackSpeed == speed ? 1 : speed;
    travel.duration = beatDuration;
    if (wasPlaying) resumePlayback();
  });

  void resumePlayback() {
    if (!run.canBuild && travel.value < 1) {
      final remaining = beatDuration * (1 - travel.value);
      travel.forward();
      clock = Timer(remaining, () => setState(startClock));
    } else {
      startClock();
    }
  }

  void startClock() {
    advance();
    if (run.ending == null) {
      clock = Timer.periodic(beatDuration, (_) => setState(advance));
    }
  }
  void fit(
    Cell cell,
    BuildTool tool, {
    ClockEdit clockEdit = ClockEdit.reverseArrow,
  }) => setState(() {
    final fitted = run.fittedToolAt(cell);
    final previous = run.build.copy();
    if (run.fit(cell, tool, clockEdit: clockEdit)) {
      if (!tool.radio || previous.radioFittings[cell] != run.build.radioFittings[cell]) {
        rememberEdit(previous);
      }
      if (tool.radio) {
        inspectedRadio =
            fitted == tool &&
                tool != BuildTool.directionalAntenna &&
                inspectedRadio == cell
            ? null
            : cell;
      }
      GameAudio.play(context, fitted == tool ? BoardCue.turn : BoardCue.place);
      contacts = rotationContacts(run.build);
      revision++;
    }
  });

  void drop(Cell from, Cell? to) => setState(() {
    final tool = run.fittedToolAt(from);
    final previous = run.build.copy();
    if (tool == null || !run.dropFitting(from, to)) return;
    rememberEdit(previous);
    final moved = to != null && run.fittedToolAt(to) == tool;
    GameAudio.play(context, moved ? BoardCue.place : BoardCue.disconnect);
    if (tool.radio) inspectedRadio = moved ? to : null;
    if (!moved && run.build.remaining(selected) == 0) selected = tool;
    contacts = rotationContacts(run.build);
    revision++;
  });

  Cell? cellAtDrop(Offset global, BuildTool tool) {
    final board = boardKey.currentContext!;
    if (!BoardViewport.containsPointer(board, global)) return null;
    final box = board.findRenderObject()! as RenderBox;
    final point = box.globalToLocal(global);
    final grid = _FiberGrid(box.size, layout, artworkOffset);
    if (tool.radio) {
      return widget.sheet.radioMounts.keys
          .where((cell) => grid.bounds(cell).contains(point))
          .firstOrNull;
    }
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
  }) {
    final part = (tool: tool, from: from);
    return Draggable<_PartDrag>(
      data: part,
      maxSimultaneousDrags: run.canBuild && dragging == null ? 1 : 0,
      // Leave vertical swipes available to the scrollable tray.
      affinity: from == null ? Axis.horizontal : null,
      dragAnchorStrategy: (_, _, position) {
        dragPosition.value = position;
        return Offset.zero;
      },
      feedback: _partDragFeedback(
        tool,
        quarterTurns,
        junctionSetting,
        clockMark: tool == BuildTool.clock && from != null
            ? run.clockMarkAt(from)
            : null,
      ),
      onDragStarted: () => setState(() => dragging = part),
      onDragUpdate: (details) => dragPosition.value = details.globalPosition,
      onDragEnd: (_) {
        if (dragging == part) setState(() => dragging = null);
      },
      child: child,
    );
  }

  Widget _partDragFeedback(
    BuildTool tool,
    int heading,
    int junctionSetting, {
    String? clockMark,
  }) {
    final sheet = context.sheet;
    return Builder(
      builder: (context) {
        final box = boardKey.currentContext!.findRenderObject()! as RenderBox;
        final pitch = _FiberGrid(box.size, layout, artworkOffset).pitch;
        final localSize = tool.part == null
            ? pitch
            : pitch * MazeBoardLayout.deviceScale(pitch);
        final boardSize =
            (box.localToGlobal(Offset(localSize, 0)) -
                    box.localToGlobal(Offset.zero))
                .distance;
        final overlay =
            Overlay.of(context).context.findRenderObject()! as RenderBox;
        final safeBounds = MediaQuery.paddingOf(context).deflateRect(
          overlay.localToGlobal(Offset.zero) & overlay.size,
        );
        final bounds = safeBounds.deflate(8);
        const fingerGap = 32.0;
        const borderSpace = 6.0;
        // Leave room for the fiber stroke beyond the grid cell and for the
        // backing. At high zoom, fit the badge on either side of the finger.
        const paddingFactor = .11;
        final maxBadgeSize = math.min(
          bounds.width,
          bounds.height / 2 - fingerGap,
        );
        final size = math.min(
          math.max(18.0, boardSize),
          math.max(
            0.0,
            (maxBadgeSize - 2 * borderSpace) / (1 + 2 * paddingFactor),
          ),
        );
        final padding = borderSpace + size * paddingFactor;
        final badgeSize = size + 2 * padding;
        return ValueListenableBuilder(
          valueListenable: dragPosition,
          builder: (context, position, child) {
            final left = (position.dx - badgeSize / 2).clamp(
              bounds.left,
              bounds.right - badgeSize,
            );
            final above = position.dy - fingerGap - badgeSize;
            final top = above >= bounds.top ? above : position.dy + fingerGap;
            // Move only the image. Draggable continues to report the
            // unshifted pointer position to the drop target.
            return Transform.translate(
              offset: Offset(left, top) - position,
              child: child,
            );
          },
          child: DecoratedBox(
            key: const ValueKey('part-drag-preview'),
            decoration: BoxDecoration(
              color: sheet.paper,
              border: Border.all(color: sheet.controlInk),
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: CustomPaint(
                size: Size.square(size),
                painter: _ToolDrawing(
                  tool,
                  sheet,
                  heading,
                  junctionSetting,
                  false,
                  boardSized: true,
                  clockMark: clockMark,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _fitTarget(_FiberGrid grid, Cell cell) {
    final fitted = run.fittedToolAt(cell);
    final changesClockTarget =
        fitted == BuildTool.clock && run.sheet.clockTargetsAt(cell).length > 1;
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
          ? context.t('A 1 turns {mark} clockwise with the arrow and counterclockwise against it', {
              'mark': run.sheet.targetMark(run.clockTargetAt(cell)),
            })
          : tool == BuildTool.tripSwitch && run.sheet.hasSeveralRails
          ? context.t('Moves plate {mark}', {
              'mark': run.sheet.targetMark(run.switchTargetAt(cell)),
            })
          : null,
      value: tool.radio
          ? _radioDescription(cell)
          : switch ((run.build.readers[cell], pairing)) {
              (final clip?, _) when clip.part == FiberPart.tripSwitch => context.t('Either direction'),
              (final clip?, _) when clip.part == FiberPart.copy => context.t(
                [
                  'Copies east',
                  'Copies south',
                  'Copies west',
                  'Copies north',
                ][clip.heading],
              ),
              (final clip?, _) when clip.part == FiberPart.clock => context.t(
                clockDirectionNames[clip.heading],
              ),
              (final clip?, _) => context.t(clipDirectionNames[clip.heading]),
              (_, final setting?) => context.t(junctionSettingNames[setting]),
              _ => null,
            },
      customSemanticsActions: fitted == null
          ? null
          : {
              if (changesClockTarget)
                CustomSemanticsAction(label: context.t('Reverse arrow')): () =>
                    fit(cell, BuildTool.clock),
              CustomSemanticsAction(label: context.t('Return to tray')): () =>
                  drop(cell, null),
            },
      child: GestureDetector(
        key: ValueKey('fit-${cell.x}-${cell.y}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => fit(cell, tool, clockEdit: ClockEdit.cycleSettings),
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
                  run.build.radioFittings[cell] ??
                  run.build.readers[cell]?.heading ??
                  lanes?.singleOrNull?.a ??
                  0,
              junctionSetting: pairing ?? 0,
              child: target,
            ),
    );
  }

  String _radioDescription(Cell cell) {
    final mount = run.sheet.radioMounts[cell]!;
    final antenna = run.antennaAt(cell);
    if (antenna == null) return mount.mark;
    final reach = context.t('{n} cells', {'n': antenna.range});
    final matching = context.t('{n} matching stations', {
      'n': run.radioPeers(cell).length,
    });
    final aim = antenna == RadioAntenna.directional
        ? ' · ${context.t(clipDirectionNames[run.aimAt(cell)])}'
        : '';
    return '${mount.mark} · $reach$aim · $matching';
  }

  Widget _radioTarget(_FiberGrid grid, Cell cell) => Positioned.fromRect(
    rect: grid.bounds(cell),
    child: Semantics(
      button: true,
      label: _radioDescription(cell),
      hint: context.t('Show antenna coverage'),
      selected: inspectedRadio == cell,
      child: GestureDetector(
        key: ValueKey('radio-${cell.x}-${cell.y}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(
          () => inspectedRadio = inspectedRadio == cell ? null : cell,
        ),
      ),
    ),
  );

  Widget _junctionTarget(_FiberGrid grid, Cell cell) => Positioned.fromRect(
    rect: grid.bounds(cell),
    child: Semantics(
      button: true,
      label: context.t('Set junction at {cell}', {'cell': cellLabel(cell)}),
      value: context.t(junctionSettingNames[run.junctionSetting(cell)]),
      child: GestureDetector(
        key: ValueKey('junction-${cell.x}-${cell.y}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          final previous = run.build.copy();
          if (!run.turnJunction(cell)) return;
          rememberEdit(previous);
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
    final enabled = run.canBuild;
    final chosen = enabled && activeTool == tool;
    final count = run.build.remaining(tool);
    final accent = sheet.usesWatercolourPaper ? sheet.ink : SheetStyle.fittingInk;
    final tile = Semantics(
      selected: chosen,
      child: TextButton(
        key: ValueKey('tool-${tool.name}'),
        onPressed: enabled ? () => setState(() => selected = tool) : null,
        onLongPress: enabled
            ? () {
                showDialog<void>(
                  context: context,
                  builder: (context) => DraftingAlertDialog(
                    title: context.t(tool.label),
                    content: LessonEntry(
                      PuzzleLesson.forTool(tool),
                      showTitle: false,
                    ),
                  ),
                );
              }
            : null,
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
          enabled: enabled,
          symbol: Center(
            child: MazeToolIcon(
              tool,
              key: trayKeys.putIfAbsent(tool, GlobalKey.new),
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

  String radioStatus(double progress) {
    final collided = run.radioCollisions.where(
      (cell) => layout.radioArrivedAt(run, cell, progress),
    );
    final decoded = run.radioHops.where(
      (hop) =>
          !run.radioCollisions.contains(hop.to) &&
          layout.radioArrivedAt(run, hop.to, progress),
    );
    if (collided.isNotEmpty) {
      return context.t('Interference at {cells} · {count} RX decoded', {
        'cells': collided.map(cellLabel).join(', '),
        'count': decoded.length,
      });
    }
    if (run.radioMisses.isNotEmpty) {
      return context.t(MazeEnding.radioUnheard.message);
    }
    if (decoded.length > 1) {
      return context.t('Decoded at {count} receivers', {
        'count': decoded.length,
      });
    }
    if (decoded.isNotEmpty) {
      return context.t('Radio received {digit}', {
        'digit': decoded.first.digit,
      });
    }
    return context.t('Radio bit in flight');
  }

  @override
  Widget build(BuildContext context) {
    final end = run.ending;
    final gap = run.openJoint;
    final receipt = run.dockReceipt;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
        : run.radioInFlight || run.arrivingRadio.isNotEmpty
        ? context.t('Radio bit in flight')
        : receipt != null && receipt.beat == run.beat
        ? (widget.sheet.has(FiberPart.archive)
              ? context.t('B0 registered a 0. A1 is unlocked.')
              : dockStatus)
        : run.trippedPlates.isNotEmpty
        ? context.t('Switch tripped. Plate changing stops.')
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
    final stockTiles = [
      for (final tool in widget.sheet.stock.keys)
        if (run.build.remaining(tool) > 0) _trayTile(context, tool),
    ];
    final console = PuzzleConsole(
      titleAccent: SheetStyle.fiberPlate,
      boardColor: SheetStyle.mazeIvory,
      title: context.t(widget.sheet.title),
      titleMark: end != null && end.won
          ? Semantics(
              key: const ValueKey('maze-delivery-result'),
              liveRegion: true,
              label: resultLabel,
              excludeSemantics: true,
              child: const SheetCompletionTick(),
            )
          : widget.marks & 1 != 0
          ? const SheetCompletionTick()
          : null,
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
        onGroup: widget.onGroup,
        onNext: widget.onNext,
        onParts: () {
          if (playing) setState(stop);
          showDialog<void>(
            context: context,
            builder: (_) => DraftingAlertDialog(
              title: context.t('Parts guide'),
              content: MazePartRules(widget.sheet),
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
            clearPaintedFibers();
            previousStrands.clear();
            currentStrands.clear();
          }
          final size = box.biggest;
          _FiberDrawing painter({required bool measuring}) => _FiberDrawing(
            run,
            layout,
            previousAngles,
            angles,
            travel,
            measuring || reduceMotion,
            measuring ? null : fittingPulses,
            previousStrands,
            currentStrands,
            context.sheet,
            activeTool,
            dragging?.from,
            measuring ? null : inspectedRadio,
            revision,
            contacts,
            paintedFibers,
            measuring ? Offset.zero : artworkOffset,
          );
          final canFitArtwork =
              dragging == null && (run.canBuild || end != null);
          // Measure only settled boards. Keep the same projection through a run.
          final fitKey = (size, context.sheet, run, revision, activeTool, end);
          if (canFitArtwork && artworkFitKey != fitKey) {
            artworkFitKey = fitKey;
            artworkFit = measureBoardArtwork(painter(measuring: true), size)
                .then((bounds) =>
                    bounds == null ? Offset.zero : size.center(Offset.zero) - bounds.center);
          }
          Widget fittedBoard(_FiberGrid grid) => Stack(
            key: boardKey,
            fit: StackFit.expand,
            children: [
              CustomPaint(
                key: const ValueKey('maze-fibers'),
                painter: painter(measuring: false),
              ),
              if (end != null && !end.won)
                AnimatedBuilder(
                  animation: travel,
                  child: _MazeFailureMark(
                    grid: grid,
                    run: run,
                    ending: end,
                    label: resultLabel!,
                    onRewind: () => setState(rewind),
                  ),
                  builder: (_, mark) =>
                      end == MazeEnding.radioCollision &&
                          !layout.radioArrivedAt(
                            run,
                            run.position,
                            reduceMotion ? 1 : travel.value,
                          )
                      ? const SizedBox.shrink()
                      : mark!,
                ),
              if (run.canBuild)
                for (final cell in widget.sheet.cells)
                  if (run.canFit(cell, activeTool) ||
                      run.fittedToolAt(cell) != null)
                    _fitTarget(grid, cell),
              if (run.canBuild)
                for (final cell in widget.sheet.radioMounts.keys)
                  if (!run.canFit(cell, activeTool) &&
                      run.fittedToolAt(cell) == null)
                    _radioTarget(grid, cell),
              if (run.canBuild)
                for (final cell in widget.sheet.junctions.keys)
                  _junctionTarget(grid, cell),
              for (final (i, dispatch) in widget.sheet.dispatches.indexed)
                for (final (cell, label) in [
                  (
                    dispatch.source,
                    context.t('S{n} sends {bit}', {
                      'n': i + 1,
                      'bit': dispatch.digit,
                    }),
                  ),
                  (
                    dispatch.sink,
                    context.t('R{n} requires {bit}', {
                      'n': i + 1,
                      'bit': widget.sheet.fixedReaders[dispatch.sink]!.part ==
                              FiberPart.zeroReceiver
                          ? 0
                          : 1,
                    }),
                  ),
                ])
                  Positioned.fromRect(
                    rect: grid.bounds(cell),
                    child: IgnorePointer(
                      child: Semantics(
                        label: label,
                        value: run.litSinks.contains(cell)
                            ? context.t(MazeEnding.lit.message)
                            : null,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
              for (final terminal in widget.sheet.fixtures)
                if (terminal.part.clipTool == null &&
                    !widget.sheet.dispatches.any((d) => d.sink == terminal.at))
                  Positioned.fromRect(
                    rect: grid.bounds(terminal.at),
                    child: IgnorePointer(
                      child: Semantics(
                        label: terminal.part.label,
                        value: switch (terminal.part) {
                          FiberPart.dock => dockStatus,
                          FiberPart.archive when receipt != null =>
                            context.t('Archive unlocked'),
                          FiberPart.token
                              when run.collectedTokens.contains(terminal.at) =>
                            context.t('Token collected'),
                          FiberPart.receiver || FiberPart.zeroReceiver
                              when run.litSinks.contains(terminal.at) =>
                            context.t(MazeEnding.lit.message),
                          _ => null,
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
              for (final device in [...widget.sheet.fixtures, ...run.build.readers.values])
                if ((!run.canBuild || widget.sheet.fixedReaders.containsKey(device.at)) &&
                    (device.part.clipTool?.memoryClip == true || device.part.clipTool?.gate == true))
                  Positioned.fromRect(
                    rect: grid.bounds(run.fittingPosition(device.at)),
                    child: IgnorePointer(
                      child: Semantics(
                        label:
                            '${context.t(device.part.label)} · ${cellLabel(run.fittingPosition(device.at))}',
                        value: device.part.clipTool!.memoryClip
                            ? context.t('Register M holds {bit}', {'bit': run.registerBit})
                            : context.t('Rear and side inputs: {pair}', {'pair': run.gateReading(device.at)}),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
              for (final (i, rotor) in run.sheet.rotors.indexed)
                _rotorLabel(grid, i, rotor),
            ],
          );
          return FutureBuilder<Offset>(
            key: const ValueKey('board-artwork-fit'),
            future: artworkFit,
            builder: (context, snapshot) {
              if (canFitArtwork &&
                  BoardViewport.isAtFit(context) &&
                  snapshot.hasData &&
                  snapshot.connectionState == ConnectionState.done &&
                  artworkOffset != snapshot.requireData) {
                artworkOffset = snapshot.requireData;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) lessonArtworkOffset.value = artworkOffset;
                });
              }
              final grid = _FiberGrid(size, layout, artworkOffset);
              return fittedBoard(grid);
            },
          );
        },
      ),
      outputReadout: widget.sheet.outputTarget.isEmpty
          ? null
          : OutputReadout(
              key: const ValueKey('puzzle-output-readout'),
              target: widget.sheet.outputTarget,
              filled: run.outputFilled,
            ),
      playbackMessage: status == null
          ? null
          : run.arrivingRadio.isEmpty
          ? Text(status)
          : AnimatedBuilder(
              animation: travel,
              builder: (_, _) => Text(
                radioStatus(reduceMotion ? 1 : travel.value),
              ),
            ),
      tray: PartsTray(stock: widget.sheet.stock.values, parts: stockTiles),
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
        playbackSpeed: playbackSpeed,
        onPlaybackSpeed: changePlaybackSpeed,
        onRewind: run.canBuild ? null : () => setState(rewind),
        onUndo: run.canBuild && undoBuilds.isNotEmpty
            ? () => restoreEdit(undoBuilds, redoBuilds)
            : null,
        onRedo: run.canBuild && redoBuilds.isNotEmpty
            ? () => restoreEdit(redoBuilds, undoBuilds)
            : null,
        onErase: run.build.hasEdits || !run.canBuild ? erase : null,
        color: sheet.usesFiberConsole ? SheetStyle.fiberPlate : null,
      ),
    );
    return DragTarget<_PartDrag>(
      onAcceptWithDetails: (details) {
        final (:tool, :from) = details.data;
        final to = cellAtDrop(details.offset, tool);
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

const editHistoryRule =
    'Undo reverses the last build edit. Redo restores it. Erase returns all parts to the tray and resets junctions, even during playback. Undo can restore an erased build.';
const fitAndTurnRule =
    'Select a tray part to see where it fits. Inline clips fit on any free straight fiber. Drag the part there or tap the spot. The preview floats beside your finger. Release when your finger is over the spot. To turn a fitted part, tap it with the same tool selected or hold it. On Play, socket outlines disappear and fitted fibers take the color of the line.';
const boardGestureRule =
    'Spread two fingers to zoom in. Pinch them together to fit and center the board. Drag the background to pan while zoomed in.';
const moveFittingRule =
    'Drag a fitted piece or clip to a compatible spot to move it. Drop it anywhere it cannot fit to return it to the tray.';
const fittingSignalRule =
    'A brief outline pulses around a fitting when it acts. Watch for it when a bit changes, a gate takes an input or a station accepts a delivery.';
const playbackSpeedRule =
    'Choose Fast (2×) or Faster (4×) beside Play. You can change speed during a run. Tap the selected speed again to return to normal.';
const trayRule =
    'Each symbol shows the remaining count. While editing, hold it to see the part name and rule. Used-up parts disappear. Unused parts stay visible and dimmed during playback. Tap Rewind to use them again.';
const copyClockRule =
    'All pulses use the plate positions at the start of the beat. CLK applies turns for the next beat. Opposite turns on the same target cancel.';
const clockTargetRule =
    'Tap a fitted CLK once to reverse its arrow. Tap again to advance to the next available target with the original arrow direction. Match the letter on CLK to its plate or disc.';

const clockDirectionNames = [
  'Clockwise for eastbound 1',
  'Clockwise for southbound 1',
  'Clockwise for westbound 1',
  'Clockwise for northbound 1',
];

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
class MazePartRules extends StatelessWidget {
  const MazePartRules(this.sheet, {super.key});
  final MazeSheet sheet;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final lesson in PuzzleLesson.forSheet(sheet))
        if (lesson != PuzzleLesson.introduction) LessonEntry(lesson),
      if (sheet.clipMountRule case final rule?)
        HelpEntry(
          title: 'Clock targets',
          description: rule,
          leading: const MazeToolIcon(BuildTool.clock),
        )
      else if (sheet.stock.containsKey(BuildTool.clock) &&
          sheet.stock.containsKey(BuildTool.copy))
        const HelpEntry(
          title: 'Clock targets',
          description: copyClockRule,
          leading: MazeToolIcon(BuildTool.clock),
        )
      else if (sheet.clockTargets.length > 1 && sheet.stock.containsKey(BuildTool.clock))
        const HelpEntry(
          title: 'Clock targets',
          description: clockTargetRule,
          leading: MazeToolIcon(BuildTool.clock),
        ),
      const HelpEntry(title: 'Fit and turn', description: fitAndTurnRule),
      const HelpEntry(
        title: 'Move or remove a part',
        description: moveFittingRule,
      ),
      const HelpEntry(title: 'Tray', description: trayRule),
      const HelpEntry(title: 'Fitting signals', description: fittingSignalRule),
      const HelpEntry(title: 'Playback speed', description: playbackSpeedRule),
      const HelpEntry(title: 'Undo, Redo and Erase', description: editHistoryRule),
      const HelpEntry(title: 'Zoom and pan', description: boardGestureRule),
    ],
  );
}

class MazeToolIcon extends StatelessWidget {
  const MazeToolIcon(
    this.tool, {
    super.key,
    this.size = 20,
    this.style,
    this.heading = 0,
    this.junctionSetting = 0,
    this.nextRight = false,
    this.clockMark,
  });
  final bool nextRight;
  final SheetStyle? style;
  final BuildTool tool;
  final double size;
  final int heading, junctionSetting;
  final String? clockMark;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ToolDrawing(
          tool,
          style ?? context.sheet,
          heading,
          junctionSetting,
          nextRight,
          clockMark: clockMark,
        ),
      ),
    ),
  );
}

class _ToolDrawing extends CustomPainter {
  const _ToolDrawing(
    this.tool,
    this.sheet,
    this.heading,
    this.junctionSetting,
    this.nextRight, {
    this.boardSized = false,
    this.clockMark,
  });
  final bool nextRight, boardSized;
  final int heading, junctionSetting;
  final BuildTool tool;
  final SheetStyle sheet;
  final String? clockMark;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final u = size.shortestSide;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(u);
    if (tool.radio) {
      if (!boardSized) canvas.scale(.88);
      _paintRadioIcon(canvas, tool, sheet, heading);
    } else if (tool.part != null) {
      _paintClip(
        canvas,
        tool,
        sheet,
        heading,
        nextRight: nextRight,
        clockMark: clockMark,
      );
    } else {
      // A loose fiber shows the ports it connects on the first tap. Center
      // the visible quarter-turn within the icon.
      canvas.rotate(heading * math.pi / 2);
      if (!boardSized && tool != BuildTool.junction) canvas.scale(.86);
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
      old.heading != heading ||
      old.junctionSetting != junctionSetting ||
      old.nextRight != nextRight ||
      old.boardSized != boardSized ||
      old.clockMark != clockMark;
}

void _paintRadioIcon(
  Canvas canvas,
  BuildTool tool,
  SheetStyle sheet,
  int heading, {
  Color? color,
}) {
  final ink = color ??
      (sheet.usesWatercolourPaper ? sheet.ink : SheetStyle.fittingInk);
  final pen = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = .065
    ..strokeCap = StrokeCap.round;
  if (tool == BuildTool.transceiver) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-.35, -.25, .70, .50),
        const Radius.circular(.08),
      ),
      pen,
    );
    canvas.drawLine(const Offset(-.48, 0), const Offset(-.35, 0), pen);
    canvas.drawArc(
      const Rect.fromLTWH(-.21, -.21, .42, .42),
      -.8,
      1.6,
      false,
      pen,
    );
    canvas.drawCircle(const Offset(-.07, 0), .041, Paint()..color = ink);
  } else if (tool == BuildTool.omniAntenna) {
    canvas.drawCircle(Offset.zero, .29, pen);
    canvas.drawCircle(Offset.zero, .12, pen);
  } else {
    canvas.save();
    canvas.rotate(heading * math.pi / 2);
    canvas.drawArc(
      const Rect.fromLTWH(-.37, -.37, .74, .74),
      -math.pi / 4,
      math.pi / 2,
      true,
      pen,
    );
    canvas.restore();
  }
}

// Clip artwork is drawn facing east. Both the mark and its arrow rotate
// together with the heading used by the simulation.
void _paintClip(
  Canvas canvas,
  BuildTool tool,
  SheetStyle sheet,
  int heading, {
  bool nextRight = false,
  String? stateLabel,
  String? clockMark,
  double carrierTurns = 0,
}) {
  canvas.save();
  canvas.rotate(heading * math.pi / 2);
  final body = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-.43, -.41, .86, .82),
    const Radius.circular(.10),
  );
  if (tool == BuildTool.tripSwitch) {
    final ink = sheet.ink;
    final pen = Paint()..color = SheetStyle.mazeIvory;
    canvas.drawRRect(body, pen);
    canvas.drawRRect(body, pen..color = ink..style = PaintingStyle.stroke..strokeWidth = .045);
    canvas.rotate(-heading * math.pi / 2);
    if (stateLabel != null) {
      canvas.save();
      canvas.scale(.01);
      paintLettering(canvas, stateLabel, const Offset(21, 0),
          size: 37, color: ink, maxWidth: 38);
      canvas.restore();
      canvas.translate(-.16, 0);
      canvas.scale(.64);
    }
    canvas.drawLine(const Offset(-.28, .13), const Offset(.22, -.17), pen..strokeWidth = .08);
    canvas.drawCircle(const Offset(-.28, .13), .07, pen..style = PaintingStyle.fill);
    canvas.drawCircle(const Offset(.25, .13), .065, pen);
    canvas.restore();
    return;
  }
  if (tool.memoryClip || tool.gate) {
    final ink = sheet.ink;
    canvas.drawRRect(body, Paint()..color = SheetStyle.mazeIvory);
    canvas.drawRRect(body, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = .045);
    _paintDirectionArrow(canvas, const Offset(.52, 0), 0, ink);
    canvas.rotate(-heading * math.pi / 2);
    canvas.scale(.01);
    final name = tool.memoryClip ? (tool == BuildTool.write ? 'W' : 'R') : tool.label;
    paintLettering(canvas, name, Offset(0, stateLabel == null ? 0 : -13),
        size: 39, color: ink, maxWidth: 74);
    if (stateLabel != null) {
      paintLettering(canvas, stateLabel, const Offset(0, 21),
          size: 30, color: ink, maxWidth: 74);
    }
    canvas.restore();
    return;
  }
  if (tool == BuildTool.copy) {
    final ink = sheet.usesWatercolourPaper ? sheet.ink : SheetStyle.fittingInk;
    final pen = Paint()..color = SheetStyle.mazeIvory;
    canvas.drawRRect(body, pen);
    canvas.drawRRect(
      body,
      pen
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = .045,
    );
    pen.strokeWidth = .08;
    canvas.drawLine(const Offset(0, -.41), const Offset(0, .41), pen);
    canvas.drawLine(Offset.zero, const Offset(.26, 0), pen);
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(.5, 0), Offset(.21, -.17), Offset(.21, .17),
      ], true),
      pen..style = PaintingStyle.fill,
    );
    canvas.restore();
    return;
  }
  if (tool.routing) {
    final ink = sheet.usesWatercolourPaper ? sheet.ink : Colors.white;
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
        // Keep the digits upright while their exits rotate with the fitting.
        final digit = Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = .06
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;
        canvas.save();
        canvas.translate(.20, -.19);
        canvas.rotate(-heading * math.pi / 2);
        canvas.drawOval(const Rect.fromLTRB(-.089, -.13, .089, .13), digit);
        canvas.restore();
        canvas.save();
        canvas.translate(-.20, .20);
        canvas.rotate(-heading * math.pi / 2);
        canvas.drawPath(
          Path()
            ..moveTo(-.075, -.055)
            ..lineTo(.015, -.13)
            ..lineTo(.015, .13),
          digit,
        );
        canvas.restore();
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
  final markedClock = clock && clockMark != null;
  final slot = Rect.fromCenter(
    center: Offset.zero,
    width: markedClock ? .88 : .82,
    height: markedClock ? .88 : .74,
  );
  final painted = sheet.usesWatercolourPaper;
  // A marked face reads left to right at every fiber heading.
  final faceAngle = (heading + carrierTurns) * math.pi / 2;
  if (markedClock) canvas.rotate(-faceAngle);
  (clock ? WatercolourArt.turn : WatercolourArt.invert).paintSymbolFace(
    canvas,
    slot,
    painted: painted,
    fill: painted ? SheetStyle.mazeIvory : SheetStyle.fittingInk,
  );

  final mark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = .065
    ..color = painted ? sheet.ink : Colors.white;
  if (clock) {
    canvas.save();
    if (markedClock) {
      canvas.translate(-.18, 0);
      canvas.scale(.72);
    }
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
    canvas.restore();
    if (markedClock) {
      canvas.save();
      canvas.translate(.18, 0);
      canvas.scale(.01);
      paintLettering(
        canvas,
        clockMark,
        Offset.zero,
        size: 36,
        maxWidth: 25,
        color: mark.color,
      );
      canvas.restore();
    }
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
  if (markedClock) {
    // Leave room between the rim and the direction arrow within the fitting envelope.
    canvas.rotate(faceAngle);
    canvas.translate(.625, 0);
    canvas.scale(.72);
    _paintDirectionArrow(canvas, Offset.zero, 0, sheet.ink);
  } else {
    _paintDirectionArrow(canvas, const Offset(.50, 0), 0, sheet.ink);
  }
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
  _FiberGrid(this.size, this.layout, this.artworkOffset)
    : pitch = math.min(
        size.width / layout.field.width,
        size.height / layout.field.height,
      );
  final MazeBoardLayout layout;
  final Size size;
  final double pitch;
  final Offset artworkOffset;
  Offset project(Offset point) =>
      size.center(Offset.zero) + artworkOffset + (point - layout.field.center) * pitch;
  Offset center(Cell c) => project(layout.point(c));
  Rect bounds(Cell cell) {
    final c = center(cell);
    // Keep each target within the space it shares with its closest neighbor.
    // Center the target on the fitting, even at the ends of a compact run.
    final width = math.min(
      c.dx - center(cell - const Cell(1, 0)).dx,
      center(cell + const Cell(1, 0)).dx - c.dx,
    );
    final height = math.min(
      c.dy - center(cell - const Cell(0, 1)).dy,
      center(cell + const Cell(0, 1)).dy - c.dy,
    );
    return Rect.fromCenter(
      center: c,
      width: math.min(pitch, width),
      height: math.min(pitch, height),
    );
  }
}

class _MazeFailureMark extends StatelessWidget {
  const _MazeFailureMark({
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
  final VoidCallback onRewind;

  @override
  Widget build(BuildContext context) {
    final cell = grid.center(run.position);
    final gap = run.openJoint;
    final center = gap == null
        ? cell + Offset(.40, run.position.y == 0 ? .42 : -.42) * grid.pitch
        : grid.project(grid.layout.joint(run.position, gap, run: run));
    final size = (grid.pitch * .54).clamp(12.0, 24.0);
    final icon = switch (ending) {
      MazeEnding.orbit => Icons.loop,
      MazeEnding.locked => Icons.lock_outline,
      MazeEnding.missingToken => Icons.crop_square,
      _ => Icons.close,
    };
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: SheetStyle.paperSheet.stamp,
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
      rect: bounds.inflate((kMinInteractiveDimension - size) / 2),
      child: Semantics(
        key: const ValueKey('maze-board-result'),
        liveRegion: true,
        label: label,
        hint: context.t('Rewind'),
        child: IconButton(
          onPressed: onRewind,
          padding: EdgeInsets.zero,
          icon: badge,
        ),
      ),
    );
  }
}

// One clock lets simultaneous actions overlap and keeps each cue readable at 4×.
class _FittingPulses {
  _FittingPulses(TickerProvider vsync)
      : clock = AnimationController.unbounded(vsync: vsync);

  final AnimationController clock;
  final _starts = <Cell, double>{};
  static const duration = Duration(milliseconds: 260);

  void trigger(Iterable<Cell> cells) {
    if (cells.isEmpty) return;
    final now = clock.value;
    _starts.removeWhere((_, start) => now >= start + 1);
    for (final cell in cells) {
      _starts[cell] = now;
    }
    clock.animateTo(now + 1, duration: duration);
  }

  double? progressAt(Cell cell) {
    final start = _starts[cell];
    if (start == null || clock.value >= start + 1) return null;
    return clock.value - start;
  }

  void clear() {
    clock.stop();
    _starts.clear();
  }
}

class _FiberDrawing extends CustomPainter {
  _FiberDrawing(
    this.run,
    this.layout,
    this.previousAngles,
    this.angles,
    this.travel,
    this.reduceMotion,
    this.fittingPulses,
    this.previousStrands,
    this.currentStrands,
    this.sheet,
    this.selected,
    this.dragging,
    this.inspectedRadio,
    this.revision,
    this.contacts,
    this.paintedFibers,
    this.artworkOffset,
  ) : beat = run.beat,
      openJoint = run.openJoint,
      super(
        repaint: Listenable.merge([
          fittingPulses?.clock,
          if (!reduceMotion &&
              (currentStrands.isNotEmpty ||
                  run.radioInFlight ||
                  run.arrivingRadio.isNotEmpty ||
                  !listEquals(previousAngles, angles)))
            travel,
        ]),
      );
  final _FittingPulses? fittingPulses;
  final JunctionMaze run;
  final MazeBoardLayout layout;
  final List<int> previousAngles, angles;
  final Animation<double> travel;
  final bool reduceMotion;
  final Map<MazePulse, ui.PathMetric> previousStrands, currentStrands;
  final SheetStyle sheet;
  final Offset artworkOffset;
  final int beat;
  final List<RotationContacts> contacts;
  final Map<Object, ui.Picture> paintedFibers;
  final BuildTool selected;
  final Cell? dragging, inspectedRadio;
  final int revision;
  final Cell? openJoint;
  @override
  void paint(Canvas canvas, Size size) {
    final board = run.sheet;
    final grid = _FiberGrid(size, layout, artworkOffset), u = grid.pitch;
    final progress = reduceMotion ? 1.0 : travel.value;
    final plateProgress = Curves.easeInOut.transform(progress);
    double angle(int index) =>
        ui.lerpDouble(previousAngles[index], angles[index], plateProgress)!;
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
      Object? cacheKey,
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
      final strandKey = cacheKey ?? map;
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
      drawStrands(strandKey, strands);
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
            board.radioMounts.containsKey(cell) ||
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
        drawStrands((strandKey, e.key, e.value.last), bridge);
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

    void lettering(
      String text,
      Offset c,
      double size,
      Color ink, {
      double? maxWidth,
    }) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(1 / u);
      paintLettering(
        canvas,
        text,
        Offset.zero,
        size: size * u,
        color: ink,
        maxWidth: maxWidth == null ? null : maxWidth * u,
      );
      canvas.restore();
    }

    void orientationMark(
      Offset corner,
      int target,
      double turns, {
      Offset labelOffset = const Offset(.43, .10),
    }) {
      const side = .21;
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
          ..strokeWidth = .035
          ..color = SheetStyle.mazeIvory,
      );
      final color = painted ? SheetStyle.mazeInk : fittingInk;
      canvas.drawPath(mark, Paint()..color = color);
      if (board.clockTargets.length > 1) {
        canvas.save();
        final label = corner + labelOffset;
        canvas.translate(label.dx, label.dy);
        canvas.rotate(-turns * math.pi / 2);
        lettering(
          board.targetMark(target),
          Offset.zero,
          .28,
          painted ? color : SheetStyle.mazeIvory,
        );
        canvas.restore();
      }
    }

    void targetBadge(int target, Offset center) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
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
      if (!run.canBuild) return;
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
          ..color = fittingInk.withValues(alpha: .66),
      );
    }

    void drawEditablePieces(int index, MazeBoardLayout drawing) {
      if (!run.canBuild) return;
      for (final cell in board.junctions.keys) {
        if (board.plateIndex(cell) == index) {
          drawRoutingPiece(
            cell,
            index,
            drawing,
            junctionPassages[run.junctionSetting(cell)],
          );
        }
      }
      for (final e in run.build.tiles.entries) {
        if (e.key.plate != index) continue;
        final cell = index < 0
            ? e.key.local
            : board.plates[index].origin + e.key.local;
        if (cell == dragging && !run.build.readers.containsKey(cell)) continue;
        drawRoutingPiece(cell, index, drawing, e.value);
      }
    }

    void drawField(
      int index,
      MazeBoardLayout drawing,
      FiberMap fixed,
      Path strands,
    ) {
      final onPlate = index >= 0;
      if (run.canBuild) {
        fibers(fixed, strands, onPlate, drawing);
        return;
      }
      Cell local(Cell cell) => onPlate ? cell - drawing.plate.origin : cell;
      final installed = {
        if (!onPlate)
          for (final cell in board.crossingMounts) cell: board.outside[cell]!,
        for (final entry in run.build.tiles.entries)
          if (entry.key.plate == index) entry.key.local: entry.value,
        for (final cell in board.junctions.keys)
          if (board.plateIndex(cell) == index)
            local(cell): junctionPassages[run.junctionSetting(cell)],
      };
      // Stroke jackets and cores in layers across every join.
      strands.addPath(
        strandPath(installed, onPlate ? drawing.plateLanePath : layout.lanePath),
        Offset.zero,
      );
      canvas.save();
      // Leave a break between the leads of each vacant directional fitting.
      for (final cell in board.routingSites) {
        if (board.plateIndex(cell) == index && run.readerAt(cell) == null) {
          canvas.clipRect(
            Rect.fromCenter(
              center: onPlate
                  ? drawing.localPoint(local(cell))
                  : layout.point(cell),
              width: MazeBoardLayout.socketWidth,
              height: MazeBoardLayout.socketWidth,
            ),
            clipOp: ui.ClipOp.difference,
          );
        }
      }
      fibers(
        {...fixed, ...installed},
        strands,
        onPlate,
        drawing,
        cacheKey: (index, revision),
      );
      canvas.restore();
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
    drawField(-1, layout, board.outerField, outerStrands);
    for (final mount in board.mountFibers.entries) {
      if (run.canBuild &&
          (run.fittedToolAt(mount.key) != BuildTool.junction || dragging == mount.key)) {
        fibers(
          mount.value,
          strandPath(mount.value, layout.lanePath),
          false,
          layout,
        );
        drawSocket(layout.point(mount.key));
      }
    }
    for (final cell in board.outsideSockets) {
      drawSocket(layout.point(cell));
    }
    drawEditablePieces(-1, layout);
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
      if (plate.railOffset case final offset?) {
        final travel = drawing.railTravel;
        final rim = drawing.rim.shift(drawing.plateOrigin);
        final guide = Paint()..color = sheet.fineRule..style = PaintingStyle.stroke..strokeWidth = .055;
        for (final stop in [Offset.zero, travel]) {
          canvas.save();
          for (final opening in drawing.rimOpenings) {
            canvas.clipRect(opening.shift(drawing.plateOrigin + stop), clipOp: ui.ClipOp.difference);
          }
          canvas.drawRRect(rim.shift(stop), guide);
          canvas.restore();
        }
        final across = offset.x == 0 ? const Offset(1, 0) : const Offset(0, 1);
        for (final sign in [-1, 1]) {
          final start = middle + across * (sign * math.max(.27, radius * .76));
          canvas.drawLine(start, start + travel, guide);
        }
        final shift = travel * angle(index);
        canvas.translate(shift.dx, shift.dy);
      }
      canvas.translate(middle.dx, middle.dy);
      if (plate.rotates) canvas.rotate(angle(index) * math.pi / 2);
      canvas.translate(-radius, -radius);
      drawPlate(drawing.rim, drawing);
      // Keep the bearing inside the rounded rim and clear of the corner lanes.
      if (plate.rotates) {
        orientationMark(
          drawing.rim.outerRect.topLeft + const Offset(.11, .11),
          index,
          angle(index),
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
                  ..color = sheet.fineRule
                  ..strokeCap = StrokeCap.butt
                  ..strokeWidth = .36,
              );
            }
          }
        }
        pen.strokeCap = StrokeCap.round;
      }
      drawField(index, drawing, plate.fixedPlate, innerStrands);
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
        canvas.rotate(angle(target) * math.pi / 2);
        Path insertPassage(Cell cell, FiberLane lane) {
          final center = drawing.localPoint(cell);
          final a = center + vec(lane.a) * .5, b = center + vec(lane.b) * .5;
          return Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(center.dx, center.dy, b.dx, b.dy);
        }

        // Print between the two upper leads, inside the disc's outline.
        orientationMark(
          const Offset(-.58, -1.28),
          target,
          (plate.rotates ? angle(index) : 0) + angle(target),
          labelOffset: const Offset(.31, .24),
        );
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
        canvas.restore();
      }
      drawEditablePieces(index, drawing);
      for (final tip in contacts[index].moving) {
        drawContact(tip, plateJoint(tip) - drawing.plateOrigin);
      }
      if (plate.railOffset != null && board.hasSeveralRails) {
        if (plate.side > 1) {
          targetBadge(index, drawing.rim.outerRect.topLeft + const Offset(.47, .42));
        } else {
          lettering(board.targetMark(index), const Offset(0, -.25), .24, sheet.usesWatercolourPaper ? ink : SheetStyle.mazeIvory);
        }
      }
      canvas.restore();
    }
    void actionHalo(Cell cell, Rect face) {
      final elapsed = fittingPulses?.progressAt(cell);
      if (elapsed == null) return;
      final expansion = reduceMotion
          ? .16
          : .06 + .26 * Curves.easeOut.transform(elapsed);
      final opacity = reduceMotion ? .8 : 1 - elapsed * elapsed;
      final halo = RRect.fromRectAndRadius(
        face.inflate(expansion),
        Radius.circular(expansion + .10),
      );
      canvas.drawRRect(
        halo,
        Paint()..color = targetInk.withValues(alpha: .18 * opacity),
      );
      canvas.drawRRect(
        halo,
        Paint()
          ..color = targetInk.withValues(alpha: .95 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .075,
      );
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
      canvas.scale(MazeBoardLayout.deviceScale(u));
      final pulseSize = numberedLabel == null
          ? terminalBadgeSize(part)
          : const Size(1.48, 1.02);
      actionHalo(cell, Alignment.center.inscribe(pulseSize, Rect.zero));
      final Size face;
      if (numberedLabel != null) {
        face = pulseSize;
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
        lettering(numberedLabel, Offset.zero, .78, ink, maxWidth: face.width - .18);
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
      for (final p in board.cells) {
        if (run.canFit(p, selected, movingFrom: dragging)) {
          if (selected == BuildTool.clock && run.readerAt(p) != null) continue;
          if (selected == BuildTool.tripSwitch && board.hasSeveralRails) {
            if (run.readerAt(p) == null) {
              targetBadge(run.switchTargetAt(p), layout.point(p));
            }
            continue;
          }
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
    if (inspectedRadio case final cell? when run.canBuild) {
      final antenna = run.antennaAt(cell);
      if (antenna != null) {
        final sector = layout.radioCoverage(cell, antenna, run.aimAt(cell));
        canvas.drawPath(
          sector,
          Paint()..color = targetInk.withValues(alpha: .10),
        );
        canvas.drawPath(
          sector,
          Paint()
            ..color = targetInk.withValues(alpha: .55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .045,
        );
        for (final peer in run.radioPeers(cell)) {
          canvas.drawCircle(
            layout.point(peer),
            .70,
            Paint()
              ..color = targetInk
              ..style = PaintingStyle.stroke
              ..strokeWidth = .065,
          );
        }
      }
    }
    final airborneBits = <(Offset, int)>[];
    void radioFront(RadioWave wave, {required bool receiving}) {
      final antenna = wave.antenna;
      if (antenna == null) return;
      if (reduceMotion) {
        if (!receiving) airborneBits.add((layout.point(wave.from), wave.digit));
        return;
      }
      final front = layout.wavefront(wave);
      final center = layout.point(wave.from);
      final radius = front.radiusAt(progress, receiving: receiving);
      final opacity = receiving ? 1 - progress * progress : 1.0;
      if (opacity <= 0) return;
      if (radius > 0) {
        canvas.save();
        canvas.clipPath(front.coverage);
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = targetInk.withValues(alpha: .09 * opacity),
        );
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .085
            ..color = targetInk.withValues(alpha: .85 * opacity),
        );
        canvas.restore();
      }
      if (front.distances.isEmpty && !receiving) {
        airborneBits.add((center, wave.digit));
      }
      for (final peer in front.distances.entries) {
        if (receiving && radius >= peer.value) continue;
        final pos = Offset.lerp(
          center,
          layout.point(peer.key),
          radius / peer.value,
        )!;
        airborneBits.add((pos, wave.digit));
      }
    }

    for (final wave in run.arrivingRadio) {
      radioFront(wave, receiving: true);
    }
    if (run.ending == null) {
      for (final wave in run.outgoingRadio) {
        radioFront(wave, receiving: false);
      }
    }
    // Draw the light beneath the fittings so it goes through each clip.
    final heads = {
      if (!painted)
        for (final e in currentStrands.entries)
          e.key: _drawTravelLight(
            canvas,
            e.value,
            previousStrands[e.key],
            progress,
          ),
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
          numberedLabel: 'S${i + 1} · ${dispatch.digit}',
        );
      }
    }
    for (final cell in board.routingSites) {
      if (run.readerAt(cell) == null || cell == dragging) {
        drawSocket(layout.point(cell));
      }
    }
    for (final entry in board.radioMounts.entries) {
      final cell = entry.key, mount = entry.value;
      final center = layout.point(cell);
      final antenna = cell == dragging ? null : run.antennaAt(cell);
      if (!run.canBuild && antenna == null) continue;
      final reached = layout.radioArrivedAt(run, cell, progress);
      final collision = reached && run.radioCollisions.contains(cell);
      final missed = run.radioMisses.contains(cell);
      final received =
          reached && !collision && run.radioHops.any((hop) => hop.to == cell);
      final tint = collision || missed
          ? field.stamp
          : received
          ? targetInk
          : ink;
      final bounds = Rect.fromCenter(
        center: center,
        width: MazeBoardLayout.radioBadgeSize.width,
        height: MazeBoardLayout.radioBadgeSize.height,
      );
      final face = RRect.fromRectAndRadius(
        bounds,
        const Radius.circular(.13),
      );
      actionHalo(cell, bounds);
      canvas.drawRRect(face, Paint()..color = SheetStyle.mazeIvory);
      canvas.drawRRect(
        face,
        Paint()
          ..color = tint.withValues(alpha: antenna == null ? .48 : 1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = collision || missed || received ? .083 : .054,
      );
      // Give the icon and label separate slots inside the badge outline.
      final content = bounds.deflate(.10);
      const iconWidth = .34, gap = .07;
      final labelLeft = content.left + iconWidth + gap;
      lettering(
        mount.mark,
        Offset((labelLeft + content.right) / 2, center.dy),
        .40,
        tint,
        maxWidth: content.right - labelLeft,
      );
      final symbol = switch (antenna) {
        RadioAntenna.omni => BuildTool.omniAntenna,
        RadioAntenna.directional => BuildTool.directionalAntenna,
        null => mount.tool!,
      };
      canvas.save();
      canvas.translate(content.left + iconWidth / 2, center.dy);
      canvas.scale(switch (symbol) {
        BuildTool.transceiver => .32,
        BuildTool.omniAntenna => .50,
        _ => .41,
      });
      if (collision) {
        lettering('×', Offset.zero, .95, tint);
      } else {
        _paintRadioIcon(
          canvas,
          symbol,
          sheet,
          run.aimAt(cell),
          color: antenna == null ? tint.withValues(alpha: .58) : null,
        );
      }
      canvas.restore();
      final extent = (mount.heading.isEven ? bounds.width : bounds.height) / 2;
      _paintDirectionArrow(
        canvas,
        center +
            vec(mount.heading) * (mount.transmits ? -extent : extent + .15),
        mount.heading,
        tint,
      );
    }
    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      if (d.at == dragging && run.build.readers.containsKey(d.at)) continue;
      if (d.part.clipTool case final tool?) {
        final owner = board.plateIndex(d.at);
        final center = layout.point(d.at);
        var carrierTurns = 0.0;
        canvas.save();
        if (owner >= 0) {
          final plate = board.plates[owner];
          final drawing = layout.forPlate(plate);
          void turnAround(Offset axis, double turns) {
            carrierTurns += turns;
            canvas.translate(axis.dx, axis.dy);
            canvas.rotate(turns * math.pi / 2);
            canvas.translate(-axis.dx, -axis.dy);
          }

          if (plate.railOffset != null) {
            final shift = drawing.railTravel * angle(owner);
            canvas.translate(shift.dx, shift.dy);
          } else if (plate.rotates) {
            turnAround(
              drawing.plateOrigin + drawing.rim.center,
              angle(owner),
            );
          }
          final rotor =
              board.rotorCells[(plate: owner, local: d.at - plate.origin)];
          if (rotor != null) {
            final insert = board.rotors[rotor];
            turnAround(
              drawing.plateOrigin + drawing.localPoint(insert.center),
              angle(board.plates.length + rotor) - insert.openingTurns,
            );
          }
        }
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.scale(MazeBoardLayout.deviceScale(u));
        actionHalo(d.at, const Rect.fromLTWH(-.5, -.5, 1, 1));
        _paintClip(
          canvas,
          tool,
          sheet,
          d.heading,
          nextRight: run.turnedToggles.contains(d.at),
          clockMark: tool == BuildTool.clock
              ? run.clockMarkAt(run.fittingPosition(d.at))
              : null,
          carrierTurns: carrierTurns,
          stateLabel: tool == BuildTool.tripSwitch && board.hasSeveralRails
              ? board.targetMark(run.switchTargetAt(d.at))
              : tool.memoryClip ? 'M${run.registerBit}'
              : tool.gate ? run.gateReading(d.at) : null,
        );
        canvas.restore();
        canvas.restore();
        continue;
      }
      final lit = switch (d.part) {
        FiberPart.receiver ||
        FiberPart.zeroReceiver => run.litSinks.contains(d.at),
        FiberPart.output => run.lastWriteBeat == run.beat || run.ending?.won == true,
        FiberPart.dock => run.dockReceipt != null,
        FiberPart.token => run.collectedTokens.contains(d.at),
        FiberPart.archive => run.ending?.won == true,
        _ => false,
      };
      final receiver = board.dispatches.indexWhere((s) => s.sink == d.at);
      device(
        d.at,
        d.heading,
        lit ? targetInk : SheetStyle.mazeIvory,
        lit
            ? SheetStyle.mazeIvory
            : d.part == FiberPart.archive && run.dockReceipt != null
            ? targetInk
            : ink,
        part: d.part,
        numberedLabel: receiver < 0
            ? null
            : 'R${receiver + 1} · ${d.part == FiberPart.zeroReceiver ? 0 : 1}',
      );
    }
    final pulseInk = painted ? field.beam : SheetStyle.fittingInk;
    for (final (pos, digit) in airborneBits) {
      canvas.drawCircle(pos, .245, Paint()..color = SheetStyle.mazeIvory);
      canvas.drawCircle(pos, .2, Paint()..color = pulseInk);
      lettering('$digit', pos, .27, SheetStyle.mazeIvory);
    }
    if (run.beat > 0 &&
        run.ending?.won != true &&
        run.ending != MazeEnding.radioCollision &&
        run.ending != MazeEnding.radioUnheard) {
      for (final pulse in run.visiblePulses) {
        if (pulse.incoming == null &&
            !layout.radioArrivedAt(run, pulse.position, progress)) {
          continue;
        }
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
        if (pulse.tokens > 0) {
          paintTokenFace(
            canvas,
            Rect.fromCenter(center: pos, width: .52, height: .52),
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
    double progress,
  ) {
    final distance = strand.length * progress;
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
      old.artworkOffset != artworkOffset ||
      old.run != run ||
      old.beat != beat ||
      old.openJoint != openJoint ||
      old.selected != selected ||
      old.dragging != dragging ||
      old.inspectedRadio != inspectedRadio ||
      old.revision != revision ||
      old.reduceMotion != reduceMotion ||
      old.sheet != sheet;
}
