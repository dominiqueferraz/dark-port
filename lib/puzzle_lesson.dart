import 'junction_maze.dart';
import 'maze_grid.dart' show Cell;

/// One discovery per mechanic, whether it first appears fitted or in the tray.
enum PuzzleLesson {
  introduction(
    'How to play',
    'Read the goal beside the board. Trace the fiber from the source and drag parts from the tray to finish the route. Release with your finger over the socket. Press Play to hide the socket outlines and send the bit. Rewind to edit your build.',
  ),
  source('Source', 'The source sends its marked bit along the arrow.'),
  receiver(
    'R1 · Receiver',
    'R1 lights when a 1 arrives in the marked direction.',
    terminal: FiberPart.receiver,
  ),
  zeroReceiver(
    'R0 · Receiver',
    'Lights on an aligned 0. If the sheet has a dock, it must first register a 0.',
    terminal: FiberPart.zeroReceiver,
  ),
  dock(
    'B0 · Dock',
    'B0 records the first 0 that follows its arrow. An inline dock passes the bit on. At a fiber end, B0 takes the 0 and the other bits keep moving.',
    terminal: FiberPart.dock,
  ),
  archive(
    'A1 · Archive',
    'A1 accepts a 1 carrying the token after B0 has registered a 0 on an earlier beat.',
    terminal: FiberPart.archive,
  ),
  token(
    'T1 · Token',
    'Each T1 gives one token to the first 1 that follows its arrow. A square around a moving digit marks its token. For Token Run, collect every token and complete the delivery.',
    terminal: FiberPart.token,
  ),
  output(
    'Output',
    'Bring the bits to OUT in the order shown, one per beat. Follow the inlet arrows. If the fiber continues beyond OUT, the pulse follows it. A wrong digit or two arrivals on the same beat ends the run.',
    terminal: FiberPart.output,
  ),
  sockets(
    'Fiber sockets',
    'Trace both ends of a loose fiber before fitting it. At a shared socket a different orientation can send the bit onto another strand.',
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
    'A plate slides between two stops. All bits advance one cell before the switch moves the plate. Time the signal so the plate is empty at that moment. Rewind returns it to its starting stop.',
  ),
  rotating(
    'Rotating plate',
    'Fitted pieces turn with the plate. At every quarter-turn, dots meet on both sides of the rim. Trace the passage from the inlet to its exit or to a crossbar marking a blind end. The small triangle near the rim turns with the plate or disc and shows its orientation.',
  ),
  insert(
    'Turning inserts',
    'A 1 following the arrow on CLK turns its target disc a quarter-turn clockwise. A 0 holds it still. When there are several targets, match the letter on CLK to the letter on the disc. Rewind restores the printed starting position.',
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
    'Sources launch in number order. Send each bit to its matching receiver with the required digit. Each bit inherits the board settings left by the last one.',
  ),
  straight.tool(BuildTool.straight),
  elbow.tool(BuildTool.elbow),
  crossing.tool(BuildTool.junction),
  clock.tool(BuildTool.clock),
  tripSwitch.tool(BuildTool.tripSwitch),
  invert.tool(BuildTool.invert),
  copy.tool(BuildTool.copy),
  turn.tool(BuildTool.turn),
  toggle.tool(BuildTool.toggle),
  sorter.tool(BuildTool.sorter),
  write.tool(BuildTool.write),
  read.tool(BuildTool.read),
  xor.tool(BuildTool.xor),
  and.tool(BuildTool.and),
  or.tool(BuildTool.or),
  transceiver.tool(BuildTool.transceiver),
  omniAntenna.tool(BuildTool.omniAntenna),
  directionalAntenna.tool(BuildTool.directionalAntenna),
  radioChannels(
    'Radio channels',
    'Tap an antenna to see its range. An omnidirectional antenna shows a circle. A directional antenna shows a quarter circle pointing in its aim direction. Highlighted stations can exchange a bit on the next beat.',
  ),
  interference(
    'Radio interference',
    'Two calls on the same channel reaching one receiver on the same beat cancel there. Other receivers can still decode a single call. Change a fiber route or aim an antenna to separate the arrivals.',
  );

  const PuzzleLesson(this._title, this._rule, {this.terminal}) : tool = null;
  const PuzzleLesson.tool(this.tool) : _title = '', _rule = '', terminal = null;

  final String _title, _rule;
  final FiberPart? terminal;
  final BuildTool? tool;
  String get title => tool?.label ?? _title;
  String get rule => tool?.rule ?? _rule;

  static PuzzleLesson forTool(BuildTool tool) =>
      values.firstWhere((lesson) => lesson.tool == tool);

  static List<List<PuzzleLesson>> introPages(List<PuzzleLesson> pending) {
    final pair = pending.contains(fixedFrame) && pending.contains(elbow);
    return [
      for (final lesson in pending)
        if (pair && lesson == elbow)
          [fixedFrame, elbow]
        else if (!pair || lesson != fixedFrame)
          [lesson],
    ];
  }

  static Set<PuzzleLesson> forSheet(MazeSheet sheet) => {
    if (sheet == allMazeSheets.first) introduction,
    source,
    for (final fixture in sheet.fixtures)
      if (fixture.part.clipTool case final tool?)
        forTool(tool)
      else
        values.firstWhere((lesson) => lesson.terminal == fixture.part),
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
