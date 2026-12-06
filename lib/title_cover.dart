import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:material_ui/material_ui.dart';

import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'licenses_screen.dart';
import 'localization.dart';
import 'sheet_style.dart';
import 'watercolour_art.dart';
import 'watercolour_rules.dart';
import 'watercolour_icons.dart';

class TitleCover extends StatelessWidget {
  const TitleCover({
    super.key,
    required this.onPlay,
    required this.onHelp,
    required this.onSettings,
  });

  final VoidCallback onPlay, onHelp, onSettings;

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
            'An offline puzzle game aboard the Dark Port space station. Build fiber routes to guide each bit to its destination.',
          ),
        ),
        actions: [
          DraftingDialogButton(
            context.t('Open-source licenses'),
            const Icon(Icons.article_outlined, size: 16),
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
          style: draftingLettering(
            40,
            color: sheet.usesFiberConsole
                ? SheetStyle.fiberPlate
                : sheet.controlInk,
            spacing: 6,
            weight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('PUZZLES IN LIGHT AND SIGNAL'),
          style: draftingLettering(13, color: sheet.faint, spacing: 1.5),
        ),
        const SizedBox(height: 22),
        for (final (label, icon, action) in [
          ('Play', SheetGlyph.play, onPlay),
          ('How to play', SheetGlyph.help, onHelp),
          ('Settings', SheetGlyph.settings, onSettings),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: CustomPaint(
                painter: icon == SheetGlyph.play
                    ? SheetPanelFrame(sheet)
                    : SheetRule(sheet, bottomOnly: true),
                child: OutlinedButton(
                  onPressed: action,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: sheet.controlInk,
                    iconColor: sheet.controlInk,
                    side: BorderSide.none,
                    shape: const RoundedRectangleBorder(),
                    minimumSize: const Size(44, 48),
                  ),
                  child: Row(
                    children: [
                      SheetIcon(icon),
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
