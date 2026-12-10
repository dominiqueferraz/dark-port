import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game_shell.dart';
import 'localization.dart';
import 'part_symbols.dart';
import 'sheet_style.dart';
import 'maze_store.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DINish Condensed',
    ], await rootBundle.loadString('assets/drafting/OFL.txt'));
  });
  runApp(const DarkPort());
}

class DarkPort extends StatefulWidget {
  const DarkPort({
    super.key,
    this.store,
    this.settings,
    this.audioEnabled = true,
  });

  final MazeStore? store;
  final SettingsStore? settings;
  final bool audioEnabled;

  @override
  State<DarkPort> createState() => _DarkPortState();
}

class _DarkPortState extends State<DarkPort> {
  late final _store = widget.store ?? MazeStore();
  late final _settings = widget.settings ?? SettingsStore();
  var _look = const SheetLookChoice();
  var _changed = false;
  var _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      _settings.load().then((look) {
        if (!mounted) return;
        setState(() {
          _settingsLoaded = true;
          if (!_changed) _look = look;
        });
      }),
    );
  }

  void _change(SheetLookChoice look) {
    _changed = true;
    // Keep a legacy appearance preference when another setting changes.
    look = look.copyWith(
      style: look.style == _look.style.playerTheme ? _look.style : look.style,
      standardSymbols: _look.standardSymbols,
    );
    setState(() => _look = look);
    // A failed save only loses the choice for the next launch.
    unawaited(_settings.write(look).catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final brightness = switch (_look.appearance) {
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
    };
    final sheet = _look.style.playerPalette(brightness);
    return SheetLook(
      choice: _look.copyWith(
        style: sheet.playerTheme,
        standardSymbols: PartSymbols.schematic,
      ),
      surface: sheet,
      onChanged: _change,
      child: MaterialApp(
        title: 'Dark Port',
        locale: _look.language.locale,
        supportedLocales: GameLanguage.supportedLocales,
        localizationsDelegates: const [
          GameStrings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: _look.textSize == GameTextSize.standard
                  ? media.textScaler
                  : _GameTextScaler(media.textScaler, _look.textSize),
            ),
            child: child!,
          );
        },
        theme: ThemeData(
          brightness: sheet.brightness,
          fontFamily: 'DINish Condensed',
          colorScheme: ColorScheme.fromSeed(
            seedColor: sheet.controlInk,
            brightness: sheet.brightness,
            surface: sheet.paper,
            onSurface: sheet.ink,
            onSurfaceVariant: sheet.ink,
            primary: sheet.controlInk,
            onPrimary: sheet.paper,
            secondary: sheet.controlInk,
            outline: sheet.fineRule,
            outlineVariant: sheet.grid,
            inverseSurface: sheet.headingInk,
            onInverseSurface: sheet.paper,
            inversePrimary: sheet.paper,
            error: sheet.stamp,
            surfaceTint: Colors.transparent,
          ),
        ),
        home: GameShell(
          store: _store,
          settingsLoaded: _settingsLoaded,
          audioEnabled: widget.audioEnabled,
        ),
      ),
    );
  }
}

/// Applies the game setting after the platform's text scaling.
class _GameTextScaler extends TextScaler {
  const _GameTextScaler(this.platform, this.size);

  final TextScaler platform;
  final GameTextSize size;

  @override
  double scale(double fontSize) => platform.scale(fontSize) * size.factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _GameTextScaler &&
      other.platform == platform &&
      other.size == size;

  @override
  int get hashCode => Object.hash(platform, size);
}
