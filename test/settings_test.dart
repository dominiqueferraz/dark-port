import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/audio_settings.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/settings_screen.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Measure the drawn face, including the arrow or fiber caps on its edges.
Future<Rect> _sampleInk(WidgetTester tester, Finder sample) async {
  final drawing = find.descendant(
    of: sample,
    matching: find.byType(CustomPaint),
  );
  final box = tester.getRect(drawing);
  final painter = tester.widget<CustomPaint>(drawing).painter!;
  const scale = 4;
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder)..scale(scale.toDouble()), box.size);
  final picture = recorder.endRecording();
  return (await tester.runAsync(() async {
    final image = await picture.toImage(
      (box.width * scale).round(),
      (box.height * scale).round(),
    );
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      Rect? bounds;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          if (bytes.getUint8((y * image.width + x) * 4 + 3) < 128) continue;
          final pixel = Rect.fromLTWH(
            x / scale,
            y / scale,
            1 / scale,
            1 / scale,
          );
          bounds = bounds?.expandToInclude(pixel) ?? pixel;
        }
      }
      return bounds!.shift(box.topLeft);
    } finally {
      image.dispose();
      picture.dispose();
    }
  }))!;
}

void main() {
  testWidgets('wide settings tabs use the same centered column', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [Size(951, 669), Size(1210, 834)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(MaterialApp(
        home: SettingsScreen(onResetProgress: () async => true),
      ));
      for (final tab in ['General', 'Themes', 'Audio', 'Progress']) {
        await _tap(tester, find.text(tab));
        final page = tester.getRect(find.byKey(PageStorageKey(tab)));
        expect(page.center.dx, closeTo(size.width / 2, 1), reason: tab);
        expect(page.width, 520, reason: tab);
      }
    }
  });

  testWidgets('settings tabs share label and control lanes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(onResetProgress: () async => true)),
    );

    expect(find.text('About'), findsNothing);
    final language = find.text('LANGUAGE');
    final dropdown = find.byType(DropdownButton<GameLanguage>);
    final labelX = tester.getTopLeft(language).dx;
    final controlX = tester.getTopLeft(dropdown).dx;
    expect(controlX, greaterThan(labelX));
    final textSize = find.byType(SegmentedButton<GameTextSize>);
    expect(tester.getTopLeft(textSize).dx, controlX);
    expect(tester.getSize(textSize).width, tester.getSize(dropdown).width);
    expect(find.byType(Slider).hitTestable(), findsNothing);

    await _tap(tester, find.text('Audio'));
    expect(language.hitTestable(), findsNothing);
    expect(tester.getTopLeft(find.text('MASTER VOLUME')).dx, labelX);
    for (final slider in find.byType(Slider).evaluate()) {
      final finder = find.byElementPredicate((element) => element == slider);
      expect(tester.getTopLeft(finder).dx, controlX);
      expect(finder.hitTestable(), findsOneWidget);
    }

    await _tap(tester, find.text('Progress'));
    expect(tester.getTopLeft(find.text('LOCAL SAVE')).dx, labelX);
    expect(
      tester
          .getTopLeft(find.widgetWithText(OutlinedButton, 'Reset progress'))
          .dx,
      controlX,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reset feedback keeps the button and label in place', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late Completer<bool> save;
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(onResetProgress: () => save.future)),
    );
    await _tap(tester, find.text('Progress'));
    final button = find.widgetWithText(OutlinedButton, 'Reset progress');
    final label = find.text('LOCAL SAVE');
    final buttonRect = tester.getRect(button);
    final labelRect = tester.getRect(label);

    void checkFeedback(Finder feedback) {
      expect(tester.getRect(button), buttonRect);
      expect(tester.getRect(label), labelRect);
      expect(tester.getTopLeft(feedback).dx, buttonRect.left);
      expect(tester.getTopLeft(feedback).dy, greaterThan(buttonRect.bottom));
    }

    for (final succeeded in [false, true]) {
      save = Completer<bool>();
      await _tap(tester, button);
      await tester.tap(find.text('Reset progress').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      checkFeedback(find.byType(LinearProgressIndicator));
      save.complete(succeeded);
      await tester.pumpAndSettle();
      checkFeedback(
        find.text(
          succeeded
              ? 'Progress reset.'
              : 'Progress could not be reset. Try again.',
        ),
      );
    }
  });

  testWidgets('Themes shows both previews and marks the chosen card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var choice = const SheetLookChoice();
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => SheetLook(
          choice: choice,
          onChanged: (next) => setState(() => choice = next),
          child: MaterialApp(
            home: SettingsScreen(onResetProgress: () async => true),
          ),
        ),
      ),
    );
    expect(find.text('Harbour Enamel'), findsNothing);
    await _tap(tester, find.text('Themes'));
    final appearanceLabel = find.text('APPEARANCE');
    final themeLabel = find.text('THEME');
    final appearance = find.byType(SegmentedButton<ThemeMode>);
    final fiber = find.widgetWithText(InkWell, 'Fiber Console');
    final harbour = find.widgetWithText(InkWell, 'Harbour Enamel');
    expect(
      tester.getTopLeft(themeLabel).dx,
      tester.getTopLeft(appearanceLabel).dx,
    );
    expect(tester.getTopLeft(fiber).dx, tester.getTopLeft(appearance).dx);
    expect(tester.getTopRight(harbour).dx, tester.getTopRight(appearance).dx);
    expect(tester.getTopLeft(harbour).dy, tester.getTopLeft(fiber).dy);
    expect(
      tester.getTopLeft(themeLabel).dy,
      greaterThan(tester.getTopLeft(appearanceLabel).dy),
    );
    for (final style in SheetStyle.playerThemes) {
      expect(style.brightness, Brightness.light);
      final card = find.widgetWithText(InkWell, style.name);
      final preview = find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (widget) => widget is SheetBackground && widget.style == style,
        ),
      );
      expect(tester.getSize(preview), const Size(152, 52));
      final swatch = tester.getRect(preview);
      final samples = find.descendant(
        of: preview,
        matching: find.byType(MazeToolIcon),
      );
      expect(samples, findsNWidgets(3));
      final faces = [
        for (var i = 0; i < 3; i++) await _sampleInk(tester, samples.at(i)),
      ];
      final gaps = [
        faces.first.left - swatch.left,
        for (var i = 1; i < faces.length; i++)
          faces[i].left - faces[i - 1].right,
        swatch.right - faces.last.right,
      ]..sort();
      expect(
        gaps.last - gaps.first,
        lessThanOrEqualTo(1.5),
        reason: '${style.name}: $gaps',
      );
      for (final face in faces) {
        expect(face.center.dy, closeTo(swatch.center.dy, 1));
      }
      expect(card.hitTestable(), findsOneWidget);
    }
    Finder selectedCard(String name) => find.descendant(
      of: find.widgetWithText(InkWell, name),
      matching: find.byIcon(Icons.radio_button_checked),
    );
    expect(selectedCard('Fiber Console'), findsOneWidget);
    await _tap(tester, find.text('Harbour Enamel'));
    expect(choice.style, SheetStyle.harbourEnamel);
    expect(selectedCard('Harbour Enamel'), findsOneWidget);
    expect(selectedCard('Fiber Console'), findsNothing);
    await tester.binding.setSurfaceSize(const Size(380, 450));
    await tester.pumpAndSettle();
    final labelX = tester.getTopLeft(appearanceLabel).dx;
    expect(tester.getTopLeft(themeLabel).dx, labelX);
    expect(tester.getTopLeft(fiber).dx, labelX);
    expect(tester.getTopLeft(harbour).dx, labelX);
    expect(
      tester.getTopLeft(harbour).dy,
      greaterThan(tester.getBottomLeft(fiber).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('appearance follows the device or overrides it for either theme', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final platform = tester.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    final settings = _MemorySettings();
    final game = DarkPort(
      settings: settings,
      store: _EmptyProgressStore(),
      audioEnabled: false,
    );

    void expectPalette(SheetStyle expected) {
      final context = tester.element(find.text('APPEARANCE'));
      expect(context.sheet, expected);
      expect(Theme.of(context).brightness, expected.brightness);
      for (final theme in SheetStyle.playerThemes) {
        final card = find.widgetWithText(InkWell, theme.name);
        final preview = find.descendant(
          of: card,
          matching: find.byType(SheetBackground),
        );
        expect(
          tester.widget<SheetBackground>(preview).style,
          theme.playerPalette(expected.brightness),
        );
      }
    }

    Future<void> openThemes() async {
      await tester.pumpWidget(game);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Settings'));
      await _tap(tester, find.text('Themes'));
    }

    await openThemes();
    expectPalette(SheetStyle.fiberConsole);
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expectPalette(SheetStyle.fiberConsoleDark);
    await _tap(tester, find.text('Harbour Enamel'));
    expectPalette(SheetStyle.harbourEnamelDark);

    await _tap(tester, find.text('Light'));
    expectPalette(SheetStyle.harbourEnamel);
    await _tap(tester, find.text('Dark'));
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expectPalette(SheetStyle.harbourEnamelDark);
    expect(settings.saved.style, SheetStyle.harbourEnamel);
    expect(settings.saved.appearance, ThemeMode.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await openThemes();
    expectPalette(SheetStyle.harbourEnamelDark);
    await _tap(tester, find.text('System'));
    expectPalette(SheetStyle.harbourEnamel);
    expect(tester.takeException(), isNull);
  });

  test('legacy symbol choices follow the sheet and restore standard parts', () {
    for (final style in SheetStyle.all) {
      for (final saved in PartSymbols.all) {
        final choice = SheetLookChoice.fromJson({
          'style': style.id,
          'symbols': saved.id,
        });
        final standard = PartSymbols.standard.contains(saved)
            ? saved
            : PartSymbols.drafting;
        expect(choice.symbols, style.fixedSymbols ?? standard);
        final reloaded = SheetLookChoice.fromJson(choice.toJson());
        expect(reloaded.copyWith(style: SheetStyle.light).symbols, standard);
      }
    }
  });

  test(
    'legacy appearance loads and rapid changes persist the last choice',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'dark-port-settings-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/settings.json');
      final store = SettingsStore(locate: () async => file);
      expect(await store.load(), const SheetLookChoice());
      for (final legacyId in ['paper', 'watercolour-outline', 'watercolour', 'signal-room', 'circuit-print']) {
        await file.writeAsString('{"style":"$legacyId","textSize":125}');
        final migrated = await store.load();
        final expected = ['paper', 'watercolour-outline', 'watercolour'].contains(legacyId)
            ? SheetStyle.harbourEnamel
            : SheetStyle.fiberConsole;
        expect(migrated.style, expected);
        expect(migrated.toJson()['style'], expected.id);
        expect(migrated.textSize, GameTextSize.large);
        expect(migrated.appearance, ThemeMode.system);
      }
      await file.writeAsString('{"style":"blueprint","symbols":"pictogram"}');
      final legacy = await store.load();
      expect(legacy.style, SheetStyle.blueprint);
      expect(legacy.style.playerTheme, SheetStyle.fiberConsole);
      expect(legacy.symbols, PartSymbols.pictogram);
      expect(legacy.audio, const AudioSettings());
      expect(legacy.language, GameLanguage.system);
      expect(legacy.textSize, GameTextSize.standard);
      expect(
        SheetLookChoice.fromJson({'textSize': '150'}),
        const SheetLookChoice(),
      );

      const finalChoice = SheetLookChoice(
        style: SheetStyle.glass,
        appearance: ThemeMode.dark,
        language: GameLanguage.spanish,
        textSize: GameTextSize.extraLarge,
        audio: AudioSettings(
          masterVolume: .8,
          musicVolume: .5,
          effectsVolume: .25,
          effectsEnabled: false,
        ),
      );
      await Future.wait([
        store.write(const SheetLookChoice(style: SheetStyle.blueprint)),
        store.write(finalChoice),
      ]);
      final saved = await SettingsStore(locate: () async => file).load();
      expect(saved, finalChoice);
      expect(saved.audio.musicGain, .4);
      expect(saved.audio.effectsGain, 0);
      expect(saved.audio.copyWith(effectsEnabled: true).effectsGain, .2);
    },
  );

  testWidgets('audio sliders and ticks update independent settings', (
    tester,
  ) async {
    var choice = const SheetLookChoice();
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => SheetLook(
          choice: choice,
          onChanged: (next) => setState(() => choice = next),
          child: const MaterialApp(home: SettingsScreen()),
        ),
      ),
    );
    await _tap(tester, find.text('Audio'));
    final sliders = find.byType(Slider);
    await tester.drag(sliders.first, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(choice.audio.masterVolume, lessThan(1));
    expect(sliders, findsNWidgets(3));

    for (final (index, value) in [(0, .8), (1, .5), (2, .25)]) {
      tester.widget<Slider>(sliders.at(index)).onChanged!(value);
      await tester.pump();
    }
    final audible = choice.audio;
    expect(audible.musicGain, .4);
    expect(audible.effectsGain, .2);
    for (final (label, index) in [
      ('Music enabled', 1),
      ('Effects enabled', 2),
    ]) {
      final toggle = find.bySemanticsLabel(label);
      await _tap(tester, toggle);
      expect(
        tester.getSemantics(toggle),
        matchesSemantics(
          label: label,
          hasCheckedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      for (var slider = 0; slider < 3; slider++) {
        expect(
          tester.widget<Slider>(sliders.at(slider)).onChanged != null,
          slider != index,
        );
      }
      await tester.drag(sliders.at(index), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(
        choice.audio,
        audible.copyWith(musicEnabled: index != 1, effectsEnabled: index != 2),
      );

      await _tap(tester, toggle);
      expect(tester.widget<Slider>(sliders.at(index)).onChanged, isNotNull);
      expect(choice.audio, audible);
    }
  });
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _MemorySettings extends SettingsStore {
  var saved = const SheetLookChoice();

  @override
  Future<SheetLookChoice> load() async => saved;

  @override
  Future<void> write(SheetLookChoice choice) async => saved = choice;
}

class _EmptyProgressStore extends MazeStore {
  @override
  Future<MazeProgress> loadProgress() async => (
    stars: <String, int>{},
    opened: <String>{},
    acknowledged: <String>{},
    unlocked: <String>{},
  );
}
