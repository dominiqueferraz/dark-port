import 'dart:convert';
import 'dart:io';

import 'package:dark_port/drafting_controls.dart';
import 'package:dark_port/how_to_play.dart';
import 'package:dark_port/junction_maze.dart';
import 'package:dark_port/junction_maze_room.dart';
import 'package:dark_port/puzzle_lesson.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('each campaign guide has distinct, translated rules and tips', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(ScaffoldMessenger));
    final catalogs = {
      for (final language in ['pt', 'es'])
        language: jsonDecode(
          File('assets/l10n/$language.json').readAsStringSync(),
        ) as Map<String, dynamic>,
    };
    final seen = <PuzzleLesson>{};
    for (final sheet in allMazeSheets) {
      final lessons = PuzzleLesson.forSheet(sheet);
      final pages = PuzzleLesson.introPages(lessons.difference(seen).toList());
      seen.addAll(lessons);
      final guide = MazePartRules(sheet).build(context) as Column;
      final entries = guide.children.whereType<HelpEntry>();
      final titles = [
        ...guide.children.whereType<LessonEntry>().map((e) => e.lesson.title),
        ...entries.map((e) => e.title),
      ];
      final rules = [
        ...guide.children.whereType<LessonEntry>().map((e) => e.lesson.rule),
        ...entries.map((e) => e.description!),
      ];
      if (sheet.clipMountRule != null) {
        expect(rules, contains(sheet.clipMountRule), reason: sheet.number);
      }
      if (lessons.containsAll([PuzzleLesson.clock, PuzzleLesson.copy])) {
        expect(rules, contains(copyClockRule), reason: sheet.number);
      }
      if (lessons.any((lesson) => lesson.logicGate)) {
        expect(rules, contains(gateInputRule), reason: sheet.number);
      }
      for (final group in [titles, rules]) {
        expect(group.toSet(), hasLength(group.length), reason: sheet.number);
        for (final catalog in catalogs.entries) {
          expect(
            group.map((k) => catalog.value[k]).toSet(),
            hasLength(group.length),
            reason: '${sheet.number} ${catalog.key} $group',
          );
        }
      }
      for (final key in {
        sheet.title,
        sheet.objective,
        sheet.routeGoal.title,
        sheet.routeGoal.description,
        if (sheet.bonusGoal case final bonus?) ...[
          bonus.title,
          bonus.description,
        ] else if (!sheet.coverageStar)
          sheet.tokenGoal,
        if (sheet.finalStateGoal case final goal?) ...[
          goal.title,
          goal.description,
        ],
        if (lessons.contains(PuzzleLesson.clock))
          sheet.clockTargets.length > 1 ? clockTargetRule : clockTurnRule,
        ...titles,
        ...rules,
        ...pages.map(PuzzleLesson.introRule),
        for (final page in pages) page.first.title,
      }) {
        for (final catalog in catalogs.entries) {
          expect(
            catalog.value[key],
            isNotEmpty,
            reason: '${sheet.number} ${catalog.key} $key',
          );
        }
      }
    }
  });

  testWidgets('standalone tips explain only the available settings', (
    tester,
  ) async {
    for (final sheet in [MazeSheet.atSlot(3), MazeSheet.atSlot(6)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LessonEntry(
              PuzzleLesson.clock,
              standalone: true,
              maze: sheet,
            ),
          ),
        ),
      );
      final multiple = sheet.clockTargets.length > 1;
      expect(
        find.text(clockTurnRule),
        multiple ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(clockTargetRule),
        multiple ? findsOneWidget : findsNothing,
      );
    }
    for (final lesson in [
      PuzzleLesson.and,
      PuzzleLesson.or,
      PuzzleLesson.xor,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: LessonEntry(lesson, standalone: true)),
        ),
      );
      expect(find.text(lesson.rule), findsOneWidget);
      expect(find.text(gateInputRule), findsOneWidget);
    }
  });

  testWidgets('each discovered lesson appears in just one help tab', (
    tester,
  ) async {
    final lessons = allMazeSheets.expand(PuzzleLesson.forSheet).toSet();
    await tester.pumpWidget(MaterialApp(home: HowToPlay(lessons: lessons)));
    final tabs = tester.widget<TabBarView>(find.byType(TabBarView));
    final entries = tabs.children.cast<ListView>().expand(
      (list) => (list.childrenDelegate as SliverChildListDelegate).children
          .whereType<LessonEntry>(),
    );
    expect(
      entries.map((e) => e.lesson),
      unorderedEquals(
        lessons.where((lesson) => lesson != PuzzleLesson.introduction),
      ),
    );
  });
}
