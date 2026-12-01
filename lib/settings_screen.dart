import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:material_ui/material_ui.dart';

import 'audio_settings.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'licenses_screen.dart';
import 'localization.dart';
import 'sheet_style.dart';

/// Player preferences and the local progress reset.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onResetProgress});

  final Future<bool> Function()? onResetProgress;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _resetting = false;
  bool? _resetSucceeded;

  void _showAbout() {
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

  Future<void> _confirmReset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: context.t('Reset all progress?'),
        content: Text(
          context.t('This clears saved machines and stars on this device.'),
        ),
        actions: [
          DraftingDialogButton(
            context.t('Reset progress'),
            Icons.restart_alt,
            () => Navigator.pop(context, true),
            primary: true,
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() {
      _resetting = true;
      _resetSucceeded = null;
    });
    final saved = await widget.onResetProgress!();
    if (!mounted) return;
    setState(() {
      _resetting = false;
      _resetSucceeded = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final look = SheetLook.of(context);
    final change = SheetLook.changerOf(context);
    final tabs = [
      ('General', _generalRows(context, look, change)),
      ('Audio', _audioRows(context, look, change)),
      if (widget.onResetProgress != null) ('Progress', [_progressRow(context)]),
    ];
    final sheet = context.sheet;
    return PopScope(
      canPop: !_resetting,
      child: DraftingScaffold(
        child: DraftingSheet(
          child: DefaultTabController(
            length: tabs.length,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConsoleHeader(
                    title: context.t('SETTINGS'),
                    backLabel: 'Back',
                    onBack: _resetting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final scrollable =
                          constraints.maxWidth / tabs.length <
                          MediaQuery.textScalerOf(context).scale(100);
                      return TabBar(
                        isScrollable: scrollable,
                        tabAlignment: scrollable
                            ? TabAlignment.start
                            : TabAlignment.fill,
                        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                        labelStyle: draftingControlLettering,
                        labelColor: sheet.ink,
                        unselectedLabelColor: sheet.faint,
                        indicatorColor: sheet.ink,
                        dividerColor: sheet.fineRule,
                        tabs: [
                          for (final (label, _) in tabs)
                            Tab(text: context.t(label)),
                        ],
                      );
                    },
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        for (final (label, rows) in tabs)
                          ListView.separated(
                            key: PageStorageKey(label),
                            primary: false,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            itemCount: rows.length,
                            itemBuilder: (_, index) => rows[index],
                            separatorBuilder: (_, _) => Divider(
                              height: 13,
                              thickness: .8,
                              color: sheet.fineRule,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_SettingsRow> _generalRows(
    BuildContext context,
    SheetLookChoice look,
    ValueChanged<SheetLookChoice>? change,
  ) {
    final sheet = context.sheet;
    final border = BorderSide(color: sheet.ink, width: .9);
    final width = BoxConstraints(
      maxWidth: MediaQuery.textScalerOf(context).scale(264),
    );
    final segmentStyle = SegmentedButton.styleFrom(
      textStyle: draftingControlLettering,
      foregroundColor: sheet.ink,
      selectedForegroundColor: sheet.paper,
      selectedBackgroundColor: sheet.ink,
      disabledForegroundColor: sheet.faint,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: const RoundedRectangleBorder(),
      side: border,
    );
    return [
      _SettingsRow(
        label: context.t('LANGUAGE'),
        control: ConstrainedBox(
          constraints: width,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: RoundedRectangleBorder(side: border),
            ),
            child: DropdownButton<GameLanguage>(
              key: const ValueKey('game-language'),
              value: look.language,
              isExpanded: true,
              itemHeight: null,
              underline: const SizedBox.shrink(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              dropdownColor: sheet.paper,
              borderRadius: BorderRadius.zero,
              iconEnabledColor: sheet.ink,
              iconDisabledColor: sheet.faint,
              style: draftingControlLettering.copyWith(
                color: change == null ? sheet.faint : sheet.ink,
              ),
              onChanged: change == null
                  ? null
                  : (language) {
                      if (language != null) {
                        change(look.copyWith(language: language));
                      }
                    },
              items: [
                for (final language in GameLanguage.values)
                  DropdownMenuItem(
                    value: language,
                    child: Text(
                      language == GameLanguage.system
                          ? context.t('Device language')
                          : language.label,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      _SettingsRow(
        label: context.t('Theme'),
        control: ConstrainedBox(
          constraints: width,
          child: SegmentedButton<SheetStyle>(
            expandedInsets: EdgeInsets.zero,
            segments: [
              for (final style in SheetStyle.playerThemes)
                ButtonSegment(
                  value: style,
                  label: Text(
                    context.t(style.name),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
            selected: {look.style.playerTheme},
            showSelectedIcon: false,
            style: segmentStyle,
            onSelectionChanged: change == null
                ? null
                : (themes) => change(look.copyWith(style: themes.single)),
          ),
        ),
      ),
      _SettingsRow(
        label: context.t('TEXT SIZE'),
        control: ConstrainedBox(
          constraints: width,
          child: SegmentedButton<GameTextSize>(
            expandedInsets: EdgeInsets.zero,
            segments: [
              for (final size in GameTextSize.values)
                ButtonSegment(value: size, label: Text(size.label)),
            ],
            selected: {look.textSize},
            showSelectedIcon: false,
            style: segmentStyle,
            onSelectionChanged: change == null
                ? null
                : (sizes) => change(look.copyWith(textSize: sizes.single)),
          ),
        ),
      ),
      _SettingsRow(
        label: 'Dark Port',
        control: OutlinedButton.icon(
          onPressed: _showAbout,
          style: OutlinedButton.styleFrom(
            foregroundColor: sheet.ink,
            minimumSize: const Size(0, kMinInteractiveDimension),
            side: border,
            shape: const RoundedRectangleBorder(),
            textStyle: draftingControlLettering,
          ),
          icon: const Icon(Icons.info_outline),
          label: Text(context.t('About')),
        ),
      ),
    ];
  }

  List<_SettingsRow> _audioRows(
    BuildContext context,
    SheetLookChoice look,
    ValueChanged<SheetLookChoice>? change,
  ) {
    final audio = look.audio;
    void changeAudio(AudioSettings settings) =>
        change?.call(look.copyWith(audio: settings));

    _SettingsRow volume({
      required String label,
      required double value,
      required ValueChanged<double> onChanged,
      _AudioTick? tick,
    }) => _SettingsRow(
      label: label,
      excludeLabelFromSemantics: true,
      control: _VolumeSlider(
        label: label,
        value: value,
        onChanged: change == null || tick?.checked == false ? null : onChanged,
        tick: tick,
      ),
    );

    return [
      volume(
        label: context.t('Master volume'),
        value: audio.masterVolume,
        onChanged: (value) => changeAudio(audio.copyWith(masterVolume: value)),
      ),
      volume(
        label: context.t('Music volume'),
        value: audio.musicVolume,
        onChanged: (value) => changeAudio(audio.copyWith(musicVolume: value)),
        tick: _AudioTick(
          label: context.t('Music enabled'),
          checked: audio.musicEnabled,
          onPressed: change == null
              ? null
              : () => changeAudio(
                  audio.copyWith(musicEnabled: !audio.musicEnabled),
                ),
        ),
      ),
      volume(
        label: context.t('Effects volume'),
        value: audio.effectsVolume,
        onChanged: (value) => changeAudio(audio.copyWith(effectsVolume: value)),
        tick: _AudioTick(
          label: context.t('Effects enabled'),
          checked: audio.effectsEnabled,
          onPressed: change == null
              ? null
              : () => changeAudio(
                  audio.copyWith(effectsEnabled: !audio.effectsEnabled),
                ),
        ),
      ),
    ];
  }

  _SettingsRow _progressRow(BuildContext context) => _SettingsRow(
    label: context.t('LOCAL SAVE'),
    control: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        OutlinedButton(
          onPressed: _resetting ? null : _confirmReset,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.sheet.ink,
            disabledForegroundColor: context.sheet.faint,
            minimumSize: const Size(0, kMinInteractiveDimension),
            shape: const RoundedRectangleBorder(),
            side: BorderSide(color: context.sheet.ink, width: .9),
            textStyle: draftingControlLettering,
          ),
          child: Text(context.t('Reset progress')),
        ),
        if (_resetting) const LinearProgressIndicator(),
        if (_resetSucceeded case final saved?)
          Semantics(
            liveRegion: true,
            child: Text(
              saved
                  ? context.t('Progress reset.')
                  : context.t('Progress could not be reset. Try again.'),
              style: draftingControlLettering.copyWith(
                color: context.sheet.ink,
              ),
            ),
          ),
      ],
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.control,
    this.excludeLabelFromSemantics = false,
  });

  final String label;
  final Widget control;
  final bool excludeLabelFromSemantics;

  @override
  Widget build(BuildContext context) {
    final heading = ExcludeSemantics(
      excluding: excludeLabelFromSemantics,
      child: Text(
        label.toUpperCase(),
        style: draftingLettering(
          12,
          color: context.sheet.ink,
          spacing: 1.2,
          weight: FontWeight.w600,
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [heading, control],
          );
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Row(
            spacing: 12,
            children: [
              Expanded(child: heading),
              Expanded(
                flex: 3,
                child: Align(alignment: Alignment.centerLeft, child: control),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.tick,
  });

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final _AudioTick? tick;

  String _percent(double value) => '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    final enabled = onChanged != null;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              label: label,
              enabled: enabled,
              child: Slider.adaptive(
                value: value,
                divisions: 20,
                activeColor: sheet.ink,
                inactiveColor: sheet.fineRule,
                thumbColor: enabled ? sheet.ink : sheet.faint,
                semanticFormatterCallback: _percent,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        ExcludeSemantics(
          child: SizedBox(
            width: MediaQuery.textScalerOf(context).scale(40).clamp(40, 76),
            child: Text(
              _percent(value),
              textAlign: TextAlign.right,
              style: draftingControlLettering.copyWith(
                color: enabled ? sheet.ink : sheet.faint,
              ),
            ),
          ),
        ),
        tick ?? SizedBox.fromSize(size: consoleButtonSize),
      ],
    );
  }
}

class _AudioTick extends StatelessWidget {
  const _AudioTick({
    required this.label,
    required this.checked,
    required this.onPressed,
  });

  final String label;
  final bool checked;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ink = onPressed == null ? context.sheet.faint : context.sheet.ink;
    return Semantics(
      container: true,
      label: label,
      checked: checked,
      enabled: onPressed != null,
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.fromSize(
        size: consoleButtonSize,
        child: consoleButton(
          tooltip: label,
          onPressed: onPressed,
          icon: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              border: Border.all(color: ink, width: .9),
            ),
            child: checked ? Icon(Icons.check, size: 14, color: ink) : null,
          ),
        ),
      ),
    );
  }
}
