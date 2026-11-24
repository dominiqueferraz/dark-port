import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'assembly.dart';
import 'board_history.dart';
import 'board_viewport.dart';
import 'drafting_controls.dart';
import 'drafting_parts.dart';
import 'drafting_theme.dart';
import 'fabrication_controls.dart';
import 'game_audio.dart';
import 'lead_stock.dart';
import 'localization.dart';
import 'part_guide.dart';
import 'part_symbols.dart';
import 'parts_tray.dart';
import 'placement_nodes.dart';
import 'puzzle_console.dart';
import 'radio_propagation.dart';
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
  bool inTray,
});
typedef _WiringStart = ({String id, SignalSocket? socket});

enum _RadioFailure {
  range('Out of coverage'),
  concrete('Blocked by concrete');

  const _RadioFailure(this.status);

  final String status;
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
  final _traySurface = GlobalKey();
  bool _trayExpanded = true;
  late final _trayStock = _board.devices.where(_board.canStow).toList();
  final _history = BoardHistory<SignalBoardState>();
  _PartDrag? _drag;
  _WiringStart? _wiringStart;
  ({SignalLink link, LeadType type, bool rejected})? _preview;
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
    // A specialist feedthrough can shorten a patch detour that exceeds reach.
    if (patchIssue == LinkIssue.interference ||
        patchIssue == LinkIssue.feedthrough ||
        patchIssue == LinkIssue.range) {
      ({LeadType type, LinkIssue issue})? specialistIssue;
      for (final type in [LeadType.shielded, LeadType.trunk]) {
        if (_board.leadStock(type) == 0) continue;
        if (patchIssue == LinkIssue.interference && type == LeadType.trunk) {
          continue;
        }
        final issue = issueFor(type);
        if (issue == null ||
            issue == LinkIssue.stock ||
            issue == LinkIssue.occupied) {
          return (type: type, issue: issue);
        }
        if (patchIssue != LinkIssue.range &&
            (issue == LinkIssue.range || issue == LinkIssue.trunk)) {
          specialistIssue ??= (type: type, issue: issue);
        }
      }
      if (specialistIssue != null) return specialistIssue;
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
      type == LeadType.patch
          ? 'Needs {distance} length units. Output reaches {reach}.'
          : 'Needs {distance} length units. {lead} reaches {reach}.',
      {
        'distance': _distance(link, positions: positions, type: type),
        'reach': _board.leadReach(link.from, type),
        'lead': context.t(type.label),
      },
    ),
    LinkIssue.stock => context.t(
      'No {leads} left. Disconnect a cable to free one.',
      {'leads': context.t('${type.label.toLowerCase()}s')},
    ),
    _ => context.t(issue.message),
  };

  Iterable<SignalSocket> _bodySockets(SignalDevice device) sync* {
    for (var index = 0; index < device.outputs; index++) {
      if (!_state.links.any(
        (link) => link.from == device.id && link.output == index,
      )) {
        yield (id: device.id, output: true, index: index);
      }
    }
    if (device.hasInput) {
      final input = Iterable<int>.generate(device.inputs).firstWhere(
        (index) => !_state.links.any(
          (link) => link.to == device.id && link.input == index,
        ),
        orElse: () => 0,
      );
      yield (id: device.id, output: false, index: input);
    }
  }

  Iterable<SignalSocket> get _startSockets => switch (_wiringStart) {
    (id: _, socket: final socket?) => [socket],
    (id: final id, socket: null) => _bodySockets(_device(id)),
    null => const [],
  };

  ({SignalLink link, LeadType type, LinkIssue? issue})? _connectionTo(
    Iterable<SignalSocket> starts,
    Iterable<SignalSocket> ends,
  ) {
    ({SignalLink link, LeadType type, LinkIssue? issue})? first;
    for (final start in starts) {
      for (final end in ends) {
        if (start.output == end.output || start.id == end.id) continue;
        final (output, input) = start.output ? (start, end) : (end, start);
        // Try other sockets in the chosen direction. Reversing the cable
        // needs a tap on a specific socket when both parts have both ends.
        if (first != null && first.link.from != output.id) continue;
        final link = (
          from: output.id,
          to: input.id,
          output: output.index,
          input: input.index,
        );
        final (:type, :issue) = _connectionFor(link);
        final connection = (link: link, type: type, issue: issue);
        if (issue == null) return connection;
        // Keep the first error to explain a tap when no socket pair works.
        first ??= connection;
      }
    }
    return first;
  }

  void _tapSocket(SignalSocket socket) =>
      _tapPart(_device(socket.id), socket: socket);

  void _tapPart(SignalDevice device, {SignalSocket? socket}) {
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
      final sockets = socket == null ? _bodySockets(device) : [socket];
      if (_connectionTo(_startSockets, sockets) case (
        link: final link,
        type: final type,
        issue: final issue,
      )) {
        final confirmed = _preview == (link: link, type: type, rejected: false);
        _preview = switch (issue) {
          LinkIssue.range => (link: link, type: type, rejected: true),
          null when _board.confirmsCables => (
            link: link,
            type: type,
            rejected: false,
          ),
          _ => null,
        };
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
            {'distance': _distance(link, type: type)},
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
        final start = (id: device.id, socket: socket);
        _wiringStart = start == _wiringStart || sockets.isEmpty ? null : start;
        _message = null;
      }
    });
  }

  SignalOutput? get _selectedOutput {
    if (_preview?.link case final link?) {
      return (id: link.from, port: link.output);
    }
    final output = _startSockets.where((socket) => socket.output).firstOrNull;
    return output == null ? null : (id: output.id, port: output.index);
  }

  Map<SignalSocket, SignalSocketMark> _socketMarks() {
    final start = _wiringStart;
    if (start == null || _drag != null || _state.alarmFailed) return const {};
    final starts = _startSockets.toList();
    final marks = <SignalSocket, SignalSocketMark>{};
    if (_preview case (link: final link, type: _, rejected: false)) {
      final output = (id: link.from, output: true, index: link.output);
      final input = (id: link.to, output: false, index: link.input);
      final outputFirst = start.id == link.from;
      marks[output] = outputFirst
          ? SignalSocketMark.selected
          : SignalSocketMark.confirm;
      marks[input] = outputFirst
          ? SignalSocketMark.confirm
          : SignalSocketMark.selected;
    } else {
      for (final socket in starts) {
        marks[socket] = SignalSocketMark.selected;
      }
    }
    return marks;
  }

  String _distance(
    SignalLink link, {
    Map<String, SignalPoint>? positions,
    LeadType type = LeadType.patch,
  }) => formatDraftingNumber(
    (_board.distance(
                      link,
                      positions ?? _state.positions,
                      flipped: _state.flipped,
                      type: type,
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
    Set<String>? stowed,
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
      stowed: stowed,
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
      (_state.stowed.contains(id) ||
          _state.positions[id]!.distanceTo(point) > 1e-9) &&
      _board.canMove(id, point, _state.deployedPositions);

  void _move(String id, PlacementNode node) {
    final point = node.position;
    if (!_canMove(id, point)) return;
    setState(() {
      _clearSelection();
      _edit(
        BoardCue.place,
        positions: {..._state.positions, id: point},
        stowed: _state.stowed.difference({id}),
      );
    });
  }

  void _stow(String id) {
    if (_state.stowed.contains(id) ||
        _state.alarmFailed ||
        !_board.canStow(_device(id))) {
      return;
    }
    setState(() {
      _clearSelection();
      _edit(BoardCue.place, stowed: {..._state.stowed, id});
    });
  }

  Offset _onBoard(Offset global) {
    final box = _surface.currentContext!.findRenderObject()! as RenderBox;
    return box.globalToLocal(global);
  }

  bool _overTray(Offset global) {
    final box = _traySurface.currentContext?.findRenderObject();
    return box is RenderBox &&
        (Offset.zero & box.size).contains(box.globalToLocal(global));
  }

  void _startDrag(String id, Offset global, SignalBoardGeometry geometry) {
    final point = _state.positions[id]!;
    final fromTray = _state.stowed.contains(id);
    final grab = fromTray
        ? Offset.zero
        : _onBoard(global) - geometry.project(point);
    setState(() {
      _animatePulse = false;
      _clearSelection();
      _drag = (
        id: id,
        grab: grab,
        position: point,
        node: null,
        inTray: fromTray,
      );
    });
  }

  void _updateDrag(String id, Offset global, SignalBoardGeometry geometry) {
    final drag = _drag;
    if (drag == null || drag.id != id) return;
    final inTray = _board.canStow(_device(id)) && _overTray(global);
    final point = geometry.unproject(_onBoard(global) - drag.grab);
    final onBoard = BoardViewport.containsPointer(
      _surface.currentContext!,
      global,
    );
    final node = inTray || !onBoard
        ? null
        : _board.snapAt(point, maxDistance: .6);
    final position = inTray
        ? drag.position
        : node?.position ??
              SignalPoint(
                point.x.clamp(0.0, _board.size),
                point.y.clamp(0.0, _board.height),
              );
    if (inTray != drag.inTray ||
        node != drag.node ||
        position != drag.position) {
      setState(
        () => _drag = (
          id: id,
          grab: drag.grab,
          position: position,
          node: node,
          inTray: inTray,
        ),
      );
    }
  }

  void _finishDrag({String? id, bool cancel = false}) {
    final drag = _drag;
    if (drag == null || (id != null && id != drag.id)) return;
    setState(() => _drag = null);
    if (cancel) return;
    if (drag.inTray) {
      _stow(drag.id);
    } else if (drag.node case final node? when _validDrop(drag)) {
      _move(drag.id, node);
    } else {
      GameAudio.play(context, BoardCue.reject);
    }
  }

  bool _validDrop(_PartDrag drag) =>
      drag.inTray ||
      (drag.node != null &&
          _board.canMove(
            drag.id,
            drag.node!.position,
            _state.deployedPositions,
          ));

  GestureRecognizerFactory<ImmediateMultiDragGestureRecognizer> _partPan(
    SignalDevice device,
  ) =>
      GestureRecognizerFactoryWithHandlers<ImmediateMultiDragGestureRecognizer>(
        ImmediateMultiDragGestureRecognizer.new,
        (pan) => pan.onStart = (position) {
          if (device.fixed || _drag != null || _state.alarmFailed) return null;
          final surface = _surface.currentContext?.findRenderObject();
          if (surface is! RenderBox || !surface.hasSize) return null;
          final geometry = SignalBoardGeometry(_board, surface.size);
          _startDrag(device.id, position, geometry);
          return _PartPan(
            position,
            (position) => _updateDrag(device.id, position, geometry),
            (cancel) => _finishDrag(id: device.id, cancel: cancel),
          );
        },
      );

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
      // A pending tap on another part can otherwise restore the old selection.
      _partControlsRevision++;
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
      for (final entry in _state.deployedPositions.entries)
        entry.key: geometry.partBounds(entry.value).shift(boardOrigin),
    };
    final selected = _board.lossFor(device, _state.losses);
    final sheet = context.sheet;
    final labels = {
      for (final loss in device.lossOptions)
        loss: device.kind == SignalDeviceKind.transmitter
            ? context.t('{power} u output', {
                'power': formatDraftingNumber(
                  math.max(0, device.strength - loss),
                ),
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
    _trayExpanded = true;
    widget.onChange(SignalBoardState.starting(_board));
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

  bool _hasRadioReadout(SignalDevice device) =>
      _board.radioLoss == RadioLoss.perRing10 &&
      device.kind == SignalDeviceKind.antenna;

  String _band(SignalDevice device) {
    if (device.mustBeQuiet) return '0';
    if (device.tripStrength case final trip?) {
      return '<${formatDraftingNumber(trip)}';
    }
    final minimum = formatDraftingNumber(device.minimumStrength!);
    if (device.maximumStrength == null) return '≥\u00a0$minimum';
    final maximum = formatDraftingNumber(device.maximumStrength!);
    return minimum == maximum ? minimum : '$minimum–$maximum';
  }

  _RadioFailure? _radioFailure(
    SignalDevice antenna,
    Map<SignalLink, SignalDelivery> deliveries,
    Map<String, SignalPoint> positions,
  ) {
    if (antenna.kind != SignalDeviceKind.antenna) return null;
    final powered = _board.devices.where((device) {
      if (device.radioRange <= 0) return false;
      final feed = _incoming(device, deliveries);
      return feed != null &&
          (!_hasRadioReadout(antenna) || feed.channel == antenna.channel);
    });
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
    Map<String, SignalPoint> positions, {
    String? caseLabel,
  }) {
    final delivery = _incoming(goal, deliveries);
    final isBlocker = goal == _board.alarm?.blocker;
    final radio = _hasRadioReadout(goal)
        ? _board.antennaPower(goal, deliveries)
        : null;
    final joined = goal.dualInput || isBlocker
        ? _board.joinedPower(goal, deliveries)
        : radio;
    final reading = joined?.reading ?? goal.read(delivery);
    final onTarget = radio != null
        ? _board.antennaMeetsTarget(goal, radio)
        : goal.protected
        ? delivery == null || !goal.trips(delivery)
        : reading == SignalReading.accepted &&
              (!isBlocker ||
                  joined!.sources.length == 1 &&
                      joined.sources.contains(_board.alarm?.source));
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
              !isBlocker
                  ? context.t('Online')
                  : context.t('Holding on {sources}', {
                      'sources': joined!.sources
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
    final current = joined?.strength ?? delivery?.strength ?? 0;
    final band = _band(goal);
    final source = isBlocker ? _board.alarm?.source : goal.requiredSource;
    final sourceTarget = source == null
        ? ''
        : context.t(' from {source}', {
            'source': context.t(_device(source).name),
          });

    return Semantics(
      key: ValueKey(
        'signal-goal-${goal.id}${caseLabel == null ? '' : '-$caseLabel'}',
      ),
      container: true,
      label: context.t('{part}. {status}. Target {band} units{source}.', {
        'part': context.t(caseLabel ?? goal.name),
        'status': status,
        'band': band,
        'source': sourceTarget,
      }),
      value: context.t('{value} units', {
        'value': formatDraftingNumber(current),
      }),
      excludeSemantics: true,
      child: DraftingPartRow(
        compact: true,
        reference: _board.partLabel(goal.id),
        name: context
            .t(caseLabel ?? (isBlocker ? 'Blocker' : goal.name))
            .toUpperCase(),
        state: powerReading(current, target: band),
        status: status,
        tone: tone,
        symbol: _symbol(goal, deliveries),
      ),
    );
  }

  Widget _partsList(
    SignalBoardState state,
    Map<SignalLink, SignalDelivery> deliveries,
    Map<String, SignalPoint> positions,
  ) => DraftingPartsList(
    key: const ValueKey('signal-goals'),
    rows: [
      for (final check in state.feedChecks)
        for (final goal in _board.goals)
          _goalIndicator(
            goal,
            check.deliveries,
            positions,
            caseLabel: check.label,
          ),
      for (final goal in _board.goals)
        if (state.feedChecks.isEmpty && goal.requiredSource == null)
          _goalIndicator(goal, deliveries, positions),
      if (_board.alarm case (:final blocker, source: _))
        _goalIndicator(blocker, deliveries, positions),
      for (final goal in _board.goals)
        if (state.feedChecks.isEmpty && goal.requiredSource != null)
          _goalIndicator(goal, deliveries, positions),
      for (final device in _board.devices)
        if (!_state.stowed.contains(device.id) &&
            !_board.goals.contains(device) &&
            device != _board.alarm?.blocker)
          _partRow(device, deliveries),
    ],
  );

  Widget _partRow(
    SignalDevice device,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final incoming = _incoming(device, deliveries);
    final reading = _partReading(device, deliveries) ?? '';
    final output =
        device.kind == SignalDeviceKind.transmitter && device.outputs > 1
        ? context.t('{strength} per output', {'strength': reading})
        : reading;
    final channel = _board.radioLoss == RadioLoss.perRing10
        ? switch (device.kind) {
            SignalDeviceKind.transmitter => device.channel,
            SignalDeviceKind.broadcaster => incoming?.channel,
            _ => null,
          }
        : null;
    final wrongChannel =
        device.kind == SignalDeviceKind.antenna &&
        device.read(incoming) == SignalReading.wrongChannel;
    return DraftingPartRow(
      key: ValueKey('signal-reading-${device.id}'),
      compact: true,
      reference: _board.partLabel(device.id),
      name: context.t(device.name).toUpperCase(),
      state: channel == null
          ? output
          : context.t('{reading} · Ch {channel}', {
              'reading': output,
              'channel': channel,
            }),
      status: wrongChannel ? context.t('Wrong channel') : null,
      tone: wrongChannel ? PartTone.warning : PartTone.plain,
      symbol: _symbol(device, deliveries),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drag = _drag;
    final validDrop = drag != null && _validDrop(drag);
    final previewState = switch (drag) {
      (:final id, inTray: true, grab: _, position: _, node: _) =>
        _state.copyWith(stowed: {..._state.stowed, id}),
      (:final id, :final position, grab: _, node: _, inTray: _)
          when validDrop =>
        _state.copyWith(
          positions: {..._state.positions, id: position},
          stowed: _state.stowed.difference({id}),
        ),
      _ => _state,
    };
    final positions = drag == null || drag.inTray || validDrop
        ? previewState.deployedPositions
        : {..._state.deployedPositions, drag.id: drag.position};
    final cableIssues = {
      for (final link in previewState.links)
        link: ?_installedIssue(link, positions),
    };
    final deliveries = previewState.deliveries;
    final alarmAtRisk = validDrop && _board.interruptsAlarm(deliveries);
    final alarmWarning = alarmAtRisk
        ? context.t('This placement would interrupt the alarm blocker.')
        : null;
    final activePart = drag?.inTray == true
        ? null
        : _board.device(drag?.id ?? _inspected ?? '');
    final selectedOutput = drag == null
        ? _selectedOutput
        : activePart != null && activePart.outputs > 0
        ? (id: drag.id, port: 0)
        : null;
    final visibleDeliveries = drag != null && !validDrop
        ? const <SignalLink, SignalDelivery>{}
        : deliveries;
    final symbols = context.symbols;
    final power = symbols == PartSymbols.glass || symbols == PartSymbols.brass
        ? _partPower(previewState, visibleDeliveries)
        : const <String, double>{};
    return PuzzleConsole(
      brief: widget.brief,
      navigation: widget.navigation,
      tools: _toolbar(),
      playfield: SignalPlayfield(
        state: previewState,
        positions: positions,
        beyondReach: cableIssues.keys.toSet(),
        deliveries: visibleDeliveries,
        inspectedPart: _inspected,
        placement: drag == null
            ? null
            : (id: drag.id, node: drag.node, valid: validDrop),
        selectedOutput: selectedOutput,
        preview: drag == null ? _preview?.link : null,
        previewType: _preview?.type ?? LeadType.patch,
        previewRejected: _preview?.rejected ?? false,
        socketMarks: _socketMarks(),
        onSocketTap: drag == null && !_state.alarmFailed ? _tapSocket : null,
        animatedRevision: drag == null && _animatePulse ? _pulseRevision : null,
        surfaceKey: _surface,
        onBackgroundTap: () => setState(_clearSelection),
        onCableDoubleTap: drag == null && !_state.alarmFailed
            ? _disconnect
            : null,
        buildPart: (device, geometry) => _movablePart(
          device,
          geometry,
          visibleDeliveries,
          power[device.id] ?? 0,
        ),
      ),
      readings: _partsList(previewState, visibleDeliveries, positions),
      tray: _trayStock.isEmpty ? null : _tray(),
      inventory: _inventory(),
      fabrication: widget.openAssembly == null
          ? null
          : FabricationControls(
              empty: _state.assembly == null,
              onWorkbench: drag == null
                  ? () => _fitAssembly(insert: false)
                  : null,
              onInsert: drag == null ? () => _fitAssembly(insert: true) : null,
            ),
      canLeave: drag == null,
      onHelp: () => showPartGuide(
        context,
        puzzleParts: {...signalGuideParts(_board), ...widget.otherSectionParts},
        revealedParts: widget.revealedParts,
      ),
      failureMessage: _state.alarmFailed
          ? context.t(
              'The alarm blocker’s signal no longer meets its target. Undo or reset the room.',
            )
          : null,
      feedback: _state.alarmFailed
          ? null
          : _actionFeedback(alarmWarning, activePart, selectedOutput),
    );
  }

  Widget _tray() {
    final drag = _drag;
    final previewSlot = drag?.inTray == true
        ? _trayStock.indexWhere((device) => device.id == drag!.id)
        : null;
    return PartsTray(
      key: _traySurface,
      expanded: _trayExpanded,
      onToggle: drag == null
          ? () => setState(() => _trayExpanded = !_trayExpanded)
          : null,
      storedCount: _state.stowed.length,
      previewSlot: previewSlot,
      parts: [
        for (final (index, device) in _trayStock.indexed)
          if (_state.stowed.contains(device.id) || index == previewSlot)
            _trayPart(device)
          else
            null,
      ],
    );
  }

  Widget _trayPart(SignalDevice device) {
    final hidden = _drag?.id == device.id && !_drag!.inTray;
    void place() {
      final available = _board.gridNodes.where(
        (node) => _canMove(device.id, node.position),
      );
      final node = nearestPlacementNode(
        _state.positions[device.id]!,
        available,
      );
      if (node != null) _move(device.id, node);
    }

    return Listener(
      onPointerCancel: (_) => _finishDrag(id: device.id, cancel: true),
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {ImmediateMultiDragGestureRecognizer: _partPan(device)},
        child: Opacity(
          opacity: hidden ? 0 : 1,
          child: TrayPart(
            key: ValueKey('tray-part-${device.id}'),
            name: device.name,
            reference: _board.partLabel(device.id),
            onPlace: _drag == null && !_state.alarmFailed ? place : null,
            symbol: SignalComponent(
              device: device,
              flipped: _state.flipped.contains(device.id),
            ),
          ),
        ),
      ),
    );
  }

  Map<String, double> _partPower(
    SignalBoardState state,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    final power = <String, double>{};
    void receive(String id, double strength) =>
        power[id] = (power[id] ?? 0) + strength;

    for (final MapEntry(key: link, value: delivery) in deliveries.entries) {
      if (link.output != SignalBoard.radioOutput ||
          _board.radioLoss != RadioLoss.perRing10) {
        receive(link.to, delivery.strength);
      }
    }
    for (final device in _board.devices) {
      if (_hasRadioReadout(device)) {
        power[device.id] = _board.antennaPower(device, deliveries).strength;
      } else if (device.kind == SignalDeviceKind.transmitter ||
          device.kind == SignalDeviceKind.lightPickup) {
        final source = state.sourceStrengths[device.id] ?? device.strength;
        final loss = _board.lossFor(device, state.losses);
        power[device.id] = math.max(power[device.id] ?? 0, source - loss);
      }
    }
    if (state.light case final light?) {
      for (final beam in light.paths.segments) {
        if (beam.toOptic case final optic?) {
          final emitter = light.emitters[beam.source].id;
          receive(optic, (power[emitter] ?? 0) * beam.strength);
        }
      }
    }
    return power;
  }

  Widget? _actionFeedback(
    String? alarmWarning,
    SignalDevice? part,
    SignalOutput? output,
  ) {
    final message = alarmWarning ?? (_drag == null ? _message : null);
    if (message != null) {
      return _diagnostic(
        message,
        lead: _drag == null ? _preview?.type : null,
        warning: alarmWarning != null,
      );
    }
    if (part == null) return null;
    if (_drag == null) {
      if (part == _board.alarm?.blocker) return _alarmFeeds(part);
      for (final link in _state.links) {
        if (link.from != part.id && link.to != part.id) continue;
        if (_installedIssue(link, _state.positions) case final issue?) {
          final type = _state.leadType(link);
          return _diagnostic(_cableMessage(issue, link, type));
        }
      }
      if (part.kind == SignalDeviceKind.antenna) {
        return _diagnostic(_inspectAntenna(part));
      }
      if (_wiringStart?.socket?.output == false) {
        return _diagnostic(context.t('Tap an output to connect a cable.'));
      }
    }
    if (output != null) {
      return _diagnostic(
        context.t('Cable reach {reach} units', {
          'reach': _device(output.id).range,
        }),
      );
    }
    if (part.radioRange > 0) {
      return _diagnostic(
        context.t('Radio coverage {reach} grid steps', {
          'reach': part.radioRange,
        }),
      );
    }
    return null;
  }

  Widget _diagnostic(String message, {LeadType? lead, bool warning = false}) =>
      Semantics(
        liveRegion: true,
        child: Row(
          spacing: 6,
          children: [
            if (lead != null)
              Semantics(
                label: context.t(lead.label),
                child: LeadSymbol(
                  key: const ValueKey('lead-preview-symbol'),
                  type: lead,
                ),
              ),
            Expanded(
              child: Text(
                message,
                style: draftingLettering(
                  12,
                  spacing: .2,
                  color: warning ? context.sheet.stamp : context.sheet.ink,
                ),
              ),
            ),
          ],
        ),
      );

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
    double power,
  ) {
    final size = geometry.partSize;
    final point = _state.positions[device.id]!;
    final flipped = _state.flipped.contains(device.id);
    final center = size.center(Offset.zero);
    final socketCenters = geometry.socketCenters(
      device,
      center: center,
      flipped: flipped,
    );
    SignalSocket? socketAt(Offset local) =>
        geometry.socketAt(local, socketCenters, partCenter: center);

    final selected = _wiringStart?.id == device.id || _inspected == device.id;
    final held = _drag?.id == device.id;
    final validDrop = !held || _validDrop(_drag!);
    final canFlip = device.canFlip && !_state.alarmFailed;
    final actions = <CustomSemanticsAction, VoidCallback>{};
    if (_drag == null) {
      if (!_state.alarmFailed && _board.canStow(device)) {
        actions[CustomSemanticsAction(
          label: context.t('Return to tray'),
        )] = () =>
            _stow(device.id);
      }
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
            _tapSocket((id: device.id, output: false, index: input));
      }
      for (var port = 0; port < device.outputs; port++) {
        final label = device.outputs == 1
            ? context.t('Use output')
            : context.t('Use output {port}', {'port': port + 1});
        actions[CustomSemanticsAction(label: label)] = () =>
            _tapSocket((id: device.id, output: true, index: port));
      }
      if (!_state.alarmFailed) {
        for (final link in _state.links.where(
          (link) => link.from == device.id,
        )) {
          final label = device.outputs == 1
              ? context.t('Disconnect cable')
              : context.t('Disconnect output {port}', {
                  'port': link.output + 1,
                });
          actions[CustomSemanticsAction(label: label)] = () =>
              _disconnect(link);
        }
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
    final fraction = device.splitter?.fraction;
    final reading = _partReading(device, deliveries);
    return Semantics(
      label: [
        context.t(device.name),
        ?fraction,
        ?reading,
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
                      _tapPart(device, socket: socketAt(details.localPosition));
                    },
                  ),
              if (canFlip)
                _PartDoubleTap:
                    GestureRecognizerFactoryWithHandlers<_PartDoubleTap>(
                      _PartDoubleTap.new,
                      (tap) {
                        tap.isBody = (local) => socketAt(local) == null;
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
              if (!device.fixed && !_state.alarmFailed)
                ImmediateMultiDragGestureRecognizer: _partPan(device),
            },
            child: Opacity(
              opacity: held && _drag!.inTray ? 0 : (validDrop ? 1 : .55),
              child: _partFace(
                device,
                geometry,
                held || selected,
                deliveries,
                power,
                reading,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _partReading(
    SignalDevice device,
    Map<SignalLink, SignalDelivery> deliveries,
  ) {
    if (device == _board.alarm?.blocker) {
      final power = _board.alarmPower(deliveries)!;
      return powerReading(power.strength);
    }
    if (_hasRadioReadout(device)) {
      return powerReading(_board.antennaPower(device, deliveries).strength);
    }
    final incoming = _incoming(device, deliveries)?.strength ?? 0;
    final loss = _board.lossFor(device, _state.losses);
    return switch (device.kind) {
      SignalDeviceKind.transmitter => powerReading(
        math.max(
          0,
          (_state.sourceStrengths[device.id] ?? device.strength) - loss,
        ),
      ),
      SignalDeviceKind.attenuator => powerReading(-loss),
      SignalDeviceKind.splitter => powerReading(incoming / device.outputs),
      SignalDeviceKind.mirror || SignalDeviceKind.opticalSplitter => null,
      SignalDeviceKind.assemblyCase => context.t(
        _state.assembly == null ? 'Empty' : 'Fitted',
      ),
      SignalDeviceKind.lightEmitter => powerReading(incoming),
      SignalDeviceKind.lightPickup => powerReading(
        incoming > 0
            ? incoming
            : _state.sourceStrengths[device.id] ?? device.strength,
      ),
      SignalDeviceKind.receiver ||
      SignalDeviceKind.antenna ||
      SignalDeviceKind.relay ||
      SignalDeviceKind.broadcaster => powerReading(incoming),
    };
  }

  Widget _partFace(
    SignalDevice device,
    SignalBoardGeometry geometry,
    bool highlighted,
    Map<SignalLink, SignalDelivery> deliveries,
    double power,
    String? reading,
  ) {
    final symbols = context.symbols;
    final fraction =
        symbols == PartSymbols.brass || symbols == PartSymbols.survey
        ? null
        : device.splitter?.fraction;
    return Stack(
      fit: StackFit.expand,
      children: [
        _symbol(device, deliveries, highlighted: highlighted, power: power),
        if ((fraction ?? reading) case final mark?)
          Positioned.fromRect(
            rect: geometry.readoutBounds(
              device,
              flipped: _state.flipped.contains(device.id),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mark,
                maxLines: 1,
                style: draftingLettering(
                  11,
                  spacing: .1,
                  fraction: fraction != null,
                ),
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
    double power = 0,
  }) => Builder(
    builder: (context) => SignalComponent(
      device: device,
      power: power,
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
              (output: true, index: link.output): _accent(
                context,
                delivery.source,
              )
            else if (link.to == device.id)
              (output: false, index: link.input): _accent(
                context,
                delivery.source,
              ),
      },
    ),
  );

  Color _accent(BuildContext context, String source) =>
      _board.device(source)?.alternateTint == true
      ? context.sheet.alarmBeam
      : context.sheet.beam;

  String _inputName(int input) => input == 0 ? 'A' : 'B';

  Widget _alarmFeeds(SignalDevice blocker) => Row(
    spacing: 8,
    children: [
      for (var input = 0; input < blocker.inputs; input++)
        Expanded(
          child: Text(
            '${_inputName(input)} · ${powerReading(_board.alarmFeed(_state.deliveries, input)?.strength ?? 0)}',
            style: draftingLettering(12, spacing: 0),
          ),
        ),
    ],
  );

  String _inspectAntenna(SignalDevice antenna) {
    final details = [
      context.t('Channel {channel}', {'channel': antenna.channel}),
      if (antenna.protected)
        context.t('Target {band} u', {'band': _band(antenna)}),
    ];
    final deliveries = _state.deliveries;
    if (_hasRadioReadout(antenna)) {
      final arrivals = _board.radioArrivals(antenna, deliveries);
      for (final MapEntry(key: link, value: signal) in arrivals) {
        final mast = _board.partLabel(link.from);
        final strength = formatDraftingNumber(signal.strength);
        details.add(
          signal.channel == antenna.channel
              ? context.t('{mast} delivers {strength} u', {
                  'mast': mast,
                  'strength': strength,
                })
              : context.t(
                  '{mast} ignored on channel {channel} ({strength} u)',
                  {
                    'mast': mast,
                    'channel': signal.channel,
                    'strength': strength,
                  },
                ),
        );
      }
      if (arrivals.isEmpty) {
        final failure = _radioFailure(
          antenna,
          deliveries,
          _state.deployedPositions,
        );
        if (failure != null) details.add(context.t(failure.status));
      }
      return details.join(' · ');
    }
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
        'distance': formatDraftingNumber(path.distance),
        'reach': mast.radioRange,
      }),
    );
    if (delivery != null &&
        antenna.read(delivery) == SignalReading.wrongChannel) {
      details.add(
        context.t('Received channel {channel} (wrong channel)', {
          'channel': delivery.channel,
        }),
      );
    }
    return details.join(' · ');
  }
}
