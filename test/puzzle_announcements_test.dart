import 'package:dark_port/achievements.dart';
import 'package:dark_port/endless_levels.dart';
import 'package:dark_port/localization.dart';
import 'package:dark_port/puzzle_announcements.dart';
import 'package:dark_port/puzzle_result.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/solution_stars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/puzzle_announcement.dart';

void main() {
  const failure =
      'The alarm blocker’s signal no longer meets its target. Undo or reset the room.';
  const stars = <SolutionStar>[
    (
      kind: SolutionStarKind.completion,
      condition: 'Solve the puzzle.',
      earned: true,
    ),
    (kind: SolutionStarKind.par, condition: 'Solve within par.', earned: false),
  ];

  for (final (viewport, outcomes) in [
    (const Size(568, 320), PuzzleResult.values),
    (const Size(320, 440), [...PuzzleResult.values, null]),
  ]) {
    testWidgets('result panel fits ${viewport.width}×${viewport.height}', (
      tester,
    ) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        final font = FontLoader('DINish Condensed')
          ..addFont(
            rootBundle.load('assets/drafting/DINishCondensed-Regular.ttf'),
          );
        await font.load();
      });

      for (final sheet in SheetStyle.all) {
        for (final locale in GameLanguage.supportedLocales) {
          for (final result in outcomes) {
            final failed = result == PuzzleResult.failed;
            await tester.pumpWidget(
              SheetLook(
                choice: SheetLookChoice(style: sheet),
                child: MaterialApp(
                  locale: locale,
                  supportedLocales: GameLanguage.supportedLocales,
                  localizationsDelegates: const [
                    GameStrings.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(1.5),
                      disableAnimations: true,
                    ),
                    child: child!,
                  ),
                  home: Builder(
                    builder: (context) => Scaffold(
                      body: TextButton(
                        onPressed: () => showPuzzleAnnouncement(
                          context,
                          scenario: 'First Reflection',
                          result: result,
                          failureMessage: failed ? failure : null,
                          stars: failed ? const [] : stars,
                          starConditions: failed
                              ? const []
                              : ['Solve the puzzle.'],
                          achievements: failed ? const [] : Achievement.values,
                        ),
                        child: const Text('Open result'),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Open result'));
            await tester.pumpAndSettle();
            final dialogContext = tester.element(puzzleAnnouncement);
            Finder inDialog(Finder finder) =>
                find.descendant(of: puzzleAnnouncement, matching: finder);
            final dismiss = inDialog(
              find.byTooltip(dialogContext.t('Dismiss')),
            );
            final title = inDialog(
              find.text(
                dialogContext.t(result?.announcement ?? 'Awards earned'),
              ),
            );
            expect(dismiss.hitTestable(), findsOneWidget);
            final details = failed
                ? inDialog(find.text(dialogContext.t(failure)))
                : inDialog(find.byType(SolutionStars));
            expect(details, findsOneWidget);
            await tester.ensureVisible(title);
            await tester.pumpAndSettle();
            expect(title.hitTestable(), findsOneWidget);
            await tester.ensureVisible(details);
            await tester.pumpAndSettle();
            final scrollView = tester.getRect(
              inDialog(find.byType(SingleChildScrollView)),
            );
            final closeBounds = tester.getRect(dismiss);
            expect(closeBounds.size, const Size.square(44));
            expect(closeBounds.top - scrollView.top, 8);
            expect(scrollView.right - closeBounds.right, 8);
            final visibleDetails = tester.getRect(details);
            expect(
              visibleDetails.top,
              greaterThanOrEqualTo(scrollView.top - .1),
            );
            expect(
              visibleDetails.bottom,
              lessThanOrEqualTo(scrollView.bottom + .1),
            );
            expect(dismiss.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.tap(dismiss);
            await tester.pumpAndSettle();
            expect(puzzleAnnouncement, findsNothing);
          }
        }
      }
    });
  }
}
