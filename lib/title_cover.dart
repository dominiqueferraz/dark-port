import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'licenses_screen.dart';
import 'junction_maze.dart';
import 'junction_maze_room.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';

class TitleCover extends StatelessWidget {
  const TitleCover({
    super.key,
    required this.onPlay,
    required this.onHelp,
    required this.onSettings,
  });

  final VoidCallback onPlay, onHelp, onSettings;

  Future<void> _chooseMaze(BuildContext context) async {
    final chosen = await showDialog<MazeSheet>(
      context: context,
      builder: (dialog) => DraftingAlertDialog(
        title: context.t('Fiber mazes'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final sheet in [MazeSheet.firstLight, MazeSheet.switchback])
                ListTile(
                  leading: Text(sheet.number),
                  title: Text(context.t(sheet.title)),
                  onTap: () => Navigator.pop(dialog, sheet),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JunctionMazeRoom(sheet: chosen)),
    );
  }

  void _showAbout(BuildContext context) {
    final version = [
      ?appBuildName,
      if (appBuildNumber != null) '($appBuildNumber)',
    ].join(' ');
    showDialog<void>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: 'Dark Port',
        caption: version.isEmpty
            ? null
            : context.t('Version {version}', {'version': version}),
        content: Text(
          context.t(
            'An offline puzzle game aboard the Dark Port space station. Place and turn instruments to guide each bit to its destination.',
          ),
        ),
        actions: [
          DraftingDialogButton(
            context.t('Open-source licenses'),
            Icons.article_outlined,
            () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const LicensesScreen()),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final figure = AspectRatio(
      aspectRatio: 1.5,
      child: WatercolourArt.station.vignette(
        etched: context.sheet.usesFiberConsole,
      ),
    );
    final menu = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DARK PORT',
          style: draftingLettering(40, spacing: 6, weight: FontWeight.w400),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('PUZZLES IN LIGHT AND SIGNAL'),
          style: draftingLettering(13, color: sheet.faint, spacing: 1.5),
        ),
        const SizedBox(height: 22),
        for (final (label, icon, action) in [
          ('Play', Icons.play_arrow, onPlay),
          ('Maze prototype', Icons.rotate_right, () => _chooseMaze(context)),
          ('How to play', Icons.help_outline, onHelp),
          ('Settings', Icons.settings_outlined, onSettings),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: action,
                style: OutlinedButton.styleFrom(
                  foregroundColor: sheet.ink,
                  backgroundColor: sheet.usesFiberConsole ? sheet.paper : null,
                  side: BorderSide(
                    color: sheet.usesFiberConsole ? sheet.fineRule : sheet.ink,
                    width: .9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      sheet.usesFiberConsole ? 6 : 0,
                    ),
                  ),
                  minimumSize: const Size(44, 48),
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: sheet.usesFiberConsole
                          ? SheetStyle.fiberJacket
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.t(label),
                        style: draftingLettering(
                          16,
                          spacing: .6,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              link: true,
              child: InkWell(
                onTap: () => _showAbout(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: kMinInteractiveDimension,
                    minHeight: kMinInteractiveDimension,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Align(
                      alignment: const Alignment(0, -.5),
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        context.t('About'),
                        style: draftingLettering(14, color: sheet.ink),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return DraftingScaffold(
      child: DraftingSheet(
        child: LayoutBuilder(
          builder: (context, box) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: box.maxWidth < 480
                    ? Column(
                        children: [menu, const SizedBox(height: 18), figure],
                      )
                    : Row(
                        children: [
                          Expanded(flex: 6, child: figure),
                          const SizedBox(width: 22),
                          Expanded(flex: 5, child: menu),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
