import 'package:material_ui/material_ui.dart';

import 'audio_settings.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'junction_maze.dart';
import 'junction_maze_room.dart' show MazeToolIcon;
import 'sheet_style.dart';
import 'sheet_rules.dart';
import 'sheet_icons.dart';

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

  Future<void> _confirmReset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => DraftingAlertDialog(
        title: context.t('Reset all progress?'),
        content: Text(
          context.t('This clears your stars and parts guide, locks later puzzles and shows introduction tips again.'),
        ),
        actions: [
          DraftingDialogButton(
            context.t('Reset progress'),
            const SheetIcon(SheetGlyph.reset, size: 16),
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
    final sheet = context.sheet;
    Widget rows(String label, List<_SettingsRow> items) => ListView.separated(
      key: PageStorageKey(label),
      primary: false,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: items.length,
      itemBuilder: (_, index) => items[index],
      separatorBuilder: (_, _) => const SheetDivider(height: 13),
    );
    final tabs = [
      ('General', rows('General', _generalRows(context, look, change))),
      ('Themes', _ThemeChoices(look: look, onChanged: change)),
      ('Audio', rows('Audio', _audioRows(context, look, change))),
      if (widget.onResetProgress != null)
        ('Progress', rows('Progress', [_progressRow(context)])),
    ];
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
                        labelColor: sheet.isDark ? sheet.ink : sheet.controlInk,
                        unselectedLabelColor: sheet.faint,
                        indicatorColor: sheet.controlInk,
                        dividerColor: Colors.transparent,
                        tabs: [
                          for (final (label, _) in tabs)
                            Tab(text: context.t(label)),
                        ],
                      );
                    },
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [for (final (_, page) in tabs) page],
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
    final border = BorderSide(color: sheet.fineRule, width: .9);
    final width = BoxConstraints(
      maxWidth: MediaQuery.textScalerOf(context).scale(264),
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
            style: SegmentedButton.styleFrom(
              textStyle: draftingControlLettering,
              foregroundColor: sheet.ink,
              selectedForegroundColor: sheet.paper,
              selectedBackgroundColor: sheet.controlInk,
              disabledForegroundColor: sheet.faint,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              shape: const RoundedRectangleBorder(),
              side: border,
            ),
            onSelectionChanged: change == null
                ? null
                : (sizes) => change(look.copyWith(textSize: sizes.single)),
          ),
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
    control: OutlinedButton(
      onPressed: _resetting ? null : _confirmReset,
      style: OutlinedButton.styleFrom(
        foregroundColor: context.sheet.controlInk,
        disabledForegroundColor: context.sheet.faint,
        minimumSize: const Size(0, kMinInteractiveDimension),
        shape: const RoundedRectangleBorder(),
        side: BorderSide(color: context.sheet.fineRule, width: .9),
        textStyle: draftingControlLettering,
      ),
      child: Text(context.t('Reset progress')),
    ),
    feedback: switch (_resetSucceeded) {
      null => _resetting ? const LinearProgressIndicator() : null,
      final saved => Semantics(
        liveRegion: true,
        child: Text(
          saved
              ? context.t('Progress reset.')
              : context.t('Progress could not be reset. Try again.'),
          style: draftingControlLettering.copyWith(color: context.sheet.ink),
        ),
      ),
    },
  );
}

class _ThemeChoices extends StatelessWidget {
  const _ThemeChoices({required this.look, required this.onChanged});

  final SheetLookChoice look;
  final ValueChanged<SheetLookChoice>? onChanged;

  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('Themes'),
    primary: false,
    padding: const EdgeInsets.symmetric(vertical: 12),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            spacing: 14,
            children: [
              _SettingsRow(
                label: context.t('Appearance'),
                control: SegmentedButton<ThemeMode>(
                  expandedInsets: EdgeInsets.zero,
                  segments: [
                    for (final (mode, label) in [
                      (ThemeMode.system, 'System'),
                      (ThemeMode.light, 'Light'),
                      (ThemeMode.dark, 'Dark'),
                    ])
                      ButtonSegment(value: mode, label: Text(context.t(label))),
                  ],
                  selected: {look.appearance},
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    textStyle: draftingControlLettering,
                    foregroundColor: context.sheet.ink,
                    selectedForegroundColor: context.sheet.paper,
                    selectedBackgroundColor: context.sheet.controlInk,
                    shape: const RoundedRectangleBorder(),
                    side: BorderSide(color: context.sheet.fineRule, width: .9),
                    minimumSize: const Size(0, kMinInteractiveDimension),
                  ),
                  onSelectionChanged: onChanged == null
                      ? null
                      : (modes) =>
                            onChanged!(look.copyWith(appearance: modes.single)),
                ),
              ),
              _SettingsRow(
                label: context.t('Theme'),
                labelTopPadding: _ThemeCard.padding,
                control: LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 12.0;
                    final minWidth = MediaQuery.textScalerOf(context)
                        .scale(180);
                    final twoAcross =
                        constraints.maxWidth >= 2 * minWidth + gap;
                    final width = twoAcross
                        ? (constraints.maxWidth - gap) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final theme in SheetStyle.playerThemes)
                          SizedBox(
                            width: width,
                            child: _ThemeCard(
                              theme: theme.playerPalette(
                                context.sheet.brightness,
                              ),
                              selected: look.style.playerTheme == theme,
                              onTap: onChanged == null
                                  ? null
                                  : () =>
                                        onChanged!(look.copyWith(style: theme)),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  static const padding = 12.0;

  final SheetStyle theme;
  final bool selected;
  final VoidCallback? onTap;

  // Trim the empty bearings of each 30-point drawing for layout. Both themes use round caps.
  Widget _sample(BuildTool tool, double leftInset, double rightInset) {
    const size = 30.0;
    final shift = (rightInset - leftInset) / 2;
    return Align(
      widthFactor: (size - leftInset - rightInset) / size,
      child: Transform.translate(
        offset: Offset(shift, tool == BuildTool.elbow ? shift : 0),
        child: MazeToolIcon(tool, size: size, style: theme),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return Semantics(
      selected: selected,
      child: Material(
        color: sheet.paper,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? sheet.controlInk : sheet.fineRule,
            width: selected ? 1.5 : .8,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(padding),
            child: Column(
              spacing: 8,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: selected ? sheet.controlInk : sheet.faint,
                        size: 16,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        context.t(theme.name),
                        style: draftingControlLettering.copyWith(
                          color: sheet.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: 152,
                  height: 52,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.fineRule, width: .8),
                    ),
                    child: SheetBackground(
                      style: theme,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _sample(BuildTool.elbow, 6, 6),
                          _sample(BuildTool.invert, 2.7, 0),
                          _sample(BuildTool.clock, 4, 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.control,
    this.feedback,
    this.labelTopPadding,
    this.excludeLabelFromSemantics = false,
  });

  final String label;
  final Widget control;
  final Widget? feedback;
  final double? labelTopPadding;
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
            children: [heading, control, ?feedback],
          );
        }
        final topPadding = labelTopPadding;
        Widget lanes(Widget label, Widget value) => Row(
          crossAxisAlignment: topPadding == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: topPadding == null
                  ? label
                  : Padding(
                      padding: EdgeInsets.only(top: topPadding),
                      child: label,
                    ),
            ),
            Expanded(
              flex: 3,
              child: Align(alignment: Alignment.centerLeft, child: value),
            ),
          ],
        );
        return Column(
          spacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: lanes(heading, control),
            ),
            if (feedback case final message?)
              lanes(const SizedBox.shrink(), message),
          ],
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
                activeColor: sheet.controlInk,
                inactiveColor: sheet.fineRule,
                thumbColor: enabled ? sheet.controlInk : sheet.faint,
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
    final ink = onPressed == null
        ? context.sheet.faint
        : context.sheet.controlInk;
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
