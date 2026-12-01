import 'dart:io';

import 'package:dark_port/audio_settings.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/settings_screen.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('settings tabs share label and control lanes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(onResetProgress: () async => true)),
    );

    final language = find.text('LANGUAGE');
    final dropdown = find.byType(DropdownButton<GameLanguage>);
    final labelX = tester.getTopLeft(language).dx;
    final controlX = tester.getTopLeft(dropdown).dx;
    expect(controlX, greaterThan(labelX));
    final textSize = find.byType(SegmentedButton<GameTextSize>);
    final theme = find.byType(SegmentedButton<SheetStyle>);
    expect(tester.getTopLeft(textSize).dx, controlX);
    expect(tester.getTopLeft(theme).dx, controlX);
    expect(tester.getSize(textSize).width, tester.getSize(dropdown).width);
    expect(tester.getSize(theme).width, tester.getSize(dropdown).width);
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

  testWidgets('About shows the running version and opens licenses', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await _tap(tester, find.text('About'));

    final version = '$appBuildName ($appBuildNumber)';
    expect(appBuildName, isNotNull);
    expect(appBuildNumber, isNotNull);
    expect(find.text('Version $version'), findsOneWidget);
    expect(find.textContaining('Dark Port space station'), findsOneWidget);
    LicenseRegistry.addLicense(() async* {
      yield const LicenseEntryWithLineBreaks([
        'audio_session',
        'just_audio',
      ], 'Shared notice');
      yield const LicenseEntryWithLineBreaks([
        'audio_session',
      ], 'Second notice');
      for (var index = 0; index < 15; index++) {
        yield LicenseEntryWithLineBreaks([
          'dependency_$index',
        ], 'Notice $index');
      }
    });
    addTearDown(LicenseRegistry.reset);
    await tester.tap(find.text('Open-source licenses'));
    await tester.pumpAndSettle();
    final row = find.widgetWithText(ListTile, 'audio_session');
    expect(tester.getSize(row).width, greaterThan(500));
    expect(find.text('Shared notice'), findsNothing);
    await _tap(tester, row);
    expect(find.text('just_audio'), findsNothing);
    expect(find.text('Shared notice'), findsOneWidget);
    expect(find.text('Second notice'), findsOneWidget);
    await _tap(tester, find.byTooltip('Back'));
    final lastPackage = find.text('just_audio');
    await tester.scrollUntilVisible(lastPackage, 180);
    await tester.pumpAndSettle();
    final listPosition = tester.getTopLeft(lastPackage);
    await tester.tap(lastPackage);
    await tester.pumpAndSettle();
    expect(find.text('Shared notice'), findsOneWidget);
    expect(find.text('Second notice'), findsNothing);
    await _tap(tester, find.byTooltip('Back'));
    expect(tester.getTopLeft(lastPackage), listPosition);
    await _tap(tester, find.byTooltip('Back'));
    await _tap(tester, find.byTooltip('Close'));
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Version $version'), findsNothing);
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
      await file.writeAsString('{"style":"blueprint","symbols":"pictogram"}');
      final legacy = await store.load();
      expect(legacy.style, SheetStyle.blueprint);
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
