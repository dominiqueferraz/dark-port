import 'dart:ui' as ui show Image;

import 'package:flutter/material.dart';

import 'assembly.dart';
import 'assembly_module_symbol.dart';
import 'drafting_grid.dart';
import 'drafting_theme.dart';
import 'lead_stock.dart';
import 'localization.dart';
import 'optical_bay.dart';
import 'optical_data.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'signal_component.dart';

enum _PartCategory {
  optical('Optical'),
  wired('Wired'),
  radio('Radio'),
  cables('Cables');

  const _PartCategory(this.label);

  final String label;
}

enum GuidePart {
  laser(
    _PartCategory.optical,
    'Laser source',
    'Sends a continuous beam in its marked direction. Crossing beams pass through each other.',
  ),
  bitSource(
    _PartCategory.optical,
    'Bit source',
    'Each bit travels on its own beam, drawn with a fine stroke. A black dot marks [0] at 0 V and a white dot marks [1] at 5 V. Tap an editable laser to send the other value.',
  ),
  matcher(
    _PartCategory.optical,
    'Matcher',
    'The matcher’s ring fills when the bit and strength match. A slash marks a failed match. A cross marks conflicting bits. The inlet bar collects off-center beams. Agreeing bits keep their value and add strength. If there is a strength target, the board shows the received power beside the bit.',
  ),
  wordMatcher(
    _PartCategory.optical,
    'Word matcher',
    'Reads one bit per lane, from b3 to b0. A lane briefly highlights when its bit changes. The printed digits show the target. A lane fills when its bit matches, and a dash marks a missing bit in the received word.',
  ),
  bitInverter(
    _PartCategory.optical,
    'Bit inverter',
    'Flips [0] to [1] or [1] to [0] at the same strength. The triangle points from the input toward the small output circle.',
  ),
  poweredRepeater(
    _PartCategory.optical,
    'Powered repeater',
    'Accepts one bit. Each outlet sends its own copy at 100 u. With no valid input, both outlets stay quiet.',
  ),
  andGate(
    _PartCategory.optical,
    'AND gate',
    'With a valid bit at both inputs, AND delivers [1] only when A and B both carry [1]. Any other valid pair delivers a lit [0].',
  ),
  xorGate(
    _PartCategory.optical,
    'XOR gate',
    'With a valid bit at both inputs, XOR delivers [1] when A and B differ and a lit [0] when they match.',
  ),
  opticalRegister(
    _PartCategory.optical,
    'Register',
    'With power, the register automatically stores one valid bit. Tap a register to send the saved values. Sending leaves each stored value in place.',
  ),
  opticalSelector(
    _PartCategory.optical,
    'Optical selector',
    'Tap the lever to select A or B for the next send. The selected outlet carries the whole payload at the incoming strength. Other outlets stay quiet.',
  ),
  mirror(
    _PartCategory.optical,
    'Mirror',
    'Both sides of the marked face reflect light. The housing stops a beam that misses the face. Tap the mirror to turn it in place.',
  ),
  wiredCase(
    _PartCategory.wired,
    'Wired assembly',
    'Fit a Workbench blueprint, then patch the external sockets. Use the Workbench’s feed switches to check how the same design behaves with either feed off.',
  ),
  lightEmitter(
    _PartCategory.optical,
    'Cabled light emitter',
    'Turns the wired input into light of the same strength. Patch a feed to its input. It stays dark without power.',
  ),
  lightPickup(
    _PartCategory.optical,
    'Light pickup',
    'Accepts a beam from its marked approach. The wired output keeps its strength and channel. A pickup with a bit target powers its cable only when the bit matches.',
  ),
  beamSplitter(
    _PartCategory.optical,
    'Beam splitter',
    'Sends half the light straight through and turns the other half 90°. Tap to change the direction of the turned half. Splitting a 50 u branch gives two 25 u beams. Each output keeps a complete copy of any bit.',
  ),
  workbenchSplitter(
    _PartCategory.optical,
    'Optical case',
    'Fits a saved case with one input and two connected outputs. The case’s internal parts determine the power at each output. Tap to mirror the case socket directions.',
  ),
  benchOpticalSplitter(
    _PartCategory.optical,
    'Optical splitter',
    'On the Workbench, mount it next to other parts. Each of its two outputs carries half the input, even if the other output is unused.',
  ),
  opticalFilter(
    _PartCategory.optical,
    'Half-power filter',
    'Mount it inside a case and connect its input and output. It passes half the incoming power.',
  ),
  opticalFiber(
    _PartCategory.cables,
    'Optical fiber',
    'Tap an output and then an input to connect them. The Workbench uses fiber automatically for any connection to an optical socket. Fiber bends between sockets and carries the full signal along the connection.',
  ),
  benchInterlock(
    _PartCategory.wired,
    'Interlock',
    'Forwards its first input while both inputs are powered.',
  ),
  benchFanout(
    _PartCategory.wired,
    'Fan-out',
    'Divides its input equally between two outputs.',
  ),
  benchPad(
    _PartCategory.wired,
    '25 u pad',
    'Removes 25 u from its input, down to zero.',
  ),
  lightReceiver(
    _PartCategory.optical,
    'Light receiver',
    'Adds the power of all beams entering its opening. A shared inlet joins beams arriving on separate lanes. The housing stops beams from other directions. If the latch needs a specific strength, the board shows what reaches it and State shows the target.',
  ),
  opticalAlarm(
    _PartCategory.optical,
    'Optical alarm',
    'Keep it lit through every move. A replacement beam can take over in the same edit. Undo or reset after a trip.',
  ),
  opticalGuard(
    _PartCategory.optical,
    'Optical guard',
    'Keep the reading beside the guard at 0 u to complete the puzzle. If a beam lights it, you can keep editing to clear the beam.',
  ),
  baffle(_PartCategory.optical, 'Baffle', 'Stops any beam that reaches it.'),
  opticalConverter(
    _PartCategory.radio,
    'Optical-to-radio converter',
    'Reads light at its aperture and sends that strength in its marked radio direction. Each launch mark can set its own direction. Elsewhere it keeps its default direction. Some inputs require a particular laser or strength.',
  ),
  mesh(
    _PartCategory.radio,
    'Mesh wall',
    'Stops light and lets radio pass. A pickup on the near side can power a broadcaster that sends through the mesh.',
  ),
  transmitter(
    _PartCategory.wired,
    'Transmitter',
    'Supplies the marked strength at each output socket. Hold an adjustable transmitter to set its strength independently. An output change can trip a live alarm.',
  ),
  twoWay(
    _PartCategory.wired,
    '2-way splitter',
    'Each output gets half of the incoming strength, whether its socket is connected or empty.',
  ),
  threeWay(
    _PartCategory.wired,
    '3-way splitter',
    'Each output gets a third of the incoming strength, whether its socket is connected or empty.',
  ),
  fourWay(
    _PartCategory.wired,
    '4-way splitter',
    'Each output gets a quarter of the incoming strength, whether its socket is connected or empty.',
  ),
  attenuator(
    _PartCategory.wired,
    'Attenuator',
    'Subtracts the loss shown on the part. Hold an adjustable pad to set its loss independently. Losses add in series and output stops at zero. A loss change can trip a live alarm.',
  ),
  relay(
    _PartCategory.wired,
    'Relay',
    'Starts a new cable leg with its own reach. It passes the incoming signal unchanged and stays quiet if its input is quiet.',
  ),
  receiver(
    _PartCategory.wired,
    'Receiver',
    'Accepts a signal in its target band. Two-input receivers add their feeds. Some receivers also require a specific source or must pass several feed cases on one layout.',
  ),
  alarmBlocker(
    _PartCategory.wired,
    'Alarm blocker',
    'Adds its two inputs. To bypass the last pad on a feed, tap the occupied output feeding the pad, then the blocker jack fed by that pad. The total must stay in band.',
  ),
  broadcaster(
    _PartCategory.radio,
    'Broadcaster',
    'Mount within cable reach of a feed. The broadcaster transmits on the feed’s channel. Check its channel in State. Tap an antenna to see counted and ignored arrivals above the readings.',
  ),
  antenna(
    _PartCategory.radio,
    'Antenna',
    'On Radio sheets, each coverage ring costs 10 u, including its outer edge. Clear arrivals on the antenna’s channel add together. Concrete blocks the path. A guard with a zero target must receive 0 u on its own channel.',
  ),
  concrete(
    _PartCategory.radio,
    'Concrete wall',
    'Blocks radio and cable runs through the wall. A matching lead can cross at a marked feedthrough.',
  ),
  patch(
    _PartCategory.cables,
    'Patch lead',
    'Tap an output and an input in either order. A dot marks the selected socket. On sheets with route previews, tap the second socket again to install the lead. Tap the background to cancel. A new lead to an occupied standard input replaces the old one.',
  ),
  shielded(
    _PartCategory.cables,
    'Shielded lead',
    'Crosses marked interference and matching feedthroughs. Reaches up to four units within the output’s range.',
  ),
  trunk(
    _PartCategory.cables,
    'Trunk lead',
    'Connects two aligned sockets and crosses walls at matching feedthroughs. A straight trunk can save a detour. Reaches up to six units within the output’s range.',
  ),
  interference(
    _PartCategory.cables,
    'Interference zone',
    'Requires a shielded lead when a cable crosses the marked area.',
  ),
  feedthrough(
    _PartCategory.cables,
    'Feedthrough',
    'The label shows which lead types can cross the wall at this opening. The wall still blocks radio.',
  );

  const GuidePart(this._category, this.label, this.description);

  final _PartCategory _category;
  final String label;
  final String description;
}

const workbenchGuideParts = {
  GuidePart.benchInterlock,
  GuidePart.benchFanout,
  GuidePart.benchPad,
  GuidePart.benchOpticalSplitter,
  GuidePart.opticalFilter,
  GuidePart.opticalFiber,
};

Set<GuidePart> opticalGuideParts(
  OpticalLevel board, {
  bool wiredPickup = false,
}) => {
  GuidePart.laser,
  if (wiredPickup) GuidePart.lightPickup,
  if (board.sources.any((source) => source.payload != null))
    GuidePart.bitSource,
  if (board.receivers.any((receiver) => receiver.requiredPayload != null))
    GuidePart.matcher,
  if (board.registers.isNotEmpty) GuidePart.opticalRegister,
  if (board.selector != null) GuidePart.opticalSelector,
  if (board.wordMatcher != null) GuidePart.wordMatcher,
  if (board.gates.any((gate) => gate.logic == OpticalLogic.and))
    GuidePart.andGate,
  if (board.gates.any((gate) => gate.logic == OpticalLogic.xor))
    GuidePart.xorGate,
  for (final optic in board.initial)
    switch (optic.kind) {
      OpticKind.mirror => GuidePart.mirror,
      OpticKind.splitter => GuidePart.beamSplitter,
      OpticKind.workbenchSplitter => GuidePart.workbenchSplitter,
      OpticKind.converter => GuidePart.opticalConverter,
      OpticKind.inverter => GuidePart.bitInverter,
      OpticKind.repeater => GuidePart.poweredRepeater,
    },
  if (board.receivers.indexed.any(
    (entry) =>
        !board.alarms.contains(entry.$1) &&
        !board.dark.contains(entry.$1) &&
        entry.$2.requiredPayload == null &&
        !board.internalInput(entry.$1),
  ))
    GuidePart.lightReceiver,
  if (board.alarms.isNotEmpty) GuidePart.opticalAlarm,
  if (board.dark.any((index) => !board.internalInput(index)))
    GuidePart.opticalGuard,
  if (board.blocks.isNotEmpty) GuidePart.baffle,
  if (board.antennas.isNotEmpty) GuidePart.antenna,
  if (board.barriers.any((wall) => wall.material == BarrierMaterial.mesh))
    GuidePart.mesh,
  if (board.barriers.any((wall) => wall.material == BarrierMaterial.concrete))
    GuidePart.concrete,
};

Set<GuidePart> signalGuideParts(SignalBoard board) => {
  for (final device in board.devices)
    switch (device.kind) {
      SignalDeviceKind.transmitter => GuidePart.transmitter,
      SignalDeviceKind.splitter => switch (device.splitter!) {
        SplitterType.twoWay => GuidePart.twoWay,
        SplitterType.threeWay => GuidePart.threeWay,
        SplitterType.fourWay => GuidePart.fourWay,
      },
      SignalDeviceKind.attenuator => GuidePart.attenuator,
      SignalDeviceKind.relay => GuidePart.relay,
      SignalDeviceKind.receiver =>
        device == board.alarm?.blocker
            ? GuidePart.alarmBlocker
            : GuidePart.receiver,
      SignalDeviceKind.broadcaster => GuidePart.broadcaster,
      SignalDeviceKind.antenna => GuidePart.antenna,
      SignalDeviceKind.lightEmitter => GuidePart.lightEmitter,
      SignalDeviceKind.lightPickup => GuidePart.lightPickup,
      SignalDeviceKind.mirror => GuidePart.mirror,
      SignalDeviceKind.opticalSplitter => GuidePart.beamSplitter,
      SignalDeviceKind.assemblyCase => GuidePart.wiredCase,
    },
  if (board.radioWalls.any((wall) => wall.material == BarrierMaterial.concrete))
    GuidePart.concrete,
  if (board.radioWalls.any((wall) => wall.material == BarrierMaterial.mesh))
    GuidePart.mesh,
  if (board.patchLeadStock != 0) GuidePart.patch,
  if (board.shieldedLeadStock > 0) GuidePart.shielded,
  if (board.trunkLeadStock > 0) GuidePart.trunk,
  if (board.interferenceZones.isNotEmpty) GuidePart.interference,
  if (board.feedthroughs.isNotEmpty) GuidePart.feedthrough,
};

void showPartGuide(
  BuildContext context, {
  required Set<GuidePart> puzzleParts,
  required Set<GuidePart> revealedParts,
  bool openToControls = false,
}) {
  final known = {...revealedParts, ...puzzleParts};
  showDialog<void>(
    context: context,
    builder: (context) {
      final sheet = context.sheet;
      final tabs = [
        if (puzzleParts.isNotEmpty)
          (
            context.t('This puzzle'),
            _partsPage('puzzle', puzzleParts.contains),
          ),
        for (final category in _PartCategory.values)
          if (known.any((part) => part._category == category))
            (
              context.t(category.label),
              _partsPage(
                category.name,
                (part) => part._category == category && known.contains(part),
              ),
            ),
        (
          context.t('Controls'),
          _controlsPage(
            known,
            glass: context.symbols == PartSymbols.glass,
            nightSurvey: sheet == SheetStyle.nightSurvey,
            brassSheet: sheet == SheetStyle.brass,
            brassParts: context.symbols == PartSymbols.brass,
          ),
        ),
      ];
      return DefaultTabController(
        length: tabs.length,
        initialIndex: openToControls ? tabs.length - 1 : 0,
        child: Dialog(
          backgroundColor: sheet.paper,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: sheet.ink, width: 1.6),
          ),
          child: SizedBox(
            width: 660,
            height: 430,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t('Parts guide'),
                          style: draftingLettering(
                            18,
                            color: sheet.ink,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          context.t('Close'),
                          style: draftingLettering(14, color: sheet.ink),
                        ),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  labelStyle: draftingLettering(14, spacing: .35),
                  labelColor: sheet.ink,
                  unselectedLabelColor: sheet.faint,
                  indicatorColor: sheet.ink,
                  dividerColor: sheet.fineRule,
                  tabs: [for (final (label, _) in tabs) Tab(text: label)],
                ),
                Expanded(
                  child: TabBarView(
                    children: [for (final (_, page) in tabs) page],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _partsPage(String id, bool Function(GuidePart) includes) => ListView(
  key: PageStorageKey(id),
  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
  children: [
    for (final part in GuidePart.values.where(includes))
      _GuidePart(
        key: ValueKey(part),
        name: part.label,
        description: part.description,
        symbol: _symbol(part),
      ),
  ],
);

Widget _controlsPage(
  Set<GuidePart> known, {
  required bool glass,
  required bool nightSurvey,
  required bool brassSheet,
  required bool brassParts,
}) => ListView(
  key: const PageStorageKey('controls'),
  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
  children: [
    const _ControlHelp(
      'Placement',
      'Drag a loose part from the tray onto the grid. Release when the ring shows a valid position. Bolts mark parts that stay in place.',
    ),
    if (known.contains(GuidePart.mirror) ||
        known.contains(GuidePart.beamSplitter) ||
        known.contains(GuidePart.patch))
      const _ControlHelp(
        'Tray',
        'Loose parts start in the tray below the information panel. Drag them onto the grid or back to the tray. Tap the tray header to open or collapse it. State shows deployed equipment.',
      ),
    if (known.contains(GuidePart.mirror) ||
        known.contains(GuidePart.beamSplitter))
      const _ControlHelp(
        'Rotation',
        'Tap a mirror or splitter to turn it a quarter turn. Bolted optics turn in place.',
      ),
    if (known.contains(GuidePart.beamSplitter) ||
        known.contains(GuidePart.workbenchSplitter))
      const _ControlHelp(
        'Beam width',
        'Thinner beams carry less light. After a split, each branch stays thinner even when a mirror turns it. Check the exact readings in State.',
      ),
    if (known.contains(GuidePart.patch)) ...[
      const _ControlHelp(
        'Stowing wired parts',
        'Returning a part to the tray releases its attached leads. Undo restores the part and its connections.',
      ),
      const _ControlHelp(
        'Wiring',
        'Tap an output and an input in either order. Tap a different socket on the same part to switch ends. The shaded diamond shows the selected output’s reach. If a route preview appears, tap the second socket again. Double-tap a cable to detach it.',
      ),
      const _ControlHelp(
        'Swap a lead',
        'Connect a free output to an occupied standard input to replace its lead in one move. Undo restores the old lead.',
      ),
      const _ControlHelp(
        'Board readings',
        'Read strength and loss in units (u). A quiet signal reads 0 u. A splitter’s fraction shows its share per output. State shows the live strength per output.',
      ),
      if (brassSheet)
        const _ControlHelp(
          'Wired signal strength',
          'On Brass, stronger feeds have wider, brighter traces and larger arrows. Check State for exact readings.',
        ),
      const _ControlHelp(
        'Flip',
        'Double-tap the body of a flippable part to mirror its sockets, including when it is bolted down. Mirroring changes which sockets are within reach.',
      ),
    ],
    if (known.contains(GuidePart.broadcaster))
      const _ControlHelp(
        'Radio coverage',
        'Place parts within the labelled rows and columns. Tap or drag a broadcaster to see its range in rings. When powered, the labels show how much strength each ring delivers.',
      ),
    const _ControlHelp(
      'Board zoom',
      'Pinch to zoom. Drag open space to scroll. Use the magnifier to zoom in or fit the whole board.',
    ),
    const _ControlHelp(
      'Readings',
      'Puzzle opens first with the objective and what you need to pass. State shows live readings and available leads. Open Hint and tap Show hint for guidance.',
    ),
    const _ControlHelp(
      'Part references',
      'Match the letter next to a part on the puzzle board with its reference in State.',
    ),
    const _ControlHelp(
      'Puzzle results',
      'After you dismiss a result, Puzzle centers the APPROVED stamp over the goal. If the attempt fails, the reason and recovery instructions wrap around the FAILED stamp below the goal.',
    ),
    const _ControlHelp(
      'Stars and par',
      'Your first solve earns a star in every Endless puzzle. Some puzzles offer a par star for a more efficient solution. Hint shows the target and how to earn each available star. The Endless group path shows how many of each group’s stars you’ve earned.',
    ),
    if (brassSheet)
      const _ControlHelp(
        'Brass panel',
        'The panel marks positions with small mounting dots. Follow live signals on the board and open State for exact readings.',
      ),
    if (brassParts &&
        (known.contains(GuidePart.mirror) ||
            known.contains(GuidePart.beamSplitter)))
      const _ControlHelp(
        'Brass optics',
        'The bright line on a Brass mirror or prism marks its reflecting face. Watch the target lens to see whether it receives light.',
      ),
    if (brassParts &&
        known.any(
          (part) =>
              part == GuidePart.twoWay ||
              part == GuidePart.threeWay ||
              part == GuidePart.fourWay,
        ))
      const _ControlHelp(
        'Brass splitters',
        'The windows on a Brass splitter light when it receives power. Connect cables to the jacks at the ends of the brass arms.',
      ),
    if (brassParts && known.contains(GuidePart.receiver))
      const _ControlHelp(
        'Receiver gauges',
        'A Brass receiver’s needle rises as it receives more power. Match the exact target shown in State.',
      ),
    if (glass)
      const _ControlHelp(
        'Energy glow',
        'Glass parts glow as they receive energy. Stronger signals make them shine warmer. Check the exact readings and targets in State.',
      ),
    if (nightSurvey)
      const _ControlHelp(
        'Night Survey',
        'The river and contour lines are printed beneath the playable grid. Ice blue marks the main signal and violet marks alternate feeds and alarm beams.',
      ),
    const _ControlHelp(
      'Undo and reset',
      'Undo and Redo step through edits. Reset restores the starting arrangement.',
    ),
  ],
);

class _ControlHelp extends StatelessWidget {
  const _ControlHelp(this.title, this.description);

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(
          context.t(title),
          style: draftingLettering(15, spacing: .4, weight: FontWeight.w600),
        ),
        Text(context.t(description), style: draftingLettering(14, spacing: .2)),
      ],
    ),
  );
}

Widget _symbol(GuidePart part) => switch (part) {
  GuidePart.laser || GuidePart.bitSource => const OpticalPartSymbol.source(),
  GuidePart.matcher => const OpticalPartSymbol.receiver(
    matcher: MatcherState.waiting,
  ),
  GuidePart.wordMatcher => const OpticalWordMatcherSymbol(),
  GuidePart.bitInverter => const OpticalPartSymbol.optic(OpticKind.inverter),
  GuidePart.poweredRepeater => const OpticalPartSymbol.optic(
    OpticKind.repeater,
  ),
  GuidePart.andGate => const OpticalGateSymbol(OpticalLogic.and),
  GuidePart.xorGate => const OpticalGateSymbol(OpticalLogic.xor),
  GuidePart.opticalRegister => const OpticalRegisterSymbol(),
  GuidePart.opticalSelector => const OpticalSelectorSymbol(routeB: false),
  GuidePart.wiredCase => _wiredSymbol(SignalDeviceKind.assemblyCase),

  GuidePart.lightEmitter => _wiredSymbol(
    SignalDeviceKind.lightEmitter,
    fixed: true,
  ),
  GuidePart.lightPickup => _wiredSymbol(
    SignalDeviceKind.lightPickup,
    fixed: true,
  ),
  GuidePart.mirror => const OpticalPartSymbol.optic(OpticKind.mirror),
  GuidePart.beamSplitter => const OpticalPartSymbol.optic(OpticKind.splitter),
  GuidePart.workbenchSplitter => const OpticalPartSymbol.optic(
    OpticKind.workbenchSplitter,
    fitted: true,
  ),
  GuidePart.benchOpticalSplitter => const AssemblyModuleSymbol(
    module: AssemblyModule.opticalSplitter,
  ),
  GuidePart.benchInterlock => const AssemblyModuleSymbol(
    module: AssemblyModule.interlock,
  ),
  GuidePart.benchFanout => const AssemblyModuleSymbol(
    module: AssemblyModule.fanout,
  ),
  GuidePart.benchPad => const AssemblyModuleSymbol(module: AssemblyModule.pad),
  GuidePart.lightReceiver => const OpticalPartSymbol.receiver(lit: true),
  GuidePart.opticalAlarm => const OpticalPartSymbol.receiver(
    lit: true,
    alarm: true,
  ),
  GuidePart.opticalGuard => const OpticalPartSymbol.receiver(),
  GuidePart.opticalConverter => const ConverterSymbol(),
  GuidePart.baffle ||
  GuidePart.mesh ||
  GuidePart.concrete ||
  GuidePart.interference ||
  GuidePart.feedthrough => _BarrierSymbol(part),
  GuidePart.opticalFilter => const AssemblyModuleSymbol(
    module: AssemblyModule.opticalFilter,
  ),
  GuidePart.opticalFiber => const LeadSymbol.fiber(),
  GuidePart.patch => const LeadSymbol(type: LeadType.patch),
  GuidePart.shielded => const LeadSymbol(type: LeadType.shielded),
  GuidePart.trunk => const LeadSymbol(type: LeadType.trunk),
  GuidePart.transmitter => _wiredSymbol(SignalDeviceKind.transmitter),
  GuidePart.twoWay => _wiredSymbol(
    SignalDeviceKind.splitter,
    splitter: SplitterType.twoWay,
  ),
  GuidePart.threeWay => _wiredSymbol(
    SignalDeviceKind.splitter,
    splitter: SplitterType.threeWay,
  ),
  GuidePart.fourWay => _wiredSymbol(
    SignalDeviceKind.splitter,
    splitter: SplitterType.fourWay,
  ),
  GuidePart.attenuator => _wiredSymbol(SignalDeviceKind.attenuator),
  GuidePart.relay => _wiredSymbol(SignalDeviceKind.relay),
  GuidePart.receiver => _wiredSymbol(SignalDeviceKind.receiver),
  GuidePart.alarmBlocker => _wiredSymbol(
    SignalDeviceKind.receiver,
    dualInput: true,
  ),
  GuidePart.broadcaster => _wiredSymbol(SignalDeviceKind.broadcaster),
  GuidePart.antenna => _wiredSymbol(SignalDeviceKind.antenna, fixed: true),
};

Widget _wiredSymbol(
  SignalDeviceKind kind, {
  SplitterType? splitter,
  bool dualInput = false,
  bool fixed = false,
}) => SignalComponent(
  device: SignalDevice(
    '',
    '',
    kind,
    const SignalPoint(0, 0),
    splitter: splitter,
    dualInput: dualInput,
    fixed: fixed,
  ),
);

class _GuidePart extends StatelessWidget {
  const _GuidePart({
    super.key,
    required this.name,
    required this.description,
    required this.symbol,
  });

  final String name;
  final String description;
  final Widget symbol;

  @override
  Widget build(BuildContext context) {
    final ink = context.sheet.ink;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: ink.withValues(alpha: .5), width: .7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            SizedBox.square(dimension: 40, child: symbol),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    context.t(name),
                    style: draftingLettering(
                      14,
                      color: ink,
                      spacing: .5,
                      weight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.t(description),
                    style: draftingLettering(14, color: ink, spacing: .2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarrierSymbol extends StatelessWidget {
  const _BarrierSymbol(this.kind);

  final GuidePart kind;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    if (kind == GuidePart.feedthrough && sheet == SheetStyle.brass) {
      return BrassArtwork(
        atlas: BrassAtlas.fittings,
        builder: (image) =>
            CustomPaint(painter: _BarrierPainter(kind, sheet, artwork: image)),
      );
    }
    return CustomPaint(painter: _BarrierPainter(kind, sheet));
  }
}

class _BarrierPainter extends CustomPainter {
  const _BarrierPainter(this.kind, this.sheet, {this.artwork});

  final GuidePart kind;
  final SheetStyle sheet;
  final ui.Image? artwork;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final shape = switch (kind) {
      GuidePart.baffle => const Size(29, 10),
      GuidePart.interference => const Size(20, 20),
      _ => const Size(6, 29),
    };
    final bounds = Rect.fromCenter(
      center: center,
      width: shape.width,
      height: shape.height,
    );
    if (artwork case final image?) {
      BrassSymbols.paintFeedthrough(
        canvas,
        image,
        Rect.fromCenter(center: center, width: 20, height: 20),
      );
      return;
    }
    switch (kind) {
      case GuidePart.mesh:
        paintMeshBarrier(canvas, bounds, sheet);
      case GuidePart.concrete:
        paintConcreteBarrier(canvas, bounds, sheet);
      case GuidePart.interference:
        paintInterferenceZone(canvas, bounds, sheet);
      case GuidePart.feedthrough:
        paintConcreteBarrier(canvas, bounds, sheet);
        final jack = Rect.fromCenter(center: center, width: 11, height: 11);
        paintFeedthrough(canvas, jack, sheet, outline: true);
      default:
        paintHatchedBarrier(canvas, bounds, sheet);
    }
  }

  @override
  bool shouldRepaint(_BarrierPainter oldDelegate) =>
      kind != oldDelegate.kind ||
      sheet != oldDelegate.sheet ||
      artwork != oldDelegate.artwork;
}
