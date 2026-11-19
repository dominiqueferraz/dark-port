import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import 'audio_settings.dart';
import 'drafting_controls.dart';
import 'drafting_theme.dart';
import 'localization.dart';
import 'night_survey.dart';
import 'optical_bay.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';
import 'signal_board.dart';
import 'signal_component.dart';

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
          context.t(
            'This clears tutorial and Endless progress, achievements, and saved blueprints on this device.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.t('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.sheet.stamp),
            child: Text(context.t('Reset progress')),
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
      ('Appearance', _appearanceRows(context, look, change)),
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
              selectedBackgroundColor: sheet.ink,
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

  List<_SettingsRow> _appearanceRows(
    BuildContext context,
    SheetLookChoice look,
    ValueChanged<SheetLookChoice>? change,
  ) => [
    _SettingsRow(
      label: context.t('STYLE'),
      control: _OptionRow(
        children: [
          for (final style in SheetStyle.all)
            _OptionCard(
              label: context.t(style.name),
              selected: style == look.style,
              onTap: change == null
                  ? null
                  : () => change(
                      look.copyWith(
                        style: style,
                        symbols: style.preferredSymbols,
                      ),
                    ),
              preview: SheetBackground(
                style: style.playfield ?? style,
                child: CustomPaint(
                  painter: _SheetPreview(
                    style.playfield ?? style,
                    HarborWorkshopArtwork.resolve(
                      context,
                      style.preferredSymbols ?? look.symbols,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
    _SettingsRow(
      label: context.t('PART SYMBOLS'),
      control: _OptionRow(
        children: [
          for (final symbols in PartSymbols.all)
            _OptionCard(
              label: context.t(symbols.name),
              detail: context.t(symbols.description),
              selected: symbols == look.symbols,
              onTap: change == null
                  ? null
                  : () => change(look.copyWith(symbols: symbols)),
              preview: SheetBackground(
                style: look.style.playfield ?? look.style,
                child: symbols == PartSymbols.survey
                    ? _SurveySymbolsPreview(look)
                    : CustomPaint(
                        painter: _SymbolsPreview(
                          look.style.playfield ?? look.style,
                          HarborWorkshopArtwork.resolve(context, symbols),
                        ),
                      ),
              ),
            ),
        ],
      ),
    ),
  ];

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

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 12.0;
      final cardWidth = MediaQuery.textScalerOf(context).scale(76);
      final availableColumns =
          ((constraints.maxWidth + gap) / (cardWidth + gap)).floor();
      final columns = availableColumns.clamp(1, children.length);
      return Column(
        spacing: gap,
        children: [
          for (var start = 0; start < children.length; start += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (var i = start; i < start + columns; i++)
                    Expanded(
                      child: i < children.length
                          ? children[i]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.preview,
    this.detail,
  });

  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback? onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final sheet = context.sheet;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      hint: detail,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? sheet.beam : sheet.ink,
                width: selected ? 2 : .9,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRect(
                    child: SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: preview,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label.toUpperCase(),
                          style: draftingControlLettering.copyWith(
                            color: selected ? sheet.beam : sheet.ink,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 14,
                        child: selected
                            ? Icon(Icons.check, size: 14, color: sheet.beam)
                            : null,
                      ),
                    ],
                  ),
                  if (detail case final detail?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        detail,
                        style: draftingLettering(
                          12,
                          color: sheet.faint,
                          spacing: .3,
                        ),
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
}

/// A corner of a drawing in [style]: frame, grid, a beam turned by a part.
class _SheetPreview extends CustomPainter {
  const _SheetPreview(this.style, this.symbols);

  final SheetStyle style;
  final PartSymbols symbols;

  @override
  void paint(Canvas canvas, Size size) {
    if (style == SheetStyle.nightSurvey.playfield) {
      const SurveyContours().paint(canvas, size);
    }
    final frame = (Offset.zero & size).deflate(6);
    final grid = Paint()
      ..color = style.grid
      ..strokeWidth = 1;
    for (var x = frame.left + 12; x < frame.right; x += 12) {
      for (var y = frame.top + 4; y < frame.bottom; y += 4) {
        canvas.drawPoints(PointMode.points, [Offset(x, y)], grid);
      }
    }
    canvas.drawRect(
      frame,
      Paint()
        ..color = style.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final turn = Offset(frame.left + frame.width * .35, frame.center.dy);
    canvas.drawPath(
      Path()
        ..moveTo(turn.dx, frame.bottom - 8)
        ..lineTo(turn.dx, turn.dy)
        ..lineTo(frame.right - 10, turn.dy),
      Paint()
        ..color = style.beam
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    symbols.paintOptic(
      canvas,
      OpticGlyph(
        center: turn,
        radius: 10,
        kind: OpticKind.mirror,
        turned: false,
        fixed: false,
      ),
      style,
    );
  }

  @override
  bool shouldRepaint(_SheetPreview oldDelegate) =>
      style != oldDelegate.style || symbols != oldDelegate.symbols;
}

class _SurveySymbolsPreview extends StatelessWidget {
  const _SurveySymbolsPreview(this.look);

  final SheetLookChoice look;

  static const _devices = [
    SignalDevice('source', '', SignalDeviceKind.transmitter, SignalPoint(0, 0)),
    SignalDevice(
      'split',
      '',
      SignalDeviceKind.splitter,
      SignalPoint(0, 0),
      splitter: SplitterType.twoWay,
    ),
    SignalDevice('load', '', SignalDeviceKind.receiver, SignalPoint(0, 0)),
  ];

  @override
  Widget build(BuildContext context) => SheetLook(
    choice: look.copyWith(symbols: PartSymbols.survey),
    surface: look.style.playfield,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final device in _devices)
            Expanded(child: SignalComponent(device: device)),
        ],
      ),
    ),
  );
}

/// The parts drawn with [symbols]: loose and bolted mirrors, a splitter,
/// a laser and a lit receiver.
class _SymbolsPreview extends CustomPainter {
  const _SymbolsPreview(this.style, this.symbols);

  final SheetStyle style;
  final PartSymbols symbols;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / 5;
    final y = size.height / 2;
    final radius = (step * .28).clamp(6.0, 11.0);
    for (final (index, (kind, fixed)) in const [
      (OpticKind.mirror, false),
      (OpticKind.mirror, true),
      (OpticKind.splitter, false),
    ].indexed) {
      symbols.paintOptic(
        canvas,
        OpticGlyph(
          center: Offset(step * (index + .5), y - 4),
          radius: radius,
          kind: kind,
          turned: false,
          fixed: fixed,
        ),
        style,
      );
    }
    final box = Size.square(radius * 2.8);
    for (final (index, receiver) in const [false, true].indexed) {
      canvas.save();
      canvas.translate(
        step * (index + 3.5) - box.width / 2,
        y - 4 - box.height / 2,
      );
      if (receiver) {
        symbols.paintReceiver(canvas, box, style, lit: true, alarm: false);
      } else {
        symbols.paintSource(canvas, box, style);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SymbolsPreview oldDelegate) =>
      style != oldDelegate.style || symbols != oldDelegate.symbols;
}
