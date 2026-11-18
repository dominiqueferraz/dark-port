import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'board_history.dart';
import 'drafting_controls.dart';
import 'drafting_grid.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'fabrication_controls.dart';
import 'fabrication_socket.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_deck.dart';
import 'part_guide.dart';
import 'placement_nodes.dart';
import 'part_symbols.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';
import 'splitter_blueprint.dart';
import 'workbench_part_mark.dart';

class OpticalRoom extends StatefulWidget {
  const OpticalRoom({
    super.key,
    required this.level,
    required this.layout,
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
  final PuzzleBrief brief;
  final PuzzleNavigation navigation;
  final ValueChanged<List<Optic>> onChange;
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

class _OpticalRoomState extends State<OpticalRoom> with WidgetsBindingObserver {
  OpticalLevel get _level => widget.level;
  late List<Optic> _layout = List.unmodifiable(widget.layout);
  late OpticalTrace _trace = traceOptics(_level, _layout);
  final _history = BoardHistory<List<Optic>>();
  Optic? _held;
  GridSpot? _dropSpot;
  Offset? _grabOffset;
  var _validDrop = false;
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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _held != null) {
      _finishDrag(cancel: true);
    }
  }

  void _persist() => widget.onChange(_layout);

  void _reset() {
    setState(() {
      _history.record(_layout);
      _layout = List.unmodifiable(_level.initial);
      _held = null;
      _dropSpot = null;
      _grabOffset = null;
      _validDrop = false;
      _message = null;
      _trace = traceOptics(_level, _layout);
      _persist();
      GameAudio.play(context, BoardCue.adjust);
    });
  }

  List<Optic> _replace(Optic optic) => List.unmodifiable(
    _layout.map((other) => other.id == optic.id ? optic : other),
  );

  void _commit(Optic optic, [BoardCue cue = BoardCue.place]) {
    _history.record(_layout);
    _layout = _replace(optic);
    _trace = traceOptics(_level, _layout);
    _message = null;
    _persist();
    GameAudio.play(context, cue);
    if (_trace.interruptsAlarm(_level)) {
      GameAudio.play(context, BoardCue.alarm);
    } else if (widget.otherSectionSolved && _trace.solves(_level)) {
      GameAudio.play(context, BoardCue.solved);
    }
  }

  void _restore(List<Optic> layout) => setState(() {
    _layout = layout;
    _trace = traceOptics(_level, _layout);
    _message = null;
    _persist();
    GameAudio.play(context, BoardCue.adjust);
  });

  Optic? _hit(OpticalDeckGeometry geometry, Offset pointer) {
    Optic? nearest;
    var distance = double.infinity;
    for (final optic in _layout) {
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
    if (!_canEdit || optic.fixed || optic.converter != null) return;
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

  void _pick(OpticalDeckGeometry geometry, Offset pointer) {
    if (!_canEdit) return;
    final optic = _hit(geometry, pointer);
    if (optic == null || !_level.canMove(optic)) return;
    setState(() {
      _held = optic;
      _dropSpot = _level.snapAt(optic.position, maxDistance: 0);
      _grabOffset = pointer - geometry.project(optic.position);
      _validDrop = true;
      _message = null;
    });
  }

  void _move(OpticalDeckGeometry geometry, Offset pointer) {
    final held = _held;
    if (held == null) return;
    setState(() {
      final position = geometry.unproject(pointer - _grabOffset!);
      final spot = position == null
          ? null
          : _level.snapAt(position, maxDistance: _level.tileSize / 2);
      _dropSpot = spot;
      final move = spot == null ? null : held.at(spot.position);
      _validDrop = move != null && _level.canPlace(move, _layout);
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
      );
    });
  }

  void _finishDrag({bool cancel = false}) {
    final held = _held;
    if (held == null) return;
    final original = _layout.firstWhere((optic) => optic.id == held.id);
    setState(() {
      if (!cancel &&
          _validDrop &&
          held.position.distanceTo(original.position) > 1e-8) {
        _commit(held);
      } else {
        _trace = traceOptics(_level, _layout);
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
            ? () => _restore(_history.undo(_layout))
            : null,
        onRedo: idle && _history.canRedo
            ? () => _restore(_history.redo(_layout))
            : null,
        onReset: idle ? _reset : null,
      ),
      playfield: _playfield(),
      gridBounds: (size) => _geometry(size).floorRect,
      readings: _partsList(),
      inventory: sockets.isEmpty || widget.openWorkbench == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                for (final optic in sockets)
                  FabricationControls(
                    label: sockets.length > 1 ? optic.id : null,
                    empty: optic.blueprint == null,
                    onWorkbench: _canEdit
                        ? () => _fitBlueprint(optic, insert: false)
                        : null,
                    onInsert: _canEdit ? () => _fitBlueprint(optic) : null,
                  ),
              ],
            ),
      canLeave: idle,
      onHelp: () => showPartGuide(
        context,
        puzzleParts: {
          ...opticalGuideParts(_level),
          ...widget.otherSectionParts,
        },
        revealedParts: widget.revealedParts,
      ),
      solved: _opened && widget.otherSectionSolved,
      failureMessage: !_alarmFailed
          ? null
          : _history.canUndo
          ? context.t('Alarm line interrupted. Undo or reset to try again.')
          : context.t('Alarm line interrupted. Reset the room to try again.'),
      feedback: [?_status()],
    );
  }

  OpticalDeckGeometry _geometry(Size size) =>
      OpticalDeckGeometry(_level, size, fill: widget.openWorkbench == null);

  Widget _playfield() => DraftingPlayfield(
    builder: (context, size) {
      final geometry = _geometry(size);
      return Listener(
        // Flutter reports a cancelled, accepted pan through onPanEnd.
        onPointerCancel: (_) => _finishDrag(cancel: true),
        child: GestureDetector(
          key: const ValueKey('optical-deck'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (event) => _tap(geometry, event.localPosition),
          onPanStart: (event) => _pick(geometry, event.localPosition),
          onPanUpdate: (event) => _move(geometry, event.localPosition),
          onPanEnd: (_) => _finishDrag(),
          onPanCancel: () => _finishDrag(cancel: true),
          child: Stack(
            fit: StackFit.expand,
            children: [
              OpticalDeck(
                geometry: geometry,
                layout: _layout,
                trace: _trace,
                held: _held,
                dropSpot: _dropSpot,
                validDrop: _validDrop,
                opened: _opened,
                awardBounds: widget.brief.awardBounds.shift(
                  geometry.floorRect.topLeft,
                ),
              ),
              for (final optic in _layout) _semanticOptic(geometry, optic),
            ],
          ),
        ),
      );
    },
  );

  Widget _partsList() {
    final receivers = [
      for (var index = 0; index < _level.receivers.length; index++)
        _receiverReading(index),
    ];
    final showTargetsFirst = _level.receivers.any(
      (sensor) => sensor.requiredPower != null,
    );
    return DraftingPartsList(
      rows: [
        if (showTargetsFirst) ...receivers,
        for (final (index, antenna) in _level.antennas.indexed)
          _antennaReading(index, antenna),
        for (final (index, optic) in _layout.indexed)
          if (optic.converter != null) _opticRow(index, optic),
        for (final (index, source) in _level.sources.indexed)
          DraftingPartRow(
            number: _level.additionalSources.isEmpty
                ? '${index + 1}'
                : source.label,
            name: context.t('LASER SOURCE'),
            state: '100 U',
            symbol: const OpticalPartSymbol.source(),
          ),
        for (final (index, optic) in _layout.indexed)
          if (optic.converter == null) _opticRow(index, optic),
        if (!showTargetsFirst) ...receivers,
      ],
    );
  }

  Widget _opticRow(int index, Optic optic) {
    final shown = optic.id == _held?.id ? _held! : optic;
    if (shown.converter case final converter?) {
      return _converterReading(index, shown, converter);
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
      number: '${opticPartNumber(_level, index)}',
      name: emptySocket ? context.t('WORKBENCH SOCKET') : kind,
      state: emptySocket
          ? context.t('EMPTY SOCKET')
          : portAngles ??
                (optic.fixed
                    ? context.t('FIXED')
                    : context.t('AT {position}', {
                        'position': opticalZone(_level, shown.position),
                      })),
      symbol: OpticalPartSymbol.optic(
        shown.kind,
        turned: shown.turned,
        fixed: shown.fixed,
        fitted: design != null,
        mark: design?.mark.icon,
      ),
    );
  }

  Widget _converterReading(int index, Optic optic, OpticalConverter converter) {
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
        context.t('Input target {power} u', {'power': lightUnits(required)}),
    ].join(' · ');
    return DraftingPartRow(
      key: ValueKey('converter-reading-${optic.id}'),
      number: expected ?? '${opticPartNumber(_level, index)}',
      name: context.t('CONVERTER · CH {channel}', {
        'channel': converter.channel,
      }),
      state: context.t('{power} U IN', {'power': lightUnits(input)}),
      status: details,
      tone: switch (status) {
        ConverterReception.accepted => PartTone.lit,
        ConverterReception.quiet => PartTone.plain,
        _ => PartTone.warning,
      },
      symbol: ConverterSymbol(
        transmitting: status == ConverterReception.accepted,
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
          'distance': lightUnits(reading.distance!),
          'reach': lightUnits(hop.reach),
        }),
        if (hop.channel != antenna.channel)
          context.t('Received channel {channel}', {'channel': hop.channel}),
      ],
    ].join(' · ');
    final power = lightUnits(reading.power);
    final target = lightUnits(antenna.minimum);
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
        number: '${antennaPartNumber(_level, index)}',
        name:
            '${context.t(antenna.label).toUpperCase()} · ${context.t('CH {channel}', {'channel': antenna.channel})}',
        state: '$power / ${antenna.mustBeQuiet ? '0' : '≥\u00a0$target'} U',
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

  Widget _receiverReading(int index) {
    final receiver = _level.receivers[index];
    final lit = _trace.lit.contains(index);
    final alarm = _level.alarms.contains(index);
    final mustBeDark = _level.dark.contains(index);
    final current = lightUnits(_trace.receivedPower(index) * 100);
    final power = receiver.requiredPower;
    final target = mustBeDark
        ? '0'
        : power == null
        ? '>0'
        : lightUnits(power);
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
        'light': context.t('{power} light units', {'power': current}),
        'state': context.t(lit ? 'lit' : 'dark'),
      }),
      excludeSemantics: true,
      child: DraftingPartRow(
        number: '${receiverPartNumber(_level, index)}',
        name: [
          context.t(receiver.label).toUpperCase(),
          if (alarm && !receiver.label.toLowerCase().contains('alarm'))
            context.t('(ALARM)'),
        ].join(' '),
        state: '$current U / $target',
        symbol: OpticalPartSymbol.receiver(lit: lit, alarm: alarm),
        tone: onTarget
            ? (alarm ? PartTone.alarmLit : PartTone.lit)
            : alarm
            ? PartTone.warning
            : PartTone.plain,
      ),
    );
  }

  Widget? _status() {
    if ((_opened && _held == null) || _alarmFailed) return null;
    final sheet = context.sheet;
    final held = _held != null;
    final alarmAtRisk = held && _validDrop && _trace.interruptsAlarm(_level);
    final radio = _trace.radioReadings.indexed
        .where(
          (entry) =>
              entry.$2.status != RadioReception.accepted &&
              entry.$2.status != RadioReception.quiet,
        )
        .firstOrNull;
    final converter = _trace.converterInputs.entries
        .where(
          (entry) =>
              entry.value.status == ConverterReception.wrongSource ||
              entry.value.status == ConverterReception.wrongPower,
        )
        .firstOrNull;
    final status =
        _message ??
        (held
            ? (alarmAtRisk
                  ? context.t('This placement would cut power to the alarm.')
                  : _validDrop
                  ? context.t('Release to place.')
                  : _dropSpot != null
                  ? context.t('Mount blocked. Try another spot.')
                  : context.t('Move the part until a placement ring appears.'))
            : radio != null
            ? '${context.t(_level.antennas[radio.$1].label)} · ${context.t(radio.$2.status.label)}'
            : converter != null
            ? '${context.t('Converter {converter}', {'converter': _layout.firstWhere((optic) => optic.id == converter.key).converter?.requiredSource ?? converter.key})} · ${context.t(converter.value.status.label)}'
            : null);
    final range = _held?.converter?.reach;
    if (status == null && range == null) return null;
    final text = [
      if (range != null)
        context.t('Radio reach {reach} grid steps', {
          'reach': lightUnits(range),
        }),
      ?status,
    ].join(' · ');
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: draftingLettering(
          11,
          spacing: .3,
          color: alarmAtRisk ? sheet.stamp : sheet.faint,
        ),
      ),
    );
  }

  Widget _semanticOptic(OpticalDeckGeometry geometry, Optic optic) {
    final p = geometry.project(optic.position);
    final converter = optic.converter;
    final canRotate = !optic.fixed && converter == null;
    final emptySocket =
        optic.fabricationSocket != null && optic.blueprint == null;
    final moves = <CustomSemanticsAction, VoidCallback>{};
    if (_canEdit && _level.canMove(optic)) {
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
                'converter': converter.requiredSource ?? optic.id,
                'channel': converter.channel,
              })
            : optic.blueprint != null
            ? optic.blueprint!.mark.nameOr(context.t(optic.blueprint!.partName))
            : optic.fixed
            ? context.t('Fixed {part}', {
                'part': context.t(optic.kind.label).toLowerCase(),
              })
            : '${context.t(optic.kind.label)} ${optic.id}',
        button: canRotate || emptySocket,
        hint: emptySocket
            ? context.t('Insert fabricated part')
            : canRotate
            ? context.t('Rotate')
            : null,
        onTap: (canRotate || emptySocket) && _canEdit
            ? () => _activate(optic)
            : null,
        customSemanticsActions: moves,
        child: const SizedBox.expand(),
      ),
    );
  }
}
