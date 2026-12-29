import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show Ticker;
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
import 'maze_playback.dart';
import 'parts_tray.dart';
import 'puzzle_objective.dart';
import 'solution_stars.dart';
import 'puzzle_console.dart';
import 'puzzle_lesson.dart';
import 'sheet_style.dart';
import 'terminal_badge.dart';
import 'fitting_face.dart';
import 'sheet_icons.dart';

part 'puzzle_help_widgets.dart';
part 'material_drawing.dart';

typedef _PartDrag = ({BuildTool tool, Cell? from});

// All lengths are screen points, including when the board is zoomed.
class _PartDragGeometry {
  const _PartDragGeometry(this.safeBounds, this.boardSize);

  final Rect safeBounds;
  final double boardSize;

  Rect previewAt(Offset finger) {
    // Keep the bottom row reachable even when there is no room beneath it
    // for the usual lead. At the top, stop at the edge without flipping.
    final lead = (safeBounds.bottom - finger.dy).clamp(0.0, 36.0);
    final centers = safeBounds.deflate(12);
    final center = Offset(
      finger.dx.clamp(centers.left, centers.right),
      (finger.dy - lead).clamp(centers.top, centers.bottom),
    );
    // The fiber stroke can extend beyond the nominal cell by 11% per side.
    final clearance = math.min(
      math.min(center.dx - safeBounds.left, safeBounds.right - center.dx),
      math.min(center.dy - safeBounds.top, safeBounds.bottom - center.dy),
    );
    final size = math.min(math.max(18.0, boardSize), clearance / .61);
    return Rect.fromCenter(center: center, width: size, height: size);
  }
}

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
  (Size, bool)? fittedSize;
  (Size, SheetStyle, MazeBoardLayout)? artworkFitKey;
  Future<Offset>? artworkFit;
  Offset artworkOffset = Offset.zero;
  bool openingFitReady = false;
  final lessonArtworkOffset = ValueNotifier(Offset.zero);
  late BuildTool selected = widget.sheet.initialTool;
  final boardKey = GlobalKey();
  final trayKeys = <BuildTool, GlobalKey>{};
  _PartDrag? dragging;
  late _PartDragGeometry dragGeometry;
  final dragPosition = ValueNotifier(Offset.zero);
  Cell? inspectedRadio;
  int revision = 0;
  late var contacts = rotationContacts(run.build);
  late var playbackBeat = MazePlaybackBeat.atRest(run);
  late final normalBeatDuration = JunctionMazeRoom.beatDurationFor(widget.sheet);
  num playbackSpeed = 1;
  late Duration beatDuration = normalBeatDuration;
  final travel = ValueNotifier(0.0);
  final fittingPulses = _FittingPulses();
  int nextFittingPulse = 0;

  Map<MazePulse, MazeTravelStrand> previousStrands = {};
  late final Ticker clock = createTicker(tickPlayback);
  Duration lastTick = Duration.zero;
  Duration elapsedInBeat = Duration.zero;
  bool get playing => clock.isActive && run.ending == null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void showIntroductions() {
    final pages = PuzzleLesson.introPages(widget.introductions);
    if (pages.isEmpty) return;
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
          maze: widget.sheet,
          target: lessonTarget,
          onPresent: revealLesson,
          onAcknowledge: widget.onAcknowledge,
        ),
      ),
    );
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
      final point = moving
          ? drawing.bearingCorner + const Offset(.06, .06)
          : rim.topCenter;
      return box.localToGlobal(grid.project(drawing.plateOrigin + point));
    }
    final cell = switch (lesson) {
      PuzzleLesson.printedInvert => PuzzleLesson.printedNotOn(sheet).at,
      PuzzleLesson.fixedDetector =>
        sheet.materialMounts.entries
            .firstWhere((e) => e.value.fixed && e.value.tool == BuildTool.detector)
            .key,
      _ when tool != null && tool.material => sheet.materialMounts.entries.firstWhere((e) => e.value.tool == tool).key,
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
    clock.dispose();
    travel.dispose();
    fittingPulses.dispose();
    dragPosition.dispose();
    lessonArtworkOffset.dispose();
    super.dispose();
  }

  void stop() {
    clock.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && clock.isActive) setState(stop);
  }

  void rewind() => restoreBuild(run.build);

  void restoreBuild(MazeBuild build) {
    stop();
    run = JunctionMaze.fromBuild(build);
    inspectedRadio = null;
    contacts = rotationContacts(run.build);
    revision++;
    playbackBeat = MazePlaybackBeat.atRest(run);
    travel.removeListener(radioAlarmAtCapture);
    nextFittingPulse = 0;
    fittingPulses.clear();
    travel.value = 0;
    previousStrands = {};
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

  void advance() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    previousStrands = playbackBeat.strands;
    playbackBeat = MazePlaybackBeat.advance(
      run,
      layout,
      reduceMotion: reduceMotion,
    );
    // Every strand on a beat must reach its exit before the next step.
    // Radio, plate motion and held bits have their own one-beat actions.
    final fiberOnly =
        playbackBeat.strands.isNotEmpty &&
        playbackBeat.strands.length == run.visiblePulses.length &&
        !run.pulses.any((pulse) => pulse.heldInCoil) &&
        playbackBeat.approaches.isEmpty &&
        !run.radioInFlight &&
        run.arrivingRadio.isEmpty &&
        run.beamFlights.isEmpty &&
        !playbackBeat.movesPlate;
    beatDuration = fiberOnly && !reduceMotion
        ? normalBeatDuration *
              playbackBeat.strands.values
                  .map((strand) => strand.length)
                  .reduce(math.max)
        : normalBeatDuration * playbackBeat.duration;
    nextFittingPulse = 0;
    updatePlaybackFrame(Duration.zero);
    if (run.ending != null) {
      if (run.ending!.won) widget.onCompleted?.call(run.solutionStars);
      if (run.ending == MazeEnding.radioCollision &&
          !MediaQuery.disableAnimationsOf(context) &&
          !layout.radioArrivedAt(run, run.position, playbackBeat.opticalPhase(travel.value))) {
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
    if (!layout.radioArrivedAt(run, run.position, playbackBeat.opticalPhase(travel.value))) return;
    travel.removeListener(radioAlarmAtCapture);
    GameAudio.play(context, BoardCue.alarm);
  }

  void showStars() {
    if (playing) setState(stop);
    final marks = widget.marks | run.solutionStars;
    final goal = widget.sheet.routeGoal;
    final stateGoal = widget.sheet.finalStateGoal;
    final stateStar = widget.sheet.finalStateStar;
    final timedGoal = widget.sheet.parBeats != null ||
        goal.beatLimit != null ||
        widget.sheet.bonusGoal?.beatLimit != null;
    showDialog<void>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: context.t('Solution stars'),
        caption: timedGoal && run.ending?.won == true
            ? context.t('Delivered in {beats} beats', {'beats': run.beat})
            : null,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (mask, title, text) in [
              (1, 'Delivery', widget.sheet.objective),
              (2, goal.title, goal.description),
              if (widget.sheet.bonusGoal case final bonus?)
                (4, bonus.title, bonus.description)
              else if (widget.sheet.coverageStar)
                (4, 'Full Coverage', 'Visit every playable cell in one delivery. Copies can cover separate passages. A laser covers each cell its beam crosses. A radio hop counts only its two stations.')
              else
                (4, 'Token Run', widget.sheet.tokenGoal),
              if (stateGoal != null) (stateStar!, stateGoal.title, stateGoal.description),
            ])
              Semantics(
                label: context.t(marks & mask != 0 ? 'Earned' : 'Unearned'),
                child: HelpEntry(
                  title: title,
                  body: StarObjective(
                    context.t(text, {
                      'beats': widget.sheet.parBeats ?? 0,
                      'pattern': widget.sheet.outputTarget.join(' '),
                      if (widget.sheet.hexTargets.length == 1)
                        'digit': hexDigit(widget.sheet.hexTargets.values.single),
                    }),
                    delivery: mask == 1 ? widget.sheet : null,
                  ),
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

  void resumePlayback() {
    if (run.canBuild) {
      elapsedInBeat = Duration.zero;
      advance();
    }
    lastTick = Duration.zero;
    clock.start();
  }

  void tickPlayback(Duration elapsed) {
    var remaining = (elapsed - lastTick) * playbackSpeed;
    lastTick = elapsed;
    if (playing && elapsedInBeat + remaining >= beatDuration) {
      setState(() {
        while (playing && elapsedInBeat + remaining >= beatDuration) {
          final toContact = beatDuration - elapsedInBeat;
          updatePlaybackFrame(beatDuration);
          remaining -= toContact;
          elapsedInBeat = Duration.zero;
          advance();
        }
      });
    }
    updatePlaybackFrame(elapsedInBeat + remaining);
    if (!playing && travel.value == 1 && !fittingPulses.active) stop();
  }

  void updatePlaybackFrame(Duration target) {
    final events = playbackBeat.fittingPulses;
    // A single frame may cross several contacts. Age each halo from its own
    // contact, even if no frame is painted at that instant.
    while (nextFittingPulse < events.length) {
      final event = events[nextFittingPulse];
      final contact = beatDuration * event.phase;
      if (contact > target) break;
      fittingPulses.elapse(contact - elapsedInBeat);
      fittingPulses.trigger(event.at);
      elapsedInBeat = contact;
      nextFittingPulse++;
    }
    fittingPulses.elapse(target - elapsedInBeat);
    elapsedInBeat = target;
    travel.value = (target.inMicroseconds / beatDuration.inMicroseconds)
        .clamp(0.0, 1.0);
  }

  void fit(
    Cell cell,
    BuildTool tool, {
    ClockEdit clockEdit = ClockEdit.reverseTurn,
  }) => setState(() {
    final fitted = run.fittedToolAt(cell);
    final previous = run.build.copy();
    if (run.fit(cell, tool, clockEdit: clockEdit, preferConnected: true)) {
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

  _PartDragGeometry _dragGeometryFor(BuildTool tool) {
    final box = boardKey.currentContext!.findRenderObject()! as RenderBox;
    final pitch = _FiberGrid(box.size, layout, artworkOffset).pitch;
    final localSize = tool.part == null
        ? pitch
        : pitch * MazeBoardLayout.deviceScale(pitch);
    final boardSize =
        (box.localToGlobal(Offset(localSize, 0)) - box.localToGlobal(Offset.zero))
            .distance;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final safeBounds = MediaQuery.paddingOf(context).deflateRect(
      overlay.localToGlobal(Offset.zero) & overlay.size,
    );
    return _PartDragGeometry(safeBounds, boardSize);
  }

  Widget _draggablePart({
    required BuildTool tool,
    required Widget child,
    Cell? from,
    Axis? affinity,
    int quarterTurns = 0,
    int junctionSetting = 0,
  }) {
    final part = (tool: tool, from: from);
    return Draggable<_PartDrag>(
      data: part,
      maxSimultaneousDrags: run.canBuild && dragging == null ? 1 : 0,
      affinity: affinity,
      dragAnchorStrategy: (_, _, position) {
        dragGeometry = _dragGeometryFor(tool);
        dragPosition.value = position;
        return Offset.zero;
      },
      feedback: _partDragFeedback(
        tool,
        quarterTurns,
        junctionSetting,
        opensOnOdd: run.build.readers[from]?.opensOnOdd ?? true,
        clockMark: tool == BuildTool.clock && from != null
            ? run.clockMarkAt(from)
            : null,
        counterclockwise: !(run.build.readers[from]?.clockwise ?? true),
      ),
      onDragStarted: () => setState(() => dragging = part),
      onDragUpdate: (details) => dragPosition.value += details.delta,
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
    bool opensOnOdd = true,
    String? clockMark,
    bool counterclockwise = false,
  }) {
    final sheet = context.sheet;
    final painter = _ToolDrawing(
      tool,
      sheet,
      heading,
      junctionSetting,
      false,
      boardSized: true,
      opensOnOdd: opensOnOdd,
      clockMark: clockMark,
      counterclockwise: counterclockwise,
    );
    return ValueListenableBuilder(
      valueListenable: dragPosition,
      builder: (context, position, _) {
        final rect = dragGeometry.previewAt(position);
        return Transform.translate(
          offset: rect.topLeft - position,
          child: CustomPaint(
            key: const ValueKey('part-drag-preview'),
            size: rect.size,
            painter: painter,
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
    final orientations = fitted?.fiberOrientationNames ?? const <String>[];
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
          ? context.t(
              'A 1 from either side turns {mark} in the selected direction',
              {'mark': run.sheet.targetMark(run.clockTargetAt(cell))},
            )
          : tool == BuildTool.tripSwitch && run.sheet.hasSeveralRails
          ? context.t('Moves plate {mark}', {
              'mark': run.sheet.targetMark(run.switchTargetAt(cell)),
            })
          : null,
      value: tool.radio
          ? _radioDescription(cell)
          : tool.tilts && fitted != null
          ? ['Ⅰ', 'Ⅱ'][run.build.materialSettings[cell]!]
          : switch ((run.build.readers[cell], pairing)) {
              (final clip?, _) when clip.part == FiberPart.tripSwitch => context.t('Either direction'),
              (final clip?, _) when clip.part == FiberPart.shutter =>
                context.t(clip.opensOnOdd ? 'Odd beats' : 'Even beats'),
              (final clip?, _) when clip.part == FiberPart.delayCoil => context.t('One extra beat'),
              (final clip?, _) when clip.part == FiberPart.copy => context.t(
                [
                  'Copies east',
                  'Copies south',
                  'Copies west',
                  'Copies north',
                ][clip.heading],
              ),
              (final clip?, _) when clip.part == FiberPart.clock => context.t(
                clip.clockwise ? 'Clockwise' : 'Counterclockwise',
              ),
              (final clip?, _) => context.t(clipDirectionNames[clip.heading]),
              (_, final setting?) => context.t(junctionSettingNames[setting]),
              _ when lanes?.length == 1 && orientations.isNotEmpty =>
                context.t(orientations[lanes!.single.a % orientations.length]),
              _ => null,
            },
      customSemanticsActions: fitted == null
          ? null
          : {
              if (changesClockTarget)
                CustomSemanticsAction(
                  label: context.t('Reverse clock turn'),
                ): () => fit(cell, BuildTool.clock),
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
    final control = fitted == null
          ? target
          : _draggablePart(
              tool: fitted,
              from: cell,
              quarterTurns:
                  run.build.materialSettings[cell] ??
                  run.build.radioFittings[cell] ??
                  run.build.readers[cell]?.heading ??
                  lanes?.singleOrNull?.a ??
                  0,
              junctionSetting: pairing ?? 0,
              child: target,
            );
    return Positioned.fromRect(
      key: ValueKey(cell), rect: grid.bounds(cell),
      child: control,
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

  Widget _trayTile(BuildContext context, BuildTool tool, bool belowBoard) {
    final sheet = context.sheet;
    final enabled = run.canBuild;
    final chosen = enabled && activeTool == tool;
    final count = run.build.remaining(tool);
    final accent = sheet.signalInk;
    final solidSelection = chosen && sheet.usesEnamel && !sheet.isDark;
    final icon = MazeToolIcon(
      tool,
      key: trayKeys.putIfAbsent(tool, GlobalKey.new),
      size: tool == BuildTool.junction ? 18 : PartsTray.glyphSize,
    );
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
                      maze: widget.sheet,
                    ),
                  ),
                );
              }
            : null,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, PartsTray.tileHeight),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: PartsTray.tilePadding),
          foregroundColor: sheet.ink,
          backgroundColor: chosen
              ? (solidSelection ? accent : accent.withValues(alpha: .14))
              : null,
          side: chosen && sheet.isDark ? BorderSide(color: accent) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: TrayPartFace(
          enabled: enabled,
          selected: chosen,
          symbol: Center(
            child: solidSelection &&
                    (tool == BuildTool.straight || tool == BuildTool.elbow)
                ? ColorFiltered(colorFilter: ColorFilter.mode(sheet.paper, BlendMode.srcIn), child: icon)
                : icon,
          ),
          name: tool.label,
          count: count,
        ),
      ),
    );
    // Only the side tray needs to reserve vertical swipes for scrolling.
    return _draggablePart(
      tool: tool,
      affinity: belowBoard ? null : Axis.horizontal,
      child: tile,
    );
  }

  String _hexStatus(BuildContext context, Cell at) {
    if (run.displayLocked(at)) {
      final prerequisite = widget.sheet.displayPrerequisites[at]!;
      return context.t('Waiting for Display {mark}', {
        'mark': widget.sheet.displayMark(prerequisite)!,
      });
    }
    final reading = run.hexValue(at);
    final inputs = [
      for (var i = 0; i < 4; i++) run.hexInput(at, i) ?? '·',
    ].join(' ');
    return context.t('{digit} · Inputs 8, 4, 2, 1: {bits}', {
      'digit': reading == null ? '–' : hexDigit(reading),
      'bits': inputs,
    });
  }

  BuildTool get activeTool => dragging?.tool ?? selected;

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
    final sheet = context.sheet;
    final accent = sheet.controlInk;
    final console = PuzzleConsole(
      fieldSize: baseLayout.field.size,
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
        width: 16.0 * widget.sheet.starBits.length,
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
                starBits: widget.sheet.starBits,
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
      boardBuilder: ({required limitSpacing}) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          if (size.isEmpty) return const SizedBox.expand();
          if (widget.sheet.fillPlayingArea && fittedSize != (size, limitSpacing)) {
            fittedSize = (size, limitSpacing);
            layout = baseLayout.fittedTo(size, limitSpacing: limitSpacing);
            previousStrands.clear();
            playbackBeat.strands.clear();
            playbackBeat.approaches.clear();
          }
          // Frame the opening sheet even when resizing mid-run or at a result.
          final fitKey = (size, sheet, layout);
          if (artworkFitKey != fitKey) {
            artworkFitKey = fitKey;
            final opening = _FiberDrawing.opening(layout, sheet);
            artworkFit = measureBoardArtwork(opening, size, sheet.boardPaper).then(
              (bounds) => bounds == null
                  ? Offset.zero
                  : size.center(Offset.zero) - bounds.center,
            );
          }
          Widget fittedBoard(_FiberGrid grid) => Stack(
            key: boardKey,
            fit: StackFit.expand,
            children: [
              CustomPaint(
                key: const ValueKey('maze-fibers'),
                painter: _FiberDrawing(
                  run,
                  layout,
                  playbackBeat,
                  travel,
                  reduceMotion,
                  fittingPulses,
                  previousStrands,
                  context.sheet,
                  activeTool,
                  dragging?.from,
                  inspectedRadio,
                  revision,
                  contacts,
                  artworkOffset,
                ),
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
                            reduceMotion ? 1 : playbackBeat.opticalPhase(travel.value),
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
              for (final mount in widget.sheet.materialMounts.entries)
                if (mount.value.fixed || !run.canBuild && run.materialInstalled(mount.key))
                  Positioned.fromRect(
                    rect: grid.bounds(mount.key),
                    child: IgnorePointer(
                      child: Semantics(
                        label: context.t(mount.value.tool.label),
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
                        label: switch (widget.sheet.displayMark(terminal.at)) {
                          final mark? => context.t('Display {mark}', {'mark': mark}),
                          null => context.t(terminal.part.label),
                        },
                        value: switch (terminal.part) {
                          FiberPart.dock => dockStatus,
                          FiberPart.hexDisplay =>
                            _hexStatus(context, terminal.at),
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
              final measured = snapshot.connectionState == ConnectionState.done;
              if (!openingFitReady) {
                // Draw the opening sheet at its final position on its first frame.
                if (!measured) return const SizedBox.expand();
                artworkOffset = snapshot.data ?? Offset.zero;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || openingFitReady) return;
                  setState(() => openingFitReady = true);
                  lessonArtworkOffset.value = artworkOffset;
                  showIntroductions();
                });
              } else if (dragging == null &&
                  BoardViewport.isAtFit(context) &&
                  measured &&
                  snapshot.hasData &&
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
      objective: PuzzleObjective(run),
      stock: widget.sheet.stock.values,
      partBuilder: (belowBoard) => [
        for (final tool in widget.sheet.stock.keys)
          if (run.build.remaining(tool) > 0) _trayTile(context, tool, belowBoard),
      ],
      tools: puzzleTools(
        context,
        onPlay: play,
        playLabel: playing
            ? 'Pause'
            : end != null
            ? 'Play Again'
            : 'Play',
        playIcon: playing
            ? const Icon(Icons.pause, size: 24)
            : const SheetIcon(SheetGlyph.play, size: 24),
        playbackSpeed: playbackSpeed,
        onPlaybackSpeedChanged: (speed) =>
            setState(() => playbackSpeed = speed),
        onRewind: run.canBuild ? null : () => setState(rewind),
        onUndo: run.canBuild && undoBuilds.isNotEmpty
            ? () => restoreEdit(undoBuilds, redoBuilds)
            : null,
        onRedo: run.canBuild && redoBuilds.isNotEmpty
            ? () => restoreEdit(redoBuilds, undoBuilds)
            : null,
        onErase: run.build.hasEdits || !run.canBuild ? erase : null,
        color: sheet.usesFiberConsole ? sheet.headingInk : null,
      ),
    );
    return DragTarget<_PartDrag>(
      onAcceptWithDetails: (details) {
        final (:tool, :from) = details.data;
        final to = cellAtDrop(dragGeometry.previewAt(details.offset).center, tool);
        if (from != null) {
          drop(from, to);
        } else if (to != null && run.fittedToolAt(to) == null && run.canFit(to, tool)) {
          selected = tool;
          fit(to, tool);
        }
      },
      builder: (_, _, _) => ExcludeFocus(
        excluding: !openingFitReady,
        child: IgnorePointer(
          ignoring: !openingFitReady || dragging != null,
          child: console,
        ),
      ),
    );
  }
}

Paint _plateFace(SheetStyle sheet, RRect rim, {required bool compact}) {
  if (!sheet.usesEnamel || compact) return Paint()..color = sheet.platePaper;
  return Paint()..shader = sheet.plateGradient.createShader(rim.outerRect);
}

void _paintRailStop(
  Canvas canvas,
  RRect rim,
  Paint pen, {
  required double pitch,
  required bool dashed,
}) {
  if (!dashed) {
    canvas.drawRRect(rim, pen);
    return;
  }
  final path = Path()..addRRect(rim.deflate(pen.strokeWidth / 2));
  final perimeter = path.computeMetrics().single;
  final count = math.max(4, (perimeter.length * pitch / 13).round());
  final step = perimeter.length / count;
  for (var dash = 0; dash < count; dash++) {
    canvas.drawPath(
      perimeter.extractPath(step * dash, step * (dash + .65)),
      pen,
    );
  }
}

void _paintPlateBearing(Canvas canvas, Offset corner, double side, Color ink) {
  final triangle = Path()
    ..moveTo(corner.dx, corner.dy)
    ..relativeLineTo(side, 0)
    ..relativeLineTo(-side, side)
    ..close();
  canvas.drawPath(triangle, Paint()..color = ink);
}

const editHistoryRule =
    'Undo reverses the last build edit. Redo restores it. Erase returns all parts to the tray and resets junctions, even during playback. Undo can restore an erased build.';
const fitAndTurnRule =
    'Select a tray part to see where it fits. On a plate, each socket can hold a fiber piece or a matching component from the tray. Drag the part there or tap the spot. The part floats just above your finger. Release when the part is centered on the spot. To turn a fitted part, tap it with the same tool selected or hold it. Fiber pieces and socket-mounted components try the orientations that join the most neighboring leads first. Keep tapping to reach the remaining orientations. During playback, a faint outline marks empty fiber sockets, fitted straights, elbows and crossings. Fitted fibers take the color of the line.';
const boardGestureRule =
    'Spread two fingers to zoom in. Pinch them together to return to Fit. The board opens at Fit and stays in place as you build and play. Drag the background to pan while zoomed in.';
const moveFittingRule =
    'Drag a fitted piece or clip to a compatible spot to move it. Drop it anywhere it cannot fit to return it to the tray.';
const fittingSignalRule =
    'Watch for a brief outline as the bit reaches a fitting and it acts. NOT pulses when it flips the bit. CLK pulses when a 1 commands a turn. TX pulses when it sends, RX when it captures a call, and DET when the beam reaches its lens. Delivery stations pulse when they accept an arrival.';
const playbackSpeedRule =
    'Tap the multiplier to the right of the round Play button to cycle through 1×, 2×, 4×, ¼× and ½×. The whole board changes speed and beat counts stay the same.';
const playAgainRule =
    'After a run, tap Play Again to launch the same build again. Tap Rewind to return to editing with your fitted parts in place.';
const trayRule =
    'Below the board, the tray shows all parts at once. In a side tray, swipe up or down to see more. Drag a part onto the board to place it. Hold it to see its rule and all settings together. Used-up parts disappear. During playback the rest dim. Tap Rewind to use them again.';
const copyClockRule =
    'All pulses use the plate positions at the start of the beat. CLK applies turns for the next beat. Opposite turns on the same target cancel.';
const clockTargetRule =
    'Tap a fitted CLK to cycle through clockwise and counterclockwise turns for each target. Match the letter on CLK to its plate or disc. Hold CLK to change the turn without changing the target.';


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
        if (lesson != PuzzleLesson.introduction) LessonEntry(lesson, maze: sheet),
      if (sheet.railTargets.isNotEmpty && sheet.hexTargets.isNotEmpty)
        const HelpEntry(
          title: 'Plate readout',
          description:
              'The test bits cross both plates. Their fibers line up when both plates are at the same stop.',
          leading: SheetIcon(SheetGlyph.display),
        ),
      if (sheet.displayPrerequisites.isNotEmpty)
        const HelpEntry(
          title: 'Linked displays',
          description:
              'A linked display accepts bits only if the other display shows its goal at the start of the beat.',
          leading: SheetIcon(SheetGlyph.display),
        ),
      if (sheet.clipMountRule case final rule?)
        _partSetup(rule)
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
      const HelpEntry(title: 'Terminal signals', description: terminalSignalsRule),
      const HelpEntry(title: 'Playback speed', description: playbackSpeedRule),
      const HelpEntry(title: 'Play Again', description: playAgainRule),
      const HelpEntry(title: 'Undo, Redo and Erase', description: editHistoryRule),
      const HelpEntry(title: 'Zoom and pan', description: boardGestureRule),
    ],
  );
  Widget _partSetup(String rule) {
    final hasClocks = sheet.clockTargets.isNotEmpty;
    final hasRails = sheet.railTargets.isNotEmpty;
    final (title, tool) = switch ((hasClocks, hasRails)) {
      (true, _) => ('Clock targets', BuildTool.clock),
      (false, true) => ('Trip switch', BuildTool.tripSwitch),
      _ => ('Part setup', sheet.initialTool),
    };
    return HelpEntry(title: title, description: rule, leading: MazeToolIcon(tool));
  }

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
    this.opensOnOdd = true,
    this.clockMark,
    this.counterclockwise = false,
  });
  final bool nextRight, opensOnOdd, counterclockwise;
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
          opensOnOdd: opensOnOdd,
          clockMark: clockMark,
          counterclockwise: counterclockwise,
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
    this.opensOnOdd = true,
    this.boardSized = false,
    this.clockMark,
    this.counterclockwise = false,
  });
  final bool nextRight, boardSized, opensOnOdd, counterclockwise;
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
    if (tool.material) {
      _paintMaterial(canvas, tool, heading, sheet, miniature: true);
    } else if (tool.radio) {
      if (!boardSized) canvas.scale(.88);
      _paintRadioIcon(canvas, tool, heading, ink: sheet.fittingFaceInk);
    } else if (tool.part != null) {
      _paintClip(
        canvas,
        tool,
        sheet,
        heading,
        nextRight: nextRight,
        opensOnOdd: opensOnOdd,
        switchMark: tool == BuildTool.tripSwitch ? clockMark : null,
        clockMark: clockMark,
        counterclockwise: counterclockwise,
      );
    } else {
      // Center the elbow in tray icons. The drag preview keeps the board
      // origin so both ends line up with the socket before release.
      canvas.rotate(heading * math.pi / 2);
      if (!boardSized) {
        if (tool != BuildTool.junction) canvas.scale(.86);
        if (tool == BuildTool.elbow) canvas.translate(-.25, -.25);
      }
      Offset tip(int side) => _point(headings[side]) * .5;
      _paintRoutingPiece(
        canvas,
        sheet,
        Offset.zero,
        tool == BuildTool.junction
            ? junctionPassages[junctionSetting]
            : [tool.laneAt(0)],
        (lane) => fiberPassage(Offset.zero, tip(lane.a), tip(lane.b)),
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
      old.opensOnOdd != opensOnOdd ||
      old.clockMark != clockMark ||
      old.counterclockwise != counterclockwise;
}

void _paintRadioIcon(
  Canvas canvas,
  BuildTool tool,
  int heading, {
  required Color ink,
}) {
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

// Clip artwork is drawn in its east-facing setup position.
void _paintClip(
  Canvas canvas,
  BuildTool tool,
  SheetStyle sheet,
  int heading, {
  bool nextRight = false,
  String? switchMark,
  String? clockMark,
  bool counterclockwise = false,
  double carrierTurns = 0,
  bool opensOnOdd = true,
  FiberLane? passage,
}) {
  _paintClipFace(
    canvas, tool, sheet, heading,
    nextRight: nextRight,
    switchMark: switchMark,
    clockMark: clockMark,
    counterclockwise: counterclockwise,
    carrierTurns: carrierTurns,
    opensOnOdd: opensOnOdd,
  );
  if (!tool.twoWayClip && tool != BuildTool.copy) return;
  // Follow the fiber even when the face stays upright or the shutter
  // sits on a bend. Copy's perpendicular strand carries the original.
  final lane = passage ?? (a: heading, b: (heading + 2) % 4);
  final sides = tool == BuildTool.copy
      ? [(heading + 1) % 4, (heading + 3) % 4]
      : [lane.a, lane.b];
  for (final side in sides) {
    _paintDirectionArrow(canvas, sheet, _point(headings[side]) * .55, side, sheet.ink, length: .145);
  }
}

void _paintClipFace(
  Canvas canvas,
  BuildTool tool,
  SheetStyle sheet,
  int heading, {
  required bool nextRight,
  required String? switchMark,
  required String? clockMark,
  required bool counterclockwise,
  required double carrierTurns,
  required bool opensOnOdd,
}) {
  canvas.save();
  canvas.rotate(heading * math.pi / 2);
  final body = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-.43, -.41, .86, .82),
    const Radius.circular(.10),
  );
  if (tool == BuildTool.shutter || tool == BuildTool.delayCoil) {
    final ink = sheet.fittingFaceInk;
    final pen = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = .05;
    canvas.drawRRect(body, Paint()..color = sheet.fittingPaper);
    canvas.drawRRect(body, pen);
    canvas.rotate(-(heading + carrierTurns) * math.pi / 2);
    if (tool == BuildTool.shutter) {
      canvas.drawLine(const Offset(-.30, -.15), const Offset(.30, -.15), pen);
      for (final x in [-.20, .0, .20]) {
        canvas.drawLine(Offset(x, -.28), Offset(x, -.06), pen);
      }
    } else {
      for (final x in [-.17, .0, .17]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, -.16), width: .21, height: .26), pen);
      }
    }
    canvas.scale(.01);
    paintLettering(canvas, tool == BuildTool.delayCoil ? '+1' : opensOnOdd ? '1·3' : '2·4',
        const Offset(0, 15), size: 35, color: ink, maxWidth: 76);
    canvas.restore();
    return;
  }
  if (tool == BuildTool.tripSwitch) {
    final ink = sheet.ink;
    final pen = Paint()..color = sheet.fittingPaper;
    canvas.drawRRect(body, pen);
    canvas.drawRRect(body, pen..color = ink..style = PaintingStyle.stroke..strokeWidth = .045);
    canvas.rotate(-heading * math.pi / 2);
    if (switchMark != null) {
      canvas.save();
      canvas.scale(.01);
      paintLettering(canvas, switchMark, const Offset(21, 0),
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
  if (tool == BuildTool.invert || tool.gate || tool.memoryClip) {
    canvas.drawRRect(body, Paint()..color = sheet.fittingFaceInk);
    // One-way clips mark their inlet, which also works on a bend.
    final tip = tool.directionalClip ? -.34 : .52;
    _paintDirectionArrow(canvas, sheet, Offset(tip, 0), 0, sheet.ink);
    if (tool.memoryClip) {
      // Only the outer arrow follows the fiber. Up always reads, down writes.
      canvas.rotate(-(heading + carrierTurns) * math.pi / 2);
    }
    _paintLogicMark(canvas, tool, sheet.onAccent);
    canvas.restore();
    return;
  }
  if (tool == BuildTool.copy) {
    final ink = sheet.fittingFaceInk;
    final pen = Paint()..color = sheet.fittingPaper;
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
    final ink = sheet.onAccent;
    canvas.drawRRect(
      body,
      Paint()
        ..color = sheet.fittingFaceInk,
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
        sheet,
        const Offset(0, .5),
        1,
        tool == BuildTool.toggle && !nextRight
            ? ink.withValues(alpha: .40)
            : ink,
      );
    }
    _paintDirectionArrow(
      canvas,
      sheet,
      const Offset(.5, 0),
      0,
      tool == BuildTool.toggle && nextRight ? ink.withValues(alpha: .40) : ink,
    );
    canvas.restore();
    return;
  }
  final markedClock = clockMark != null;
  final slot = Rect.fromCenter(
    center: Offset.zero,
    width: markedClock ? .88 : .82,
    height: markedClock ? .88 : .74,
  );
  canvas.rotate(-(heading + carrierTurns) * math.pi / 2);
  FittingFace.clock.paint(canvas, slot, fill: sheet.fittingFaceInk);

  final mark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = .065
    ..color = sheet.onAccent;
  canvas.save();
  if (markedClock) {
    canvas.translate(-.18, 0);
    canvas.scale(.72);
  }
  // Mirror the curve and arrowhead for a counterclockwise turn.
  if (counterclockwise) canvas.scale(-1, 1);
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
  canvas.restore();
}

void _paintLogicMark(Canvas canvas, BuildTool tool, Color color) {
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = .062
    ..color = color;
  final path = Path();
  switch (tool) {
    case BuildTool.read:
    case BuildTool.write:
      final read = tool == BuildTool.read;
      final tip = read ? -.24 : .065;
      final wing = tip + (read ? .125 : -.125);
      path
        ..moveTo(-.225, .095)
        ..lineTo(-.225, .225)
        ..lineTo(.225, .225)
        ..lineTo(.225, .095)
        ..moveTo(0, read ? .065 : -.24)
        ..lineTo(0, tip)
        ..moveTo(-.125, wing)
        ..lineTo(0, tip)
        ..lineTo(.125, wing);
    case BuildTool.invert:
      path
        ..moveTo(-.24, -.21)
        ..lineTo(.07, 0)
        ..lineTo(-.24, .21)
        ..close();
      canvas.drawCircle(const Offset(.155, 0), .085, pen);
    case BuildTool.and:
    case BuildTool.coincidence:
      path
        ..moveTo(-.24, -.215)
        ..lineTo(.015, -.215)
        ..arcToPoint(const Offset(.015, .215), radius: const Radius.circular(.215))
        ..lineTo(-.24, .215)
        ..close();
      if (tool == BuildTool.coincidence) {
        pen.strokeWidth = .054;
        for (final y in [-.065, .065]) {
          canvas.drawLine(Offset(-.105, y), Offset(.075, y), pen);
        }
      }
    case BuildTool.or:
    case BuildTool.xor:
      final xor = tool == BuildTool.xor;
      if (xor) {
        pen.strokeWidth = .052;
        path
          ..moveTo(-.32, -.21)
          ..quadraticBezierTo(-.14, 0, -.32, .21);
      }
      final back = xor ? -.18 : -.26;
      path
        ..moveTo(back, -.21)
        ..quadraticBezierTo(.075, -.235, .255, 0)
        ..quadraticBezierTo(.075, .235, back, .21)
        ..quadraticBezierTo(back + .18, 0, back, -.21)
        ..close();
    default:
      throw ArgumentError.value(tool);
  }
  canvas.drawPath(path, pen);
}

void _paintDirectionArrow(
  Canvas canvas,
  SheetStyle sheet,
  Offset tip,
  int heading,
  Color color, {
  double length = .18,
}) {
  final forward = _point(headings[heading]);
  final side = Offset(-forward.dy, forward.dx) * .115;
  final base = tip - forward * length;
  final arrow = Path()..addPolygon([tip, base + side, base - side], true);
  canvas.drawPath(
    arrow,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = .035
      ..color = sheet.fittingPaper,
  );
  canvas.drawPath(arrow, Paint()..color = color);
}

void _paintRoutingPiece(
  Canvas canvas,
  SheetStyle sheet,
  Offset center,
  List<FiberLane> lanes,
  Path Function(FiberLane) pathFor, {
  double faceScale = 1,
}) {
  final junction = lanes.length == 2;
  final pen = Paint();
  if (junction) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(faceScale);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: .94, height: .94),
      const Radius.circular(.23),
    );
    canvas.drawRRect(
      body,
      pen..color = sheet.crossingPaper,
    );
    canvas.drawRRect(
      body,
      pen
        ..style = PaintingStyle.stroke
        ..strokeWidth = .065
        ..color = sheet.rimInk,
    );
    canvas.restore();
  }
  for (final (i, lane) in lanes.indexed) {
    final path = pathFor(lane);
    if (i == 1 && lane.b == (lane.a + 2) % 4) {
      canvas.drawPath(
        path,
        pen
          ..style = PaintingStyle.stroke
          ..strokeWidth = .26
          ..color = sheet.fittingPaper,
      );
    }
    _drawFiber(canvas, path, sheet, jacket: SheetStyle.fittingRed,
        core: sheet.fittedFiberCore, fitted: true);
  }
}

// Stroke widths are in cells so the core scales with its jacket.
void _drawFiber(
  Canvas canvas,
  Path path,
  SheetStyle sheet, {
  required Color jacket,
  required Color core,
  bool fitted = false,
}) {
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final width = fitted ? .205 : .195;
  if (sheet.usesEnamel && sheet.isDark) {
    // The sleeve separates crossings and gives the route a clean edge on a plate.
    canvas.drawPath(
      path,
      pen
        ..color = sheet.boardPaper
        ..strokeWidth = width + .025,
    );
  }
  canvas.drawPath(
    path,
    pen
      ..color = sheet.usesEnamel ? (fitted ? sheet.fittingFaceInk : sheet.beam) : jacket
      ..strokeWidth = sheet.usesEnamel && sheet.isDark ? width - .025 : width,
  );
  if (sheet.usesEnamel) return;
  canvas.drawPath(
    path,
    pen
      ..color = core
      ..strokeWidth = sheet.isDark ? .155 : fitted ? .13 : .125,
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
    final size = (grid.pitch * .54).clamp(12.0, 24.0);
    final displayHalfWidth =
        terminalBadgeSize(FiberPart.hexDisplay).width *
        grid.layout.fittingScale(run.position, grid.pitch, FiberPart.hexDisplay) *
        grid.pitch /
        2;
    final markerOffset = switch (ending) {
      // Leave the display's digit and contacts visible after a failed run.
      MazeEnding.hexLocked || MazeEnding.hexShort || MazeEnding.wrongHex =>
        const Offset(-1, -1) * (displayHalfWidth + size / 2 + .1 * grid.pitch),
      _ => Offset(.40, run.position.y == 0 ? .42 : -.42) * grid.pitch,
    };
    final center = ending == MazeEnding.beamMiss
        ? grid.project(grid.layout.materialPoint(run.beamFlights.last.trace.points.last))
        : gap == null
        ? cell + markerOffset
        : grid.project(grid.layout.joint(run.position, gap, run: run));
    final icon = switch (ending) {
      MazeEnding.orbit => Icons.loop,
      MazeEnding.locked || MazeEnding.hexLocked => Icons.lock_outline,
      MazeEnding.missingToken => Icons.crop_square,
      _ => Icons.close,
    };
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.sheet.failureInk,
        border: Border.all(color: context.sheet.fittingPaper, width: 1.2),
      ),
      child: Icon(icon, size: size * .72, color: context.sheet.paper),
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

class _FittingPulses extends ChangeNotifier {
  final _starts = <Cell, Duration>{};
  static const _duration = Duration(milliseconds: 260);
  var _now = Duration.zero;

  bool get active => _starts.isNotEmpty;

  void trigger(Cell cell) {
    _starts[cell] = _now;
    notifyListeners();
  }

  void elapse(Duration elapsed) {
    if (!active || elapsed == Duration.zero) return;
    _now += elapsed;
    _starts.removeWhere((_, start) => _now - start >= _duration);
    notifyListeners();
  }

  double? progressAt(Cell cell) {
    final start = _starts[cell];
    return start == null ? null
        : (_now - start).inMicroseconds / _duration.inMicroseconds;
  }

  void clear() {
    _starts.clear();
    _now = Duration.zero;
  }
}

class _FiberDrawing extends CustomPainter {
  _FiberDrawing(
    this.run,
    this.layout,
    this.playbackBeat,
    this.travel,
    this.reduceMotion,
    this.fittingPulses,
    this.previousStrands,
    this.sheet,
    this.selected,
    this.dragging,
    this.inspectedRadio,
    this.revision,
    this.contacts,
    this.artworkOffset,
  ) : beat = run.beat,
      openJoint = run.openJoint,
      super(
        repaint: Listenable.merge([
          fittingPulses,
          if (!reduceMotion &&
              (playbackBeat.strands.isNotEmpty ||
                  playbackBeat.approaches.isNotEmpty ||
                  run.beamFlights.isNotEmpty ||
                  run.radioInFlight ||
                  run.arrivingRadio.isNotEmpty ||
                  playbackBeat.movesPlate))
            travel,
        ]),
      );

  factory _FiberDrawing.opening(MazeBoardLayout layout, SheetStyle style) {
    final opening = JunctionMaze(sheet: layout.sheet);
    return _FiberDrawing(
      opening,
      layout,
      MazePlaybackBeat.atRest(opening),
      const AlwaysStoppedAnimation(1.0),
      true,
      null,
      const {},
      style,
      layout.sheet.initialTool,
      null,
      null,
      0,
      rotationContacts(opening.build),
      Offset.zero,
    );
  }

  final _FittingPulses? fittingPulses;
  final JunctionMaze run;
  final MazeBoardLayout layout;
  final MazePlaybackBeat playbackBeat;
  final ValueListenable<double> travel;
  final bool reduceMotion;
  final Map<MazePulse, MazeTravelStrand> previousStrands;
  final SheetStyle sheet;
  final Offset artworkOffset;
  final int beat;
  final List<RotationContacts> contacts;
  final BuildTool selected;
  final Cell? dragging, inspectedRadio;
  final int revision;
  final Cell? openJoint;
  @override
  void paint(Canvas canvas, Size size) {
    final board = run.sheet;
    final grid = _FiberGrid(size, layout, artworkOffset), u = grid.pitch;
    final progress = reduceMotion ? 1.0 : travel.value;
    final opticalPhase = playbackBeat.opticalPhase(progress);
    double angle(int index) =>
        playbackBeat.bearing(index, progress, reduceMotion: reduceMotion);
    // Draw in cell units so the spinning assembly is physically square on every screen.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ink = sheet.boardInk;
    final targetInk = sheet.signalInk;
    canvas.drawColor(sheet.boardPaper, BlendMode.srcOver);

    canvas.translate(
      grid.project(Offset.zero).dx,
      grid.project(Offset.zero).dy,
    );
    canvas.scale(u);
    final fittingInk = sheet.rimInk;
    final labelWeight = sheet.isDark ? FontWeight.w700 : FontWeight.w500;
    final pen = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset vec(int d) => _point(headings[d]);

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
      void drawStrands(Path path) {
        _drawFiber(
          canvas,
          path,
          sheet,
          jacket: onPlate ? Colors.black : SheetStyle.fiberJacket,
          core: sheet.printedFiberCore,
        );
      }

      // A launch lead can also pass under an independent printed fiber.
      final crossings = map.entries.where((e) {
        if (!onPlate && board.launchJoin != null &&
            e.key == board.source + headings[board.leadHeading] &&
            e.key != board.launchJoin) {
          return true;
        }
        return e.value.length == 2 &&
            e.value.every((lane) => lane.b == (lane.a + 2) % 4);
      });
      Offset centerOf(Cell cell) =>
          onPlate ? layout.localPoint(cell) : layout.point(cell);
      final showShadow = !sheet.isDark && !sheet.usesEnamel &&
          (!onPlate || drawing.plate.side > 2);
      if (showShadow) shadow(strands);
      drawStrands(strands);
      // A transverse cap marks the closed end at the simulation's stopping cell.
      final cap = Paint()
        ..color = sheet.routeInk
        ..strokeWidth = .20
        ..strokeCap = StrokeCap.square;
      final capFace = Paint()
        ..color = sheet.isDark ? sheet.contactInk : sheet.fittingPaper
        ..strokeWidth = .065;
      for (final e in map.entries) {
        final lane = e.value.singleOrNull;
        if (lane == null || lane.b >= 0) continue;
        final cell = onPlate ? drawing.plate.origin + e.key : e.key;
        if (cell == board.source ||
            board.materialMounts.containsKey(cell) ||
            board.radioMounts.containsKey(cell) ||
            board.outsideSockets.contains(cell) ||
            board.fixedReaders.containsKey(cell) ||
            board.dispatches.any((d) => d.source == cell)) {
          continue;
        }
        final center = centerOf(e.key);
        final side = vec((lane.a + 1) % 4) * .18;
        canvas.drawLine(center - side, center + side, cap);
        if (!sheet.usesEnamel) canvas.drawLine(center - side, center + side, capFace);
      }
      for (final e in crossings) {
        final center = centerOf(e.key);
        canvas.save();
        canvas.clipRect(Rect.fromCenter(center: center, width: .7, height: .7));
        final pathFor =
            passagePath ?? (onPlate ? drawing.plateLanePath : layout.lanePath);
        final bridge = pathFor(e.key, e.value.last);
        // The bridge sleeve occludes the lower fiber at this joint.
        if (showShadow) shadow(bridge);
        canvas.drawPath(
          bridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .27
            ..color = sheet.usesEnamel ? sheet.boardPaper : sheet.routeInk,
        );
        drawStrands(bridge);
        canvas.restore();
      }
    }

    void drawPlate(RRect plateRect, MazeBoardLayout drawing) {
      final compact = drawing.plate.side <= 2;
      final face = _plateFace(sheet, plateRect, compact: compact);
      canvas.drawRRect(plateRect, face);
      canvas.save();
      for (final opening in drawing.rimOpenings) {
        canvas.clipRect(opening, clipOp: ui.ClipOp.difference);
      }
      final insetRim = sheet.isDark || sheet.usesEnamel || compact;
      final width = sheet.isDark
          ? math.max(.076, 1.35 / u)
          : insetRim ? math.max(.07, 1 / u) : .045;
      canvas.drawRRect(
        insetRim ? plateRect.deflate(width / 2) : plateRect,
        pen
          ..style = PaintingStyle.stroke
          ..color = sheet.usesEnamel || sheet.isDark
              ? sheet.plateRim
              : drawing.plate.rotates ? fittingInk
              : compact ? sheet.fiberAccent : sheet.fineRule
          ..strokeWidth = width,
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
        weight: labelWeight,
      );
      canvas.restore();
    }

    void plateLetter(
      int target,
      Rect bounds, {
      double turns = 0,
      double size = .44,
    }) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, const Radius.circular(.09)),
        Paint()..color = sheet.fittingFaceInk,
      );
      final letter = TextPainter(
        text: TextSpan(
          text: board.targetMark(target),
          style: TextStyle(
            fontSize: size * u,
            fontWeight: FontWeight.w800,
            color: sheet.onBadge,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final width = (bounds.width - .065) * u;
      final baseline = letter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas.save();
      canvas.translate(bounds.center.dx, bounds.center.dy);
      canvas.rotate(-turns * math.pi / 2);
      canvas.scale(math.min(1, width / letter.width) / u, 1 / u);
      // Center these capital letters by their visible height.
      letter.paint(canvas, Offset(-letter.width / 2, size * u * .35 - baseline));
      canvas.restore();
      letter.dispose();
    }

    void targetBadge(Cell cell) {
      const size = Size(.57, .56);
      canvas.save();
      final center = layout.point(cell);
      canvas.translate(center.dx, center.dy);
      final owner = board.plateIndex(cell);
      if (owner >= 0 && layout.forPlate(board.plates[owner]).railMark != null) {
        canvas.scale(layout.faceScale(cell, size.width / 2, 1));
      }
      final badge = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height),
        const Radius.circular(.10),
      );
      canvas.drawRRect(badge, Paint()..color = sheet.fittingPaper);
      canvas.drawRRect(
        badge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .04
          ..color = ink,
      );
      lettering(
        board.targetMark(run.switchTargetAt(cell)),
        Offset.zero,
        size.height * .86,
        ink,
      );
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
      if (lanes.length == 1 && !sheet.isDark && !sheet.usesEnamel &&
          (owner < 0 || drawing.plate.side > 2)) {
        shadow(pathFor(lanes.single));
      }
      _paintRoutingPiece(canvas, sheet, center, lanes, pathFor,
          faceScale: layout.faceScale(cell, .505, 1));
    }

    Paint socketOutline(Cell cell) {
      if (sheet.isDark) {
        return Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = run.canBuild
              ? math.max(.050, 1.35 / u)
              : math.max(.040, 1.1 / u)
          ..color = run.canBuild
              ? sheet.socketInk
              : sheet.socketInk.withValues(alpha: .73);
      }
      final color = !sheet.usesEnamel && board.onPlate(cell)
          ? SheetStyle.mazeIvory
          : sheet.ink;
      return Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = run.canBuild ? .035 : math.max(.052, 1.1 / u)
        ..color = run.canBuild
            ? fittingInk.withValues(alpha: .66)
            : color.withValues(alpha: .42);
    }

    void drawSocket(Cell cell, Offset center) {
      if (!run.canBuild) {
        if (run.build.readers.containsKey(cell) || board.fixedReaders.containsKey(cell)) return;
        if (board.shutterSockets.containsKey(cell) &&
            run.build.toolAt(board.socketAt(cell)) == null) {
          return;
        }
      }
      final width = MazeBoardLayout.socketWidth * layout.faceScale(cell, .36, 1);
      final box = Rect.fromCenter(
        center: center,
        width: width,
        height: width,
      );
      final outline = socketOutline(cell);
      final rim = RRect.fromRectAndRadius(box, const Radius.circular(.13));
      canvas.drawRRect(
        sheet.isDark ? rim.deflate(outline.strokeWidth / 2) : rim,
        outline,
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
      for (final entry in run.build.installedFibers(index).entries) {
        final cell = index < 0 ? entry.key : board.plates[index].origin + entry.key;
        if (cell != dragging) drawRoutingPiece(cell, index, drawing, entry.value);
      }
    }

    void drawField(
      int index,
      MazeBoardLayout drawing,
      FiberMap fixed,
      Path strands,
    ) {
      final onPlate = index >= 0;
      final join = board.launchJoin;
      if (join != null && board.plateIndex(join) == index) {
        strands.addPath(layout.sourceLead, onPlate ? -drawing.plateOrigin : Offset.zero);
      }
      if (run.canBuild) {
        fibers(fixed, strands, onPlate, drawing);
        return;
      }
      Cell local(Cell cell) => onPlate ? cell - drawing.plate.origin : cell;
      for (final cell in board.junctions.keys) {
        if (board.plateIndex(cell) != index) continue;
        drawSocket(cell, onPlate ? drawing.localPoint(local(cell)) : layout.point(cell));
      }
      final installed = {
        if (!onPlate)
          for (final cell in board.crossingMounts) cell: board.outside[cell]!,
        ...run.build.installedFibers(index),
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
      );
      canvas.restore();
    }

    void drawContact(FiberTip tip, Offset joint) {
      if (tip.cell == dragging &&
          (!run.build.readers.containsKey(tip.cell) || board.isComponentSocket(tip.cell))) {
        return;
      }
      canvas.drawCircle(
        joint,
        MazeBoardLayout.contactRadius,
        pen
          ..style = PaintingStyle.fill
          ..color = sheet.contactInk,
      );
    }

    final outerStrands = strandPath(board.outerField, (cell, lane) {
      if (!board.outsideSockets.contains(cell)) {
        return layout.lanePath(cell, lane);
      }
      final lead = layout
          .lanePath(cell, (a: lane.a, b: -1))
          .computeMetrics()
          .first;
      return lead.extractPath(0, lead.length - MazeBoardLayout.socketWidth / 2);
    });
    for (final cell in board.outsideSockets) {
      drawSocket(cell, layout.point(cell));
    }
    for (final mount in board.mountFibers.entries) {
      drawSocket(mount.key, layout.point(mount.key));
      if (run.canBuild &&
          (run.fittedToolAt(mount.key) != BuildTool.junction || dragging == mount.key)) {
        fibers(
          mount.value,
          strandPath(mount.value, layout.lanePath),
          false,
          layout,
        );
      }
    }
    drawField(-1, layout, board.outerField, outerStrands);
    drawEditablePieces(-1, layout);
    for (final (index, plate) in board.plates.indexed) {
      final drawing = layout.forPlate(plate);
      final printed = {
        for (final e in plate.fixedPlate.entries)
          if (!plate.sockets.contains(e.key) ||
              run.fittedToolAt(plate.origin + e.key) == null)
            e.key: e.value,
      };
      final innerStrands = strandPath(printed, drawing.plateLanePath);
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
        final shift = travel * angle(index);
        final rim = drawing.rim.shift(drawing.plateOrigin);
        final guide = Paint()
          ..color = sheet.isDark ? sheet.railInk : sheet.fineRule
          ..style = PaintingStyle.stroke
          ..strokeWidth = sheet.isDark ? math.max(.055, 1.3 / u) : .055;
        for (final stop in [Offset.zero, travel]) {
          if (stop == shift) continue;
          canvas.save();
          for (final opening in drawing.rimOpenings) {
            canvas.clipRect(opening.shift(drawing.plateOrigin + stop), clipOp: ui.ClipOp.difference);
          }
          _paintRailStop(
            canvas,
            rim.shift(stop),
            guide,
            pitch: u,
            dashed: sheet.isDark,
          );
          canvas.restore();
        }
        final across = offset.x == 0 ? const Offset(1, 0) : const Offset(0, 1);
        for (final sign in [-1, 1]) {
          final start = middle + across * (sign * math.max(.27, radius * .76));
          canvas.drawLine(start, start + travel, guide);
        }
        canvas.translate(shift.dx, shift.dy);
      }
      canvas.translate(middle.dx, middle.dy);
      if (plate.rotates) canvas.rotate(angle(index) * math.pi / 2);
      canvas.translate(-radius, -radius);
      drawPlate(drawing.rim, drawing);
      if (plate.rotates) {
        _paintPlateBearing(canvas, drawing.bearingCorner, .21, fittingInk);
        if (board.clockTargets.length > 1) {
          plateLetter(
            index,
            drawing.clockMark,
            turns: angle(index),
            size: .44 * drawing.nameTabScale,
          );
        }
      }
      for (final local in plate.sockets) {
        drawSocket(plate.origin + local, drawing.localPoint(local));
      }
      drawField(index, drawing, printed, innerStrands);
      for (final (i, rotor) in board.rotors.indexed) {
        if (rotor.plate != index) continue;
        final axle = drawing.localPoint(rotor.center);
        final target = board.plates.length + i;
        canvas.save();
        canvas.translate(axle.dx, axle.dy);
        canvas.drawCircle(
          Offset.zero,
          MazeBoardLayout.insertRadius,
          pen
            ..style = PaintingStyle.fill
            ..color = sheet.insertPaper,
        );
        canvas.drawCircle(
          Offset.zero,
          MazeBoardLayout.insertRadius,
          pen
            ..style = PaintingStyle.stroke
            ..strokeWidth = sheet.isDark ? math.max(.07, 1.25 / u) : .07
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
          return fiberPassage(center, a, b);
        }

        // Leave space on either side of the middle lead for the two marks.
        _paintPlateBearing(canvas, const Offset(-.62, -1.20), .21, fittingInk);
        if (board.clockTargets.length > 1) {
          plateLetter(
            target,
            MazeBoardLayout.insertMark,
            turns: (plate.rotates ? angle(index) : 0) + angle(target),
            size: .40,
          );
        }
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
      if (drawing.railMark case final mark?) {
        plateLetter(
          index,
          mark,
          size: (plate.side == 1 ? .40 : .44) * drawing.nameTabScale,
        );
      }
      canvas.restore();
    }
    void actionHalo(Cell cell, Rect face, {bool round = false}) {
      final elapsed = fittingPulses?.progressAt(cell);
      if (elapsed == null) return;
      final expansion = reduceMotion
          ? .16
          : .06 + .26 * Curves.easeOut.transform(elapsed);
      final opacity = reduceMotion ? .8 : 1 - elapsed * elapsed;
      final halo = RRect.fromRectAndRadius(
        face.inflate(expansion),
        Radius.circular(expansion + (round ? face.shortestSide / 2 : .10)),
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

    // Fittings and held bits share the animated carrier frame.
    double placeFitting(Cell cell) {
      final owner = board.plateIndex(cell);
      final center = layout.point(cell);
      var carrierTurns = 0.0;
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
            board.rotorCells[(plate: owner, local: cell - plate.origin)];
        if (rotor != null) {
          final insert = board.rotors[rotor];
          turnAround(
            drawing.plateOrigin + drawing.localPoint(insert.center),
            angle(board.plates.length + rotor) - insert.openingTurns,
          );
        }
      }
      canvas.translate(center.dx, center.dy);
      return carrierTurns;
    }

    void device(
      Cell cell,
      int direction,
      Color fill,
      Color ink, {
      FiberPart? part,
      int? dispatchNumber,
    }) {
      final terminal =
          part == FiberPart.receiver || part == FiberPart.zeroReceiver;
      canvas.save();
      final turns = placeFitting(cell);
      canvas.scale(layout.fittingScale(cell, u, part));
      // Keep the token's square face and inlet on the turning fiber.
      final angle = turns * math.pi / 2;
      if (part != FiberPart.token) canvas.rotate(-angle);
      final pulseSize = terminalBadgeSize(part);
      actionHalo(
        cell,
        Alignment.center.inscribe(pulseSize, Rect.zero),
        round: terminal,
      );
      // Lay out the terminal lettering in logical pixels.
      canvas.save();
      canvas.scale(1 / u);
      final face = paintTerminalBadge(
        canvas,
        part,
        sheet,
        u,
        fill: fill,
        ink: ink,
        hexValue: part == FiberPart.hexDisplay ? run.hexValue(cell) : null,
        dispatchNumber: dispatchNumber,
        tokenLabelAngle: -angle,
      ).size / u;
      canvas.restore();
      canvas.save();
      if (part != FiberPart.token) canvas.rotate(angle);
      final reader = board.fixedReaders[cell];
      final inlets = reader?.inlets ?? const <int>[];
      for (final d in inlets.isEmpty ? [direction] : inlets) {
        final halfExtent = (d.isEven ? face.width : face.height) / 2;
        final marksInlet = terminal || part == FiberPart.token || inlets.isNotEmpty;
        final tip = vec(d) * (marksInlet ? -halfExtent : halfExtent + .17);
        if (part == FiberPart.hexDisplay) {
          final received = run.hexInput(cell, inlets.indexOf(d)) != null;
          final contact = tip - vec(d) * .025;
          const radius = .135;
          canvas.drawCircle(
            contact,
            radius,
            Paint()..color = received ? targetInk : fill,
          );
          canvas.drawCircle(
            contact,
            radius,
            Paint()
              ..color = received ? targetInk : ink
              ..style = PaintingStyle.stroke
              ..strokeWidth = .035,
          );
          lettering(
            '${reader!.hexWeight(d)}',
            contact,
            .25,
            received ? fill : ink,
          );
        } else {
          _paintDirectionArrow(canvas, sheet, tip, d, sheet.ink);
        }
      }
      canvas.restore();
      if (board.displayMark(cell) case final mark?) {
        const label = Offset(.79, -.74);
        final badge = RRect.fromRectAndRadius(
          Rect.fromCenter(center: label, width: .46, height: .43),
          const Radius.circular(.08),
        );
        canvas.drawRRect(badge, Paint()..color = fill);
        canvas.drawRRect(
          badge,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = .045,
        );
        lettering(mark, label, .34, ink);
      }
      canvas.restore();
    }

    if (run.canBuild && selected.part != null) {
      for (final p in board.cells) {
        if (run.canFit(p, selected, movingFrom: dragging)) {
          if (selected == BuildTool.clock && run.readerAt(p) != null) continue;
          if (selected == BuildTool.tripSwitch && board.hasSeveralRails) {
            if (run.readerAt(p) == null) {
              targetBadge(p);
            }
            continue;
          }
          canvas.drawCircle(
            layout.point(p),
            .17,
            pen
              ..style = PaintingStyle.fill
              ..color = sheet.fittingPaper,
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
            ..color = targetInk.withValues(alpha: sheet.isDark ? .78 : .55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = sheet.isDark ? math.max(.055, 1.25 / u) : .045,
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
    if (board.materialMounts.isNotEmpty) {
      airborneBits.addAll(_paintMaterials(
        canvas, layout, run, sheet, opticalPhase, dragging, drawSocket,
        (cell, face) => actionHalo(cell, face),
        (cell) => fittingPulses?.progressAt(cell) != null,
      ));
    }
    void radioFront(RadioWave wave, {required bool receiving}) {
      final antenna = wave.antenna;
      if (antenna == null) return;
      if (reduceMotion) {
        if (!receiving) airborneBits.add((layout.point(wave.from), wave.digit));
        return;
      }
      final front = layout.wavefront(wave);
      final center = layout.point(wave.from);
      final phase = receiving
          ? opticalPhase
          : playbackBeat.outgoingRadioPhase(wave.from, progress);
      if (!receiving && phase == 0) return;
      final radius = front.radiusAt(phase, receiving: receiving);
      final opacity = receiving ? 1 - opticalPhase * opticalPhase : 1.0;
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
      if (run.ending?.won != true || progress < 1)
        for (final e in playbackBeat.strands.entries)
          e.key: _drawTravelLight(canvas, e.value, previousStrands[e.key], progress),
    };
    for (final entry in playbackBeat.approaches.entries) {
      if (playbackBeat.elapsed(progress) >= entry.value.duration) continue;
      final head = _drawTravelLight(
        canvas, entry.value, previousStrands[entry.key], progress,
      );
      airborneBits.add((head, playbackBeat.departingSignals[entry.key]!.digit));
    }
    if (board.launchJoin case final join?) {
      final heading = board.sourceHeading;
      final center = layout.point(join);
      // Center the arrowhead on the join where the launch chooses its branch.
      const length = .18;
      final tip = center + vec(heading) * (length / 2);
      _paintDirectionArrow(canvas, sheet, tip, heading, ink, length: length);
    }
    final coloredSource = sheet.usesEnamel || sheet.isDark;
    final sourceFill = coloredSource ? targetInk : sheet.fittingPaper;
    final sourceInk = coloredSource ? sheet.paper : ink;
    if (board.dispatches.isEmpty) {
      device(
        board.source,
        board.launchJoin == null ? board.sourceHeading : board.leadHeading,
        sourceFill,
        sourceInk,
      );
    } else {
      for (final (i, dispatch) in board.dispatches.indexed) {
        device(
          dispatch.source,
          i == 0 && board.launchJoin != null ? board.leadHeading : dispatch.heading,
          sourceFill,
          sourceInk,
          dispatchNumber: i + 1,
        );
      }
    }
    if (run.canBuild) {
      for (final cell in board.routingSites) {
        if (run.readerAt(cell) == null || cell == dragging) {
          drawSocket(cell, layout.point(cell));
        }
      }
    }
    for (final entry in board.radioMounts.entries) {
      final cell = entry.key, mount = entry.value;
      final center = layout.point(cell);
      final antenna = cell == dragging ? null : run.antennaAt(cell);
      if (!run.canBuild && antenna == null) continue;
      final reached = layout.radioArrivedAt(run, cell, opticalPhase);
      final collision = reached && run.radioCollisions.contains(cell);
      final missed = run.radioMisses.contains(cell);
      final received =
          reached && !collision && run.radioHops.any((hop) => hop.to == cell);
      final tint = collision || missed
          ? sheet.failureInk
          : received
          ? targetInk
          : ink;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(layout.faceScale(cell, .81, 1));
      canvas.translate(-center.dx, -center.dy);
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
      canvas.drawRRect(face, Paint()..color = sheet.fittingPaper);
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
          run.aimAt(cell),
          ink: antenna == null ? tint.withValues(alpha: .58) : sheet.fittingFaceInk,
        );
      }
      canvas.restore();
      final extent = (mount.heading.isEven ? bounds.width : bounds.height) / 2;
      _paintDirectionArrow(
        canvas,
        sheet,
        center +
            vec(mount.heading) * (mount.transmits ? -extent : extent + .15),
        mount.heading,
        tint,
      );
      canvas.restore();
    }

    for (final d in [...board.fixtures, ...run.build.readers.values]) {
      if (d.at == dragging && run.build.readers.containsKey(d.at)) continue;
      if (d.part.clipTool case final tool?) {
        canvas.save();
        final carrierTurns = placeFitting(d.at);
        // Leave the supplied fiber ends visible beside the socket fitting.
        canvas.scale(layout.fittingScale(d.at, u, d.part));
        actionHalo(d.at, const Rect.fromLTWH(-.5, -.5, 1, 1));
        _paintClip(
          canvas,
          tool,
          sheet,
          d.heading,
          opensOnOdd: d.opensOnOdd,
          passage: tool.twoWayClip ? run.clipPassage(d) : null,
          nextRight: run.turnedToggles.contains(d.at),
          clockMark: tool == BuildTool.clock
              ? run.clockMarkAt(run.fittingPosition(d.at))
              : null,
          counterclockwise: !d.clockwise,
          carrierTurns: carrierTurns,
          switchMark: tool == BuildTool.tripSwitch && board.hasSeveralRails
              ? board.targetMark(run.switchTargetAt(d.at))
              : null,
        );
        canvas.restore();
        continue;
      }
      final lit = playbackBeat.reached(d.at, progress) && switch (d.part) {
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
        lit ? targetInk : sheet.fittingPaper,
        lit
            ? sheet.onBadge
            : d.part == FiberPart.archive && run.dockReceipt != null
            ? targetInk
            : ink,
        part: d.part,
        dispatchNumber: receiver < 0 ? null : receiver + 1,
      );
    }
    final pulseInk = sheet.signalInk;
    final pulseEdge = sheet.isDark ? sheet.boardPaper : sheet.fittingPaper;
    final pulseRadius = sheet.isDark ? .235 : .20;
    for (final (pos, digit) in airborneBits) {
      canvas.drawCircle(pos, pulseRadius + .045, Paint()..color = pulseEdge);
      canvas.drawCircle(pos, pulseRadius, Paint()..color = pulseInk);
      lettering('$digit', pos, sheet.isDark ? .34 : .27, sheet.onBadge);
    }
    if (run.beat > 0 &&
        (run.ending?.won != true || heads.isNotEmpty) &&
        run.ending != MazeEnding.radioCollision &&
        run.ending != MazeEnding.radioUnheard) {
      for (final pulse in run.visiblePulses) {
        if (run.beamFlights.any((flight) => flight.pulse == pulse)) continue;
        final device = run.readerAt(pulse.position);
        final atCoil = device?.part == FiberPart.delayCoil;
        final fitting = device?.at ?? pulse.position;
        if (pulse.incoming == null &&
            (!playbackBeat.reached(fitting, progress) ||
                !layout.radioArrivedAt(run, pulse.position, opticalPhase))) {
          continue;
        }
        final head = heads[pulse];
        final onCarrier = atCoil && head == null;
        if (onCarrier) {
          canvas.save();
          final turns = placeFitting(device!.at);
          canvas.rotate(-turns * math.pi / 2);
        }
        final previous = previousStrands[pulse];
        final stoppedAtTip = run.openJoint != null && previous != null;
        final pos = onCarrier
            ? Offset.zero
            : head ?? (stoppedAtTip
                ? _travelHead(previous, previous.length, progress)
                : layout.point(pulse.position));
        final contact = playbackBeat.strands[pulse]?.contactTimeOnStrand;
        final signal = contact != null && playbackBeat.elapsed(progress) < contact
            ? playbackBeat.departingSignals[pulse] ??
                  (digit: pulse.digit, tokens: pulse.tokens)
            : (digit: pulse.digit, tokens: pulse.tokens);
        if (signal.tokens > 0) {
          paintTokenFace(
            canvas,
            Rect.fromCenter(center: pos, width: .52, height: .52),
            fill: pulseInk,
            outline: pulseEdge,
            strokeWidth: sheet.isDark ? .065 : .045,
          );
        } else {
          canvas.drawCircle(
            pos,
            pulseRadius + .045,
            pen
              ..style = PaintingStyle.fill
              ..color = pulseEdge,
          );
          canvas.drawCircle(pos, pulseRadius, pen..color = pulseInk);
        }
        lettering(
          '${signal.digit}',
          pos,
          sheet.isDark ? .36 : .32,
          sheet.onAccent,
        );
        if (onCarrier) canvas.restore();
      }
    }
    canvas.restore();
  }

  Offset _travelHead(MazeTravelStrand strand, double distance, double progress) {
    final point = strand.pointAt(distance);
    final frame = strand.transformAt(playbackBeat, progress, reduceMotion);
    return frame == null ? point : MatrixUtils.transformPoint(frame, point);
  }

  Offset _drawTravelLight(
    Canvas canvas,
    MazeTravelStrand strand,
    MazeTravelStrand? previous,
    double progress,
  ) {
    final distance = strand.distanceAt(playbackBeat.elapsed(progress));
    final frame = strand.transformAt(playbackBeat, progress, reduceMotion);
    final rawHead = strand.pointAt(distance);
    final head = frame == null ? rawHead : MatrixUtils.transformPoint(frame, rawHead);
    if (sheet.usesEnamel) return head;
    final previousFrame = previous?.transformAt(playbackBeat, progress, reduceMotion);

    void trail(Path path, Matrix4? transform, Paint paint) {
      if (transform == null) {
        canvas.drawPath(path, paint);
      } else {
        canvas.drawPath(path.transform(transform.storage), paint);
      }
    }
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    void streak(double length, double width, Color color) {
      final start = distance - length;
      pen
        ..strokeWidth = width
        ..color = color;
      if (start < 0 && previous != null) {
        trail(
          previous.extractPath(previous.length + start, previous.length),
          previousFrame,
          pen,
        );
      }
      trail(strand.extractPath(math.max(0, start), distance), frame, pen);
    }

    final light = sheet.isDark ? sheet.signalInk : const Color(0xffff5145);
    streak(
      1.05,
      .145,
      sheet.isDark ? light.withValues(alpha: .75) : const Color(0xbfff403c),
    );
    streak(.72, .10, sheet.isDark ? light : const Color(0xffff9890));
    streak(.38, .065, const Color(0xfffff2df));
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        head,
        .32,
        [const Color(0xffffe7d2), light.withValues(alpha: .67), light.withValues(alpha: 0)],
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
