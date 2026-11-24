import 'assembly.dart';
import 'endless_levels.dart';
import 'optical_bay.dart';
import 'optical_data.dart';
import 'signal_board.dart';
import 'signal_board_state.dart';
import 'splitter_blueprint.dart';
import 'tutorial.dart';

class GameSave {
  factory GameSave.starting(TutorialLesson lesson) {
    switch (lesson) {
      case WiredLesson(:final board):
        return GameSave.fromSignal(lesson, SignalBoardState.starting(board));
      case OpticalLesson(:final board, :final wiredBoard):
        final layout = board.startingLayout;
        final data = board.dataForOpening(layout);
        return wiredBoard == null
            ? GameSave(lesson, layout: layout, opticalData: data)
            : GameSave.fromSignal(
                lesson,
                SignalBoardState.starting(wiredBoard),
                layout: layout,
                opticalData: data,
              );
      case AssemblyLesson():
        return GameSave(lesson);
    }
  }

  factory GameSave(
    TutorialLesson lesson, {
    List<Optic>? layout,
    OpticalData? opticalData,
    List<SignalLink>? links,
    Map<String, SignalPoint>? positions,
    Set<String>? flipped,
    Map<String, int> losses = const {},
    Map<SignalLink, LeadType> leadTypes = const {},
    AssemblyBlueprint? assembly,
    bool assemblyInstalled = false,
  }) {
    if (lesson is AssemblyLesson &&
        assembly != null &&
        !lesson.fixture.accepts(assembly)) {
      throw ArgumentError('Assembly does not fit this sheet.');
    }
    final wired = switch (lesson) {
      WiredLesson(:final board) => board,
      OpticalLesson(:final wiredBoard) => wiredBoard,
      AssemblyLesson() => null,
    };
    final optics = List<Optic>.unmodifiable(
      layout ?? (lesson is OpticalLesson ? lesson.board.initial : const []),
    );
    if (wired != null) {
      return GameSave._wired(
        lesson,
        SignalBoardState(
          wired,
          links: links,
          positions: positions,
          flipped: flipped,
          losses: losses,
          leadTypes: leadTypes,
          assembly: assemblyInstalled ? assembly : null,
        ),
        optics,
        opticalData ??
            (lesson is OpticalLesson
                ? lesson.board.initialData
                : emptyOpticalData),
      );
    }
    return GameSave._(
      lesson,
      layout: optics,
      opticalData:
          opticalData ??
          (lesson is OpticalLesson
              ? lesson.board.initialData
              : emptyOpticalData),
      links: List.unmodifiable(links ?? const []),
      positions: Map.unmodifiable(positions ?? const {}),
      flipped: Set.unmodifiable(flipped ?? const {}),
      losses: Map.unmodifiable(losses),
      assembly: lesson is AssemblyLesson
          ? (assembly ?? AssemblyBlueprint.blank).withJacks(
              lesson.fixture.feeds.length,
              lesson.fixture.targets.length,
            )
          : null,
      assemblyInstalled:
          assemblyInstalled && lesson is AssemblyLesson && assembly != null,
    );
  }

  factory GameSave.fromSignal(
    TutorialLesson lesson,
    SignalBoardState state, {
    List<Optic>? layout,
    OpticalData? opticalData,
  }) {
    assert(
      identical(switch (lesson) {
        WiredLesson(:final board) => board,
        OpticalLesson(:final wiredBoard) => wiredBoard,
        AssemblyLesson() => null,
      }, state.board),
    );
    return GameSave._wired(
      lesson,
      state,
      List.unmodifiable(
        layout ?? (lesson is OpticalLesson ? lesson.board.initial : const []),
      ),
      opticalData ??
          (lesson is OpticalLesson
              ? lesson.board.initialData
              : emptyOpticalData),
    );
  }

  factory GameSave._wired(
    TutorialLesson lesson,
    SignalBoardState state,
    List<Optic> layout,
    OpticalData opticalData,
  ) {
    if (lesson case OpticalLesson(:final board, :final wiredFeeds)
        when wiredFeeds.isNotEmpty) {
      final trace = traceOptics(board, layout, data: opticalData);
      state = state.copyWith(
        sourceStrengths: Map.unmodifiable({
          for (final MapEntry(key: source, value: receiver)
              in wiredFeeds.entries)
            source:
                board.receivers[receiver].requiredPayload != null &&
                    !trace.meetsGoal(board, receiver)
                ? 0.0
                : trace.receivedPower(receiver) * 100,
        }),
      );
    }
    return GameSave._(
      lesson,
      layout: layout,
      opticalData: opticalData,
      links: state.links,
      positions: state.positions,
      flipped: state.flipped,
      losses: state.losses,
      signal: state,
      assembly: state.assembly,
      assemblyInstalled: state.assembly != null,
    );
  }

  GameSave._(
    this.lesson, {
    required this.layout,
    this.opticalData = emptyOpticalData,
    required this.links,
    required this.positions,
    required this.flipped,
    required this.losses,
    this.signal,
    this.assembly,
    this.assemblyInstalled = false,
  });

  final TutorialLesson lesson;
  OpticalLevel? get opticalBoard => switch (lesson) {
    OpticalLesson(:final board) => board,
    _ => null,
  };
  SignalBoard? get wiredBoard => signal?.board;
  final SignalBoardState? signal;
  final AssemblyBlueprint? assembly;
  final bool assemblyInstalled;
  final List<Optic> layout;
  final OpticalData opticalData;
  final List<SignalLink> links;
  final Map<String, SignalPoint> positions;
  final Set<String> flipped;
  final Map<String, int> losses;

  Map<SignalLink, SignalDelivery> get deliveries =>
      signal?.deliveries ?? const {};
  bool get alarmFailed => signal?.alarmFailed ?? false;
  late final OpticalTrace? opticalTrace = switch (opticalBoard) {
    final level? => traceOptics(level, layout, data: opticalData),
    null => null,
  };
  bool get opticsAlarmFailed =>
      opticalTrace?.interruptsAlarm(opticalBoard!) ?? false;
  bool get opticsSolved => opticalTrace?.solves(opticalBoard!) ?? true;

  int parValue(ParMeasure measure) => switch (measure) {
    ParMeasure.parts => _activeLooseOptics,
    ParMeasure.leads => links.length,
    ParMeasure.cable => (_cableLength * 100).round(),
  };

  double get _cableLength {
    final state = signal;
    if (state == null) return 0;
    return links.fold(0.0, (sum, link) {
      return sum +
          state.board.distance(
            link,
            positions,
            flipped: flipped,
            type: state.leadType(link),
          );
    });
  }

  int get _activeLooseOptics {
    final board = opticalBoard;
    final touched = {
      for (final trace in [
        ?opticalTrace,
        if (board != null)
          for (final step in board.sendSteps.take(opticalData.acceptedSends))
            traceOptics(
              board,
              layout,
              data: opticalData.forSend(route: step.routeB),
            ),
      ])
        for (final beam in trace.segments) ...[
          beam.fromOptic,
          beam.toOptic,
          beam.blockingOptic,
        ],
    };
    return layout
        .where((optic) => !optic.fixed && touched.contains(optic.id))
        .length;
  }

  bool get solved => switch (lesson) {
    AssemblyLesson(:final fixture) =>
      assemblyInstalled && fixture.solves(assembly!),
    _ => opticsSolved && (signal?.solved ?? true),
  };

  Map<String, Object> toJson() => {
    'board': lesson.id,
    if (assembly case final design?) ...{
      'assembly': design.toJson(),
      'assemblyInstalled': assemblyInstalled,
    },
    if (wiredBoard != null) ...{
      'flipped': flipped.toList(),
      if (signal!.stowed.isNotEmpty) 'stowed': signal!.stowed.toList(),
      'losses': losses,
      'positions': {
        for (final entry in positions.entries)
          entry.key: {'x': entry.value.x, 'y': entry.value.y},
      },
      'links': [
        for (final link in links)
          {
            'from': link.from,
            'to': link.to,
            'input': link.input,
            'output': link.output,
            if (signal!.leadTypes[link] case final type?) 'lead': type.name,
          },
      ],
    },
    if (!opticalData.isEmpty)
      'opticalData': {
        if (opticalData.source case final value?) 'source': value.name,
        if (opticalData.memory.isNotEmpty)
          'memory': {
            for (final entry in opticalData.memory.entries)
              '${entry.key}': entry.value.name,
          },
        if (opticalData.sent) 'sent': true,
        if (opticalData.selectorB) 'selectorB': true,
        if (opticalData.sentToB) 'sentToB': true,
        if (opticalData.acceptedSends > 0)
          'acceptedSends': opticalData.acceptedSends,
      },
    if (opticalBoard != null)
      'layout': [
        for (final optic in layout)
          {
            'id': optic.id,
            'x': optic.position.x,
            'y': optic.position.y,
            'turned': optic.turned,
            if (optic.inTray) 'inTray': true,
            if (optic.blueprint case final blueprint?)
              'blueprint': blueprint.toJson(),
          },
      ],
  };

  factory GameSave.fromJson(Map<String, dynamic> json) {
    if (json['board'] case final String id) {
      return switch (endlessLevelsByLessonId[id]?.lesson) {
        final OpticalLesson lesson => _readOpticalSave(
          lesson,
          json['layout'],
          data: json['opticalData'],
          signal: lesson.wiredBoard == null
              ? null
              : _readSignalState(lesson.wiredBoard!, json),
        ),
        final WiredLesson lesson => _readWiredSave(lesson, json),
        final AssemblyLesson lesson => _readAssemblySave(
          lesson,
          json['assembly'],
          installed: json['assemblyInstalled'],
        ),
        null => throw const FormatException('Unknown lesson.'),
      };
    }
    throw const FormatException('Missing puzzle ID.');
  }

  static GameSave _readAssemblySave(
    AssemblyLesson lesson,
    Object? data, {
    required Object? installed,
  }) {
    if (installed != null && installed is! bool) {
      throw const FormatException('Invalid fitted assembly flag.');
    }
    final fixture = lesson.fixture;
    final design = AssemblyBlueprint.fromJson(data);
    if (!fixture.accepts(design)) {
      throw const FormatException('Assembly does not fit this sheet.');
    }
    return GameSave(
      lesson,
      assembly: design,
      assemblyInstalled: installed == true,
    );
  }

  static GameSave _readOpticalSave(
    OpticalLesson lesson,
    Object? rows, {
    required Object? data,
    SignalBoardState? signal,
  }) {
    final level = lesson.board;
    if (rows is! List) throw const FormatException('Missing board.');
    if (rows.length != level.initial.length) {
      throw const FormatException('Incomplete board.');
    }
    final byId = <String, Optic>{};
    for (final row in rows) {
      if (row is! Map) throw const FormatException('Invalid optic.');
      final entry = row;
      final id = entry['id'];
      final inTray = entry['inTray'];
      final template = level.initial.where((o) => o.id == id).firstOrNull;
      if (template == null ||
          byId.containsKey(template.id) ||
          entry['turned'] is! bool ||
          (entry.containsKey('inTray') && inTray is! bool) ||
          (inTray == true && !level.canStow(template)) ||
          entry['x'] is! num ||
          entry['y'] is! num) {
        throw const FormatException('Invalid optic.');
      }
      final p = FloorPoint(
        (entry['x'] as num).toDouble(),
        (entry['y'] as num).toDouble(),
      );
      if (!p.x.isFinite || !p.y.isFinite) {
        throw const FormatException('Invalid position.');
      }
      SplitterBlueprint? blueprint;
      if (entry.containsKey('blueprint')) {
        blueprint = SplitterBlueprint.fromJson(entry['blueprint']);
        if (template.fabricationSocket?.accepts(blueprint) != true) {
          throw const FormatException('This optic cannot fit a blueprint.');
        }
      }
      byId[template.id] = Optic(
        template.id,
        template.kind,
        p,
        turned: entry['turned'] as bool,
        fixed: template.fixed,
        inTray: inTray == true,
        blueprint: blueprint,
        converter: template.converter,
        axialMirror: template.axialMirror,
      );
    }
    final layout = [for (final template in level.initial) byId[template.id]!];
    for (final optic in layout) {
      final template = level.initial.singleWhere((o) => o.id == optic.id);
      final validPosition =
          optic.inTray ||
          optic.position == template.position ||
          (!optic.fixed &&
              level.canPlace(optic, layout) &&
              (optic.converter == null ||
                  level.snapAt(optic.position, maxDistance: 0) != null));
      if (!validPosition) {
        throw FormatException(
          'Invalid placement for ${optic.id} on ${lesson.id}.',
        );
      }
      if (!optic.canTurn && optic.turned != template.turned) {
        throw const FormatException('Invalid optic orientation.');
      }
    }
    final opticalData = data == null
        ? level.dataForOpening(layout)
        : _readOpticalData(level, data);
    for (final step in level.sendSteps.take(opticalData.acceptedSends)) {
      final replay = traceOptics(
        level,
        layout,
        data: opticalData.forSend(route: step.routeB),
      );
      if (!replay.acceptsSend(level, step)) {
        throw const FormatException('Invalid saved send sequence.');
      }
    }
    return signal == null
        ? GameSave(lesson, layout: layout, opticalData: opticalData)
        : GameSave.fromSignal(
            lesson,
            signal,
            layout: layout,
            opticalData: opticalData,
          );
  }

  static OpticalBit _readBit(Object? value) => switch (value) {
    'zero' => OpticalBit.zero,
    'one' => OpticalBit.one,
    _ => throw const FormatException('Invalid saved bit.'),
  };

  static OpticalData _readOpticalData(OpticalLevel level, Object? values) {
    if (values is! Map) throw const FormatException('Invalid optical data.');
    final source = values.containsKey('source')
        ? _readBit(values['source'])
        : null;
    final memory = <int, OpticalBit>{};
    final inputs = {for (final slot in level.registers) slot.input};
    if (values.containsKey('stored')) {
      // Version 14 saves from before the multi-register fixtures.
      final register = level.register;
      if (register == null || values.containsKey('memory')) {
        throw const FormatException('Invalid saved register.');
      }
      memory[register.input] = _readBit(values['stored']);
    }
    if (values.containsKey('memory')) {
      final raw = values['memory'];
      if (raw is! Map) throw const FormatException('Invalid saved registers.');
      for (final entry in raw.entries) {
        final key = entry.key;
        final input = key is String ? int.tryParse(key) : null;
        if (input == null || memory.containsKey(input)) {
          throw const FormatException('Invalid saved register.');
        }
        memory[input] = _readBit(entry.value);
      }
    }
    final sent = values['sent'] ?? false;
    final selectorB = values['selectorB'] ?? false;
    final sentToB = values['sentToB'] ?? false;
    final accepted = values['acceptedSends'] ?? 0;
    if (sent is! bool ||
        selectorB is! bool ||
        sentToB is! bool ||
        accepted is! int ||
        accepted < 0 ||
        accepted > level.sendSteps.length ||
        (source != null && !level.editableBit) ||
        memory.keys.any((input) => !inputs.contains(input)) ||
        (sent && memory.isEmpty) ||
        (!sent && (sentToB || accepted != 0)) ||
        (level.selector == null && (selectorB || sentToB))) {
      throw const FormatException('Invalid optical data state.');
    }
    return OpticalData(
      source: source,
      memory: Map.unmodifiable(memory),
      sent: sent,
      selectorB: selectorB,
      sentToB: sentToB,
      acceptedSends: accepted,
    );
  }

  static GameSave _readWiredSave(
    WiredLesson lesson,
    Map<String, dynamic> json,
  ) => GameSave.fromSignal(lesson, _readSignalState(lesson.board, json));

  static SignalBoardState _readSignalState(
    SignalBoard board,
    Map<String, dynamic> json,
  ) {
    final stowed = _readStowed(board, json['stowed']);
    final positions = _readPositions(board, json['positions'], stowed);
    final (flipped, losses) = _readSettings(board, json);
    final rows = json['links'];
    if (rows is! List) throw const FormatException('Missing cables.');
    final links = <SignalLink>[];
    final leadTypes = <SignalLink, LeadType>{};
    for (final row in rows) {
      if (row case {
        'from': final String from,
        'to': final String to,
        'input': final int input,
        'output': final int output,
      }) {
        if (!positions.containsKey(from) ||
            !positions.containsKey(to) ||
            stowed.contains(from) ||
            stowed.contains(to)) {
          throw const FormatException('Invalid cable endpoint.');
        }
        final link = (from: from, to: to, input: input, output: output);
        final type = row.containsKey('lead')
            ? LeadType.values
                  .where((type) => type.name == row['lead'])
                  .firstOrNull
            : LeadType.patch;
        if (type == null) throw const FormatException('Invalid lead type.');
        _appendLink(
          board,
          links,
          link,
          positions,
          type: type,
          leadTypes: leadTypes,
        );
        if (type != LeadType.patch) leadTypes[link] = type;
      } else {
        throw const FormatException('Invalid cable.');
      }
    }
    AssemblyBlueprint? fitted;
    if (json['assembly'] case final design?) {
      fitted = AssemblyBlueprint.fromJson(design);
      if (board.fabrication?.accepts(fitted) != true ||
          json['assemblyInstalled'] != true) {
        throw const FormatException('Assembly does not fit this sheet.');
      }
    }
    return SignalBoardState(
      board,
      links: links,
      positions: positions,
      flipped: flipped,
      losses: losses,
      leadTypes: leadTypes,
      stowed: stowed,
      assembly: fitted,
    );
  }

  static void _appendLink(
    SignalBoard board,
    List<SignalLink> links,
    SignalLink link,
    Map<String, SignalPoint> positions, {
    LeadType type = LeadType.patch,
    Map<SignalLink, LeadType> leadTypes = const {},
  }) {
    if (links.any(
          (other) => other.to == link.to && other.input == link.input,
        ) ||
        board.linkIssue(
              links,
              link,
              positions: positions,
              checkReach: false,
              type: type,
              leadTypes: leadTypes,
            ) !=
            null) {
      throw const FormatException('Invalid cable.');
    }
    links.add(link);
  }

  static (Set<String>, Map<String, int>) _readSettings(
    SignalBoard board,
    Map<String, dynamic> json,
  ) {
    final flips = json['flipped'];
    final settings = json['losses'];
    if (flips is! List || settings is! Map) {
      throw const FormatException('Invalid component settings.');
    }
    final flipped = <String>{};
    for (final id in flips) {
      final device = id is String ? board.device(id) : null;
      if (device == null || !flipped.add(device.id)) {
        throw const FormatException('Invalid flipped component.');
      }
    }
    for (final device in board.devices) {
      if (device.canFlip || device.canTurn) {
        continue;
      }
      if (flipped.contains(device.id) !=
          board.initialFlipped.contains(device.id)) {
        throw const FormatException('Invalid component orientation.');
      }
    }
    final losses = <String, int>{};
    for (final entry in settings.entries) {
      final id = entry.key;
      final loss = entry.value;
      final device = id is String ? board.device(id) : null;
      if (device == null ||
          loss is! int ||
          !device.lossOptions.contains(loss)) {
        throw const FormatException('Invalid signal loss.');
      }
      losses[device.id] = loss;
    }
    return (flipped, losses);
  }

  static Set<String> _readStowed(SignalBoard board, Object? data) {
    if (data == null) return const {};
    if (data is! List) throw const FormatException('Invalid tray.');
    final stowed = <String>{};
    for (final id in data) {
      final device = id is String ? board.device(id) : null;
      if (device == null || !board.canStow(device) || !stowed.add(device.id)) {
        throw const FormatException('Invalid tray part.');
      }
    }
    return stowed;
  }

  static Map<String, SignalPoint> _readPositions(
    SignalBoard board,
    Object? data,
    Set<String> stowed,
  ) {
    final devices = board.devices;
    if (data is! Map || data.length != devices.length) {
      throw const FormatException('Missing device positions.');
    }
    final positions = <String, SignalPoint>{
      for (final device in devices)
        if (device.fixed) device.id: device.initialPosition,
    };
    final trayPositions = <String, SignalPoint>{};
    for (final device in devices) {
      final point = switch (data[device.id]) {
        {'x': final num x, 'y': final num y} => SignalPoint(
          x.toDouble(),
          y.toDouble(),
        ),
        _ => null,
      };
      if (point == null ||
          !point.x.isFinite ||
          !point.y.isFinite ||
          (device.fixed
              ? point != device.initialPosition
              : !board.canMove(
                  device.id,
                  point,
                  stowed.contains(device.id) ? const {} : positions,
                ))) {
        throw const FormatException('Invalid device position.');
      }
      final destination = stowed.contains(device.id)
          ? trayPositions
          : positions;
      destination[device.id] = point;
    }
    return {...positions, ...trayPositions};
  }
}
