import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'game_audio.dart';
import 'junction_maze.dart';
import 'junction_maze_room.dart';
import 'localization.dart';
import 'maze_store.dart';
import 'settings_screen.dart';
import 'sheet_style.dart';
import 'title_cover.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';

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
  var completed = <String>{};
  var inSet = false;
  MazeSheet? current;
  int revision = 0;

  Future<void> load() async {
    await WatercolourArt.load();
    completed = await widget.store.load();
  }

  Future<void> save() async {
    final id = ++revision;
    try {
      await widget.store.write(completed);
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
        completed.clear();
        current = null;
        inSet = false;
      });
    }
    return true;
  }

  void settings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(onResetProgress: reset),
    ),
  );

  void home() => setState(() {
    current = null;
    inSet = false;
  });

  void back() => setState(() {
    if (current != null) {
      current = null;
    } else {
      inSet = false;
    }
  });

  void help() => showDialog<void>(
    context: context,
    builder: (_) => DraftingAlertDialog(
      title: context.t('How to play'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.t(
                'Build a route from the source to the marked receiver. At crossings the pulse stays on its strand. Play runs the circuit, Step advances one cell and Rewind returns to your build.',
              ),
            ),
            const MazePartRules(BuildTool.values),
          ],
        ),
      ),
    ),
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
        page = JunctionMazeRoom(
          key: ValueKey(sheet.number),
          sheet: sheet,
          onHome: home,
          onGroup: back,
          onSettings: settings,
          onCompleted: () {
            if (completed.add(sheet.number)) save();
          },
        );
      } else if (inSet) {
        page = DraftingScaffold(
          child: DraftingSheet(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConsoleHeader(
                  title: context.t(puzzleSet.title),
                  caption: context.t('Group {n}', {'n': puzzleSet.number}),
                  onBack: home,
                ),
                Expanded(
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListView(
                      children: [
                        for (final puzzle in puzzleSet.sheets)
                          WatercolourBar(
                            child: ListTile(
                              leading: Text(
                                puzzle.number,
                                style: draftingLettering(
                                  18,
                                  color: context.sheet.controlInk,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              title: Text(context.t(puzzle.title)),
                              trailing: completed.contains(puzzle.number)
                                  ? const SheetDoneBadge()
                                  : Icon(
                                      Icons.chevron_right,
                                      color: context.sheet.controlInk,
                                    ),
                              onTap: () => setState(() => current = puzzle),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        page = TitleCover(
          onPlay: () => setState(() => inSet = true),
          onHelp: help,
          onSettings: settings,
        );
      }
      return PopScope(
        canPop: !inSet,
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
