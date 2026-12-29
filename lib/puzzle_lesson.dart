import 'junction_maze.dart';
import 'maze_grid.dart' show Cell;

const terminalSignalsRule =
    'The info panel shows the delivery goal and its progress. Read OUT from left to right. On rows with an arrow, the bit before it leaves the source and the bit after it is the receiver’s target. Single bits use circles. Sequences use touching squares. The marks fill as bits arrive. A display tile lights when it matches its target.';

const clockTurnRule = 'Tap CLK to reverse the turn.';
const clockTargetRule = 'Match the letter on CLK to the plate or disc. Tap CLK to cycle through both directions for each target. Hold it to reverse the turn without changing targets. Wired sites keep their assigned target.';
const gateInputTitle = 'AND, OR and XOR inputs';
const gateInputRule = 'Feed one bit from behind the arrow and one from the side. The first waits for the second. The result carries both sets of tokens and clears the inputs. In a plate socket, the side inlet is on the left as you face along the arrow. Tap to turn all three ports together.';

/// A mechanic listed in the guides and, when useful, introduced on the board.
enum PuzzleLesson {
  introduction(
    'How to play',
    'Drag the Straight from the tray toward the board. Line it up with the gap above your finger. Release to connect the fiber. Tap the piece to try its other orientation. Tap the square junction to change the route. Tap Play and follow the digit. R1 lights on delivery. Rewind to edit.',
  ),
  source(
    'Source',
    'Follow the arrows from the source. On a loop, the arrow at the join shows which way the bit starts. No bit can enter the source.',
  ),
  receiver(
    'R1 · Receiver',
    'The round R1 receiver lights when a 1 enters along any inward arrow.',
    terminal: FiberPart.receiver,
  ),
  zeroReceiver(
    'R0 · Receiver',
    'The round R0 receiver lights when a 0 follows an inlet arrow. If the sheet has a dock, the dock must first register a 0.',
    terminal: FiberPart.zeroReceiver,
  ),
  dock(
    'B0 · Dock',
    'B0 records the first 0 that follows its arrow. A bypass leaves B0 unread. On a moving plate, the dock and its arrow turn together. An inline dock passes the bit on. At a fiber end, B0 takes the 0 and the other bits keep moving.',
    terminal: FiberPart.dock,
  ),
  archive(
    'A1 · Archive',
    'A1 accepts a 1 carrying the token after B0 has registered a 0 on an earlier beat.',
    terminal: FiberPart.archive,
  ),
  token(
    'T1 · Token',
    'The arrow points into the square T1 face. The first 1 to enter from that side picks up the token. T1 pulses and stays lit. A 0 on the fiber passes through without lighting T1. A square around a moving digit marks its token. For Token Run, collect every token and complete the delivery.',
    terminal: FiberPart.token,
  ),
  output(
    'Output',
    'Deliver the bits in the order shown in the OUT row. The run ends if a bit is wrong or two arrive on the same beat. An inward arrow marks a stop. An outward arrow marks a continuing path. Check the objective for a required final inlet.',
    terminal: FiberPart.output,
  ),
  hexDisplay(
    'Display',
    'Send a bit into each numbered input. Add the labels of inputs holding 1 to get a single hexadecimal digit, from 0 to F. Match the digit in each Display goal row. When there are two displays, use their letters. The display uses b and d for B and D. The display shows a dash until all four inputs have received a bit. A later bit replaces the old bit at its input. Rewind clears the inputs.',
    terminal: FiberPart.hexDisplay,
  ),
  sockets(
    'Fiber sockets',
    'Follow the outer fiber from its last bend straight into the plate contact. Join neighboring sockets with straights and elbows to build a passage between leads. You can leave sockets empty. During playback, empty fiber sockets and fitted path pieces keep a faint outline. At a shared socket, turning a piece can send the bit onto another strand. On a plate, NOT, Read and Write can bridge two ends. AND, OR and XOR join two inputs to one output.',
  ),
  routingSeat(
    'Routing sockets',
    'Fit a directional part where the leads meet. Aim its arrow before pressing Play.',
  ),
  fixedCrossing(
    'Fixed crossing',
    'Two strands cross here. The pulse stays on the strand it entered.',
  ),
  fixedFrame(
    'Fixed plate',
    'The plain rim holds its fibers and fitted pieces in place. Trace the strand from its inlet to its exit.',
  ),
  sliding(
    'Sliding plate',
    'The solid plate slides to the outlined stop. All bits advance one cell before the switch moves the plate. Time the signal so the plate is empty at that moment. Rewind returns it to its starting stop. When several plates slide, match each switch to the letter on the plate’s rim tab. You can change the letter on a fitted switch. A printed switch keeps its letter.',
  ),
  rotating(
    'Rotating plate',
    'Fitted pieces turn with the plate. At every quarter-turn, dots meet on both sides of the rim. Trace the passage from the inlet to its exit or to a crossbar marking a blind end. The small triangle inside the rim turns with the plate or disc and shows its orientation. On sheets with several targets, match CLK to the letter on the rim tab. The tab turns with the plate or disc and the letter stays upright.',
  ),
  insert(
    'Turning inserts',
    'Trace the fiber across the disc. When its plate turns, the disc moves with it. Aim CLK at the disc to turn it independently. Rewind restores its starting position.',
  ),
  fixedJunction(
    'Four-port junction',
    'Tap a four-port junction before Play to pair its fibers. It can carry two straight strands or two elbows. Trace both passages. A side passage can return to the maze or end blind.',
  ),
  mount(
    'Crossing mounts',
    'An outlined crossing carries both fibers straight through. Fit a Crossing and tap it to pair the four leads differently. Removing it restores the straight paths.',
  ),
  dispatch(
    'Numbered deliveries',
    'Sources launch in number order. The info panel shows each starting bit and the bit its receiver needs. In each goal row, the source circle fills at launch and the receiver circle fills when the required bit arrives. Each bit inherits the board settings left by the last one.',
  ),
  straight.tool(BuildTool.straight),
  elbow.tool(BuildTool.elbow),
  crossing.tool(BuildTool.junction),
  clock.tool(BuildTool.clock),
  shutter.tool(BuildTool.shutter),
  delayCoil.tool(BuildTool.delayCoil),
  coincidence.tool(BuildTool.coincidence),
  tripSwitch.tool(BuildTool.tripSwitch),
  invert.tool(BuildTool.invert),
  printedInvert(
    'Printed NOT',
    'The printed NOT pulses and flips a bit as it follows the arrow through the fitting. Its arrow stays fixed relative to the fiber, even when the plate turns. Entering against the arrow stops the run.',
    fixedTool: BuildTool.invert,
  ),
  copy.tool(BuildTool.copy),
  turn.tool(BuildTool.turn),
  toggle.tool(BuildTool.toggle),
  sorter.tool(BuildTool.sorter),
  write.tool(BuildTool.write),
  read.tool(BuildTool.read),
  xor.tool(BuildTool.xor),
  and.tool(BuildTool.and),
  or.tool(BuildTool.or),
  laser.tool(BuildTool.laser),
  detector.tool(BuildTool.detector),
  fixedDetector(
    'Fixed detector',
    'The round lens catches the beam. The first detector the beam reaches sends the recovered digit into its fiber on the next beat.',
    fixedTool: BuildTool.detector,
  ),
  mirror.tool(BuildTool.mirror),
  glassBlock.tool(BuildTool.glassBlock),
  glassWedge.tool(BuildTool.glassWedge),
  copperScreen.tool(BuildTool.copperScreen),
  transceiver.tool(BuildTool.transceiver),
  omniAntenna.tool(BuildTool.omniAntenna),
  directionalAntenna.tool(BuildTool.directionalAntenna),
  radioChannels(
    'Radio channels',
    'Tap an antenna to see its range. An omnidirectional antenna shows a circle. A directional antenna shows a quarter circle pointing in its aim direction. Highlighted stations can exchange a bit on the next beat. Trace the fiber from RX to see which digit reaches the next transmitter or receiver.',
  ),
  interference(
    'Radio interference',
    'Two calls on the same channel reaching one receiver on the same beat cancel there. Other receivers can still decode a single call. Change a fiber route or aim an antenna to separate the arrivals.',
  );

  const PuzzleLesson(this._title, this._rule, {this.terminal, this.fixedTool})
    : tool = null;
  const PuzzleLesson.tool(this.tool)
    : _title = '', _rule = '', terminal = null, fixedTool = null;

  final String _title, _rule;
  final FiberPart? terminal;
  final BuildTool? tool;
  final BuildTool? fixedTool;
  BuildTool? get illustratedTool => tool ?? fixedTool;
  bool get logicGate => this == and || this == or || this == xor;
  String get title => tool?.label ?? _title;
  String get rule => tool?.rule ?? _rule;

  static PuzzleLesson forTool(BuildTool tool) =>
      values.firstWhere((lesson) => lesson.tool == tool);

  static FiberReceiver printedNotOn(MazeSheet sheet) =>
      sheet.fixtures.firstWhere((fixture) => fixture.part == FiberPart.invert);

  bool get _showsIntro => switch (this) {
    source ||
    receiver ||
    zeroReceiver ||
    token ||
    sockets ||
    routingSeat ||
    fixedCrossing ||
    mount ||
    radioChannels => false,
    _ => true,
  };

  static const _introGroups = [
    [introduction, straight, fixedJunction],
    [fixedFrame, elbow],
    [rotating, clock],
    [sliding, tripSwitch],
  ];

  static List<List<PuzzleLesson>> introPages(List<PuzzleLesson> pending) {
    final remaining = pending.where((lesson) => lesson._showsIntro).toSet();
    final pages = <List<PuzzleLesson>>[];
    for (final lesson in pending) {
      if (!remaining.contains(lesson)) continue;
      final group = _introGroups.firstWhere(
        (group) => group.contains(lesson) && remaining.contains(group.first),
        orElse: () => [lesson],
      );
      pages.add(group.where(remaining.remove).toList());
    }
    return pages;
  }

  static String introRule(List<PuzzleLesson> page) => switch (page.first) {
    fixedFrame when page.contains(elbow) =>
      'The plate stays still. Fit the elbow to join neighboring ends. Tap it to try the other orientations.',
    rotating when page.contains(clock) =>
      'Fit CLK on a straight fiber. A 1 from either end turns the plate 90°. A 0 passes through. Tap CLK to reverse the turn. The bit can leave when the turn ends and the fibers line up.',
    sliding when page.contains(tripSwitch) =>
      'Fit a trip switch on a straight fiber. Either bit sends the solid plate to the outlined stop. The plate must be empty when it moves.',
    shutter => 'Choose a gap and fit the shutter. Count the steps to it. Tap the shutter for odd (1·3) or even (2·4) arrival beats.',
    delayCoil => 'A coil holds the bit for one extra beat. Fit one before the printed shutter or look for a route with a coil already on it.',
    copy =>
      'Aim Copy’s arrow along the branch. A bit crossing the arrow keeps going straight and sends a duplicate down the branch.',
    transceiver =>
      'Trace the source to TX. Fit the transceiver at a marked station. Tap TX or RX to see which stations it can reach on its channel.',
    output =>
      'Follow the order shown in the OUT row. Deliver at most one bit per beat. At OUT, an inward arrow stops the bit and an outward arrow lets it continue.',
    dock => 'B0 registers the first 0 that follows its arrow.',
    invert => 'Aim NOT along the fiber. It flips 1 to 0 or 0 to 1. Entering against the arrow stops the run.',
    _ => page.first.rule,
  };

  /// All mechanics available in the Parts guide for this sheet.
  static Set<PuzzleLesson> forSheet(MazeSheet sheet) => {
    if (sheet == allMazeSheets.first) introduction,
    source,
    for (final fixture in sheet.fixtures)
      if (fixture.part == FiberPart.invert)
        printedInvert
      else if (fixture.part.clipTool case final tool?)
        forTool(tool)
      else
        values.firstWhere((lesson) => lesson.terminal == fixture.part),
    for (final mount in sheet.materialMounts.values)
      if (mount.tool == BuildTool.detector && mount.fixed)
        fixedDetector
      else if (mount.tool != BuildTool.detector)
        forTool(mount.tool),
    for (final tool in sheet.stock.keys) forTool(tool),
    if (sheet.radioMounts.isNotEmpty) ...{
      transceiver,
      radioChannels,
      if (_sharesChannel(sheet) &&
          (sheet.stock.containsKey(BuildTool.copy) ||
              sheet.has(FiberPart.copy)))
        interference,
    },
    if (sheet.outsideSockets.isNotEmpty || sheet.plates.any((p) => p.sockets.isNotEmpty)) sockets,
    if (sheet.routingSites.isNotEmpty) routingSeat,
    if (sheet.plates.any((p) => !p.rotates && p.railOffset == null)) fixedFrame,
    if (sheet.plates.any((p) => p.rotates)) rotating,
    if (sheet.plates.any((p) => p.railOffset != null)) sliding,
    if (sheet.rotors.isNotEmpty) insert,
    if (sheet.junctions.isNotEmpty) fixedJunction,
    if (sheet.crossingMounts.isNotEmpty) mount,
    if (sheet.dispatches.isNotEmpty) dispatch,
    if (fixedCrossings(sheet).isNotEmpty) fixedCrossing,
  };

  static bool _sharesChannel(MazeSheet sheet) {
    final channels = <String>{};
    return sheet.radioMounts.values.any(
      (mount) => mount.transmits && !channels.add(mount.channel),
    );
  }

  static Iterable<Cell> fixedCrossings(MazeSheet sheet) sync* {
    bool crosses(List<FiberLane> lanes) =>
        lanes.length == 2 && lanes.every((lane) => lane.b == (lane.a + 2) % 4);
    for (final e in sheet.outerField.entries) {
      if (crosses(e.value)) yield e.key;
    }
    for (final plate in sheet.plates) {
      for (final e in plate.fixedPlate.entries) {
        if (crosses(e.value)) yield plate.origin + e.key;
      }
    }
  }
}
