import 'package:dark_port/how_to_play.dart';
import 'package:dark_port/junction_maze.dart' show mazeGroups;
import 'package:dark_port/puzzle_lesson.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/sheet_picker.dart';
import 'package:dark_port/title_cover.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetManifest, FontLoader, appBuildName, appBuildNumber, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Endless Mode reflows between two centered rows and one strip', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final style in SheetStyle.playerPalettes) {
      for (final (size, insets, wide) in const [
        (Size(1210, 834), EdgeInsets.fromLTRB(0, 24, 0, 20), true),
        (Size(1366, 1024), EdgeInsets.zero, true),
        (Size(800, 600), EdgeInsets.zero, true),
        (Size(678, 466), EdgeInsets.fromLTRB(62, 0, 62, 21), false),
        (Size(951, 669), EdgeInsets.fromLTRB(55, 0, 55, 21), true),
        (Size(950, 430), EdgeInsets.fromLTRB(58, 0, 22, 18), false),
        (Size(1366, 400), EdgeInsets.zero, false),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(padding: insets),
              child: child!,
            ),
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: SheetPicker(
                key: ValueKey(style),
                stars: const {},
                inGroup: false,
                onBack: () {},
                onOpen: (_) {},
                onGroup: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final cards = [
          for (final group in mazeGroups)
            find.byKey(ValueKey('group-${group.number}')),
        ];
        final bounds = cards.map(tester.getRect).toList();
        final area = tester.getRect(find.byKey(const ValueKey('register')));
        final horizontal = find.byWidgetPredicate(
          (w) => w is SingleChildScrollView &&
              w.scrollDirection == Axis.horizontal,
        );
        final rows = wide ? [bounds.take(4), bounds.skip(4)] : [bounds];
        for (final row in rows) {
          final rect = row.reduce((a, b) => a.expandToInclude(b));
          expect(row.map((r) => r.top).toSet(), hasLength(1));
          for (var i = 1; i < row.length; i++) {
            expect(
              row.elementAt(i).left,
              greaterThanOrEqualTo(row.elementAt(i - 1).right),
            );
          }
          if (rect.width <= area.width) {
            expect(rect.center.dx, closeTo(area.center.dx, 1));
          }
        }
        if (wide) {
          expect(horizontal, findsNothing);
          expect(bounds[4].top, greaterThan(bounds[3].bottom));
          for (final card in cards) {
            expect(card.hitTestable(), findsOneWidget);
            final rect = tester.getRect(card);
            expect(area.intersect(rect), rect, reason: '$style at $size');
          }
        } else {
          expect(horizontal, findsOneWidget);
          expect(cards.first.hitTestable(), findsOneWidget);
          await tester.ensureVisible(cards.last);
          await tester.pumpAndSettle();
          expect(cards.last.hitTestable(), findsOneWidget);
          await tester.ensureVisible(cards.first);
          await tester.pumpAndSettle();
        }
        final content = bounds.reduce((a, b) => a.expandToInclude(b));
        expect(content.center.dy, closeTo(area.center.dy, 1));
      }
    }
  }, tags: 'archive');

  testWidgets('the second row keeps its lock hint and opens unlocked groups', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(951, 669));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? selected;
    final group = mazeGroups.last;
    final prior = mazeGroups[mazeGroups.length - 2].finale;
    final last = find.byKey(ValueKey('group-${group.number}'));
    for (final unlocked in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: SheetPicker(
            stars: {if (unlocked) prior.progressId: 1},
            inGroup: false,
            onBack: () {},
            onOpen: (_) {},
            onGroup: (number) => selected = number,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(last);
      expect(selected, unlocked ? group.number : null);
      if (!unlocked) {
        await tester.longPress(last);
        await tester.pumpAndSettle();
        expect(
          find.text('Complete ${prior.number} ${prior.title} to unlock'),
          findsOneWidget,
        );
      }
    }
  }, tags: 'archive');

  testWidgets('large translated group captions stay below the artwork', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(951, 669));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final locale in const [Locale('pt', 'BR'), Locale('es')]) {
      final strings = await tester.runAsync(() => GameStrings.delegate.load(locale));
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(locale),
          locale: locale,
          supportedLocales: GameLanguage.supportedLocales,
          localizationsDelegates: const [
            GameStrings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.fromLTRB(55, 0, 55, 21),
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: SheetPicker(
            stars: {
              for (final group in mazeGroups)
                for (final level in group.sheets) level.progressId: 1,
            },
            inGroup: false,
            onBack: () {},
            onOpen: (_) {},
            onGroup: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final group in mazeGroups) {
        final card = find.byKey(ValueKey('group-${group.number}'));
        final title = find.text(strings!.translate(group.title).toUpperCase());
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        expect(title.hitTestable(), findsOneWidget);
        final art = find.descendant(of: card, matching: find.byType(Image));
        expect(tester.getBottomLeft(art).dy, lessThan(tester.getTopLeft(title).dy));
      }
    }
  }, tags: 'archive');

  testWidgets('group cards and headers use distinct artwork for each theme', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final illustrations = <String>{};

    String artworkAt(Finder finder) =>
        (tester.widget<Image>(finder).image as AssetImage).assetName;

    Future<void> showPicker(SheetStyle style, {int? groupNumber}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SheetLook(
            choice: SheetLookChoice(style: style),
            child: SheetPicker(
              key: ValueKey(groupNumber),
              stars: const {},
              inGroup: groupNumber != null,
              groupNumber: groupNumber ?? 1,
              onBack: () {},
              onOpen: (_) {},
              onGroup: (_) {},
            ),
          ),
        ),
      );
    }

    for (final style in SheetStyle.playerThemes) {
      await showPicker(style);
      final cardArt = <int, String>{};
      for (final group in mazeGroups) {
        final card = find.byKey(ValueKey('group-${group.number}'));
        final artwork = find.descendant(of: card, matching: find.byType(Image));
        final path = artworkAt(artwork);
        if (group.number != 1) {
          final lockBand = find.descendant(
            of: card,
            matching: find.widgetWithText(Container, 'LOCKED'),
          );
          expect(
            tester.getRect(lockBand).top - tester.getRect(artwork).bottom,
            greaterThanOrEqualTo(8),
            reason: '${style.name}, ${group.title}',
          );
        }
        expect(path, 'assets/groups/${style.id}/${group.illustrationId}.webp');
        expect(illustrations.add(path), isTrue);
        cardArt[group.number] = path;
      }
      for (final group in mazeGroups) {
        await showPicker(style, groupNumber: group.number);
        expect(artworkAt(find.byType(Image)), cardArt[group.number]);
      }
    }
    expect(manifest.listAssets(), containsAll(illustrations));
  }, tags: 'archive');

  testWidgets('the cover shows the selected station illustration', (
    tester,
  ) async {
    for (final style in SheetStyle.playerThemes) {
      await tester.pumpWidget(
        MaterialApp(
          home: SheetLook(
            choice: SheetLookChoice(style: style),
            child: TitleCover(onPlay: () {}, onHelp: () {}, onSettings: () {}),
          ),
        ),
      );
      final cover = tester.widget<Image>(find.byType(Image));
      expect(
        (cover.image as AssetImage).assetName,
        'assets/stations/${style.id}.webp',
      );
    }
  }, tags: 'archive');

  testWidgets('home labels are centered between evenly spaced rules', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [const Size(667, 320), const Size(932, 430)]) {
      await tester.binding.setSurfaceSize(size);
      for (final style in SheetStyle.playerThemes) {
        await tester.pumpWidget(
          MaterialApp(
            home: SheetLook(
              choice: SheetLookChoice(style: style),
              child: TitleCover(onPlay: () {}, onHelp: () {}, onSettings: () {}),
            ),
          ),
        );
        final play = tester.getRect(find.widgetWithText(OutlinedButton, 'Play'));
        var top = play.top;
        for (final label in ['Play', 'How to play', 'Settings', 'About']) {
          final text = find.text(label);
          expect(tester.getCenter(text).dy, closeTo(top + play.height / 2, .01),
              reason: '$label on ${style.name} at $size');
          top += play.height;
          if (label != 'About') {
            final row = tester.getRect(find.widgetWithText(OutlinedButton, label));
            expect(row.bottom, closeTo(top, .01));
          }
        }
      }
    }
  }, tags: 'archive');

  testWidgets(
    'large translated help keeps topics reachable and each page scrollable',
    (tester) async {
      // Use the game’s glyph widths when scrolling through enlarged translations.
      await tester.runAsync(() async {
        final font = FontLoader('DINish Condensed');
        for (final weight in ['Regular', 'Medium', 'SemiBold']) {
          font.addFont(rootBundle.load('assets/drafting/DINishCondensed-$weight.ttf'));
        }
        await font.load();
      });
      await tester.binding.setSurfaceSize(const Size(667, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final (locale, endings, controls, parts, terminals) in [
        (
          const Locale('pt', 'BR'),
          'Fim da execução',
          'Controles',
          'Peças',
          'Terminais',
        ),
        (
          const Locale('es'),
          'Fin del recorrido',
          'Controles',
          'Piezas',
          'Terminales',
        ),
      ]) {
        await tester.runAsync(() => GameStrings.delegate.load(locale));
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(locale),
            locale: locale,
            supportedLocales: GameLanguage.supportedLocales,
            localizationsDelegates: const [
              GameStrings.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: HowToPlay(lessons: PuzzleLesson.values.toSet()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final board = find.byKey(const PageStorageKey('Board'));
        await tester.scrollUntilVisible(
          find.text(endings).hitTestable(),
          100,
          scrollable: find.descendant(
            of: board,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text(endings).hitTestable(), findsOneWidget);
        for (final tab in [controls, parts, terminals]) {
          final target = find.widgetWithText(Tab, tab);
          await tester.ensureVisible(target);
          await _tap(tester, target);
        }
        final title = find.text('T1 · Ficha');
        final lastPage = find.byKey(const PageStorageKey('Terminals'));
        await tester.scrollUntilVisible(
          title.hitTestable(),
          100,
          scrollable: find.descendant(
            of: lastPage,
            matching: find.byType(Scrollable),
          ),
        );
        expect(title.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
    tags: 'archive',
  );

  testWidgets('About shows the running version and opens licenses', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: TitleCover(onPlay: () {}, onHelp: () {}, onSettings: () {}),
      ),
    );
    final about = find.text('About');
    final target = find.ancestor(of: about, matching: find.byType(InkWell));
    final settings = find.widgetWithText(OutlinedButton, 'Settings');

    const landscape = Size(667, 375);
    for (final size in [const Size(375, 667), landscape]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      final bounds = tester.getRect(target);
      expect(find.byType(OutlinedButton), findsNWidgets(3));
      expect(bounds.shortestSide, greaterThanOrEqualTo(48));
      expect(bounds.top, tester.getRect(settings).bottom);
      expect(bounds.right, tester.getRect(settings).right);
      await tester.tapAt(bounds.bottomRight - const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close'), findsOneWidget, reason: '$size');
      if (size != landscape) await _tap(tester, find.byTooltip('Close'));
    }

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
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
