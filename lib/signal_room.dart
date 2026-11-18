import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'assembly.dart';
import 'board_history.dart';
import 'drafting_controls.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'fabrication_controls.dart';
import 'game_audio.dart';
import 'lead_stock.dart';
import 'localization.dart';
import 'part_guide.dart';
import 'placement_nodes.dart';
import 'puzzle_console.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'signal_board_state.dart';
import 'signal_component.dart';
import 'signal_playfield.dart';

typedef _PartDrag = ({
  String id,
  Offset grab,
  SignalPoint position,
  PlacementNode? node,
});
typedef _WiringStart = ({String id, int? input, int? output});

enum _RadioFailure {
  range('Out of coverage', 'The antenna is outside radio coverage.'),
  concrete('Blocked by concrete', 'Concrete blocks the radio path.');

  const _RadioFailure(this.status, this.warning);

  final String status;
  final String warning;
}

class _PartPan extends Drag {
  _PartPan(this._position, this.onUpdate, this.onFinish);

  Offset _position;
  final ValueChanged<Offset> onUpdate;
  final ValueChanged<bool> onFinish;

  @override
  void update(DragUpdateDetails details) {
    // The first multi-drag update reports accumulated movement from pointer down.
    _position += details.delta;
    onUpdate(_position);
  }

  @override
  void end(DragEndDetails details) => onFinish(false);

  @override
  void cancel() => onFinish(true);
}

class _PartDoubleTap extends DoubleTapGestureRecognizer {
  late bool Function(Offset) isBody;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      isBody(event.localPosition) && super.isPointerAllowed(event);
}

class SignalRoom extends StatefulWidget {
  const SignalRoom({
    super.key,
    required this.boardState,
    required this.brief,
    required this.navigation,
    required this.onChange,
    this.revealedParts = const {},
    this.otherSectionSolved = true,
    this.otherSectionParts = const {},
    this.openAssembly,
  });

  final SignalBoardState boardState;
  final PuzzleBrief brief;
  final PuzzleNavigation navigation;
  final ValueChanged<SignalBoardState> onChange;
  final Set<GuidePart> revealedParts;
  final bool otherSectionSolved;
  final Set<GuidePart> otherSectionParts;
  final Future<AssemblyBlueprint?> Function({required bool insert})?
  openAssembly;

  @override
  State<SignalRoom> createState() => _SignalRoomState();
}

class _SignalRoomState extends State<SignalRoom> with WidgetsBindingObserver {
  final _surface = GlobalKey();
  final _history = BoardHistory<SignalBoardState>();
  _PartDrag? _drag;
  _WiringStart? _wiringStart;
  ({SignalLink link, LeadType? type})? _preview;
  String? _inspected;
  String? _message;
  int _pulseRevision = 0;
  int _partControlsRevision = 0;
  bool _animatePulse = false;

  SignalBoardState get _state => widget.boardState;
  SignalBoard get _board => _state.board;
  SignalDevice _device(String id) => _board.device(id)!;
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
    if (state != AppLifecycleState.resumed) _finishDrag(cancel: true);
  }

  List<SignalLink> _patchedLinks(SignalLink link, SignalLink? bypass) => [
    ..._state.links.where(
      (other) =>
          other != bypass && (other.to != link.to || other.input != link.input),
    ),
    link,
  ];

  ({LeadType type, LinkIssue? issue}) _connectionFor(SignalLink link) {
    final bypass = _board.attenuatorBypass(_state.links, link);
    final installed = bypass == null
        ? _state.links
        : _patchedLinks(link, bypass).where((other) => other != link).toList();
    LinkIssue? issueFor(LeadType type) {
      final issue = _board.linkIssue(
        installed,
        link,
        positions: _state.positions,
        flipped: _state.flipped,
        type: type,
        leadTypes: _state.leadTypes,
      );
      if (issue != null || bypass == null) return issue;
      final next = _state.copyWith(
        links: [...installed, link],
        leadTypes: {..._state.leadTypes, link: type},
      );
      return next.alarmFailed ? LinkIssue.unsafeBypass : null;
    }

    final patchIssue = issueFor(LeadType.patch);
    // Ordinary routes use patch stock. A specialist cable is chosen only
    // when a physical constraint prevents using a patch lead.
    if (patchIssue == LinkIssue.interference ||
        patchIssue == LinkIssue.feedthrough) {
      for (final type in [LeadType.shielded, LeadType.trunk]) {
        if (_board.leadStock(type) == 0) continue;
        final issue = issueFor(type);
        if (issue == null ||
            issue == LinkIssue.stock ||
            issue == LinkIssue.occupied) {
          return (type: type, issue: issue);
        }
      }
    }
    return (type: LeadType.patch, issue: patchIssue);
  }

  LinkIssue? _installedIssue(
    SignalLink link,
    Map<String, SignalPoint> positions,
  ) => _board.cableIssue(
    link,
    positions,
    flipped: _state.flipped,
    type: _state.leadType(link),
  );

  String _cableMessage(
    LinkIssue issue,
    SignalLink link,
    LeadType type, {
    Map<String, SignalPoint>? positions,
  }) => switch (issue) {
    LinkIssue.range => context.t(
      'Needs {distance} length units. Output reaches {reach}.',
      {
        'distance': _distance(link, positions: positions),
        'reach': _board.leadReach(link.from, type),
      },
    ),
    LinkIssue.stock => context.t(
      'No {leads} left. Disconnect a cable to free one.',
      {'leads': context.t('${type.label.toLowerCase()}s')},
    ),
    _ => context.t(issue.message),
  };

  int? _freeOutput(SignalDevice device) =>
      Iterable<int>.generate(device.outputs)
          .where(
            (port) => !_state.links.any(
              (link) => link.from == device.id && link.output == port,
            ),
          )
          .firstOrNull;

  int _freeInput(SignalDevice device) {
    if (!device.dualInput) return 0;
    for (var input = 0; input < device.inputs; input++) {
      if (!_state.links.any(
        (link) => link.to == device.id && link.input == input,
      )) {
        return input;
      }
    }
    return 0;
  }

  SignalLink? _linkTo(SignalDevice device, {int? outputPort, int? input}) {
    final start = _wiringStart;
    if (start == null || start.id == device.id) return null;
    // When both part bodies are tapped, prefer an output from the first part.
    if (start.output case final output?
        when outputPort == null && device.hasInput) {
      return (
        from: start.id,
        to: device.id,
        input: input ?? _freeInput(device),
        output: output,
      );
    }
    final output = outputPort ?? _freeOutput(device);
    if (start.input case final destination?
        when input == null && output != null) {
      return (
        from: device.id,
        to: start.id,
        input: destination,
        output: output,
      );
    }
    return null;
  }

  void _tapPart(SignalDevice device, {int? outputPort, int? input}) {
    if (_drag != null) return;
    if (device.canTurn) {
      _turn(device);
      return;
    }
    setState(() {
      _inspected = device.id;
      if (_state.alarmFailed) {
        _wiringStart = null;
        _preview = null;
        _message = null;
        return;
      }
      if (_linkTo(device, outputPort: outputPort, input: input)
          case final link?) {
        final (:type, :issue) = _connectionFor(link);
        final confirmed = _preview == (link: link, type: type);
        _preview = _board.confirmsCables
            ? (link: link, type: issue == null ? type : null)
            : null;
        _message = issue == null ? null : _cableMessage(issue, link, type);
        if (issue != null) {
          GameAudio.play(context, BoardCue.reject);
          return;
        }
        if (_board.confirmsCables && !confirmed) {
          _message = context.t(
            link.to == device.id
                ? '{distance} units. Tap the input again to install.'
                : '{distance} units. Tap the output again to install.',
            {'distance': _distance(link)},
          );
          return;
        }
        _clearSelection();
        if (!_state.links.contains(link) || _state.leadType(link) != type) {
          _edit(
            BoardCue.connect,
            links: _patchedLinks(
              link,
              _board.attenuatorBypass(_state.links, link),
            ),
            leadTypes: {..._state.leadTypes, link: type},
          );
        }
      } else {
        _preview = null;
        final start = (
          id: device.id,
          input: outputPort == null && device.hasInput
              ? input ?? _freeInput(device)
              : null,
          output: input == null ? outputPort ?? _freeOutput(device) : null,
        );
        _wiringStart =
            start == _wiringStart ||
                (start.input == null && start.output == null)
            ? null
            : start;
        _message = _wiringStart?.output == null
            ? null
            : context.t('Tap an input to connect a cable.');
      }
    });
  }

  SignalOutput? get _selectedOutput {
    if (_preview?.link case final link?) {
      return (id: link.from, port: link.output);
    }
    if (_wiringStart case (id: final id, output: final port?, input: _)) {
      return (id: id, port: port);
    }
    return null;
  }

  String _distance(SignalLink link, {Map<String, SignalPoint>? positions}) =>
      _value(
        (_board.distance(
                          link,
                          positions ?? _state.positions,
                          flipped: _state.flipped,
                        ) *
                        100 -
                    1e-7)
                .ceil() /
            100,
      );

  void _edit(
    BoardCue cue, {
    List<SignalLink>? links,
    Map<String, SignalPoint>? positions,
    Set<String>? flipped,
    Map<String, int>? losses,
    Map<SignalLink, LeadType>? leadTypes,
    AssemblyBlueprint? assembly,
  }) {
    _pulseRevision++;
    _animatePulse = true;
    _history.record(_state);
    final next = _state.copyWith(
      links: links,
      positions: positions,
      flipped: flipped,
      losses: losses,
      leadTypes: leadTypes,
      assembly: assembly,
    );
    if (next.solved && !_state.solved) _clearSelection();
    GameAudio.play(context, cue);
    if (next.alarmFailed && !_state.alarmFailed) {
      GameAudio.play(context, BoardCue.alarm);
    } else if (widget.otherSectionSolved && next.solved && !_state.solved) {
      GameAudio.play(context, BoardCue.solved);
    }
    widget.onChange(next);
  }

  Future<void> _fitAssembly({required bool insert}) async {
    final design = await widget.openAssembly?.call(insert: insert);
    if (!mounted || design == null || design == _state.assembly) return;
    setState(() {
      _clearSelection();
      _edit(BoardCue.place, assembly: design);
    });
  }

  bool _canMove(String id, SignalPoint point) =>
      !_state.alarmFailed &&
      _state.positions[id]!.distanceTo(point) > 1e-9 &&
      _board.canMove(id, point, _state.positions);

  void _move(String id, PlacementNode node) {
    final point = node.position;
    if (!_canMove(id, point)) return;
    setState(() {
      _clearSelection();
      _edit(BoardCue.place, positions: {..._state.positions, id: point});
    });
  }

  Offset _onBoard(Offset global) {
    final box = _surface.currentContext!.findRenderObject()! as RenderBox;
    return box.globalToLocal(global);
  }

  void _startDrag(String id, Offset global, SignalBoardGeometry geometry) {
    if (_drag != null) return;
    final point = _state.positions[id]!;
    final grab = _onBoard(global) - geometry.project(point);
    setState(() {
      _animatePulse = false;
      _clearSelection();
      _drag = (id: id, grab: grab, position: point, node: null);
    });
  }

  void _updateDrag(String id, Offset global, SignalBoardGeometry geometry) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    final point = geometry.unproject(_onBoard(global) - drag.grab);
    final node = _board.snapAt(point, maxDistance: .6);
    final position =
        node?.position ??
        SignalPoint(
          point.x.clamp(0.0, _board.size),
          point.y.clamp(0.0, _board.height),
        );
    if (node != drag.node || position != drag.position) {
      setState(
        () => _drag = (id: id, grab: drag.grab, position: position, node: node),
      );
    }
  }

  void _finishDrag({String? id, bool cancel = false}) {
    final drag = _drag;
    if (drag == null || (id != null && id != drag.id)) return;
    setState(() => _drag = null);
    if (cancel) return;
    if (drag.node case final node? when _validDrop(drag)) {
      _move(drag.id, node);
    } else {
      GameAudio.play(context, BoardCue.reject);
    }
  }

  bool _validDrop(_PartDrag drag) {
    final node = drag.node;
    return node != null &&
        _board.canMove(drag.id, node.position, _state.positions);
  }

  void _clearSelection() {
    _wiringStart = null;
    _preview = null;
    _inspected = null;
    _message = null;
  }

  void _disconnect(SignalLink cable) {
    if (_drag != null || _state.alarmFailed || !_state.links.contains(cable)) {
      return;
    }
    setState(() {
      _clearSelection();
      final links = _state.links.where((link) => link != cable).toList();
      if (_board.alarm != null &&
          _board.interruptsAlarm(
            _board.evaluate(
              links,
              positions: _state.positions,
              flipped: _state.flipped,
              losses: _state.losses,
              leadTypes: _state.leadTypes,
            ),
          )) {
        _inspected = cable.to;
        _message = context.t(
          'Disconnecting this feed would interrupt the alarm blocker.',
        );
        GameAudio.play(context, BoardCue.reject);
        return;
      }
      _edit(BoardCue.disconnect, links: links);
    });
  }

  void _turn(SignalDevice device) {
    if ((!device.canFlip && !device.canTurn) ||
        _drag != null ||
        _state.alarmFailed) {
      return;
    }
    final flipped = {..._state.flipped};
    if (!flipped.remove(device.id)) flipped.add(device.id);
    final deliveries = _board.evaluate(
      _state.links,
      positions: _state.positions,
      flipped: flipped,
      losses: _state.losses,
      leadTypes: _state.leadTypes,
    );
    setState(() {
      _clearSelection();
      _inspected = device.id;
      if (_board.interruptsAlarm(deliveries)) {
        _message = context.t(
          'Flipping this part would take the blocker out of range.',
        );
        GameAudio.play(context, BoardCue.reject);
        return;
      }
      _edit(BoardCue.turn, flipped: flipped);
    });
  }

  Future<void> _holdPart(SignalDevice device) async {
    if (_drag != null || _state.alarmFailed) return;
    final surface = _surface.currentContext?.findRenderObject();
    if (surface is! RenderBox || !surface.hasSize) return;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final screen = Offset.zero & overlay.size;
    final geometry = SignalBoardGeometry(_board, surface.size);
    final boardOrigin = surface.localToGlobal(Offset.zero, ancestor: overlay);
    final parts = {
      for (final entry in _state.positions.entries)
        entry.key: geometry.partBounds(entry.value).shift(boardOrigin),
    };
    final selected = _board.lossFor(device, _state.losses);
    final sheet = context.sheet;
    final labels = {
      for (final loss in device.lossOptions)
        loss: device.kind == SignalDeviceKind.transmitter
            ? context.t('{power} u output', {
                'power': _value(math.max(0, device.strength - loss)),
              })
            : context.t('{loss} u loss', {'loss': loss}),
    };
    const itemPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 3);
    const checkSize = 14.0;
    const checkGap = 6.0;
    const menuPadding = EdgeInsets.symmetric(vertical: 2);
    final lettering = draftingLettering(14, spacing: .35);
    final media = MediaQuery.of(context);
    final viewport = (media.padding + const EdgeInsets.all(8)).deflateRect(
      screen,
    );
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: media.textScaler,
      maxLines: 1,
    );
    var labelWidth = 0.0;
    var rowHeight = 28.0;
    for (final label in labels.values) {
      painter
        ..text = TextSpan(text: label, style: lettering)
        ..layout();
      labelWidth = math.max(labelWidth, painter.width.ceilToDouble());
      rowHeight = math.max(
        rowHeight,
        painter.height.ceilToDouble() + itemPadding.vertical,
      );
    }
    painter.dispose();
    final menuSize = Size(
      math.min(
        labelWidth + checkSize + checkGap + itemPadding.horizontal,
        viewport.width,
      ),
      math.min(
        rowHeight * labels.length + menuPadding.vertical,
        viewport.height,
      ),
    );
    final origin = _lossMenuOrigin(
      menuSize,
      viewport,
      parts[device.id]!,
      parts.values,
    );

    final loss = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(origin & menuSize, screen),
      semanticLabel: context.t(device.name),
      menuPadding: menuPadding,
      constraints: BoxConstraints.tightFor(width: menuSize.width),
      color: sheet.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: sheet.ink),
      ),
      items: [
        for (final MapEntry(key: loss, value: label) in labels.entries)
          PopupMenuItem<int>(
            key: ValueKey('signal-loss-$loss'),
            value: loss,
            height: rowHeight,
            padding: itemPadding,
            enabled: !_state
                .copyWith(losses: {..._state.losses, device.id: loss})
                .alarmFailed,
            child: Semantics(
              checked: loss == selected,
              child: Row(
                spacing: checkGap,
                children: [
                  SizedBox(
                    width: checkSize,
                    child: loss == selected
                        ? Icon(Icons.check, size: checkSize)
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: lettering,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    if (!mounted) return;
    setState(() {
      // The popup can interrupt the pointer sequence that opened it.
      // Give the board fresh recognizers on return, even if the menu was dismissed.
      _partControlsRevision++;
      if (loss == null ||
          _drag != null ||
          _state.alarmFailed ||
          loss == _board.lossFor(device, _state.losses)) {
        return;
      }
      final losses = {..._state.losses, device.id: loss};
      if (_state.copyWith(losses: losses).alarmFailed) return;
      _clearSelection();
      _inspected = device.id;
      _edit(BoardCue.adjust, losses: losses);
    });
  }

  Offset _lossMenuOrigin(
    Size size,
    Rect viewport,
    Rect anchor,
    Iterable<Rect> parts,
  ) {
    // A small clearance keeps the menu border off the parts and their sockets.
    final obstacles = parts.map((part) => part.inflate(5)).toList();
    final xs = {
      anchor.center.dx - size.width / 2,
      viewport.left,
      viewport.right - size.width,
      for (final part in obstacles) ...[part.left - size.width, part.right],
    };
    final ys = {
      anchor.center.dy - size.height / 2,
      viewport.top,
      viewport.bottom - size.height,
      for (final part in obstacles) ...[part.top - size.height, part.bottom],
    };
    var best = viewport.topLeft;
    var covered = double.infinity;
    var distance = double.infinity;
    for (final x in xs) {
      for (final y in ys) {
        final origin = Offset(
          x.clamp(viewport.left, viewport.right - size.width),
          y.clamp(viewport.top, viewport.bottom - size.height),
        );
        final rect = origin & size;
        var overlap = 0.0;
        for (final part in obstacles.where(rect.overlaps)) {
          final intersection = rect.intersect(part);
          overlap += intersection.width * intersection.height;
        }
        final proximity = (rect.center - anchor.center).distanceSquared;
        if (overlap < covered || (overlap == covered && proximity < distance)) {
          best = origin;
          covered = overlap;
          distance = proximity;
        }
      }
    }
    return best;
  }

  void _undo() => setState(() {
    _clearSelection();
    _animatePulse = false;
    widget.onChange(_history.undo(_state));
    GameAudio.play(context, BoardCue.adjust);
  });

  void _redo() => setState(() {
    _clearSelection();
    _animatePulse = false;
    widget.onChange(_history.redo(_state));
    GameAudio.play(context, BoardCue.adjust);
  });

  void _reset() => setState(() {
    _clearSelection();
    _animatePulse = false;
    _history.record(_state);
    widget.onChange(SignalBoardState(_board));
    GameAudio.play(context, BoardCue.adjust);
  });

  SignalDelivery? _incoming(
    SignalDevice device, [
    Map<SignalLink, SignalDelivery>? deliveries,
  ]) {
    final incoming = (deliveries ?? _state.deliveries).entries
        .where((entry) => entry.key.to == device.id)
        .map((entry) => entry.value);
    if (device.kind != SignalDeviceKind.antenna) return incoming.firstOrNull;
    final matching = incoming.where(
      (delivery) => delivery.channel == device.channel,
    );
    if (device.protected) {
      return matching.where(device.trips).firstOrNull ?? matching.firstOrNull;
    }
    return matching
            .where(
              (delivery) => device.read(delivery) == SignalReading.accepted,
            )
            .firstOrNull ??
        matching.firstOrNull ??
        incoming.firstOrNull;
  }

  String _value(double strength) =>
      strength.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  String _band(SignalDevice device) {
    if (device.mustBeQuiet) return '0';
    if (device.tripStrength case final trip?) return '<${_value(trip)}';
    final minimum = _value(device.minimumStrength!);
    if (device.maximumStrength == null) return '≥\u00a0$minimum';
    final maximum = _value(device.maximumStrength!);
    return minimum == maximum ? minimum : '$minimum–$maximum';
  }

  _RadioFailure? _radioFailure(
    SignalDevice antenna,
    Map<SignalLink, SignalDelivery> deliveries,
    Map<String, SignalPoint> positions,
  ) {
    if (antenna.kind != SignalDeviceKind.antenna) return null;
    final powered = _board.devices.where(
      (device) =>
          device.radioRange > 0 && _incoming(device, deliveries) != null,
    );
    final paths = powered.map(
      (mast) => _board.radioPath(mast, antenna, positions),
    );
    if (paths.isEmpty) return null;
    final inRange = paths.where((path) => path.inRange);
    if (inRange.isEmpty) return _RadioFailure.range;
    if (inRange.every((path) => path.blockedAt != null)) {
      return _RadioFailure.concrete;
    }
    return null;
  }

  ConsoleTools _toolbar() => ConsoleTools(
    key: const ValueKey('signal-toolbar'),
    undoKey: const ValueKey('signal-undo'),
    redoKey: const ValueKey('signal-redo'),
    onUndo: !_history.canUndo || _drag != null ? null : _undo,
    onRedo: !_history.canRedo || _drag != null ? null : _redo,
    onReset: _drag == null ? _reset : null,
  );

  Widget _goalIndicator(
    SignalDevice goal,
    Map<SignalLink, SignalDelivery> deliveries,
    Map<String, SignalPoint> positions,
  ) {
    final delivery = _incoming(goal, deliveries);
    final isBlocker = goal == _board.alarm?.blocker;
    final alarm = isBlocker ? _board.alarmPower(deliveries) : null;
    final reading = alarm?.reading ?? goal.read(delivery);
    final onTarget = goal.protected
        ? delivery == null || !goal.trips(delivery)
        : reading == SignalReading.accepted &&
              (!isBlocker ||
                  alarm!.sources.length == 1 &&
                      alarm.sources.contains(_board.alarm?.source));
    final status = goal.mustBeQuiet
        ? (onTarget ? context.t('Quiet') : context.t('Signal detected'))
        : goal.tripStrength != null
        ? (onTarget
              ? context.t('Below trip threshold')
              : context.t('Guard tripped'))
        : switch (reading) {
            SignalReading.quiet => context.t(
              _radioFailure(goal, deliveries, positions)?.status ?? 'No signal',
            ),
            SignalReading.wrongChannel => context.t('Wrong channel'),
            SignalReading.wrongSource => context.t('Needs {source}', {
              'source': context.t(_device(goal.requiredSource!).name),
            }),
            SignalReading.weak => context.t('Too weak'),
            SignalReading.strong => context.t('Too strong'),
            SignalReading.accepted =>
              alarm == null
                  ? context.t('Online')
                  : context.t('Holding on {sources}', {
                      'sources': alarm.sources
                          .map((id) => context.t(_device(id).name))
                          .join(context.t(' and ')),
                    }),
          };
    final invalidSignal = goal.protected
        ? !onTarget
        : reading != SignalReading.quiet && reading != SignalReading.accepted;
    final tone = onTarget
        ? (isBlocker ? PartTone.alarmLit : PartTone.lit)
        : invalidSignal
        ? PartTone.warning
        : PartTone.plain;
    final current = _value(alarm?.strength ?? delivery?.strength ?? 0);
    final band = _band(goal);
    final source = isBlocker ? _board.alarm?.source : goal.requiredSource;
    final sourceTarget = source == null
        ? ''
        : context.t(' from {source}', {
            'source': context.t(_device(source).name),
          });

    return Semantics(
      key: ValueKey('signal-goal-${goal.id}'),
      container: true,
      label: context.t('{part}. {status}. Target {band} units{source}.', {
        'part': context.t(goal.name),
        'status': status,
        'band': band,
        'source': sourceTarget,
      }),
      value: context.t('{value} units', {'value': current}),
      excludeSemantics: true,
      child: DraftingPartRow(
        number: '${_partNumber(goal)}',
        name: context.t(isBlocker ? 'Blocker' : goal.name).toUpperCase(),
        state: '$current / $band u',
        status: status,
        tone: tone,
        symbol: _symbol(goal, deliveries),
      ),
    );
  }

  int _partNumber(SignalDevice device) => _board.devices.indexOf(device) + 1;

  Widget _partsList(
    Map<SignalLink, SignalDelivery> deliveries,
    Map<String, SignalPoint> positions,
  ) => DraftingPartsList(
    key: const ValueKey('signal-goals'),
    rows: [
      for (final goal in _board.goals)
        if (goal.requiredSource == null)
          _goalIndicator(goal, deliveries, positions),
      if (_board.alarm case (:final blocker, source: _))
        _goalIndicator(blocker, deliveries, positions),
      for (final goal in _board.goals)
        if (goal.requiredSource != null)
          _goalIndicator(goal, deliveries, positions),
      for (final device in _board.devices)
        if (!_board.goals.contains(device) && device != _board.alarm?.blocker)
          _partRow(device, deliveries),
    ],
  );

  Widget _partRow(
    SignalDevice device,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final incoming = _incoming(device, deliveries);
    final wrongChannel =
        device.kind == SignalDeviceKind.antenna &&
        device.read(incoming) == SignalReading.wrongChannel;
    return DraftingPartRow(
      number: '${_partNumber(device)}',
      name: context.t(device.name).toUpperCase(),
      state: device.kind == SignalDeviceKind.antenna
          ? '${_value(incoming?.strength ?? 0)} u'
          : _partReading(device),
      status: wrongChannel ? context.t('Wrong channel') : null,
      tone: wrongChannel ? PartTone.warning : PartTone.plain,
      symbol: _symbol(device, deliveries),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drag = _drag;
    final positions = drag == null
        ? _state.positions
        : {..._state.positions, drag.id: drag.position};
    final cableIssues = {
      for (final link in _state.links) link: ?_installedIssue(link, positions),
    };
    final validDrop = drag != null && _validDrop(drag);
    final previewState = validDrop
        ? _state.copyWith(positions: positions)
        : _state;
    final deliveries = previewState.deliveries;
    final alarmAtRisk = validDrop && _board.interruptsAlarm(deliveries);
    final alarmWarning = alarmAtRisk
        ? context.t('This placement would interrupt the alarm blocker.')
        : null;
    final inspected = _inspected == null || drag != null
        ? null
        : _device(_inspected!);
    final inspector = inspected == null ? null : _inspector(inspected);
    final rangePart = _board.device(drag?.id ?? _inspected ?? '');
    final selectedOutput = drag != null && rangePart!.outputs > 0
        ? (id: drag.id, port: 0)
        : _selectedOutput;
    final range = selectedOutput != null
        ? _cableReachLabel(selectedOutput)
        : rangePart != null && rangePart.radioRange > 0
        ? context.t('{name} · Radio coverage {reach} grid steps', {
            'name': context.t(rangePart.name),
            'reach': rangePart.radioRange,
          })
        : null;
    final radioWarning = _board.goals
        .where((goal) => !goal.protected && _incoming(goal, deliveries) == null)
        .map((goal) => _radioFailure(goal, deliveries, positions))
        .nonNulls
        .firstOrNull;
    final failedCable = drag != null && !validDrop
        ? null
        : cableIssues.entries.firstOrNull;
    final pathWarning =
        alarmWarning ??
        (failedCable == null
            ? null
            : _board.cableCorridors == null
            ? context.t('Dashed cables are out of reach.')
            : '${context.t(_state.leadType(failedCable.key).label)} · ${_cableMessage(failedCable.value, failedCable.key, _state.leadType(failedCable.key), positions: positions)}') ??
        (radioWarning == null ? null : context.t(radioWarning.warning));
    final visibleDeliveries = drag != null && !validDrop
        ? const <SignalLink, SignalDelivery>{}
        : deliveries;
    return PuzzleConsole(
      brief: widget.brief,
      navigation: widget.navigation,
      tools: _toolbar(),
      playfield: SignalPlayfield(
        state: previewState,
        positions: positions,
        beyondReach: cableIssues.keys.toSet(),
        deliveries: visibleDeliveries,
        awardBounds: widget.brief.awardBounds,
        inspectedPart: _inspected,
        placement: drag == null
            ? null
            : (id: drag.id, node: drag.node, valid: validDrop),
        selectedOutput: selectedOutput,
        preview: drag == null && _preview?.type != null ? _preview?.link : null,
        animatedRevision: drag == null && _animatePulse ? _pulseRevision : null,
        surfaceKey: _surface,
        onBackgroundTap: () => setState(_clearSelection),
        onCableDoubleTap: drag == null && !_state.alarmFailed
            ? _disconnect
            : null,
        buildPart: (device, geometry) =>
            _movablePart(device, geometry, visibleDeliveries),
      ),
      readings: _partsList(deliveries, positions),
      inventory: widget.openAssembly == null
          ? _inventory()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FabricationControls(
                  empty: _state.assembly == null,
                  onWorkbench: drag == null
                      ? () => _fitAssembly(insert: false)
                      : null,
                  onInsert: drag == null
                      ? () => _fitAssembly(insert: true)
                      : null,
                ),
                ?_inventory(),
              ],
            ),
      canLeave: drag == null,
      onHelp: () => showPartGuide(
        context,
        puzzleParts: {...signalGuideParts(_board), ...widget.otherSectionParts},
        revealedParts: widget.revealedParts,
      ),
      solved: drag == null && _state.solved && widget.otherSectionSolved,
      failureMessage: _state.alarmFailed
          ? context.t('Alarm tripped. Undo or reset the room.')
          : null,
      feedback: [
        if (range != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(range, style: draftingLettering(12, spacing: .2)),
            ),
          ),
        if (!_state.alarmFailed && pathWarning != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                pathWarning,
                style: draftingLettering(
                  12,
                  color: alarmWarning == null
                      ? context.sheet.ink
                      : context.sheet.stamp,
                  spacing: .2,
                ),
              ),
            ),
          ),
        if (drag != null)
          Padding(
            padding: EdgeInsets.only(top: range == null ? 8 : 2),
            child: Text(
              validDrop
                  ? context.t('Release to place.')
                  : drag.node != null
                  ? context.t('Mount blocked. Try another spot.')
                  : context.t('Move the part until a placement ring appears.'),
              style: draftingLettering(12, spacing: .2),
            ),
          )
        else if (inspector != null)
          Padding(padding: const EdgeInsets.only(top: 4), child: inspector),
      ],
    );
  }

  String _cableReachLabel(SignalOutput output) {
    final device = _device(output.id);
    final port = device.outputs == 1
        ? context.t('output')
        : context.t('output {port}', {'port': output.port + 1});
    return context.t('{name} {output} · Cable reach {reach} units', {
      'name': context.t(device.name),
      'output': port,
      'reach': device.range,
    });
  }

  Widget? _inventory() {
    if (_board.patchLeadStock == null) return null;
    return Padding(
      key: const ValueKey('cable-inventory'),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: Wrap(
        spacing: 9,
        runSpacing: 4,
        children: [
          for (final type in LeadType.values)
            if (_board.leadStock(type) case final total? when total > 0)
              LeadStock(
                key: ValueKey('${type.name}-lead-stock'),
                type: type,
                total: total,
                installed: _state.links
                    .where((link) => _state.leadType(link) == type)
                    .length,
              ),
        ],
      ),
    );
  }

  Widget _movablePart(
    SignalDevice device,
    SignalBoardGeometry geometry,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final size = geometry.partSize;
    final point = _state.positions[device.id]!;
    final flipped = _state.flipped.contains(device.id);
    final ports = [
      for (var index = 0; index < device.inputs; index++)
        (
          output: false,
          index: index,
          offset: SignalBoard.inputPort(index, flipped: flipped),
        ),
      for (var index = 0; index < device.outputs; index++)
        (
          output: true,
          index: index,
          offset: SignalBoard.outputPort(index, flipped: flipped),
        ),
    ];
    ({bool output, int index, SignalPoint offset})? portAt(Offset local) {
      final point = geometry.unproject(local - size.center(Offset.zero));
      var nearest = .18;
      ({bool output, int index, SignalPoint offset})? hit;
      for (final port in ports) {
        final distance = port.offset.distanceTo(point);
        if (distance < nearest) {
          nearest = distance;
          hit = port;
        }
      }
      return hit;
    }

    final canConnect = ports.any((port) {
      final candidate = _linkTo(
        device,
        input: port.output ? null : port.index,
        outputPort: port.output ? port.index : null,
      );
      return candidate != null && _connectionFor(candidate).issue == null;
    });
    final selected = _wiringStart?.id == device.id || _inspected == device.id;
    final held = _drag?.id == device.id;
    final validDrop = !held || _validDrop(_drag!);
    final canFlip = device.canFlip && !_state.alarmFailed;
    final actions = <CustomSemanticsAction, VoidCallback>{};
    if (_drag == null) {
      if (canFlip) {
        actions[CustomSemanticsAction(
          label: context.t('Mirror sockets'),
        )] = () =>
            _turn(device);
      }
      for (var input = 0; input < device.inputs; input++) {
        final label = device.dualInput
            ? context.t('Use input {port}', {'port': _inputName(input)})
            : context.t('Use input');
        actions[CustomSemanticsAction(label: label)] = () =>
            _tapPart(device, input: input);
      }
      for (var port = 0; port < device.outputs; port++) {
        final label = device.outputs == 1
            ? context.t('Use output')
            : context.t('Use output {port}', {'port': port + 1});
        actions[CustomSemanticsAction(label: label)] = () =>
            _tapPart(device, outputPort: port);
      }
      if (!device.fixed) {
        final legal = _board.gridNodes
            .where((node) => _canMove(device.id, node.position))
            .toList();
        for (final (direction, dx, dy) in [
          (context.t('left'), -1, 0),
          (context.t('right'), 1, 0),
          (context.t('up'), 0, -1),
          (context.t('down'), 0, 1),
        ]) {
          final candidates = legal.where((node) {
            final offset = node.position - point;
            final along = offset.x * dx + offset.y * dy;
            final across = (offset.x * dy - offset.y * dx).abs();
            return along > 0 && along >= across;
          });
          final target = nearestPlacementNode(point, candidates);
          if (target != null) {
            actions[CustomSemanticsAction(
              label: context.t('Move {direction}', {'direction': direction}),
            )] = () =>
                _move(device.id, target);
          }
        }
      }
    }
    final canHold = device.adjustableLoss && !_state.alarmFailed;
    return Semantics(
      label: [
        context.t(device.name),
        if (device.opticKind == null) _partReading(device),
        if (device.fixed) context.t('anchored'),
      ].join(', '),
      hint: device.canTurn ? context.t('Turn the optic') : null,
      button: true,
      selected: selected,
      onTap: () => _tapPart(device),
      onLongPress: canHold ? () => _holdPart(device) : null,
      customSemanticsActions: actions,
      child: ExcludeSemantics(
        child: Listener(
          key: ValueKey('signal-device-${device.id}'),
          onPointerCancel: (_) => _finishDrag(id: device.id, cancel: true),
          child: RawGestureDetector(
            key: ValueKey(_partControlsRevision),
            behavior: HitTestBehavior.opaque,
            gestures: {
              TapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new,
                    (tap) => tap.onTapUp = (details) {
                      final port = portAt(details.localPosition);
                      _tapPart(
                        device,
                        outputPort: port?.output == true ? port!.index : null,
                        input: port?.output == false ? port!.index : null,
                      );
                    },
                  ),
              if (canFlip)
                _PartDoubleTap:
                    GestureRecognizerFactoryWithHandlers<_PartDoubleTap>(
                      _PartDoubleTap.new,
                      (tap) {
                        tap.isBody = (local) => portAt(local) == null;
                        tap.onDoubleTap = () => _turn(device);
                      },
                    ),
              LongPressGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    LongPressGestureRecognizer
                  >(
                    LongPressGestureRecognizer.new,
                    (hold) => hold.onLongPress = canHold
                        ? () => _holdPart(device)
                        : null,
                  ),
              ImmediateMultiDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    ImmediateMultiDragGestureRecognizer
                  >(
                    ImmediateMultiDragGestureRecognizer.new,
                    (pan) => pan.onStart = (position) {
                      if (device.fixed || _drag != null || _state.alarmFailed) {
                        return null;
                      }
                      _startDrag(device.id, position, geometry);
                      return _PartPan(
                        position,
                        (position) =>
                            _updateDrag(device.id, position, geometry),
                        (cancel) => _finishDrag(id: device.id, cancel: cancel),
                      );
                    },
                  ),
            },
            child: Opacity(
              opacity: validDrop ? 1 : .55,
              child: _partFace(
                device,
                size,
                held || selected || canConnect,
                deliveries,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _partReading(SignalDevice device) {
    if (device == _board.alarm?.blocker) {
      final power = _board.alarmPower(_state.deliveries)!;
      return '${_value(power.strength)} u';
    }
    final incoming = _drag == null ? _incoming(device) : null;
    final loss = _board.lossFor(device, _state.losses);
    return switch (device.kind) {
      SignalDeviceKind.transmitter =>
        '${_value(math.max(0, (_state.sourceStrengths[device.id] ?? device.strength) - loss))} u',
      SignalDeviceKind.attenuator => loss == 0 ? '0 u' : '−$loss u',
      SignalDeviceKind.splitter =>
        incoming == null
            ? device.splitter!.fraction
            : '${_value(incoming.strength / device.outputs)} u',
      SignalDeviceKind.mirror || SignalDeviceKind.opticalSplitter => '',
      SignalDeviceKind.assemblyCase => context.t(
        _state.assembly == null ? 'Empty' : 'Fitted',
      ),
      SignalDeviceKind.lightEmitter || SignalDeviceKind.lightPickup =>
        '${_value(_state.sourceStrengths[device.id] ?? incoming?.strength ?? 0)} u',
      SignalDeviceKind.receiver ||
      SignalDeviceKind.antenna ||
      SignalDeviceKind.relay ||
      SignalDeviceKind.broadcaster =>
        incoming != null
            ? '${_value(incoming.strength)} u'
            : device.minimumStrength == null
            ? '—'
            : _band(device),
    };
  }

  Widget _partFace(
    SignalDevice device,
    Size size,
    bool highlighted,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final flipped = _state.flipped.contains(device.id);
    final bottomPortSpace = device.outputs > 2 ? size.width * .25 : 0.0;
    return Stack(
      fit: StackFit.expand,
      children: [
        _symbol(device, deliveries, highlighted: highlighted),
        Positioned(
          left: flipped ? bottomPortSpace : 0,
          right: flipped ? 0 : bottomPortSpace,
          bottom: size.height * .01,
          height: size.height * .27,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _partReading(device),
              maxLines: 1,
              style: draftingLettering(11, spacing: .1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _symbol(
    SignalDevice device,
    Map<SignalLink, SignalDelivery> deliveries, {
    bool highlighted = false,
  }) => SignalComponent(
    device: device,
    flipped: _state.flipped.contains(device.id),
    highlighted: highlighted,
    lightPowered:
        device.kind == SignalDeviceKind.lightEmitter ||
            device.kind == SignalDeviceKind.lightPickup
        ? (_state.sourceStrengths[device.id] ??
                  _incoming(device, deliveries)?.strength ??
                  0) >
              0
        : false,
    poweredPorts: {
      for (final MapEntry(key: link, value: delivery) in deliveries.entries)
        if (link.output >= 0)
          if (link.from == device.id)
            (output: true, index: link.output): _accent(delivery.source)
          else if (link.to == device.id)
            (output: false, index: link.input): _accent(delivery.source),
    },
  );

  Color _accent(String source) => _board.device(source)?.alternateTint == true
      ? context.sheet.alarmBeam
      : context.sheet.beam;

  String _inputName(int input) => input == 0 ? 'A' : 'B';

  Widget _alarmFeeds(SignalDevice blocker) => Row(
    spacing: 8,
    children: [
      for (var input = 0; input < blocker.inputs; input++)
        Expanded(
          child: Text(
            '${_inputName(input)} · ${_value(_board.alarmFeed(_state.deliveries, input)?.strength ?? 0)} u',
            style: draftingLettering(12, spacing: 0),
          ),
        ),
    ],
  );

  Widget? _inspector(SignalDevice device) {
    final delivery = _incoming(device);
    final loss = _board.lossFor(device, _state.losses);
    final cables = _state.links.where(
      (link) => link.from == device.id || link.to == device.id,
    );
    final invalid = [
      for (final link in cables)
        if (_installedIssue(link, _state.positions) case final issue?)
          (link, issue),
    ].firstOrNull;
    final detail =
        _message ??
        (invalid == null
            ? null
            : _cableMessage(
                invalid.$2,
                invalid.$1,
                _state.leadType(invalid.$1),
              )) ??
        switch (device.kind) {
          SignalDeviceKind.transmitter ||
          SignalDeviceKind.splitter ||
          SignalDeviceKind.relay => context.t('Reach {reach}', {
            'reach': device.range,
          }),
          SignalDeviceKind.attenuator => context.t(
            'Loss {loss} u · Output {output} u · Reach {reach}',
            {
              'loss': loss,
              'output': _value(math.max(0, (delivery?.strength ?? 0) - loss)),
              'reach': device.range,
            },
          ),
          SignalDeviceKind.broadcaster when delivery != null => context.t(
            'Channel {channel}',
            {'channel': delivery.channel},
          ),
          SignalDeviceKind.antenna => _inspectAntenna(device),
          SignalDeviceKind.assemblyCase =>
            _state.assembly == null
                ? context.t('Fit a Workbench blueprint.')
                : context.t(
                    _board.fabrication!.solves(_state.assembly!)
                        ? 'Blueprint passes both feed checks.'
                        : 'Blueprint misses a feed check.',
                  ),
          SignalDeviceKind.lightEmitter => context.t(
            'Light output {strength} u',
            {'strength': _value(delivery?.strength ?? 0)},
          ),
          SignalDeviceKind.lightPickup => context.t(
            'Light received {strength} u · Cable reach {reach}',
            {
              'strength': _value(
                _state.sourceStrengths[device.id] ?? delivery?.strength ?? 0,
              ),
              'reach': device.range,
            },
          ),
          SignalDeviceKind.receiver
              when device.read(delivery) == SignalReading.wrongSource =>
            context.t('Use {source}.', {
              'source': context.t(_device(device.requiredSource!).name),
            }),
          _ => null,
        };
    final blocker = device == _board.alarm?.blocker;
    final previewType = _preview?.type;
    if (detail == null && !blocker && cables.isEmpty) {
      return null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail != null)
          Semantics(
            liveRegion: true,
            child: Row(
              spacing: 6,
              children: [
                if (previewType != null)
                  Semantics(
                    label: context.t(previewType.label),
                    child: LeadSymbol(
                      key: const ValueKey('lead-preview-symbol'),
                      type: previewType,
                    ),
                  ),
                Expanded(
                  child: Text(
                    detail,
                    style: draftingLettering(12, spacing: .2),
                  ),
                ),
              ],
            ),
          ),
        if (blocker) _alarmFeeds(device),
        for (final cable in cables) _cableReading(cable, device),
      ],
    );
  }

  String _inspectAntenna(SignalDevice antenna) {
    final details = [
      context.t('Channel {channel}', {'channel': antenna.channel}),
      if (antenna.protected)
        context.t('Target {band} u', {'band': _band(antenna)}),
    ];
    final deliveries = _state.deliveries;
    final delivery = _incoming(antenna);
    final radioLink = deliveries.entries
        .where((entry) => entry.key.to == antenna.id && entry.value == delivery)
        .firstOrNull
        ?.key;
    final mast = radioLink == null
        ? _board.devices
              .where(
                (device) => device.radioRange > 0 && _incoming(device) != null,
              )
              .firstOrNull
        : _device(radioLink.from);
    if (mast == null) return details.join(' · ');
    final path = _board.radioPath(mast, antenna, _state.positions);
    details.add(
      context.t('{distance} of {reach} grid steps', {
        'distance': _value(path.distance),
        'reach': mast.radioRange,
      }),
    );
    if (delivery != null) {
      switch (antenna.read(delivery)) {
        case SignalReading.wrongChannel:
          details.add(
            context.t('Received channel {channel} (wrong channel)', {
              'channel': delivery.channel,
            }),
          );
        case SignalReading.weak:
          details.add(
            '${_value(delivery.strength)} u · ${context.t('Too weak')}',
          );
        default:
          details.add(
            '${_value(delivery.strength)} u${antenna.trips(delivery) ? ' · ${context.t(antenna.mustBeQuiet ? 'Signal detected' : 'Guard tripped')}' : ''}',
          );
      }
    } else if (_radioFailure(antenna, deliveries, _state.positions)
        case final failure?) {
      details.add(context.t(failure.status));
    }
    return details.join(' · ');
  }

  Widget _cableReading(SignalLink cable, SignalDevice selected) {
    final target = _device(cable.to);
    final source = _device(cable.from);
    final input = target.dualInput ? ' ${_inputName(cable.input)}' : '';
    final from = context.t(source.name);
    final to = context.t(target.name);
    final endpoint = selected == target ? '← $from$input' : '→ $to$input';
    return Semantics(
      container: true,
      label: context.t('{source} to {target}, {lead}', {
        'source': from,
        'target': '$to$input',
        'lead': context.t(_state.leadType(cable).label),
      }),
      customSemanticsActions: _state.alarmFailed
          ? null
          : {
              CustomSemanticsAction(label: context.t('Disconnect cable')): () =>
                  _disconnect(cable),
            },
      child: ExcludeSemantics(
        child: Row(
          spacing: 6,
          children: [
            if (_board.confirmsCables) LeadSymbol(type: _state.leadType(cable)),
            Expanded(
              child: Text(endpoint, style: draftingLettering(12, spacing: .2)),
            ),
          ],
        ),
      ),
    );
  }
}
