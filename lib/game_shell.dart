import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'drafting_controls.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'machine.dart';
import 'how_to_play.dart';
import 'machine_room.dart';
import 'machine_store.dart';
import 'settings_screen.dart';
import 'sheet_picker.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'title_cover.dart';

class GameShell extends StatefulWidget {
  const GameShell({
    super.key,
    required this.store,
    required this.audioEnabled,
    required this.settingsLoaded,
  });
  final MachineStore store;
  final bool audioEnabled, settingsLoaded;
  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  late Future<List<MachineLevel>> loading;
  late MachineProgress progress;
  var picker = false;
  int? index, lastOpened;
  String? group;
  int revision = 0;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<List<MachineLevel>> load() async {
    final levels = MachineLevel.catalog(
      await rootBundle.loadString('assets/machine/levels.json'),
    );
    await WatercolourArt.load();
    progress = await widget.store.load(levels);
    return levels;
  }

  Future<void> save() async {
    final id = ++revision;
    try {
      await widget.store.write(progress);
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
    final fresh = MachineProgress();
    try {
      await widget.store.write(fresh);
    } catch (_) {
      return false;
    }
    if (mounted) {
      setState(() {
        progress = fresh;
        index = lastOpened = null;
        group = null;
        picker = false;
      });
    }
    return true;
  }

  void settings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(onResetProgress: reset),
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
      if (!snapshot.hasData || !widget.settingsLoaded) {
        return const DraftingScaffold(
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final levels = snapshot.requireData, i = index;
      final Widget page;
      if (i != null) {
        final level = levels[i];
        page = MachineRoom(
          key: ValueKey(level.id),
          level: level,
          number: i + 1,
          sheetNumber: levels.sheetNumber(i),
          count: levels.length,
          initial: progress.layouts[level.id] ?? {},
          previouslyStarted: progress.hasStarted(level.id),
          history: progress.historyFor(level.id),
          stars: progress.stars[level.id] ?? 0,
          pace: progress.pace,
          lessons: progress.lessons,
          onLessonChanged: save,
          onLayout: (layout) {
            progress.recordLayout(level.id, layout);
            save();
          },
          onStars: (marks) {
            progress.stars[level.id] = (progress.stars[level.id] ?? 0) | marks;
            save();
          },
          onPace: (pace) {
            progress.pace = pace;
            save();
          },
          onBack: () => setState(() => index = null),
          onSettings: settings,
          onHome: () => setState(() {
            index = null;
            picker = false;
          }),
          onNext: () => setState(() {
            if (i + 1 < levels.length && progress.isUnlocked(levels, i + 1)) {
              index = lastOpened = i + 1;
              group = levels[i + 1].group;
            } else {
              index = null;
            }
          }),
        );
      } else if (picker) {
        page = SheetPicker(
          levels: levels,
          progress: progress,
          key: ValueKey(group),
          group: group,
          onGroup: (name) => setState(() => group = name),
          focus: lastOpened,
          onOpen: (i) {
            if (progress.isUnlocked(levels, i)) {
              setState(() => index = lastOpened = i);
            }
          },
          onBack: () => setState(() {
            if (group == null) {
              picker = false;
            } else {
              group = null;
            }
          }),
        );
      } else {
        page = TitleCover(
          onPlay: () => setState(() {
            lastOpened = null;
            group = null;
            picker = true;
          }),
          onHelp: () => showMachineControls(context),
          onSettings: settings,
        );
      }
      return PopScope(
        canPop: !picker,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) {
            setState(() {
              if (index != null) {
                index = null;
              } else if (group != null) {
                group = null;
              } else {
                picker = false;
              }
            });
          }
        },
        child: GameAudio(
          boardGroup: i != null && widget.audioEnabled ? levels[i].group : null,
          settings: SheetLook.of(context).audio,
          child: page,
        ),
      );
    },
  );
}
