import 'package:dark_port/title_cover.dart';
import 'package:dark_port/watercolour_art.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(WatercolourArt.load);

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
      expect(find.byType(OutlinedButton), findsNWidgets(4));
      expect(bounds.shortestSide, greaterThanOrEqualTo(48));
      expect(bounds.top, greaterThan(tester.getRect(settings).bottom));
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
