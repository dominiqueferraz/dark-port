import 'dart:io';

import 'package:dark_port/audio_settings.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/game_save.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/part_symbols.dart';
import 'package:dark_port/settings_screen.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/signal_playfield.dart';
import 'package:dark_port/splitter_blueprint.dart';
import 'package:dark_port/tutorial.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/endless_progress.dart';
import 'support/memory_store.dart';
import 'support/puzzle_panel.dart';

void main() {
  testWidgets('Brass changes appearance without resetting Test Line', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    final progress = TutorialProgress(
      completed: {
        for (final lesson in requiredLessons.takeWhile((l) => l != testLine))
          lesson.id,
      },
      boards: {testLine.id: GameSave(testLine)},
    );
    await store.write(progress);
    final settings = _MemorySettings()
      ..choice = const SheetLookChoice(standardSymbols: PartSymbols.pictogram);
    await tester.pumpWidget(
      DarkPort(store: store, settings: settings, audioEnabled: false),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Tutorial'));
    await _tap(tester, find.byKey(ValueKey('lesson-${testLine.id}')));

    final drive = find.byKey(const ValueKey('brass-drive'));
    final trim = find.byKey(const ValueKey('brass-console-trim'));
    expect(drive, findsNothing);
    expect(trim, findsNothing);
    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tapAppearanceOption(tester, 'Brass');
    expect(settings.choice.style, SheetStyle.brass);
    expect(settings.choice.symbols, PartSymbols.brass);
    expect(find.text('PART SYMBOLS'), findsNothing);
    expect(SheetLookChoice.fromJson(settings.choice.toJson()), settings.choice);
    await _tap(tester, find.byTooltip('Back'));
    expect(drive, findsOneWidget);
    expect(trim, findsOneWidget);
    final board = find.byKey(const ValueKey('signal-playfield'));
    expect(
      tester.getBottomLeft(drive).dy,
      lessThan(tester.getTopLeft(board).dy),
    );

    for (final id in ['beacon', 'threeWay']) {
      await tester.tap(find.byKey(ValueKey('signal-device-$id')));
      await tester.pump(kDoubleTapTimeout);
      await tester.pumpAndSettle();
    }
    final saved = (await store.load())!.boards[testLine.id]!;
    const feed = (from: 'beacon', to: 'threeWay', input: 0, output: 0);
    expect(saved.links, contains(feed));
    expect(saved.deliveries[feed]?.strength, 300);
    expect(saved.links, containsAll(testLine.board.initialLinks));

    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tapAppearanceOption(tester, 'Paper', towardParts: false);
    expect(settings.choice.style, SheetStyle.paperSheet);
    expect(settings.choice.symbols, PartSymbols.pictogram);
    await _tap(tester, find.byTooltip('Back'));
    expect(drive, findsNothing);
    expect((await store.load())!.boards[testLine.id]!.links, saved.links);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every appearance option has space to paint its preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      SheetLook(
        choice: const SheetLookChoice(),
        onChanged: (_) {},
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await _tap(tester, find.text('Appearance'));
    final previews = find.descendant(
      of: find.byType(InkWell),
      matching: find.byType(SheetBackground),
    );
    expect(
      previews,
      findsNWidgets(SheetStyle.all.length + PartSymbols.standard.length),
    );
    for (final symbols in [
      PartSymbols.glass,
      PartSymbols.survey,
      PartSymbols.harborWorkshop,
      PartSymbols.brass,
    ]) {
      expect(find.text(symbols.name.toUpperCase()), findsNothing);
    }
    for (final preview in previews.evaluate()) {
      expect(
        tester
            .getSize(find.byElementPredicate((element) => element == preview))
            .width,
        greaterThan(0),
      );
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Paper')),
      matchesSemantics(
        label: 'Paper',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Glass changes the sheet and parts on the current board', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final settings = _MemorySettings()
      ..choice = const SheetLookChoice(standardSymbols: PartSymbols.schematic);
    await tester.pumpWidget(
      DarkPort(store: MemoryStore(), settings: settings, audioEnabled: false),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Tutorial'));
    await _tap(tester, find.byKey(ValueKey('lesson-${firstReflection.id}')));
    await _tap(tester, find.text('Start lesson'));
    final board = find.byKey(const ValueKey('optical-deck'));
    final bounds = tester.getRect(board);

    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tap(tester, find.bySemanticsLabel('Glass'));
    expect(find.text('STYLE'), findsOneWidget);
    expect(find.text('PART SYMBOLS'), findsNothing);
    expect(settings.choice.style, SheetStyle.glass);
    expect(settings.choice.symbols, PartSymbols.glass);
    await _tap(tester, find.byTooltip('Back'));
    expect(tester.getRect(board), bounds);
    expect(SheetLook.of(tester.element(board)), settings.choice);
    await _tap(tester, find.byTooltip('Parts guide'));
    expect(find.text('Parts guide'), findsOneWidget);
    await _tap(tester, find.text('Close'));

    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tapAppearanceOption(tester, 'Paper', towardParts: false);
    expect(settings.choice.style, SheetStyle.paperSheet);
    expect(settings.choice.symbols, PartSymbols.schematic);
    await _tapAppearanceOption(tester, 'Pictogram');
    expect(settings.choice.symbols, PartSymbols.pictogram);
    expect(find.text('STYLE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Night Survey pairs the full map with a tabbed notebook', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final settings = _MemorySettings();
    await tester.pumpWidget(
      DarkPort(store: MemoryStore(), settings: settings, audioEnabled: false),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Tutorial'));
    await _tap(tester, find.byKey(ValueKey('lesson-${firstReflection.id}')));
    await _tap(tester, find.text('Start lesson'));

    final board = find.byKey(const ValueKey('optical-deck'));
    final notebook = find.byKey(const ValueKey('night-survey-notebook'));
    final bounds = tester.getRect(board);
    expect(notebook, findsNothing);
    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tapAppearanceOption(tester, 'Night Survey');
    expect(find.text('PART SYMBOLS'), findsNothing);
    expect(settings.choice.style, SheetStyle.nightSurvey);
    expect(settings.choice.symbols, PartSymbols.survey);
    expect(SheetLookChoice.fromJson(settings.choice.toJson()), settings.choice);
    await _tap(tester, find.byTooltip('Back'));

    final map = find.byKey(const ValueKey('night-survey-map'));
    expect(tester.getRect(board), bounds);
    expect(tester.getRect(map), bounds);
    expect(tester.element(board).sheet, SheetStyle.nightSurvey.playfield);
    expect(notebook, findsOneWidget);
    expect(tester.getTopLeft(notebook).dy, bounds.top);
    expect(tester.element(find.text('Parts')).sheet, SheetStyle.nightSurvey);
    expect(
      find.byKey(const ValueKey('landscape-lesson-details')),
      findsOneWidget,
    );
    await _tap(tester, find.text('Parts'));
    expect(
      find.byKey(const ValueKey('landscape-lesson-readings')),
      findsOneWidget,
    );
    await _tap(tester, find.text('Puzzle'));
    expect(find.byKey(const ValueKey('puzzle-objective')), findsOneWidget);
    await _tap(tester, find.byTooltip('Hint'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(firstReflection.notes.first), findsNothing);
    await _tap(tester, find.text('Show hint'));
    expect(find.text(firstReflection.notes.first), findsOneWidget);
    await _tap(tester, find.byTooltip('Close hint'));
    await _tap(tester, find.byTooltip('Parts guide'));
    await _tap(tester, find.text('Controls'));
    await tester.scrollUntilVisible(
      find.text('Night Survey'),
      100,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('controls')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Night Survey'), findsOneWidget);
    await _tap(tester, find.text('Close'));
    expect(tester.element(board).symbols, PartSymbols.survey);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Harbor Workshop applies live alongside Glass', (tester) async {
    await tester.binding.setSurfaceSize(const Size(667, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.write(
      TutorialProgress(completed: {firstReflection.id, dividedBeam.id}),
    );
    final settings = _MemorySettings()
      ..choice = const SheetLookChoice(style: SheetStyle.glass);
    await tester.pumpWidget(
      DarkPort(store: store, settings: settings, audioEnabled: false),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Tutorial'));
    await _tap(tester, find.byKey(ValueKey('lesson-${opticalInterlock.id}')));
    await _tap(tester, find.text('Start lesson'));
    final board = find.byKey(const ValueKey('optical-deck'));
    final bounds = tester.getRect(board);

    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tapAppearanceOption(tester, 'Harbor Workshop');
    const workshop = SheetLookChoice(style: SheetStyle.harborWorkshop);
    expect(settings.choice, workshop);
    expect(find.text('PART SYMBOLS'), findsNothing);
    expect(SheetLookChoice.fromJson(workshop.toJson()), workshop);
    await _tap(tester, find.byTooltip('Back'));
    final boardContext = tester.element(board);
    expect(SheetLook.of(boardContext), workshop);
    await tester.runAsync(
      () => precacheImage(HarborWorkshopArtwork.asset, boardContext),
    );
    await tester.pumpAndSettle();
    expect(boardContext.symbols, isNot(same(PartSymbols.harborWorkshop)));
    expect(tester.getRect(board), bounds);

    await tester.binding.setSurfaceSize(const Size(874, 460));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Parts'));
    final decoration = find.byKey(const ValueKey('harbor-mooring-bollard'));
    final anchor = find.byKey(const ValueKey('harbor-mooring-anchor'));
    final lastReading = find.text('LATCH II');
    final panel = find.byKey(const ValueKey('landscape-lesson-readings'));
    expect(anchor, findsOneWidget);
    expect(
      tester.getTopLeft(decoration).dy,
      greaterThan(tester.getBottomLeft(lastReading).dy),
    );
    expect(tester.getRect(decoration).width, lessThan(120));
    expect(
      tester.getBottomRight(decoration).dx,
      greaterThan(tester.getBottomRight(panel).dx),
    );
    expect(
      tester.getBottomRight(decoration).dy,
      greaterThan(tester.getBottomRight(panel).dy),
    );

    await tester.binding.setSurfaceSize(const Size(667, 320));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(anchor, findsNothing);
    await tester.scrollUntilVisible(
      lastReading,
      60,
      scrollable: find.descendant(of: panel, matching: find.byType(Scrollable)),
    );
    await tester.pumpAndSettle();
    expect(lastReading.hitTestable(), findsOneWidget);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.binding.setSurfaceSize(const Size(667, 375));
    await tester.pumpAndSettle();

    await _tap(tester, find.byTooltip('Settings'));
    await _tap(tester, find.text('Appearance'));
    await _tap(tester, find.bySemanticsLabel('Glass'));
    expect(settings.choice.style, SheetStyle.glass);
    expect(settings.choice.symbols, PartSymbols.glass);
    expect(tester.takeException(), isNull);
  });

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

    await _tap(tester, find.text('Appearance'));
    expect(tester.getTopLeft(find.text('STYLE')).dx, labelX);
    expect(tester.getTopLeft(find.bySemanticsLabel('Light')).dx, controlX);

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

  testWidgets('text size applies live and game routes survive a change', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(667, 375);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      expect(finder.hitTestable(), findsOneWidget);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    final settings = find.byType(SegmentedButton<GameTextSize>);
    Finder option(GameTextSize size) =>
        find.descendant(of: settings, matching: find.text(size.label));

    await tester.pumpWidget(
      DarkPort(store: MemoryStore(), audioEnabled: false),
    );
    await tester.pumpAndSettle();
    await tap(find.text('Settings'));
    for (final size in GameTextSize.values) {
      await tap(option(size));
      expect(tester.widget<SegmentedButton<GameTextSize>>(settings).selected, {
        size,
      });
      expect(
        MediaQuery.textScalerOf(tester.element(option(size))).scale(16),
        closeTo(16 * 1.1 * size.factor, .01),
      );
    }
    await tap(find.byTooltip('Back'));
    await tap(find.text('Tutorial'));
    await tap(find.byKey(ValueKey('lesson-${firstReflection.id}')));
    final lastNote = find.text(firstReflection.notes.last);
    await tester.ensureVisible(lastNote);
    await tester.pumpAndSettle();
    expect(lastNote.hitTestable(), findsOneWidget);
    await tap(find.text('Start lesson'));
    final board = find.byKey(const ValueKey('optical-deck'));
    final bounds = tester.getRect(board);
    await showPuzzleInfo(tester);
    await tap(find.byTooltip('Parts guide'));
    expect(find.text('Parts guide'), findsOneWidget);
    await tap(find.text('Close'));
    await tap(find.byTooltip('Settings'));
    await tap(option(GameTextSize.standard));
    await tap(find.byTooltip('Back'));
    expect(tester.getRect(board), bounds);
    expect(find.text(firstReflection.objective), findsOneWidget);
  });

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

  testWidgets(
    'language changes update menus and authored lessons in both locales',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(874, 402));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        for (final locale in [const Locale('pt', 'BR'), const Locale('es')]) {
          await GameStrings.delegate.load(locale);
        }
      });

      final settings = _MemorySettings();
      final store = MemoryStore();
      await tester.pumpWidget(
        DarkPort(store: store, settings: settings, audioEnabled: false),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Settings'));
      await _chooseLanguage(tester, 'Português (Brasil)');
      expect(find.text('CONFIGURAÇÕES'), findsOneWidget);
      expect(find.text('TAMANHO DO TEXTO'), findsOneWidget);
      expect(find.text('Geral'), findsOneWidget);
      expect(find.text('Aparência'), findsOneWidget);
      expect(settings.choice.language, GameLanguage.portuguese);
      await _tap(tester, find.byTooltip('Voltar'));
      expect(find.text('Jogar'), findsOneWidget);
      await _tap(tester, find.text('Tutorial'));
      await _tap(tester, find.byKey(ValueKey('lesson-${firstReflection.id}')));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('lesson-guide')),
          matching: find.text('Direcione o feixe do laser para a trava.'),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text('Iniciar lição'));
      await showPuzzleInfo(tester);
      expect(find.text('Ilumine a trava.'), findsOneWidget);
      await _tap(tester, find.byTooltip('Configurações'));
      await _chooseLanguage(tester, 'Español');
      expect(find.text('AJUSTES'), findsOneWidget);
      expect(find.text('TAMAÑO DEL TEXTO'), findsOneWidget);
      expect(find.text('Apariencia'), findsOneWidget);
      await _tap(tester, find.byTooltip('Volver'));
      expect(find.text('Ilumina el pestillo.'), findsOneWidget);
      await _tap(tester, find.byTooltip('Volver al tutorial'));
      await _tap(tester, find.byTooltip('Volver a la pantalla de inicio'));
      await _tap(tester, find.text('Jugar'));
      await _tap(
        tester,
        find.byKey(const ValueKey('endless-group-signalRouting')),
      );
      expect(find.byTooltip('Espejo de esquina · Empezar'), findsOneWidget);
      expect(find.byTooltip('Límite de cobertura · Bloqueado'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('endless-1.1')));
      expect(find.byKey(const ValueKey('lesson-guide')), findsNothing);
      await showPuzzleInfo(tester);
      await _tap(tester, find.byTooltip('Pista'));
      final note = find.text(
        'Un emisor alimentado emite luz. El captador convierte la luz que llega a su abertura marcada en una señal por cable.',
      );
      expect(note, findsNothing);
      await _tap(tester, find.text('Mostrar pista'));
      expect(note, findsOneWidget);
      await _tap(tester, find.byTooltip('Cerrar pista'));
      Finder part(String id) => find.byKey(ValueKey('signal-device-$id'));
      for (final id in ['feed', 'emitter', 'pickup', 'load']) {
        await tester.tap(part(id));
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();
      }
      final area = tester.getRect(
        find.byKey(const ValueKey('signal-playfield')),
      );
      final geometry = SignalBoardGeometry(
        cornerMirrorBridgeLesson.board,
        area.size,
      );
      final from = tester.getCenter(part('mirror'));
      final target = cornerMirrorBridgeLesson.board
          .mountsFor('mirror')
          .first
          .position;
      await tester.dragFrom(
        from,
        area.topLeft + geometry.project(target) - from,
      );
      await tester.pumpAndSettle();
      await _tap(tester, part('mirror'));
      expect(find.text('Desafío resuelto'), findsOneWidget);
      await _tap(tester, find.text('Cerrar'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        DarkPort(store: store, settings: settings, audioEnabled: false),
      );
      await tester.pumpAndSettle();
      expect(find.text('Jugar'), findsOneWidget);
      tester.platformDispatcher.localesTestValue = const [Locale('pt', 'BR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await _tap(tester, find.text('Ajustes'));
      await _chooseLanguage(tester, 'Idioma del dispositivo');
      expect(find.text('CONFIGURAÇÕES'), findsOneWidget);
      expect(settings.choice.language, GameLanguage.system);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'reset requires confirmation, retries a failed write, and clears progress',
    (tester) async {
      final settings = _MemorySettings()
        ..choice = const SheetLookChoice(style: SheetStyle.blueprint);
      final store = MemoryStore();
      await store.write(
        completeEndless(
          [EndlessLevel.cornerMirrorBridge],
          progress: TutorialProgress(completed: {firstReflection.id})
              .saveBlueprint(
                SplitterBlueprint(SplitterPort.straight, SplitterPort.right45),
              ),
        ),
      );
      final before = store.data;
      await tester.pumpWidget(
        DarkPort(store: store, settings: settings, audioEnabled: false),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Play'));
      await _tap(
        tester,
        find.byKey(const ValueKey('endless-group-signalRouting')),
      );
      await _tap(tester, find.byKey(const ValueKey('endless-1.1')));
      await showPuzzleInfo(tester);
      await _tap(tester, find.byTooltip('Settings'));
      await _tap(tester, find.text('Progress'));
      final reset = find.widgetWithText(OutlinedButton, 'Reset progress');
      await _tap(tester, reset);
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialog.backgroundColor, SheetStyle.blueprint.paper);
      expect(
        (dialog.shape! as RoundedRectangleBorder).side,
        BorderSide(color: SheetStyle.blueprint.ink, width: 1.6),
      );
      expect(dialog.titleTextStyle?.fontFamily, 'DINish Condensed');
      expect(dialog.contentTextStyle?.fontFamily, 'DINish Condensed');
      await _tap(tester, find.text('Cancel'));
      expect(store.data, same(before));

      final confirm = find.widgetWithText(TextButton, 'Reset progress');
      store.failNextWrite = true;
      await _tap(tester, reset);
      await _tap(tester, confirm);
      expect(
        find.text('Progress could not be reset. Try again.'),
        findsOneWidget,
      );
      expect(store.data, same(before));

      await _tap(tester, reset);
      await _tap(tester, confirm);
      expect(find.text('Progress reset.'), findsOneWidget);
      expect(store.data, TutorialProgress.empty.toJson());
      expect(settings.choice.style, SheetStyle.blueprint);
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('DARK PORT'), findsOneWidget);
      await _tap(tester, find.text('Play'));
      await _tap(
        tester,
        find.byKey(const ValueKey('endless-group-signalRouting')),
      );
      expect(find.byTooltip('Corner Mirror · Start'), findsOneWidget);
      expect(find.byTooltip('Blind Corner · Locked'), findsOneWidget);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapAppearanceOption(
  WidgetTester tester,
  String label, {
  bool towardParts = true,
}) async {
  await tester.scrollUntilVisible(
    find.text(label.toUpperCase()),
    towardParts ? 80 : -80,
    scrollable: find.descendant(
      of: find.byKey(const PageStorageKey('Appearance')),
      matching: find.byType(Scrollable),
    ),
  );
  await _tap(tester, find.bySemanticsLabel(label));
}

Future<void> _chooseLanguage(WidgetTester tester, String label) async {
  await _tap(tester, find.byKey(const ValueKey('game-language')));
  await _tap(tester, find.text(label).last);
}

class _MemorySettings extends SettingsStore {
  SheetLookChoice choice = const SheetLookChoice();

  @override
  Future<SheetLookChoice> load() async => choice;

  @override
  Future<void> write(SheetLookChoice value) async => choice = value;
}
