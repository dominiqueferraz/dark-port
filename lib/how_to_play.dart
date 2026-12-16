import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'junction_maze_room.dart'
    show
        FixedFiberIcon,
        LessonEntry,
        clockTargetRule,
        boardGestureRule,
        fitAndTurnRule,
        fittingSignalRule,
        editHistoryRule,
        moveFittingRule,
        playbackSpeedRule,
        playAgainRule,
        trayRule;
import 'puzzle_lesson.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'sheet_icons.dart';

class HowToPlay extends StatelessWidget {
  const HowToPlay({super.key, required this.lessons});
  final Set<PuzzleLesson> lessons;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final pages = <String, List<Widget>>{
      'Board': [
        const HelpEntry(
          title: 'Endless Mode',
          description: 'Choose Play. On larger screens, the groups run from left to right in two rows. Open a group and choose a numbered puzzle. Press and hold a locked card to see which puzzle unlocks it. Tap the grid in the puzzle toolbar to return to the group.',
        ),
        const HelpEntry(
          title: 'Solution stars',
          description: 'Delivery earns the first star. Tap the stars beside the title to see what earns each bonus. Try a different passage, station order or digit at T1. Stars add up across successful runs. During playback the beat count takes their place.',
        ),
        const HelpEntry(
          title: 'Final-state star',
          description: 'Some sheets award a star for the state you leave behind after delivery. Tap the stars beside the title to see the target. A sheet can offer up to four stars.',
        ),
        const HelpEntry(
          title: 'Full Coverage',
          description: 'Visit every playable cell in one delivery. Copies can cover separate passages. A laser covers each cell its beam crosses. A radio hop counts only its two stations.',
        ),
        if (lessons.contains(PuzzleLesson.source)) ...[
          LessonEntry(PuzzleLesson.source),
          HelpEntry(
            title: 'Fibers',
            leading: const FixedFiberIcon(),
            description: switch ((sheet.usesEnamel, sheet.isDark)) {
              (true, true) => 'Fixed routes are blue. Fitted pieces are ivory while you build. Press Play to join them into a blue route and follow the orange bit.',
              (true, false) => 'Fixed routes are cobalt. Fitted pieces are navy while you build. Press Play to join them into a cobalt route and follow the orange bit.',
              (false, true) => 'Fixed fibers are coral. Fitted pieces have a pale core while you build. Press Play to join them into a coral route and follow the amber bit.',
              (false, false) => 'While building, fixed fibers have black jackets and fitted fibers have red jackets. During playback, both have black jackets. The bright tip shows the pulse.',
            },
          ),
        ],
        const HelpEntry(title: 'Fitting signals', description: fittingSignalRule),
        const HelpEntry(
          title: 'Terminal signals',
          description: terminalSignalsRule,
        ),
        const HelpEntry(
          title: 'End of a run',
          description: 'A white check in a green circle follows the title after a successful delivery. It stays there when you reopen the puzzle. An open joint, a rejected delivery or a loop that repeats the entire board state ends the run. Tap the failure marker to rewind and edit your build.',
        ),
        for (final lesson in lessons)
          if (lesson.illustratedTool == null &&
              lesson.terminal == null &&
              lesson != PuzzleLesson.introduction &&
              lesson != PuzzleLesson.source)
            LessonEntry(lesson),
      ],
      'Controls': [
        const HelpEntry(
          title: 'Next puzzle',
          leading: SheetIcon(SheetGlyph.next),
          description:
              'Tap the right arrow beside the puzzle number to open the next puzzle once it is unlocked.',
        ),
        if (lessons.contains(PuzzleLesson.clock))
          const HelpEntry(title: 'Clock targets', description: clockTargetRule),
        const HelpEntry(title: 'Fit and turn', description: fitAndTurnRule),
        const HelpEntry(
          title: 'Move or remove a part',
          description: moveFittingRule,
        ),
        const HelpEntry(title: 'Tray', description: trayRule),
        const HelpEntry(
          title: 'Play and Pause',
          description: 'Each fiber cell takes one beat. A bit crosses a short strand in less time than a long one. Longer puzzles play at a quicker pace. Plates turn or slide within a beat. Pause holds the current motion, and Play resumes it.',
        ),
        const HelpEntry(
          title: 'Playback speed',
          description: playbackSpeedRule,
        ),
        const HelpEntry(
          title: 'Play Again',
          description: playAgainRule,
        ),
        const HelpEntry(title: 'Undo, Redo and Erase', description: editHistoryRule),
        const HelpEntry(title: 'Zoom and pan', description: boardGestureRule),
      ],
      if (lessons.any((l) => l.illustratedTool != null))
        'Parts': [
          for (final lesson in lessons)
            if (lesson.illustratedTool != null ||
                lesson == PuzzleLesson.radioChannels ||
                lesson == PuzzleLesson.interference)
              LessonEntry(lesson),
        ],
      if (lessons.any((l) => l.terminal != null))
        'Terminals': [
          for (final lesson in lessons)
            if (lesson.terminal != null) LessonEntry(lesson),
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
