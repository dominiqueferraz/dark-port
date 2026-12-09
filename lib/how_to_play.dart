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
        editHistoryRule,
        moveFittingRule;
import 'puzzle_lesson.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_icons.dart';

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
          description: 'Choose Play, open a group, then choose a numbered puzzle. Complete a puzzle to unlock the next one. Tap the grid in the puzzle toolbar to return to the group.',
        ),
        const HelpEntry(
          title: 'Solution stars',
          description: 'Each puzzle has three stars. Tap the stars beside the puzzle title to see its goals. The beat count takes their place during playback. A delivery earns the first star. Try another route to collect the other stars across replays.',
        ),
        const HelpEntry(
          title: 'Full Coverage',
          description: 'Visit every cell in one delivery. Copies can cover separate passages. A radio hop counts only its two stations.',
        ),
        if (lessons.contains(PuzzleLesson.source)) ...[
          LessonEntry(PuzzleLesson.source),
          HelpEntry(
            title: 'Fibers',
            leading: const FixedFiberIcon(),
            description: sheet.usesWatercolourPaper
                ? 'While building, teal fibers are fixed and ochre fibers are fitted. During playback, both are teal.'
                : 'While building, fixed fibers have black jackets and fitted fibers have red jackets. During playback, both have black jackets. The bright tip shows the pulse.',
          ),
        ],
        const HelpEntry(
          title: 'Readings',
          description: 'The goal and required digits appear beside the board. A digit fills when its condition is met.',
        ),
        const HelpEntry(
          title: 'End of a run',
          description: 'A green check beside the puzzle name marks a successful delivery. An open joint, a rejected delivery or a loop that repeats the entire board state ends the run. Tap the failure marker to rewind and edit your build.',
        ),
        for (final lesson in lessons)
          if (lesson.tool == null &&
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
        const HelpEntry(
          title: 'Tray',
          description: 'Each symbol shows the remaining count. Hold it to see the part name and rule. Used-up parts disappear.',
        ),
        const HelpEntry(
          title: 'Play and Pause',
          description: 'Play runs the pulse. Pause holds it in place. Rewind brings back the available parts.',
        ),
        const HelpEntry(
          title: 'Rewind',
          description: 'After a run, tap Replay to launch the same build again. Tap Rewind to return to editing with your fitted parts in place.',
        ),
        const HelpEntry(title: 'Undo, Redo and Erase', description: editHistoryRule),
        const HelpEntry(title: 'Zoom and pan', description: boardGestureRule),
      ],
      if (lessons.any((l) => l.tool != null))
        'Parts': [
          for (final lesson in lessons)
            if (lesson.tool != null ||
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
