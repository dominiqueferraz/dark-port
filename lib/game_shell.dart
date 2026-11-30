import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'game_audio.dart';
import 'localization.dart';
import 'machine.dart';
import 'machine_lessons.dart';
import 'machine_room.dart';
import 'machine_store.dart';
import 'settings_screen.dart';
import 'sheet_style.dart';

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
  int? index;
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
    if (mounted) setState(() => progress = fresh);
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
          count: levels.length,
          initial: progress.layouts[level.id] ?? {},
          stars: progress.stars[level.id] ?? 0,
          pace: progress.pace,
          lessons: progress.lessons,
          onLessonChanged: save,
          onLayout: (layout) {
            progress.layouts[level.id] = layout;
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
          onHome: () => setState(() {
            index = null;
            picker = false;
          }),
          onNext: () =>
              setState(() => index = i + 1 < levels.length ? i + 1 : null),
        );
      } else if (picker) {
        page = DraftingScaffold(
          child: DraftingSheet(
            child: Column(
              children: [
                ConsoleHeader(
                  title: context.t('Machine sheets'),
                  onBack: () => setState(() => picker = false),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 230,
                          mainAxisExtent: 64,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: levels.length,
                    itemBuilder: (context, i) {
                      final l = levels[i], marks = progress.stars[l.id] ?? 0;
                      return OutlinedButton(
                        key: ValueKey('open-${l.id}'),
                        style: OutlinedButton.styleFrom(
                          shape: const RoundedRectangleBorder(),
                        ),
                        onPressed: () => setState(() => index = i),
                        child: Row(
                          children: [
                            Text(
                              (i + 1).toString().padLeft(2, '0'),
                              style: draftingLettering(
                                14,
                                color: context.sheet.faint,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                context.t(l.title),
                                style: draftingLettering(18),
                              ),
                            ),
                            if (marks != 0) ...[
                              Text(
                                '${[1, 2, 4].where((mask) => marks & mask != 0).length}',
                              ),
                              const Icon(Icons.star, size: 16),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        page = DraftingScaffold(
          child: DraftingSheet(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'DARK PORT',
                      style: draftingLettering(
                        44,
                        spacing: 4,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(context.t('Machine'), style: draftingLettering(22)),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => setState(() => picker = true),
                      child: Text(context.t('Play')),
                    ),
                    TextButton(
                      onPressed: () => showMachineControls(context),
                      child: Text(context.t('How to play')),
                    ),
                    TextButton(
                      onPressed: settings,
                      child: Text(context.t('Settings')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      return PopScope(
        canPop: !picker,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) {
            setState(() {
              if (index != null) {
                index = null;
              } else {
                picker = false;
              }
            });
          }
        },
        child: GameAudio(
          onBoard: i != null && widget.audioEnabled,
          settings: SheetLook.of(context).audio,
          child: page,
        ),
      );
    },
  );
}
