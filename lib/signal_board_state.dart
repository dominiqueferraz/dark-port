import 'assembly.dart';
import 'signal_board.dart';

/// An immutable wired board snapshot for play, history, previews or storage.
class SignalBoardState {
  SignalBoardState(
    this.board, {
    List<SignalLink>? links,
    Map<String, SignalPoint>? positions,
    Set<String>? flipped,
    Set<String> stowed = const {},
    Map<String, int> losses = const {},
    Map<SignalLink, LeadType> leadTypes = const {},
    this.sourceStrengths = const {},
    this.assembly,
  }) : links = List.unmodifiable(
         (links ?? board.initialLinks).where(
           (link) => !stowed.contains(link.from) && !stowed.contains(link.to),
         ),
       ),
       stowed = Set.unmodifiable(stowed),
       positions = Map.unmodifiable(positions ?? board.initialPositions),
       flipped = Set.unmodifiable(flipped ?? board.initialFlipped),
       losses = Map.unmodifiable({
         for (final entry in losses.entries)
           if (board.device(entry.key)?.lossOptions.contains(entry.value) ??
               false)
             entry.key: entry.value,
       }),
       leadTypes = Map.unmodifiable({
         for (final link in links ?? board.initialLinks)
           if (!stowed.contains(link.from) && !stowed.contains(link.to))
             if (leadTypes[link] case final type? when type != LeadType.patch)
               link: type,
       });

  factory SignalBoardState.starting(SignalBoard board) => SignalBoardState(
    board,
    stowed: {
      for (final device in board.devices.where(board.canStow)) device.id,
    },
  );

  final SignalBoard board;
  final List<SignalLink> links;
  final Map<String, SignalPoint> positions;
  final Set<String> flipped;
  final Set<String> stowed;
  late final Map<String, SignalPoint> deployedPositions = stowed.isEmpty
      ? positions
      : Map.unmodifiable({
          for (final entry in positions.entries)
            if (!stowed.contains(entry.key)) entry.key: entry.value,
        });
  final Map<String, int> losses;
  final Map<SignalLink, LeadType> leadTypes;
  final Map<String, double> sourceStrengths;
  final AssemblyBlueprint? assembly;

  LeadType leadType(SignalLink link) => leadTypes[link] ?? LeadType.patch;

  late final SignalLightTrace? light = board.lightTrace(
    deployedPositions,
    flipped,
  );

  late final Map<SignalLink, SignalDelivery> deliveries = _evaluate();

  Map<SignalLink, SignalDelivery> _evaluate({
    Set<String> mutedSources = const {},
  }) => board.evaluate(
    links,
    positions: deployedPositions,
    flipped: flipped,
    losses: losses,
    leadTypes: leadTypes,
    light: light,
    sourceStrengths: sourceStrengths,
    assembly: assembly,
    mutedSources: mutedSources,
  );
  late final bool alarmFailed = board.interruptsAlarm(deliveries);
  late final bool assemblyPasses =
      assembly != null &&
      board.fabrication?.solves(assembly!) == true &&
      board.devices.any(
        (device) =>
            device.kind == SignalDeviceKind.assemblyCase &&
            deployedPositions.containsKey(device.id),
      ) &&
      board.testFeeds.every((feed) {
        final disabled = _evaluate(mutedSources: {feed});
        return !disabled.keys.any(
          (link) =>
              board.device(link.from)?.kind == SignalDeviceKind.assemblyCase ||
              board.goals.any((goal) => goal.id == link.to),
        );
      });
  late final feedChecks = [
    for (final MapEntry(key: label, value: mutedSources)
        in board.feedCases.entries)
      (
        label: label,
        deliveries: mutedSources.isEmpty
            ? deliveries
            : _evaluate(mutedSources: mutedSources),
      ),
  ];

  late final bool solved =
      board.solves(deliveries) &&
      feedChecks.every((check) => board.solves(check.deliveries)) &&
      (board.fabrication == null || assemblyPasses);

  SignalBoardState copyWith({
    List<SignalLink>? links,
    Map<String, SignalPoint>? positions,
    Set<String>? flipped,
    Set<String>? stowed,
    Map<String, int>? losses,
    Map<SignalLink, LeadType>? leadTypes,
    Map<String, double>? sourceStrengths,
    AssemblyBlueprint? assembly,
  }) => SignalBoardState(
    board,
    links: links ?? this.links,
    positions: positions ?? this.positions,
    flipped: flipped ?? this.flipped,
    stowed: stowed ?? this.stowed,
    losses: losses ?? this.losses,
    leadTypes: leadTypes ?? this.leadTypes,
    sourceStrengths: sourceStrengths ?? this.sourceStrengths,
    assembly: assembly ?? this.assembly,
  );
}
