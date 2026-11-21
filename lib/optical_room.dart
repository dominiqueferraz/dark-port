import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'board_history.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'fabrication_controls.dart';
import 'fabrication_socket.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_bit_travel.dart';
import 'optical_data.dart';
import 'optical_deck.dart';
import 'part_guide.dart';
import 'placement_nodes.dart';
import 'part_symbols.dart';
import 'parts_tray.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';
import 'splitter_blueprint.dart';
import 'workbench_part_mark.dart';

class _OpticPan extends PanGestureRecognizer {
  late bool Function(Offset) canPick;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canPick(event.position) && super.isPointerAllowed(event);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > computeHitSlop(kind, gestureSettings);
}

class OpticalRoom extends StatefulWidget {
  const OpticalRoom({
    super.key,
    required this.level,
    required this.layout,
    this.data = emptyOpticalData,
    required this.brief,
    required this.navigation,
    required this.onChange,
    this.revealedParts = const {},
    this.openWorkbench,
    this.otherSectionSolved = true,
    this.otherSectionParts = const {},
  });

  final OpticalLevel level;
  final List<Optic> layout;
  final OpticalData data;
  final PuzzleBrief brief;
  final PuzzleNavigation navigation;
  final void Function(List<Optic>, OpticalData, {Future<bool>? afterTravel})
  onChange;
  final Set<GuidePart> revealedParts;
  final Future<SplitterBlueprint?> Function(
    FabricationSocket<SplitterBlueprint>, {
    required bool insert,
  })?
  openWorkbench;
  final bool otherSectionSolved;
  final Set<GuidePart> otherSectionParts;

  @override
  State<OpticalRoom> createState() => _OpticalRoomState();
}

class _OpticalRoomState extends State<OpticalRoom>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  OpticalLevel get _level => widget.level;
  final _surface = GlobalKey();
  final _traySurface = GlobalKey();
  RenderBox get _boardBox =>
      _surface.currentContext!.findRenderObject()! as RenderBox;
  late List<Optic> _layout = List.unmodifiable(widget.layout);
  late final _trayStock = _level.initial.where(_level.canStow).toList();
  late OpticalData _data = widget.data;
  late OpticalTrace _trace = traceOptics(_level, _layout, data: _data);
  final _history = BoardHistory<(List<Optic>, OpticalData)>();
  late final _travelTime = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _travel = null);
        if (widget.otherSectionSolved && _opened) {
          GameAudio.play(context, BoardCue.solved);
        }
      }
    });
  OpticalBitTravel? _travel;
  (List<Optic>, OpticalData) get _snapshot => (_layout, _data);
  Optic? _held;
  GridSpot? _dropSpot;
  Offset? _grabOffset;
  var _validDrop = false;
  var _trayExpanded = true;
  bool get _opened => _held == null && _trace.solves(_level);
  bool get _alarmFailed => _held == null && _trace.interruptsAlarm(_level);
  bool get _canEdit => _held == null && !_opened && !_alarmFailed;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _travelTime.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _held != null) {
      _finishDrag(cancel: true);
    }
  }

  void _persist({Future<bool>? afterTravel}) =>
      widget.onChange(_layout, _data, afterTravel: afterTravel);

  void _stopTravel() {
    _travel = null;
    _travelTime.stop();
  }

  void _reset() {
    setState(() {
      _stopTravel();
      _history.record(_snapshot);
      _layout = List.unmodifiable(_level.initial);
      _data = _level.initialData;
      _held = null;
      _dropSpot = null;
      _grabOffset = null;
      _validDrop = false;
      _trayExpanded = true;
      _message = null;
      _trace = traceOptics(_level, _layout, data: _data);
      _persist();
      GameAudio.play(context, BoardCue.adjust);
    });
  }

  List<Optic> _replace(Optic optic) => List.unmodifiable(
    _layout.map((other) => other.id == optic.id ? optic : other),
  );

  void _commit(Optic optic, [BoardCue cue = BoardCue.place]) {
    _apply(_replace(optic), _data.edited(), cue);
  }

  void _apply(
    List<Optic> layout,
    OpticalData data,
    BoardCue cue, {
    bool replay = false,
  }) {
    _history.record(_snapshot);
    final previous = _level.hasData && !MediaQuery.disableAnimationsOf(context)
        ? (_held == null ? _trace : traceOptics(_level, _layout, data: _data))
        : null;
    final previousMemory = _data.memory;
    _layout = layout;
    _trace = traceOptics(_level, _layout, data: data);
    _data = _level.capture(_trace, data);
    _message = null;
    _stopTravel();
    Future<bool>? afterTravel;
    final travel = previous == null
        ? null
        : OpticalBitTravel.between(
            previous,
            _trace,
            previousMemory: previousMemory,
            replaySources: replay
                ? Iterable.generate(
                    _level.registers.length,
                    (index) => _level.registerSourceStart + index,
                  )
                : const [],
          );
    if (travel != null) {
      _travel = travel;
      _travelTime.duration = travel.duration;
      afterTravel = _travelTime
          .forward(from: 0)
          .orCancel
          .then(
            (_) => true,
            onError: (Object error) {
              if (error is TickerCanceled) return false;
              throw error;
            },
          );
    }
    _persist(afterTravel: afterTravel);
    GameAudio.play(context, cue);
    if (_trace.interruptsAlarm(_level)) {
      GameAudio.play(context, BoardCue.alarm);
    } else if (afterTravel == null &&
        widget.otherSectionSolved &&
        _trace.solves(_level)) {
      GameAudio.play(context, BoardCue.solved);
    }
  }

  void _restore((List<Optic>, OpticalData) snapshot) => setState(() {
    _stopTravel();
    _layout = snapshot.$1;
    _data = snapshot.$2;
    _trace = traceOptics(_level, _layout, data: _data);
    _message = null;
    _persist();
    GameAudio.play(context, BoardCue.adjust);
  });

  void _toggleSource() => setState(() {
    final current = _data.source ?? _level.laserPayload!;
    final next = switch (current) {
      final OpticalBit bit => bit.inverted(),
      final OpticalWord word =>
        word == _level.alternateWord
            ? _level.laserPayload!
            : _level.alternateWord!,
    };
    _apply(_layout, _data.changeSource(next), BoardCue.adjust);
  });

  void _switchSelector() => setState(() {
    _apply(_layout, _data.switchSelector(), BoardCue.adjust);
  });

  void _send() => setState(() {
    if (_data.memory.isEmpty) {
      _message = context.t(
        _level.registers.any((register) => register.isPowered(_trace))
            ? 'The register is empty.'
            : _level.registers.any((register) => register.width == 4)
            ? 'Power the register to store a word.'
            : 'Power the register to store a bit.',
      );
      GameAudio.play(context, BoardCue.reject);
      return;
    }
    final next = _level.send(_layout, _data);
    final accepted = next.acceptedSends > _data.acceptedSends;
    _apply(_layout, next, BoardCue.adjust, replay: true);
    if (_level.sendSteps.isNotEmpty && !accepted) {
      _message = context.t('Send did not match the next step.');
    }
  });

  Optic? _hit(OpticalDeckGeometry geometry, Offset pointer) {
    Optic? nearest;
    var distance = double.infinity;
    for (final optic in _layout) {
      if (optic.inTray) continue;
      final center = geometry.project(optic.position);
      final delta = (center - pointer).distance;
      if (delta <= 24 && delta < distance) {
        nearest = optic;
        distance = delta;
      }
    }
    return nearest;
  }

  void _rotate(Optic optic) {
    if (!_canEdit || !optic.canTurn) return;
    setState(() => _commit(optic.rotate(), BoardCue.turn));
  }

  void _activate(Optic optic) {
    if (optic.fabricationSocket != null && optic.blueprint == null) {
      _fitBlueprint(optic);
    } else {
      _rotate(optic);
    }
  }

  Future<void> _fitBlueprint(Optic optic, {bool insert = true}) async {
    final socket = optic.fabricationSocket;
    if (!_canEdit || socket == null) return;
    final design = await widget.openWorkbench?.call(socket, insert: insert);
    if (!mounted ||
        !_canEdit ||
        design == null ||
        !socket.accepts(design) ||
        design == optic.blueprint) {
      return;
    }
    setState(() => _commit(optic.fit(design)));
  }

  void _tap(OpticalDeckGeometry geometry, Offset pointer) {
    final optic = _hit(geometry, pointer);
    if (optic != null) _activate(optic);
  }

  GestureRecognizerFactory<_OpticPan> _pan(
    Optic? Function(Offset global) pick,
  ) => GestureRecognizerFactoryWithHandlers<_OpticPan>(_OpticPan.new, (pan) {
    pan.dragStartBehavior = DragStartBehavior.down;
    pan.canPick = (global) => _canEdit && pick(global)?.fixed == false;
    pan.onStart = (event) {
      if (pick(event.globalPosition) case final optic?) {
        _pick(optic, event.globalPosition);
      }
    };
    pan.onUpdate = (event) => _move(event.globalPosition);
    pan.onEnd = (_) => _finishDrag();
    pan.onCancel = () => _finishDrag(cancel: true);
  });

  void _pick(Optic optic, Offset global) {
    if (!_canEdit || !_level.canMove(optic)) return;
    final board = _boardBox;
    final geometry = _geometry(board.size);
    setState(() {
      _stopTravel();
      _held = optic;
      _dropSpot = optic.inTray
          ? null
          : _level.snapAt(optic.position, maxDistance: 0);
      _grabOffset = optic.inTray
          ? Offset.zero
          : board.globalToLocal(global) - geometry.project(optic.position);
      _validDrop = true;
      _message = null;
    });
  }

  void _move(Offset global) {
    final held = _held;
    if (held == null) return;
    final board = _boardBox;
    final geometry = _geometry(board.size);
    final tray = _traySurface.currentContext?.findRenderObject();
    final overTray =
        _level.canStow(held) &&
        tray is RenderBox &&
        (Offset.zero & tray.size).contains(tray.globalToLocal(global));
    final onBoard = BoardViewport.containsPointer(
      _surface.currentContext!,
      global,
    );
    setState(() {
      final position = onBoard
          ? geometry.unproject(board.globalToLocal(global) - _grabOffset!)
          : null;
      final spot = overTray || position == null
          ? null
          : _level.snapAt(position, maxDistance: _level.tileSize / 2);
      _dropSpot = spot;
      final move = overTray
          ? held.at(held.position, inTray: true)
          : spot == null
          ? null
          : held.at(spot.position);
      _validDrop = move != null && (overTray || _level.canPlace(move, _layout));
      if (move != null) {
        _held = move;
      } else if (position != null && _level.floor.containsPoint(position)) {
        _held = held.at(position);
      }
      _trace = traceOptics(
        _level,
        _validDrop
            ? _replace(move!)
            : _layout.where((optic) => optic.id != held.id).toList(),
        data: _data.edited(),
      );
    });
  }

  void _finishDrag({bool cancel = false}) {
    final held = _held;
    if (held == null) return;
    final original = _layout.firstWhere((optic) => optic.id == held.id);
    setState(() {
      final changed =
          held.inTray != original.inTray ||
          (!held.inTray && held.position.distanceTo(original.position) > 1e-8);
      if (!cancel && _validDrop && changed) {
        _commit(
          held.inTray ? original.at(original.position, inTray: true) : held,
        );
      } else {
        _trace = traceOptics(_level, _layout, data: _data);
        if (!cancel && !_validDrop) {
          _message = context.t(
            'Drag until a placement ring appears, then release.',
          );
          GameAudio.play(context, BoardCue.reject);
        }
      }
      _held = null;
      _dropSpot = null;
      _grabOffset = null;
      _validDrop = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final idle = _held == null;
    final sockets = _layout.where(
      (optic) => !optic.inTray && optic.fabricationSocket != null,
    );
    return PuzzleConsole(
      brief: widget.brief,
      navigation: widget.navigation,
      tools: ConsoleTools(
        onUndo: idle && _history.canUndo
            ? () => _restore(_history.undo(_snapshot))
            : null,
        onRedo: idle && _history.canRedo
            ? () => _restore(_history.redo(_snapshot))
            : null,
        onReset: idle ? _reset : null,
      ),
      playfield: _playfield(),
      tray: _trayStock.isEmpty ? null : _tray(),
      readings: AnimatedBuilder(
        animation: _travelTime,
        builder: (context, _) => _partsList(),
      ),
      fabrication: sockets.isEmpty || widget.openWorkbench == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                for (final optic in sockets)
                  FabricationControls(
                    label: sockets.length > 1
                        ? _level.opticPartLabel(optic.id)
                        : null,
                    empty: optic.blueprint == null,
                    onWorkbench: _canEdit
                        ? () => _fitBlueprint(optic, insert: false)
                        : null,
                    onInsert: _canEdit ? () => _fitBlueprint(optic) : null,
                  ),
              ],
            ),
      canLeave: idle && (!_opened || _travel == null),
      onHelp: () => showPartGuide(
        context,
        puzzleParts: {
          ...opticalGuideParts(_level),
          ...widget.otherSectionParts,
        },
        revealedParts: widget.revealedParts,
      ),
      failureMessage: !_alarmFailed
          ? null
          : _history.canUndo
          ? context.t('Alarm line interrupted. Undo or reset to try again.')
          : context.t('Alarm line interrupted. Reset the room to try again.'),
      feedback: _level.registers.isEmpty ? _actionFeedback() : null,
    );
  }

  OpticalDeckGeometry _geometry(Size size) => OpticalDeckGeometry(
    _level,
    size,
    fill: widget.openWorkbench == null || context.sheet.playfield != null,
  );

  Widget _playfield() => DraftingPlayfield(
    builder: (context, size) {
      final geometry = _geometry(size);
      return Listener(
        // Flutter reports a cancelled, accepted pan through onPanEnd.
        onPointerCancel: (_) => _finishDrag(cancel: true),
        child: RawGestureDetector(
          key: const ValueKey('optical-deck'),
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          gestures: {
            TapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new,
                  (tap) =>
                      tap.onTapUp = (event) =>
                          _tap(geometry, event.localPosition),
                ),
            _OpticPan: _pan((global) {
              return _hit(geometry, _boardBox.globalToLocal(global));
            }),
          },
          child: Stack(
            key: _surface,
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _travelTime,
                builder: (context, _) => OpticalDeck(
                  geometry: geometry,
                  layout: _layout,
                  trace: _trace,
                  held: _held,
                  dropSpot: _dropSpot,
                  validDrop: _validDrop,
                  opened: _opened,
                  data: _data,
                  travel: _travel,
                  travelProgress: _travelTime.value,
                  onToggleBit:
                      (_level.editableBit || _level.alternateWord != null) &&
                          _canEdit
                      ? _toggleSource
                      : null,
                  onSwitchSelector: _level.selector != null && _canEdit
                      ? _switchSelector
                      : null,
                  onSend: _canEdit ? _send : null,
                ),
              ),
              for (final optic in _layout)
                if (!optic.inTray) _semanticOptic(geometry, optic),
              if (_actionFeedback() case final feedback?
                  when _level.registers.isNotEmpty)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Center(child: feedback),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _tray() {
    final preview = _validDrop && _held?.inTray == true;
    return PartsTray(
      key: _traySurface,
      expanded: _trayExpanded,
      onToggle: _held == null
          ? () => setState(() => _trayExpanded = !_trayExpanded)
          : null,
      storedCount: _layout.where((optic) => optic.inTray).length,
      previewSlot: preview
          ? _trayStock.indexWhere((part) => part.id == _held!.id)
          : null,
      parts: [
        for (final optic in _trayStock)
          if (_layout.firstWhere((part) => part.id == optic.id) case final part
              when part.inTray || (preview && part.id == _held!.id))
            _trayPart(part)
          else
            null,
      ],
    );
  }

  Widget _trayPart(Optic optic) {
    final held = _held;
    final hidden = optic.id == held?.id && (!_validDrop || !held!.inTray);
    void place() {
      final available = _level.freeSpots.where(
        (spot) => _level.canPlace(optic.at(spot.position), _layout),
      );
      final spot = nearestPlacementNode(optic.position, available);
      if (spot != null) setState(() => _commit(optic.at(spot.position)));
    }

    return Listener(
      onPointerCancel: (_) => _finishDrag(cancel: true),
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {_OpticPan: _pan((_) => optic.inTray ? optic : null)},
        child: Opacity(
          opacity: hidden ? 0 : 1,
          child: TrayPart(
            key: ValueKey('tray-part-${optic.id}'),
            name: optic.kind.label,
            reference: _level.opticPartLabel(optic.id),
            onPlace: _canEdit ? place : null,
            symbol: OpticalPartSymbol.optic(
              optic.kind,
              turned: optic.turned,
              fitted: optic.blueprint != null,
              mark: optic.blueprint?.mark.icon,
            ),
          ),
        ),
      ),
    );
  }

  bool _awaitingBit(int index) {
    final travel = _travel;
    return travel != null &&
        travel.approaching(index, travel.position(_travelTime.value));
  }

  String _inputLabel(OpticalTrace reading, int index) => context.t(
    !reading.lit.contains(index)
        ? 'Quiet'
        : reading.receivedPayload(index)?.label ?? 'No data',
  );

  Widget _partsList() {
    final receivers = [
      for (var index = 0; index < _level.receivers.length; index++)
        if (_level.registerFor(index) case final register?
            when register.input == index)
          _registerReading(register)
        else if (_level.selector?.input == index)
          _selectorReading()
        else if (_level.wordMatcher case final matcher?
            when matcher.inputs.first == index)
          _wordMatcherReading(matcher)
        else if (_level.unpacker case final unpacker?
            when unpacker.input == index)
          _unpackerReading(unpacker)
        else if (_level.gates.where((gate) => gate.a == index).firstOrNull
            case final gate?)
          _gateReading(gate)
        else if (!_level.internalInput(index))
          _receiverReading(index),
    ];
    final showTargetsFirst =
        _level.hasData ||
        _level.receivers.any((sensor) => sensor.requiredPower != null);
    final deployed = _layout.where((optic) => !optic.inTray);
    final caseGate = _level.gates.firstOrNull;
    return DraftingPartsList(
      rows: [
        if (showTargetsFirst) ...receivers,
        if (_level.sendSteps.isNotEmpty) _sendHistory(),
        if (_trace.caseResults.isNotEmpty)
          DraftingPartRow(
            compact: true,
            reference: '',
            name: context.t('Input cases'),
            state: context.t('{passed} of {total} pass', {
              'passed':
                  '${_trace.caseResults.where((passed) => passed).length}',
              'total': '${_trace.caseResults.length}',
            }),
            symbol: caseGate == null
                ? const OpticalPartSymbol.receiver()
                : OpticalGateSymbol(caseGate.logic),
          ),
        for (final (index, antenna) in _level.antennas.indexed)
          _antennaReading(index, antenna),
        for (final optic in deployed)
          if (optic.converter != null) _opticRow(optic),
        for (final (index, source) in _level.sources.indexed)
          DraftingPartRow(
            compact: true,
            reference: _level.sourcePartLabel(index),
            name: source.payload is OpticalWord
                ? context.t('Word source')
                : context.t('LASER SOURCE'),
            state: [
              powerReading(source.power),
              if (_trace.sourcePayloads[index] case final bit?) bit.label,
            ].join(' · '),
            symbol: const OpticalPartSymbol.source(),
          ),
        for (final optic in deployed)
          if (optic.converter == null) _opticRow(optic),
        if (!showTargetsFirst) ...receivers,
      ],
    );
  }

  Widget _opticRow(Optic optic) {
    final shown = optic.id == _held?.id ? _held! : optic;
    if (shown.converter case final converter?) {
      return _converterReading(shown, converter);
    }
    final design = shown.blueprint;
    final kind = design == null || design.mark.name.isEmpty
        ? context.t(design?.partName ?? optic.kind.label).toUpperCase()
        : design.partName;
    final emptySocket = shown.fabricationSocket != null && design == null;
    final portAngles = design == null
        ? null
        : (shown.turned ? design.mirrored : design).label;
    return DraftingPartRow(
      key: ValueKey('optic-reading-${shown.id}'),
      compact: true,
      reference: _level.opticPartLabel(shown.id),
      name: emptySocket ? context.t('WORKBENCH SOCKET') : kind,
      state: shown.kind == OpticKind.repeater
          ? _repeaterReading(shown)
          : portAngles ?? '',
      symbol: OpticalPartSymbol.optic(
        shown.kind,
        turned: shown.turned,
        fixed: shown.fixed,
        fitted: design != null,
        mark: design?.mark.icon,
      ),
    );
  }

  String _repeaterReading(Optic optic) {
    final output = _trace.repeaterOutputs[optic.id];
    return output == null
        ? context.t(_trace.opticalLoop ? 'Optical loop' : 'Quiet')
        : '${output.label} · 2 × 40 u';
  }

  Widget _converterReading(Optic optic, OpticalConverter converter) {
    final reading = _trace.converterInputs[optic.id];
    final status = reading?.status ?? ConverterReception.quiet;
    final input = reading?.power ?? 0;
    final received = reading?.source;
    final expected = converter.requiredSource;
    final details = [
      context.t(status.label),
      context.t('Channel {channel}', {'channel': converter.channel}),
      if (expected != null)
        context.t('Requires laser {laser}', {'laser': expected}),
      if (received != null && _level.additionalSources.isNotEmpty)
        context.t('Received laser {laser}', {'laser': received}),
      if (converter.power case final required?)
        context.t('Input target {power} u', {
          'power': formatDraftingNumber(required),
        }),
    ].join(' · ');
    return DraftingPartRow(
      compact: true,
      key: ValueKey('converter-reading-${optic.id}'),
      reference: _level.opticPartLabel(optic.id),
      name: [
        context.t('CONVERTER · CH {channel}', {'channel': converter.channel}),
        if (expected != null)
          context.t('Laser {label}', {'label': expected}).toUpperCase(),
      ].join(' · '),
      state: context.t('{reading} IN', {'reading': powerReading(input)}),
      status: details,
      tone: switch (status) {
        ConverterReception.accepted => PartTone.lit,
        ConverterReception.quiet => PartTone.plain,
        _ => PartTone.warning,
      },
      symbol: ConverterSymbol(
        transmitting: status == ConverterReception.accepted,
        fixed: optic.fixed,
      ),
    );
  }

  Widget _antennaReading(int index, OpticalAntenna antenna) {
    final reading = _trace.radioReadings[index];
    final accepted = antenna.mustBeQuiet
        ? reading.power == 0
        : reading.status == RadioReception.accepted;
    final diagnostic = [
      context.t(
        antenna.mustBeQuiet && !accepted
            ? 'Signal detected'
            : reading.status.label,
      ),
      if (reading.hop case final hop?) ...[
        context.t('{distance} of {reach} grid steps', {
          'distance': formatDraftingNumber(reading.distance!),
          'reach': formatDraftingNumber(hop.reach),
        }),
        if (hop.channel != antenna.channel)
          context.t('Received channel {channel}', {'channel': hop.channel}),
      ],
    ].join(' · ');
    final power = reading.power;
    final target = formatDraftingNumber(antenna.minimum);
    return Semantics(
      key: ValueKey('optical-antenna-$index'),
      container: true,
      label: context.t(
        antenna.mustBeQuiet
            ? '{label}. Channel {channel}. Keep quiet.'
            : '{label}. Channel {channel}. Target at least {target} units.',
        {
          'label': context.t(antenna.label),
          'channel': antenna.channel,
          'target': target,
        },
      ),
      value: context.t('{power} units. {diagnostic}.', {
        'power': power,
        'diagnostic': diagnostic,
      }),
      excludeSemantics: true,
      child: DraftingPartRow(
        compact: true,
        reference: _level.antennaPartLabel(index),
        name:
            '${context.t(antenna.label).toUpperCase()} · ${context.t('CH {channel}', {'channel': antenna.channel})}',
        state: powerReading(
          power,
          target: antenna.mustBeQuiet ? '0' : '≥\u00a0$target',
        ),
        status: diagnostic,
        tone: accepted
            ? PartTone.lit
            : reading.status == RadioReception.quiet
            ? PartTone.plain
            : PartTone.warning,
        symbol: OpticalAntennaSymbol(lit: !antenna.mustBeQuiet && accepted),
      ),
    );
  }

  Widget _registerReading(OpticalRegister register) {
    final index = register.input;
    final powered = register.isPowered(_trace);
    final awaiting = _awaitingBit(index);
    final reading = awaiting ? _travel!.before : _trace;
    final stored = (awaiting ? _travel!.previousMemory : _data.memory)[index];
    return DraftingPartRow(
      key: index == 0
          ? const ValueKey('optical-register-reading')
          : ValueKey('optical-register-reading-$index'),
      compact: true,
      reference: _level.receiverPartLabel(index),
      name: context.t('Register'),
      state: [
        context.t('Input {bit}', {'bit': _inputLabel(reading, index)}),
        context.t('Stored {bit}', {'bit': context.t(stored?.label ?? 'Empty')}),
      ].join(' · '),
      symbol: OpticalRegisterSymbol(
        powered: powered,
        ready: stored != null,
        inputBit: register.indicator(reading),
      ),
    );
  }

  Widget _selectorReading() => DraftingPartRow(
    compact: true,
    reference: _level.receiverPartLabel(_level.selector!.input),
    name: context.t('Optical selector'),
    state: context.t(_data.selectorB ? 'Route B' : 'Route A'),
    symbol: OpticalSelectorSymbol(routeB: _data.selectorB),
  );

  Widget _sendHistory() => DraftingPartRow(
    key: const ValueKey('optical-send-history'),
    compact: true,
    reference: '',
    name: context.t('Accepted sends'),
    state: [
      for (final (index, step) in _level.sendSteps.indexed)
        '${index < _data.acceptedSends ? '✓' : '○'} ${step.routeB ? 'B' : 'A'}',
      if (_data.sent)
        context.t(_data.sentToB ? 'Latest send B' : 'Latest send A'),
    ].join(' · '),
    symbol: const OpticalRegisterSymbol(),
  );

  Widget _wordMatcherReading(OpticalWordMatcher matcher) {
    final inputs = [
      for (final input in matcher.inputs)
        (_awaitingBit(input) ? _travel!.before : _trace).receivedPayload(input),
    ];
    return DraftingPartRow(
      compact: true,
      reference: _level.receiverPartLabel(matcher.inputs.first),
      name: context.t('Word matcher'),
      state: context.t('{status} · Needs {bit}', {
        'status': OpticalWord.reading(inputs),
        'bit': matcher.target.label,
      }),
      symbol: OpticalWordMatcherSymbol(inputs: inputs, target: matcher.target),
      tone: OpticalWord.pack(inputs) == matcher.target
          ? PartTone.lit
          : PartTone.plain,
    );
  }

  Widget _unpackerReading(OpticalUnpacker unpacker) {
    final reading = _awaitingBit(unpacker.input) ? _travel!.before : _trace;
    final input = reading.receivedPayload(unpacker.input);
    final outputs = reading.unpackedLanes(_level);
    final detail = reading.opticalLoop
        ? 'Optical loop'
        : input is OpticalBit && input.isValue
        ? 'Wrong width'
        : null;
    return DraftingPartRow(
      key: const ValueKey('optical-unpacker-reading'),
      compact: true,
      reference: _level.receiverPartLabel(unpacker.input),
      name: context.t('Four-bit unpacker'),
      state: [
        context.t('Input {value}', {
          'value': _inputLabel(reading, unpacker.input),
        }),
        context.t('Outputs {value}', {'value': OpticalWord.reading(outputs)}),
        if (outputs.any((lane) => lane != null)) powerReading(unpacker.power),
      ].join(' · '),
      status: detail == null ? null : context.t(detail),
      symbol: OpticalUnpackerSymbol(outputs: outputs),
      tone: outputs.any((lane) => lane != null) ? PartTone.lit : PartTone.plain,
    );
  }

  Widget _gateReading(OpticalGate gate) {
    final a = _awaitingBit(gate.a) ? _travel!.before : _trace;
    final b = _awaitingBit(gate.b) ? _travel!.before : _trace;
    final output = (identical(a, b) ? a : _travel!.before).gateOutputs[gate.a];
    return DraftingPartRow(
      compact: true,
      reference: _level.receiverPartLabel(gate.a),
      name: context.t(gate.label),
      state:
          'A ${_inputLabel(a, gate.a)} · B ${_inputLabel(b, gate.b)} → ${output?.label ?? context.t('Quiet')}',
      status: _trace.opticalLoop ? context.t('Optical loop') : null,
      symbol: OpticalGateSymbol(gate.logic),
      tone: output == null ? PartTone.plain : PartTone.lit,
    );
  }

  Widget _receiverReading(int index) {
    final receiver = _level.receivers[index];
    if (receiver.requiredPayload case final bit?) {
      return _matcherReading(index, receiver, bit);
    }
    final lit = _trace.lit.contains(index);
    final alarm = _level.alarms.contains(index);
    final mustBeDark = _level.dark.contains(index);
    final current = _trace.receivedPower(index) * 100;
    final power = receiver.requiredPower;
    final target = mustBeDark
        ? '0'
        : power == null
        ? '>0'
        : formatDraftingNumber(power);
    final onTarget = _trace.meetsGoal(_level, index);
    return Semantics(
      key: ValueKey('optical-goal-$index'),
      container: true,
      label: context.t('{label}. Target {target}.', {
        'label': context.t(receiver.label),
        'target': mustBeDark
            ? context.t('dark')
            : power == null
            ? context.t('lit')
            : context.t('{power} light units', {'power': target}),
      }),
      value: context.t('{light}, {state}', {
        'light': context.t('{power} light units', {
          'power': formatDraftingNumber(current),
        }),
        'state': context.t(lit ? 'lit' : 'dark'),
      }),
      excludeSemantics: true,
      child: DraftingPartRow(
        compact: true,
        reference: _level.receiverPartLabel(index),
        name: [
          context.t(receiver.label).toUpperCase(),
          if (alarm && !receiver.label.toLowerCase().contains('alarm'))
            context.t('(ALARM)'),
        ].join(' '),
        state: powerReading(current, target: target),
        status: mustBeDark && lit ? context.t('Guard lit') : null,
        symbol: OpticalPartSymbol.receiver(lit: lit, alarm: alarm),
        tone: onTarget
            ? (alarm ? PartTone.alarmLit : PartTone.lit)
            : alarm || mustBeDark
            ? PartTone.warning
            : PartTone.plain,
      ),
    );
  }

  Widget _matcherReading(
    int index,
    OpticalReceiver receiver,
    OpticalPayload target,
  ) {
    final expected = receiver.requiredPower;
    final minimum = receiver.minimumPower;
    final targetPower = expected != null
        ? formatDraftingNumber(expected)
        : minimum == null
        ? null
        : '≥${formatDraftingNumber(minimum)}';
    final reading = _awaitingBit(index) ? _travel!.before : _trace;
    final current = reading.receivedPower(index) * 100;
    final received = reading.receivedPayload(index);
    final matcher = reading.matcherState(_level, index);
    final accepted = matcher == MatcherState.accepted;
    final detail = context.t(
      accepted
          ? 'Accepted'
          : !reading.lit.contains(index)
          ? 'Quiet'
          : received == null
          ? 'No data'
          : received == OpticalBit.conflict
          ? OpticalBit.conflict.label
          : received.width != target.width
          ? 'Wrong width'
          : received != target
          ? (target is OpticalWord ? 'Wrong word' : 'Wrong bit')
          : 'Wrong strength',
    );
    final status = context.t('{status} · Needs {bit}', {
      'status': detail,
      'bit': target.label,
    });
    return DraftingPartRow(
      key: ValueKey('optical-goal-$index'),
      compact: true,
      reference: _level.receiverPartLabel(index),
      name: '${context.t(receiver.label)}\n$status',
      state:
          '${_inputLabel(reading, index)} · ${powerReading(current, target: targetPower)}',
      symbol: OpticalPartSymbol.receiver(power: current, matcher: matcher),
      tone: accepted ? PartTone.lit : PartTone.plain,
    );
  }

  Widget? _actionFeedback() {
    final alarmAtRisk =
        _held != null && _validDrop && _trace.interruptsAlarm(_level);
    final guardLit =
        _message == null &&
        _level.dark.any(
          (index) => !_level.internalInput(index) && _trace.lit.contains(index),
        );
    final message = alarmAtRisk
        ? context.t('This placement would cut power to the alarm.')
        : guardLit
        ? context.t('A lit guard blocks completion.')
        : _message;
    if (_alarmFailed || message == null) return null;
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: draftingLettering(
          12,
          spacing: .2,
          color: alarmAtRisk || guardLit
              ? context.sheet.stamp
              : context.sheet.ink,
        ),
      ),
    );
  }

  Widget _semanticOptic(OpticalDeckGeometry geometry, Optic optic) {
    final p = geometry.project(optic.position);
    final reference = _level.opticPartLabel(optic.id);
    final converter = optic.converter;
    final emptySocket =
        optic.fabricationSocket != null && optic.blueprint == null;
    final moves = <CustomSemanticsAction, VoidCallback>{};
    if (_canEdit && _level.canMove(optic)) {
      if (_level.canStow(optic)) {
        moves[CustomSemanticsAction(label: context.t('Return to tray'))] = () =>
            setState(() => _commit(optic.at(optic.position, inTray: true)));
      }
      for (final (label, dx, dy) in [
        ('left', -1, 0),
        ('right', 1, 0),
        ('up', 0, 1),
        ('down', 0, -1),
      ]) {
        final available = _level.freeSpots.where((spot) {
          final offset = spot.position - optic.position;
          final along = offset.x * dx + offset.y * dy;
          final across = (offset.x * dy - offset.y * dx).abs();
          return along > 1e-9 &&
              along >= across &&
              _level.canPlace(optic.at(spot.position), _layout);
        });
        if (nearestPlacementNode(optic.position, available) case final spot?) {
          moves[CustomSemanticsAction(
            label: context.t('Move {direction}', {
              'direction': context.t(label),
            }),
          )] = () =>
              setState(() => _commit(optic.at(spot.position)));
        }
      }
    }
    return Positioned(
      left: p.dx - 22,
      top: p.dy - 22,
      width: 44,
      height: 44,
      child: Semantics(
        label: converter != null
            ? context.t('Converter {converter}, channel {channel}', {
                'converter': reference,
                'channel': converter.channel,
              })
            : optic.blueprint != null
            ? optic.blueprint!.mark.nameOr(context.t(optic.blueprint!.partName))
            : optic.fixed
            ? context.t('Fixed {part}', {
                'part': context.t(optic.kind.label).toLowerCase(),
              })
            : '${context.t(optic.kind.label)} $reference',
        button: optic.canTurn || emptySocket,
        hint: emptySocket
            ? context.t('Insert fabricated part')
            : optic.canTurn
            ? context.t('Rotate')
            : null,
        onTap: (optic.canTurn || emptySocket) && _canEdit
            ? () => _activate(optic)
            : null,
        customSemanticsActions: moves,
        child: const SizedBox.expand(),
      ),
    );
  }
}
