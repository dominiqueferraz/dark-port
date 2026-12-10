import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PointMode;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_settings.dart';
import 'localization.dart';
import 'part_symbols.dart';

/// The surface and inks used across the drawn screens.
class SheetStyle {
  const SheetStyle({
    required this.id,
    required this.name,
    required this.paper,
    required this.ink,
    required this.faint,
    required this.grid,
    required this.beam,
    required this.alarmBeam,
    required this.stamp,
    required this.approval,
    required this.brightness,
    required this.fineRule,
    this.backdrop,
    this.surfaceGradient,
    this.fixedSymbols,
    this.surfaceAsset,
    this.surfaceFilter,
    this.inkWearAsset,
    this.inkSoftness = 0,
    this.playfield,
    this.showsDraftingNotes = true,
    this.opticalFullPowerWidth = defaultOpticalFullPowerWidth,
    this.transparentOpticalCrossings = false,
  });

  final String id;
  final String name;

  /// The sheet colour, also used to knock out lines behind parts.
  final Color paper;
  final Color ink;
  final Color faint;
  final Color grid;
  final Color beam;
  final Color alarmBeam;
  final Color stamp;
  final Color approval;
  final Brightness brightness;
  final Color fineRule;
  final Color? backdrop;
  final Gradient? surfaceGradient;
  final PartSymbols? fixedSymbols;
  final String? surfaceAsset;
  final ColorFilter? surfaceFilter;
  final String? inkWearAsset;
  final double inkSoftness;
  final SheetStyle? playfield;
  final bool showsDraftingNotes;
  final double opticalFullPowerWidth;

  /// Let the existing surface show through gaps at optical crossings.
  final bool transparentOpticalCrossings;

  static const defaultOpticalFullPowerWidth = 4.05;

  static const light = SheetStyle(
    id: 'light',
    name: 'Light',
    paper: Color(0xfff3f0e7),
    ink: Color(0xff23303f),
    faint: Color(0xff596575),
    grid: Color(0xffc9cdd2),
    beam: Color(0xffae3823),
    alarmBeam: Color(0xff895811),
    stamp: Color(0xffb32e28),
    approval: Color(0xff276339),
    brightness: Brightness.light,
    fineRule: Color(0xff23303f),
  );

  static const blueprint = SheetStyle(
    id: 'blueprint',
    name: 'Blueprint',
    paper: Color(0xff37558a),
    ink: Color(0xffe1eaf8),
    faint: Color(0xffc0d0e7),
    grid: Color(0xff426394),
    beam: Color(0xffffc857),
    alarmBeam: Color(0xff8be0c0),
    stamp: Color(0xffffac98),
    approval: Color(0xffa8f0b1),
    brightness: Brightness.dark,
    fineRule: Color(0xff899cc0),
    surfaceAsset: 'assets/drafting/surfaces/blueprint.png',
    inkWearAsset: 'assets/drafting/surfaces/blueprint-ink-wear.png',
    inkSoftness: .17,
  );

  // The field and optical materials used by the maze painters.
  static const mazeIvory = Color(0xfff8f1dd);
  static const deliveryInk = Color(0xff276339);
  static const faultInk = Color(0xffb32e28);
  static const fiberJacket = Color(0xff191919);
  static const fiberPlate = Color(0xff451e26);
  static const fiberPanel = Color(0xfff4f4f2);
  static const fiberRedCore = Color(0xffff5952);
  static const fiberCore = Color(0xffffd8d4);
  static const fittingInk = Color(0xffa12228);
  static const fittingRed = Color(0xffed4544);
  static const fiberConsole = SheetStyle(
    id: 'fiber-console',
    name: 'Fiber Console',
    paper: Color(0xffffffff),
    ink: Color(0xff282927),
    faint: Color(0xff61625f),
    grid: Color(0xffcfceca),
    beam: Color(0xff146761),
    alarmBeam: Color(0xff88551f),
    stamp: Color(0xffa44536),
    approval: Color(0xff317044),
    brightness: Brightness.light,
    fineRule: Color(0xffa6a7a2),
  );

  static const enamelPlateFace = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff94b8ac), Color(0xff80a599)],
  );
  static const enamelCompactPlateFace = Color(0xff93b5a6);
  static const enamelPlateRim = Color(0xff254846);
  static const enamelInsertFace = Color(0xffdde5df);

  static const harbourEnamel = SheetStyle(
    id: 'harbour-enamel',
    name: 'Harbour Enamel',
    paper: mazeIvory,
    ink: Color(0xff102f57),
    faint: Color(0xff536479),
    grid: Color(0xffc5d1cf),
    beam: Color(0xff164780),
    alarmBeam: Color(0xffbf480c),
    stamp: faultInk,
    approval: Color(0xff28634b),
    fineRule: Color(0xff85969b),
    brightness: Brightness.light,
  );

  static const fiberConsoleDark = SheetStyle(
    id: 'fiber-console-dark',
    name: 'Fiber Console',
    paper: Color(0xff221d27),
    ink: Color(0xfffffafc),
    faint: Color(0xffdbd1da),
    grid: Color(0xff49454f),
    beam: Color(0xff70d2c3),
    alarmBeam: Color(0xfff7b46f),
    stamp: Color(0xffff9a92),
    approval: Color(0xff91d4a4),
    fineRule: Color(0xff857387),
    brightness: Brightness.dark,
  );

  static const harbourEnamelDark = SheetStyle(
    id: 'harbour-enamel-dark',
    name: 'Harbour Enamel',
    paper: Color(0xff1a293c),
    ink: Color(0xfffffbf4),
    faint: Color(0xffced8e4),
    grid: Color(0xff384c63),
    beam: Color(0xff8fc7ff),
    alarmBeam: Color(0xffffab67),
    stamp: Color(0xffffbc83),
    approval: Color(0xff9cd9b7),
    fineRule: Color(0xff7293a6),
    brightness: Brightness.dark,
  );

  bool get usesEnamel => this == harbourEnamel || this == harbourEnamelDark;
  bool get usesFiberConsole => this == fiberConsole || this == fiberConsoleDark;
  bool get isDark => brightness == Brightness.dark;

  SheetStyle get playerTheme => usesEnamel ? harbourEnamel : fiberConsole;

  SheetStyle playerPalette(Brightness brightness) => switch (brightness) {
    Brightness.light => playerTheme,
    Brightness.dark => usesEnamel ? harbourEnamelDark : fiberConsoleDark,
  };

  double verticalFrameInset(double safeHeight) {
    if (!usesEnamel) return 0;
    return safeHeight < 336 ? 3 : 8;
  }

  Color get boardPaper => switch (this) {
    fiberConsoleDark => const Color(0xff16131a),
    harbourEnamelDark => const Color(0xff101c30),
    _ => paper,
  };

  Color get routeInk => usesEnamel ? beam : fiberJacket;
  Color get socketInk =>
      usesEnamel ? const Color(0xffa1c3c7) : const Color(0xffb4a4bc);
  Color get railInk =>
      usesEnamel ? const Color(0xff729eac) : const Color(0xffa184a0);
  Color get fittingFaceInk => switch (this) {
    harbourEnamelDark => const Color(0xfffff3dd),
    harbourEnamel => ink,
    _ => fiberAccent,
  };
  Color get rimInk => isDark ? plateRim : usesEnamel ? ink : fittingRed;
  Color get printedFiberCore =>
      this == fiberConsoleDark ? const Color(0xffff8d82) : fiberRedCore;
  Color get fittedFiberCore =>
      this == fiberConsoleDark ? const Color(0xffffe4ca) : fiberCore;
  Color get contactInk => this == fiberConsoleDark ? printedFiberCore : routeInk;
  Color get signalInk => switch (this) {
    fiberConsoleDark => const Color(0xffffd074),
    _ => usesEnamel ? alarmBeam : fiberAccent,
  };
  Color get controlInk => usesFiberConsole || usesEnamel ? fittingFaceInk : ink;
  Color get fiberAccent => this == fiberConsoleDark ? stamp : fittingInk;
  Color get headingInk =>
      usesFiberConsole ? (isDark ? const Color(0xfffff0ee) : fiberPlate) : ink;
  Color get onAccent => isDark ? paper : Colors.white;
  Color get onBadge => isDark ? paper : mazeIvory;

  Color get boardInk => usesEnamel || isDark ? ink : Colors.black;
  Color get fittingPaper => switch (this) {
    fiberConsoleDark => const Color(0xff28212e),
    harbourEnamelDark => const Color(0xff1e3046),
    _ => mazeIvory,
  };
  Color get fiberControlPaper =>
      this == fiberConsoleDark ? const Color(0xff2c262e) : fiberPanel;
  Color get crossingPaper => usesEnamel
      ? boardPaper
      : isDark
      ? const Color(0xff382731)
      : const Color(0xffffdcc7);
  Color get failureInk => isDark ? const Color(0xffff948d) : faultInk;

  Color get platePaper => switch (this) {
    fiberConsoleDark => const Color(0xff382731),
    harbourEnamelDark => const Color(0xff244b4b),
    harbourEnamel => enamelCompactPlateFace,
    _ => fiberPlate,
  };
  Gradient get plateGradient => this == harbourEnamelDark
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff254f50), Color(0xff183a3d)],
        )
      : enamelPlateFace;
  Color get plateRim => switch (this) {
    fiberConsoleDark => const Color(0xffe5a6b5),
    harbourEnamelDark => const Color(0xff83dcce),
    _ => enamelPlateRim,
  };
  Color get insertPaper => switch (this) {
    fiberConsoleDark => const Color(0xff493b54),
    harbourEnamelDark => const Color(0xff31505d),
    harbourEnamel => enamelInsertFace,
    _ => const Color(0xff536775),
  };

  static const aged = SheetStyle(
    id: 'aged',
    name: 'Aged paper',
    paper: Color(0xffe4dbc6),
    ink: Color(0xff2b2f37),
    faint: Color(0xff605748),
    grid: Color(0xffc5b99e),
    beam: Color(0xff983d2b),
    alarmBeam: Color(0xff78521a),
    stamp: Color(0xff792019),
    approval: Color(0xff25542e),
    brightness: Brightness.light,
    fineRule: Color(0xff938f85),
    surfaceAsset: 'assets/drafting/surfaces/aged.png',
    inkWearAsset: 'assets/drafting/surfaces/aged-ink-wear.png',
    inkSoftness: .20,
  );

  static const glass = SheetStyle(
    id: 'glass',
    name: 'Glass',
    paper: Color(0xff191b20),
    ink: Color(0xfff4ece1),
    faint: Color(0xffc7bcb0),
    grid: Color(0xff53545e),
    beam: Color(0xff9ddfff),
    alarmBeam: Color(0xffffbe81),
    stamp: Color(0xffff9d9b),
    approval: Color(0xffc0ebaf),
    brightness: Brightness.dark,
    fineRule: Color(0xff817e82),
    surfaceGradient: LinearGradient(
      begin: Alignment(-.85, -1),
      end: Alignment(.85, 1),
      colors: [
        Color(0xff303039),
        Color(0xff262730),
        Color(0xff1e2026),
        Color(0xff191b20),
        Color(0xff262630),
      ],
      stops: [0, .23, .47, .76, 1],
    ),
    fixedSymbols: PartSymbols.glass,
  );

  static const nightSurvey = SheetStyle(
    id: 'night-survey',
    name: 'Night Survey',
    paper: Color(0xfff8e7c7),
    ink: Color(0xff172b3d),
    faint: Color(0xff526173),
    grid: Color(0xffd7c5a6),
    beam: Color(0xff1c557e),
    alarmBeam: Color(0xff5c4284),
    stamp: Color(0xffa12f35),
    approval: Color(0xff246447),
    brightness: Brightness.light,
    fineRule: Color(0xff8f826d),
    fixedSymbols: PartSymbols.survey,
    playfield: _nightSurveyMap,
  );

  static const _nightSurveyMap = SheetStyle(
    id: 'night-survey-map',
    name: 'Night Survey',
    paper: Color(0xff102538),
    ink: Color(0xfff6ecd5),
    faint: Color(0xffdbd7c9),
    grid: Color(0xff8197a7),
    beam: Color(0xff8edcff),
    alarmBeam: Color(0xffd5abff),
    stamp: Color(0xffffa2a5),
    approval: Color(0xffa9e8cd),
    brightness: Brightness.dark,
    fineRule: Color(0xff647b90),
  );

  static const harborWorkshop = SheetStyle(
    id: 'harbor-workshop',
    name: 'Harbor Workshop',
    paper: Color(0xff15363d),
    backdrop: Color(0xff142438),
    ink: Color(0xffffe7bd),
    faint: Color(0xffccbdab),
    grid: Color(0xff37606a),
    beam: Color(0xff69f3df),
    alarmBeam: Color(0xffffb36a),
    stamp: Color(0xffff9c7c),
    approval: Color(0xffb1eba3),
    brightness: Brightness.dark,
    fineRule: Color(0xff64828b),
    surfaceAsset: 'assets/drafting/surfaces/harbor-workbench.webp',
    fixedSymbols: PartSymbols.harborWorkshop,
  );

  static const brassDriveAsset = 'assets/drafting/surfaces/brass-drive.webp';

  static const brass = SheetStyle(
    id: 'brass',
    name: 'Brass',
    paper: Color(0xff192327),
    ink: Color(0xfff7e4ba),
    faint: Color(0xffccb696),
    grid: Color(0xff687572),
    beam: Color(0xffff694c),
    alarmBeam: Color(0xffffcf72),
    stamp: Color(0xffff9b81),
    approval: Color(0xffc2e5a6),
    brightness: Brightness.dark,
    fineRule: Color(0xff9d7950),
    surfaceAsset: 'assets/drafting/surfaces/brass-cast-iron.webp',
    surfaceFilter: ColorFilter.mode(Color(0xff30454e), BlendMode.color),
    fixedSymbols: PartSymbols.brass,
    showsDraftingNotes: false,
    opticalFullPowerWidth: 3.1,
    transparentOpticalCrossings: true,
  );

  static const all = [
    light,
    blueprint,
    fiberConsole,
    harbourEnamel,
    aged,
    glass,
    nightSurvey,
    harborWorkshop,
    brass,
  ];
  static const fallback = fiberConsole;
  static const playerThemes = [fiberConsole, harbourEnamel];
  static const playerPalettes = [
    ...playerThemes,
    fiberConsoleDark,
    harbourEnamelDark,
  ];

  static SheetStyle byId(String? id) => switch (id) {
    'watercolour-outline' || 'watercolour' || 'paper' => harbourEnamel,
    _ => all.firstWhere((style) => style.id == id, orElse: () => fallback),
  };
}

enum GameTextSize {
  standard(100),
  large(125),
  extraLarge(150);

  const GameTextSize(this.percent);

  final int percent;

  double get factor => percent / 100;
  String get label => '$percent%';

  static GameTextSize fromJson(Object? value) => values.firstWhere(
    (size) => size.percent == value,
    orElse: () => standard,
  );
}

/// Player preferences saved together in settings.
@immutable
class SheetLookChoice {
  const SheetLookChoice({
    this.style = SheetStyle.fallback,
    this.standardSymbols = PartSymbols.fallback,
    this.audio = const AudioSettings(),
    this.language = GameLanguage.system,
    this.textSize = GameTextSize.standard,
    this.appearance = ThemeMode.system,
  });

  final SheetStyle style;
  final PartSymbols standardSymbols;
  PartSymbols get symbols => style.fixedSymbols ?? standardSymbols;
  final AudioSettings audio;
  final GameLanguage language;
  final GameTextSize textSize;
  final ThemeMode appearance;

  SheetLookChoice copyWith({
    SheetStyle? style,
    PartSymbols? standardSymbols,
    AudioSettings? audio,
    GameLanguage? language,
    GameTextSize? textSize,
    ThemeMode? appearance,
  }) => SheetLookChoice(
    style: style ?? this.style,
    standardSymbols: standardSymbols ?? this.standardSymbols,
    audio: audio ?? this.audio,
    language: language ?? this.language,
    textSize: textSize ?? this.textSize,
    appearance: appearance ?? this.appearance,
  );

  Map<String, Object?> toJson() => {
    'style': style.id,
    'symbols': standardSymbols.id,
    'audio': audio.toJson(),
    'language': language.id,
    'textSize': textSize.percent,
    'appearance': appearance.name,
  };

  factory SheetLookChoice.fromJson(Map<String, Object?> json) =>
      SheetLookChoice(
        style: SheetStyle.byId(json['style'] as String?),
        standardSymbols: PartSymbols.standardById(json['symbols'] as String?),
        language: GameLanguage.byId(json['language']),
        audio: switch (json['audio']) {
          final Map<String, Object?> sound => AudioSettings.fromJson(sound),
          _ => const AudioSettings(),
        },
        textSize: GameTextSize.fromJson(json['textSize']),
        appearance: switch (json['appearance']) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
      );

  @override
  bool operator ==(Object other) =>
      other is SheetLookChoice &&
      other.style == style &&
      other.standardSymbols == standardSymbols &&
      other.audio == audio &&
      other.language == language &&
      other.textSize == textSize &&
      other.appearance == appearance;

  @override
  int get hashCode => Object.hash(
    style,
    standardSymbols,
    audio,
    language,
    textSize,
    appearance,
  );
}

/// Makes the chosen look available to every screen and dialog.
class SheetLook extends InheritedWidget {
  const SheetLook({
    super.key,
    required this.choice,
    this.onChanged,
    this.surface,
    required super.child,
  });

  final SheetLookChoice choice;
  final ValueChanged<SheetLookChoice>? onChanged;
  final SheetStyle? surface;

  static SheetLook? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetLook>();

  static SheetLookChoice of(BuildContext context) =>
      _of(context)?.choice ?? const SheetLookChoice();

  static ValueChanged<SheetLookChoice>? changerOf(BuildContext context) =>
      _of(context)?.onChanged;

  @override
  bool updateShouldNotify(SheetLook oldWidget) =>
      choice != oldWidget.choice || surface != oldWidget.surface;
}

extension SheetLookContext on BuildContext {
  SheetStyle get sheet {
    final look = SheetLook._of(this);
    return look?.surface ?? look?.choice.style ?? SheetStyle.fallback;
  }

  PartSymbols get symbols => SheetLook.of(this).symbols;
}

/// Saves preferences on the device, next to the game save.
class SettingsStore {
  SettingsStore({Future<File> Function()? locate})
    : _locate = locate ?? _settingsFile;

  final Future<File> Function() _locate;
  Future<void> _pending = Future.value();

  static Future<File> _settingsFile() async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/settings.json');
  }

  /// The saved preferences, or defaults if nothing usable is saved.
  Future<SheetLookChoice> load() async {
    await _pending;
    try {
      final file = await _locate();
      if (!await file.exists()) return const SheetLookChoice();
      return SheetLookChoice.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, Object?>,
      );
    } on Object {
      return const SheetLookChoice();
    }
  }

  Future<void> write(SheetLookChoice choice) {
    final operation = _pending.then((_) async {
      final file = await _locate();
      await file.parent.create(recursive: true);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(choice.toJson()), flush: true);
      await temporary.rename(file.path);
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}

/// Paints a sheet and the fine variation in its printed ink.
class SheetBackground extends StatelessWidget {
  const SheetBackground({super.key, required this.style, required this.child});

  final SheetStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final surface = style.surfaceAsset;
    final wear = style.inkWearAsset;
    final softness = style.inkSoftness;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.backdrop ?? style.paper,
        gradient: style.surfaceGradient,
        image: surface == null
            ? null
            : DecorationImage(
                image: AssetImage(surface),
                fit: BoxFit.fill,
                colorFilter: style.surfaceFilter,
              ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (style == SheetStyle.glass)
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _GlassSurface()),
                ),
              ),
            ),
          ImageFiltered(
            key: const ValueKey('sheet-ink'),
            enabled: softness > 0,
            imageFilter: ImageFilter.blur(
              sigmaX: softness,
              sigmaY: softness > .03 ? softness - .03 : 0,
            ),
            child: child,
          ),
          if (wear != null)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage(wear),
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Fine mineral grain over copper traces etched into the sheet.
class _GlassSurface extends CustomPainter {
  const _GlassSurface();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(97);
    final count = (size.width * size.height / 60).round().clamp(0, 18000);
    final grain = [
      for (var i = 0; i < count; i++)
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
    ];
    canvas.drawPoints(
      PointMode.points,
      grain,
      Paint()
        ..color = const Color(0x1be5cdae)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = .8,
    );

    _etch(canvas, size, _crossingTraces, const Color(0x2cce8059));
    _etch(canvas, size, _edgeTraces, const Color(0x43e38b5c));
  }

  static const _edgeTraces = [
    [Offset(0, .11), Offset(.068, .11), Offset(.106, .028), Offset(.286, .028)],
    [Offset(0, .15), Offset(.079, .15), Offset(.118, .065), Offset(.219, .065)],
    [Offset(.126, 0), Offset(.153, .056), Offset(.344, .056)],
    [
      Offset(.651, 0),
      Offset(.689, .078),
      Offset(.851, .078),
      Offset(.895, .174),
      Offset(1, .174),
    ],
    [
      Offset(.749, .048),
      Offset(.861, .048),
      Offset(.910, .146),
      Offset(1, .146),
    ],
    [
      Offset(0, .857),
      Offset(.106, .857),
      Offset(.146, .947),
      Offset(.327, .947),
    ],
    [Offset(.076, .905), Offset(.122, .905), Offset(.166, 1)],
    [
      Offset(.661, 1),
      Offset(.707, .904),
      Offset(.842, .904),
      Offset(.887, .806),
      Offset(1, .806),
    ],
    [Offset(.785, .95), Offset(.875, .95), Offset(.929, .833), Offset(1, .833)],
  ];

  static const _crossingTraces = [
    [
      Offset(0, .343),
      Offset(.1, .343),
      Offset(.16, .216),
      Offset(.34, .216),
      Offset(.413, .366),
      Offset(.597, .366),
      Offset(.64, .275),
      Offset(.728, .275),
    ],
    [
      Offset(.043, .382),
      Offset(.115, .382),
      Offset(.178, .250),
      Offset(.313, .250),
      Offset(.385, .4),
      Offset(.557, .4),
    ],
    [
      Offset(.427, 0),
      Offset(.427, .135),
      Offset(.484, .258),
      Offset(.484, .488),
      Offset(.541, .611),
      Offset(.541, .79),
    ],
    [
      Offset(.365, .124),
      Offset(.365, .205),
      Offset(.449, .387),
      Offset(.449, .534),
      Offset(.506, .656),
      Offset(.506, .847),
      Offset(.453, .963),
      Offset(.453, 1),
    ],
    [
      Offset(0, .647),
      Offset(.127, .647),
      Offset(.174, .546),
      Offset(.282, .546),
      Offset(.337, .663),
      Offset(.61, .663),
      Offset(.677, .519),
      Offset(.84, .519),
      Offset(.899, .389),
      Offset(1, .389),
    ],
    [
      Offset(.073, .689),
      Offset(.137, .689),
      Offset(.186, .584),
      Offset(.27, .584),
      Offset(.325, .702),
      Offset(.385, .702),
    ],
    [
      Offset(.212, 1),
      Offset(.212, .904),
      Offset(.278, .762),
      Offset(.332, .762),
      Offset(.359, .821),
      Offset(.456, .821),
    ],
    [
      Offset(.596, .897),
      Offset(.655, .897),
      Offset(.711, .781),
      Offset(.81, .781),
      Offset(.874, .641),
      Offset(.874, .465),
      Offset(.928, .347),
      Offset(1, .347),
    ],
    [
      Offset(.738, .742),
      Offset(.787, .742),
      Offset(.837, .633),
      Offset(.837, .59),
    ],
  ];

  void _etch(
    Canvas canvas,
    Size size,
    List<List<Offset>> traces,
    Color copper,
  ) {
    final stroke = Paint()
      ..color = copper
      ..strokeWidth = .75
      ..style = PaintingStyle.stroke;
    final pad = (size.shortestSide * .007).clamp(1.1, 3.2);
    Offset project(Offset point) =>
        Offset(point.dx * size.width, point.dy * size.height);

    for (final trace in traces) {
      final path = Path()..addPolygon(trace.map(project).toList(), false);
      canvas.drawPath(path, stroke);
      for (final end in [trace.first, trace.last]) {
        if (end.dx > 0 && end.dx < 1 && end.dy > 0 && end.dy < 1) {
          canvas.drawCircle(project(end), pad, stroke);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_GlassSurface oldDelegate) => false;
}
