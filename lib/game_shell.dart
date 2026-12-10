import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'game_audio.dart';
import 'how_to_play.dart';
import 'junction_maze.dart';
import 'junction_maze_room.dart';
import 'localization.dart';
import 'maze_store.dart';
import 'puzzle_lesson.dart';
import 'settings_screen.dart';
import 'sheet_picker.dart';
import 'sheet_style.dart';
import 'title_cover.dart';

class GameShell extends StatefulWidget {
  const GameShell({
    super.key,
    required this.store,
    required this.audioEnabled,
    required this.settingsLoaded,
  });
  final MazeStore store;
  final bool audioEnabled, settingsLoaded;
  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  late Future<void> loading = load();
  var stars = <String, int>{};
  var opened = <String>{};
  var unlocked = <String>{};
  var acknowledged = <String>{};
  List<PuzzleLesson> introductions = [];

  Set<PuzzleLesson> get discovered => {
    for (final sheet in [...allMazeSheets, ...materialsLab.sheets])
      if (opened.contains(sheet.progressId) ||
          (stars[sheet.progressId] ?? 0) & 1 != 0)
        ...PuzzleLesson.forSheet(sheet),
  };

  var inPicker = false;
  MazeSheet? lastOpened;
  var inSet = false;
  int groupNumber = 1;
  MazeSheet? current;
  int revision = 0;

  Future<void> load() async {
    final progress = await widget.store.loadProgress();
    stars = progress.stars;
    opened = progress.opened;
    unlocked = progress.unlocked;
    acknowledged = progress.acknowledged;
    if (acknowledged.remove('plateSockets')) {
      acknowledged.add(PuzzleLesson.sockets.name);
    }
    // Explicit acknowledgments resume even a partially read introduction.
    // Stars-only saves predate component tips for fixed frames.
    if (acknowledged.isNotEmpty) return;
    for (final sheet in [...allMazeSheets, ...materialsLab.sheets]) {
      if ((stars[sheet.progressId] ?? 0) & 1 != 0) {
        acknowledged.addAll(
          PuzzleLesson.forSheet(sheet)
              .where((lesson) => lesson != PuzzleLesson.fixedFrame)
              .map((lesson) => lesson.name),
        );
      }
    }
  }

  Future<void> save() async {
    final id = ++revision;
    try {
      await widget.store.write(
        stars,
        opened: opened,
        unlocked: unlocked,
        acknowledged: acknowledged,
      );
    } catch (_) {
      if (mounted && id == revision) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.t('Could not save progress.')),
            action: SnackBarAction(label: context.t('Retry'), onPressed: save),
          ),
        );
      }
    }
  }

  Future<bool> reset() async {
    try {
      await widget.store.write({});
    } catch (_) {
      return false;
    }
    if (mounted) {
      setState(() {
        revision++;
        stars.clear();
        opened.clear();
        unlocked.clear();
        acknowledged.clear();
        introductions = [];
        inPicker = false;
        lastOpened = null;
        current = null;
        inSet = false;
      });
    }
    return true;
  }

  void openPuzzle(MazeSheet puzzle) {
    setState(() {
      groupNumber = puzzle.group;
      current = lastOpened = puzzle;
      introductions = PuzzleLesson.forSheet(puzzle)
          .where((lesson) => !acknowledged.contains(lesson.name))
          .toList();
    });
    if (opened.add(puzzle.progressId)) save();
  }

  void settings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(onResetProgress: reset),
    ),
  );

  void back() => setState(() {
    if (current != null) {
      current = null;
    } else if (inSet) {
      inSet = false;
    } else {
      inPicker = false;
    }
  });

  void help() => showDialog<void>(
    context: context,
    builder: (_) => HowToPlay(lessons: discovered),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: loading,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return DraftingScaffold(
          child: Center(
            child: TextButton(
              onPressed: () => setState(() => loading = load()),
              child: Text(context.t('Retry')),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done ||
          !widget.settingsLoaded) {
        return const DraftingScaffold(
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final sheet = current;
      final Widget page;
      if (sheet != null) {
        final sequence = sheet.group == materialsLab.number ? materialsLab.sheets : allMazeSheets;
        final nextIndex = sequence.indexOf(sheet) + 1;
        final next = nextIndex < sequence.length
            ? sequence[nextIndex]
            : null;
        page = JunctionMazeRoom(
          key: ValueKey(sheet.number),
          sheet: sheet,
          introductions: introductions,
          onAcknowledge: (lessons) {
            acknowledged.addAll(lessons.map((lesson) => lesson.name));
            save();
          },
          onGroup: back,
          onNext: next != null && isMazeSheetOpen(next, stars, unlocked)
              ? () => openPuzzle(next)
              : null,
          onSettings: settings,
          marks: stars[sheet.progressId] ?? 0,
          onCompleted: (earned) {
            final previous = stars[sheet.progressId] ?? 0;
            final total = previous | earned;
            if (previous == total) return;
            setState(() => stars[sheet.progressId] = total);
            save();
          },
        );
      } else if (inPicker) {
        page = SheetPicker(
          key: ValueKey(inSet),
          inGroup: inSet,
          stars: stars,
          unlocked: unlocked,
          focus: lastOpened,
          groupNumber: groupNumber,
          onGroup: (number) => setState(() {
            groupNumber = number;
            if (lastOpened?.group != number) lastOpened = null;
            inSet = true;
          }),
          onOpen: openPuzzle,
          onBack: back,
        );
      } else {
        page = TitleCover(
          onPlay: () => setState(() {
            inPicker = true;
            lastOpened = null;
          }),
          onHelp: help,
          onSettings: settings,
        );
      }
      return PopScope(
        canPop: !inPicker,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) back();
        },
        child: GameAudio(
          onBoard: sheet != null && widget.audioEnabled,
          settings: SheetLook.of(context).audio,
          child: page,
        ),
      );
    },
  );
}
