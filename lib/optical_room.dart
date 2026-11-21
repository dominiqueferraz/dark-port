import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'board_history.dart';
import 'drafting_annotations.dart';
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
import 'puzzle_console.dart';
import 'sheet_style.dart';
import 'splitter_blueprint.dart';
import 'workbench_part_mark.dart';

class _OpticPan extends PanGestureRecognizer {
  late bool Function(Offset) canPick;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canPick(event.localPosition) && super.isPointerAllowed(event);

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
    _apply(_replace(optic), (
      sourceBit: _data.sourceBit,
      storedBit: _data.storedBit,
      sent: false,
    ), cue);
  }

  void _apply(List<Optic> layout, OpticalData data, BoardCue cue) {
    _history.record(_snapshot);
    final previous = _level.hasData && !MediaQuery.disableAnimationsOf(context)
        ? (_held == null ? _trace : traceOptics(_level, _layout, data: _data))
        : null;
    final previousStoredBit = _data.storedBit;
    _layout = layout;
    _trace = traceOptics(_level, _layout, data: data);
    _data = _level.register?.capture(_trace, data) ?? data;
    _message = null;
    _stopTravel();
    Future<bool>? afterTravel;
    final travel = previous == null
        ? null
        : OpticalBitTravel.between(
            previous,
            _trace,
            previousStoredBit: previousStoredBit,
            replaySource: data.sent ? _level.registerSource : null,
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

  void _toggleBit() => setState(() {
    final bit = (_data.sourceBit ?? _level.laserBit)!.inverted();
    _apply(_layout, (
      sourceBit: bit,
      storedBit: _data.storedBit,
      sent: false,
    ), BoardCue.adjust);
  });

  void _send() => setState(() {
    if (_data.storedBit == null) {
      final register = _level.register!;
      _message = context.t(
        register.isPowered(_trace)
            ? 'The register is empty.'
            : 'Power the register to store a bit.',
      );
      GameAudio.play(context, BoardCue.reject);
      return;
    }
    _apply(_layout, (
      sourceBit: _data.sourceBit,
      storedBit: _data.storedBit,
      sent: true,
    ), BoardCue.adjust);
  });

  Optic? _hit(OpticalDeckGeometry geometry, Offset pointer) {
    Optic? nearest;
    var distance = double.infinity;
    final overTray = _level.hasTray && geometry.trayRect.contains(pointer);
    if (overTray && !_trayExpanded) return null;
    for (final optic in _layout) {
      if (optic.inTray != overTray) continue;
      if (optic.inTray) {
        if (_traySlot(geometry, optic).contains(pointer)) return optic;
        continue;
      }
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
    if (optic != null && !optic.inTray) _activate(optic);
  }

  void _pick(OpticalDeckGeometry geometry, Offset pointer) {
    if (!_canEdit) return;
    final optic = _hit(geometry, pointer);
    if (optic == null || !_level.canMove(optic)) return;
    setState(() {
      _stopTravel();
      _held = optic;
      _dropSpot = optic.inTray
          ? null
          : _level.snapAt(optic.position, maxDistance: 0);
      final center = optic.inTray
          ? _traySlot(geometry, optic).center
          : geometry.project(optic.position);
      _grabOffset = pointer - center;
      _validDrop = true;
      _message = null;
    });
  }

  void _move(OpticalDeckGeometry geometry, Offset pointer) {
    final held = _held;
    if (held == null) return;
    setState(() {
      final overTray =
          _level.canStow(held) && geometry.trayRect.contains(pointer);
      final position = geometry.unproject(pointer - _grabOffset!);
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
        data: (
          sourceBit: _data.sourceBit,
          storedBit: _data.storedBit,
          sent: false,
        ),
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
    final sockets = _layout.where((optic) => optic.fabricationSocket != null);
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
      feedback: _level.register == null ? _actionFeedback() : null,
    );
  }

  OpticalDeckGeometry _geometry(Size size) => OpticalDeckGeometry(
    _level,
    size,
    fill: widget.openWorkbench == null || context.sheet.playfield != null,
    trayExpanded: _trayExpanded,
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
            _OpticPan: GestureRecognizerFactoryWithHandlers<_OpticPan>(
              _OpticPan.new,
              (pan) {
                pan.dragStartBehavior = DragStartBehavior.down;
                pan.canPick = (position) =>
                    _canEdit && _hit(geometry, position)?.fixed == false;
                pan.onStart = (event) => _pick(geometry, event.localPosition);
                pan.onUpdate = (event) => _move(geometry, event.localPosition);
                pan.onEnd = (_) => _finishDrag();
                pan.onCancel = () => _finishDrag(cancel: true);
              },
            ),
          },
          child: Stack(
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
                  onToggleBit: _level.editableBit && _canEdit
                      ? _toggleBit
                      : null,
                  onSend: _canEdit ? _send : null,
                ),
              ),
              for (final optic in _layout)
                if (!optic.inTray) _semanticOptic(geometry, optic),
              if (_trayStock.isNotEmpty) _tray(context, geometry),
              if (_actionFeedback() case final feedback?
                  when _level.register != null)
                Positioned(
                  bottom: _level.hasTray
                      ? size.height - geometry.trayRect.top
                      : 0,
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

  Rect _traySlot(OpticalDeckGeometry geometry, Optic optic) {
    final tray = geometry.trayRect;
    final labelWidth = (tray.width * .22).clamp(43.0, 70.0);
    final index = _trayStock.indexWhere((part) => part.id == optic.id);
    final width = (tray.width - labelWidth) / _trayStock.length;
    return Rect.fromLTWH(
      tray.left + labelWidth + index * width,
      tray.top,
      width,
      tray.height,
    );
  }

  Widget _tray(BuildContext context, OpticalDeckGeometry geometry) {
    final tray = geometry.trayRect;
    final sheet = context.sheet;
    final preview = _validDrop && _held?.inTray == true;
    final labelWidth = _trayExpanded
        ? _traySlot(geometry, _trayStock.first).left - tray.left
        : tray.width;
    final stored = _layout.where((optic) => optic.inTray).length;
    final title = _trayExpanded || stored == 0
        ? context.t('Tray')
        : context.t('Tray ({count})', {'count': stored});
    return Positioned.fromRect(
      rect: tray,
      child: CustomPaint(
        key: const ValueKey('optical-tray'),
        painter: _TrayDrawing(
          sheet: sheet,
          labelWidth: labelWidth,
          slots: _trayExpanded ? _trayStock.length : 0,
          activeSlot: preview
              ? _trayStock.indexWhere((optic) => optic.id == _held!.id)
              : null,
        ),
        child: Stack(
          children: [
            SizedBox(
              width: labelWidth,
              height: tray.height,
              child: Semantics(
                expanded: _trayExpanded,
                child: Tooltip(
                  message: context.t(
                    _trayExpanded ? 'Collapse tray' : 'Expand tray',
                  ),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      alignment: _trayExpanded
                          ? Alignment.center
                          : Alignment.centerLeft,
                      foregroundColor: sheet.ink,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const RoundedRectangleBorder(),
                    ),
                    onPressed: _held == null
                        ? () => setState(() => _trayExpanded = !_trayExpanded)
                        : null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            title,
                            style: draftingLettering(12, spacing: .7),
                          ),
                          Icon(
                            _trayExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_up,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_trayExpanded)
              for (final original in _layout)
                if (original.id == _held?.id) ...[
                  if (preview) _trayPart(context, geometry, _held!),
                ] else if (original.inTray)
                  _trayPart(context, geometry, original),
          ],
        ),
      ),
    );
  }

  Widget _trayPart(
    BuildContext context,
    OpticalDeckGeometry geometry,
    Optic optic,
  ) {
    final reference = _level.opticPartLabel(optic.id);
    final slot = _traySlot(geometry, optic).shift(-geometry.trayRect.topLeft);
    void place() {
      final available = _level.freeSpots.where(
        (spot) => _level.canPlace(optic.at(spot.position), _layout),
      );
      final spot = nearestPlacementNode(optic.position, available);
      if (spot != null) setState(() => _commit(optic.at(spot.position)));
    }

    return Positioned.fromRect(
      rect: slot,
      child: Semantics(
        key: ValueKey('tray-part-${optic.id}'),
        label: '${context.t(optic.kind.label)} $reference',
        value: context.t('In tray'),
        customSemanticsActions: _canEdit
            ? {CustomSemanticsAction(label: context.t('Place on board')): place}
            : null,
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 42,
                height: 24,
                child: CustomPaint(
                  painter: _TrayReference(context.sheet, reference),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox.square(
                      dimension: 23,
                      child: OpticalPartSymbol.optic(
                        optic.kind,
                        turned: optic.turned,
                        fitted: optic.blueprint != null,
                        mark: optic.blueprint?.mark.icon,
                      ),
                    ),
                  ),
                ),
              ),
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
        if (_level.register?.input == index)
          _registerReading(index)
        else if (_level.wordMatcher case final matcher?
            when matcher.inputs.first == index)
          _wordMatcherReading(matcher)
        else if (!_level.internalInput(index))
          _receiverReading(index),
    ];
    final showTargetsFirst =
        _level.hasData ||
        _level.receivers.any((sensor) => sensor.requiredPower != null);
    final deployed = _layout.where((optic) => !optic.inTray);
    return DraftingPartsList(
      rows: [
        if (showTargetsFirst) ...receivers,
        for (final (index, antenna) in _level.antennas.indexed)
          _antennaReading(index, antenna),
        for (final optic in deployed)
          if (optic.converter != null) _opticRow(optic),
        for (final (index, source) in _level.sources.indexed)
          DraftingPartRow(
            compact: true,
            reference: _level.sourcePartLabel(index),
            name: context.t('LASER SOURCE'),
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
      state: portAngles ?? '',
      symbol: OpticalPartSymbol.optic(
        shown.kind,
        turned: shown.turned,
        fixed: shown.fixed,
        fitted: design != null,
        mark: design?.mark.icon,
      ),
    );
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

  Widget _registerReading(int index) {
    final powered = _level.register!.isPowered(_trace);
    final awaiting = _awaitingBit(index);
    final reading = awaiting ? _travel!.before : _trace;
    final stored = awaiting ? _travel!.previousStoredBit : _data.storedBit;
    return DraftingPartRow(
      key: const ValueKey('optical-register-reading'),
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
        inputBit: reading.receivedBit(index),
      ),
    );
  }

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
          '${_inputLabel(reading, index)} · ${powerReading(current, target: expected == null ? null : formatDraftingNumber(expected))}',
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
          (index) =>
              index != _level.register?.input && _trace.lit.contains(index),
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

/// A ruled title cell and clear registration corners mark the tray's slots.
class _TrayDrawing extends CustomPainter {
  const _TrayDrawing({
    required this.sheet,
    required this.labelWidth,
    required this.slots,
    required this.activeSlot,
  });

  final SheetStyle sheet;
  final double labelWidth;
  final int slots;
  final int? activeSlot;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = (Offset.zero & size).deflate(.6);
    final fill = Paint()..color = sheet.ink.withValues(alpha: .045);
    final rule = Paint()
      ..color = sheet.fineRule
      ..strokeWidth = .7
      ..style = PaintingStyle.stroke;
    canvas.drawRect(frame, fill);

    final title = Rect.fromLTRB(
      frame.left,
      frame.top,
      labelWidth,
      frame.bottom,
    );
    canvas.drawRect(title, fill..color = sheet.ink.withValues(alpha: .055));
    final preview = activeSlot != null;
    canvas.drawRect(frame, rule..color = preview ? sheet.ink : sheet.fineRule);
    if (slots == 0) return;
    canvas.drawLine(title.topRight, title.bottomRight, rule);

    final slotWidth = (size.width - labelWidth) / slots;
    for (var index = 0; index < slots; index++) {
      final slot = Rect.fromLTWH(
        labelWidth + index * slotWidth,
        0,
        slotWidth,
        size.height,
      ).deflate(5);
      if (slot.isEmpty) continue;
      final active = activeSlot == index;
      if (active) {
        canvas.drawRect(slot, fill..color = sheet.ink.withValues(alpha: .11));
      }
      rule
        ..color = active ? sheet.ink : sheet.fineRule.withValues(alpha: .65)
        ..strokeWidth = active ? 1.15 : .7;
      for (final (corner, dx, dy) in [
        (slot.topLeft, 1.0, 1.0),
        (slot.topRight, -1.0, 1.0),
        (slot.bottomLeft, 1.0, -1.0),
        (slot.bottomRight, -1.0, -1.0),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(corner.dx, corner.dy + 4 * dy)
            ..lineTo(corner.dx, corner.dy)
            ..lineTo(corner.dx + 4 * dx, corner.dy),
          rule,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrayDrawing old) =>
      sheet != old.sheet ||
      labelWidth != old.labelWidth ||
      slots != old.slots ||
      activeSlot != old.activeSlot;
}

class _TrayReference extends CustomPainter {
  const _TrayReference(this.sheet, this.reference);

  final SheetStyle sheet;
  final String reference;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    paintPartReference(
      canvas,
      label: reference,
      anchor: Offset(11.5, y),
      center: Offset(size.width - 7.5, y),
      reach: 11.5,
      radius: 6.5,
      sheet: sheet,
    );
  }

  @override
  bool shouldRepaint(_TrayReference old) =>
      sheet != old.sheet || reference != old.reference;
}
