import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze.dart';
import 'junction_maze_room.dart'
    show
        MazePartRules,
        clockTargetRule,
        junctionRule,
        moveFittingRule,
        rotationContactRule;
import 'localization.dart';
import 'sheet_style.dart';

class HowToPlay extends StatelessWidget {
  const HowToPlay({super.key});

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final pages = <String, List<Widget>>{
      'Board': [
        const HelpEntry(
          title: 'Source',
          description: 'A single source sends a 1. On numbered sheets the brief shows the launch digit for each source.',
        ),
        HelpEntry(
          title: 'Fibers and crossings',
          description: sheet.usesWatercolourPaper
              ? 'Teal fibers are fixed. Ochre fibers are fitted. At a crossing, the pale highlight marks the upper strand. The pulse stays on the strand it entered.'
              : 'Black jackets mark fixed fibers and red jackets mark fitted fibers. The bright tip shows the pulse. At a crossing, it stays on the strand it entered.',
        ),
        const HelpEntry(
          title: 'Plate',
          description: 'Outlined sockets hold routing pieces. Where a plate can turn, its fibers and sockets turn together. The outer fibers stay in place.',
        ),
        const HelpEntry(
          title: 'Rotating contacts',
          description: rotationContactRule,
        ),
        const HelpEntry(title: 'Four-port junction', description: junctionRule),
        const HelpEntry(title: 'Clock targets', description: clockTargetRule),
        const HelpEntry(
          title: 'Readings',
          description: 'The goal and required digits appear beside the board. A digit fills when its condition is met.',
        ),
        const HelpEntry(
          title: 'End of a run',
          description: 'A check marks the final delivery on the board. An open joint, a closed loop or a rejected delivery stops the run. The marker shows where it ended.',
        ),
      ],
      'Controls': [
        const HelpEntry(
          title: 'Fit and turn',
          description: 'Select a tray part and tap a socket to fit it. Tap again with the same part selected, or hold the fitted piece, to turn it.',
        ),
        const HelpEntry(
          title: 'Fit a clip',
          description: 'Clips fit on unoccupied straight outer fibers. Marked sites also accept clocks on fixed plates. A clip reads a bit travelling with its arrow. A bit travelling against it passes unchanged.',
        ),
        const HelpEntry(
          title: 'Move or remove a part',
          description: moveFittingRule,
        ),
        HelpEntry(
          title: 'Tray',
          description: sheet.usesWatercolourPaper
              ? 'The count shows how many pieces remain. Used-up parts disappear. Hold a tray part to read its rule.'
              : 'The count shows how many pieces remain. Used-up parts disappear.',
        ),
        const HelpEntry(
          title: 'Play and Pause',
          description: 'Play runs the pulse. Pause holds it in place. The tray stays empty during a run, including while paused.',
        ),
        const HelpEntry(
          title: 'Step',
          description: 'Tap the beat counter to advance one cell and pause.',
        ),
        const HelpEntry(
          title: 'Rewind',
          description: 'Rewind restores the launch layout and remaining stock. After a run, Edit launch build does the same.',
        ),
        const HelpEntry(
          title: 'Zoom in',
          description: 'Pinch or scroll to zoom around a point. Drag to pan. Tap the magnifier to choose a scale up to 10× or fit the whole maze.',
        ),
      ],
      'Parts': [
        const MazePartRules(BuildTool.values, inserts: true, dispatches: true),
      ],
      'Terminals': const [
        HelpEntry(
          title: 'R1 · Receiver',
          description: 'On a single-source sheet R1 needs a 1. On numbered sheets R1 receives the digit shown for S1.',
        ),
        HelpEntry(
          title: 'R0 · Receiver',
          description: 'Lights on an aligned 0. If the sheet has a dock, it must first register a 0.',
        ),
        HelpEntry(
          title: 'B0 · Dock',
          description: 'Registers the first 0 arriving in the marked direction and unlocks the archive. The bit continues along the fiber.',
        ),
        HelpEntry(
          title: 'T1 · Token',
          description: 'Loads the token onto a 1 arriving in the marked direction. The bit carries it onward.',
        ),
        HelpEntry(
          title: 'A1 · Archive',
          description: 'Accepts a 1 carrying the token in the marked direction once the dock has registered a 0.',
        ),
      ],
    };
    return DefaultTabController(
      length: pages.length,
      child: DraftingAlertDialog(
        title: context.t('How to play'),
        fixedFrame: true,
        tabs: LayoutBuilder(
          builder: (context, box) {
            final narrow =
                box.maxWidth < MediaQuery.textScalerOf(context).scale(325);
            return TabBar(
              isScrollable: narrow,
              tabAlignment: narrow ? TabAlignment.start : TabAlignment.fill,
              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
              labelStyle: draftingControlLettering,
              labelColor: sheet.controlInk,
              unselectedLabelColor: sheet.faint,
              indicatorColor: sheet.controlInk,
              dividerColor: Colors.transparent,
              tabs: [
                for (final title in pages.keys) Tab(text: context.t(title)),
              ],
            );
          },
        ),
        content: TabBarView(
          children: [
            for (final page in pages.entries)
              ListView(
                key: PageStorageKey(page.key),
                padding: const EdgeInsets.fromLTRB(1, 4, 8, 8),
                children: page.value,
              ),
          ],
        ),
      ),
    );
  }
}
