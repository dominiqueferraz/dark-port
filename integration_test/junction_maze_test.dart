import 'dart:io';
import 'dart:ui' as ui;

import 'package:dark_port/junction_maze.dart'
    show BuildTool, MazeSheet, puzzleSet;
import 'package:dark_port/main.dart';
import 'package:dark_port/maze_grid.dart' show Cell;
import 'package:dark_port/maze_board_layout.dart';
import 'package:dark_port/parts_tray.dart';
import 'package:dark_port/puzzle_brief.dart';
import 'package:dark_port/puzzle_console.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/switchback_solutions.dart';
import '../test/support/group_builds.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('play the Puzzle Set through the landscape console', (
    tester,
  ) async {
    await useLandscape(tester);
    // The test binding launches DarkPort directly, bypassing main's font notice.
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(const [
        'DINish Condensed',
      ], await rootBundle.loadString('assets/drafting/OFL.txt'));
    });
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: const DarkPort(audioEnabled: false),
      ),
    );
    await tester.pumpAndSettle();
    Future<Finder> revealSheet(String title) async {
      final row = find.widgetWithText(ListTile, title);
      final slot =
          puzzleSet.sheets.indexWhere((sheet) => sheet.title == title) + 1;
      for (var step = 0; step < puzzleSet.sheets.length; step++) {
        if (row.evaluate().isNotEmpty) {
          await Scrollable.ensureVisible(tester.element(row), alignment: .5);
          await tester.pumpAndSettle();
          expect(row.hitTestable(), findsOneWidget, reason: title);
          return row;
        }
        final visible = tester
            .widgetList<ListTile>(find.byType(ListTile).hitTestable())
            .first;
        final first = int.parse(
          (visible.leading! as Text).data!.split('.').last,
        );
        await tester.drag(
          find.byType(ListView),
          Offset(0, first > slot ? 180 : -180),
        );
        await tester.pumpAndSettle();
      }
      throw StateError('Could not reach $title in Puzzle Set.');
    }

    Size? referenceCellSize;
    final traySizes = <BuildTool, Size>{};
    for (final theme in ['Watercolour', 'Fiber Console']) {
      Future<void> capture(String name) async {
        if (!const bool.fromEnvironment('CAPTURE_JUNCTION_MAZE')) return;
        final prefix = theme == 'Watercolour' ? 'switchback' : 'fiber-console';
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File(
            '${Directory.systemTemp.path}/$prefix-$name.png',
          ).writeAsBytes(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(theme));
      await tester.pumpAndSettle();
      final style = theme == 'Watercolour'
          ? SheetStyle.paperSheet
          : SheetStyle.fiberConsole;
      Future<void> tap(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold).last);
        expect(context.sheet, style);
        expect(Theme.of(context).colorScheme.primary, style.controlInk);
      }

      await capture('settings');
      await tap(find.text('General'));
      await capture('general');
      await tap(find.text('Audio'));
      await capture('audio');
      await tap(find.text('Progress'));
      await capture('progress');
      await tap(find.text('Reset progress'));
      await capture('reset');
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Back'));
      await capture('home');
      await tap(find.text('About'));
      await capture('about');
      await tap(find.text('Open-source licenses'));
      final package = find.widgetWithText(ListTile, 'DINish Condensed');
      expect(package, findsOneWidget);
      await capture('licenses');
      await tap(package);
      await capture('notice');
      await tap(find.byTooltip('Back'));
      await tap(find.byTooltip('Back'));
      await tap(find.byTooltip('Close'));
      await tap(find.text('How to play'));
      await capture('how-to-play');
      for (final (tab, entry) in [
        ('Controls', 'Fit and turn'),
        ('Parts', 'Straight'),
        ('Terminals', 'R1 · Receiver'),
      ]) {
        await tap(find.text(tab));
        expect(find.text(entry).hitTestable(), findsOneWidget);
        await capture('help-${tab.toLowerCase()}');
      }
      await tap(find.byTooltip('Close'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.text('Puzzle Set'), findsOneWidget);
      expect(find.text('Group 1'), findsOneWidget);
      expect(find.text('1.3'), findsOneWidget);
      await capture('puzzle-set');
      await tester.tap(find.text('First light'));
      await tester.pumpAndSettle();
      Future<void> fit(String tool, int x, int y, int count) async {
        final choice = find.byKey(ValueKey('tool-$tool'));
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        for (var i = 0; i < count; i++) {
          await tester.tap(find.byKey(ValueKey('fit-$x-$y')));
          await tester.pumpAndSettle();
        }
      }

      Future<void> waitFor(Finder target) async {
        final deadline = DateTime.now().add(const Duration(seconds: 35));
        while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 120));
        }
        expect(target, findsOneWidget);
      }

      Future<void> waitForBoardResult(String label) async {
        final mark = find.byKey(const ValueKey('maze-board-result'));
        await waitFor(mark);
        expect(tester.widget<Semantics>(mark).properties.label, label);
        expect(find.text(label), findsNothing);
        expect(find.byType(TrayPartFace), findsNothing);
        final info = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
        expect(tester.getRect(mark).right, lessThan(info.left));
      }

      void checkBoardCentre(MazeSheet sheet, Cell a, Cell b) {
        final console = tester.getRect(find.byType(PuzzleConsole));
        final panel = tester.getRect(find.byKey(const ValueKey('puzzle-info')));
        final viewportCentre = Offset(
          (console.left + panel.left) / 2,
          console.center.dy,
        );
        final layout = MazeBoardLayout(sheet);
        // Compare against the authored grid, independently of the painter's mapping.
        for (final cell in {
          a,
          b,
          ...sheet.sockets.map((p) => sheet.origin + p),
        }) {
          final socket = find.byKey(ValueKey('fit-${cell.x}-${cell.y}'));
          final cellSize = tester.getSize(socket);
          referenceCellSize ??= cellSize;
          expect(cellSize.width, closeTo(referenceCellSize!.width, .001));
          expect(cellSize.height, closeTo(referenceCellSize!.height, .001));
          final pitch = cellSize.width;
          final expected =
              viewportCentre +
              (Offset(cell.x.toDouble(), cell.y.toDouble()) -
                      layout.field.center) *
                  pitch;
          expect((tester.getCenter(socket) - expected).distance, lessThan(.01));
        }
      }

      void checkProgress() {
        final rail = tester.widget<DecoratedBox>(
          find.byKey(const ValueKey('puzzle-info')),
        );
        final railColor = (rail.decoration as BoxDecoration).color!;
        expect(railColor.computeLuminance(), greaterThan(.95));
        final board = tester.widget<Scaffold>(find.byType(Scaffold).last);
        expect(board.backgroundColor!.computeLuminance(), greaterThan(.7));
        for (final name in ['Normal', 'Undo', 'Redo', 'Erase']) {
          expect(
            tester
                .widget<IconButton>(
                  find.byWidgetPredicate(
                    (w) => w is IconButton && w.tooltip == name,
                  ),
                )
                .onPressed,
            isNull,
          );
        }
        expect(
          tester
              .widget<InkWell>(find.byKey(const ValueKey('solution-stars')))
              .onTap,
          isNull,
        );
        expect(
          find.descendant(
            of: find.byType(PuzzleBrief),
            matching: find.byIcon(Icons.star_border),
          ),
          findsNWidgets(3),
        );
        expect(
          find.descendant(
            of: find.byType(PuzzleNavigation),
            matching: find.byTooltip('Home'),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.star_border), findsNWidgets(3));
      }

      checkProgress();
      checkBoardCentre(
        MazeSheet.firstLight,
        const Cell(2, 3),
        const Cell(5, 3),
      );
      expect(find.text('1.1'), findsOneWidget);
      expect(find.text('Light the receiver.'), findsOneWidget);
      expect(find.text('R1'), findsOneWidget);
      expect(find.text('Receiver'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('tool-clock')), findsNothing);
      final straight = find.byKey(const ValueKey('tool-straight'));
      expect(
        find.descendant(of: straight, matching: find.text('Straight')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('tool-lift')), findsNothing);
      if (theme == 'Watercolour') {
        await tester.longPress(straight);
        await tester.pumpAndSettle();
        expect(find.text(BuildTool.straight.rule), findsOneWidget);
        await capture('tray-help');
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
      expect(find.byIcon(Icons.touch_app_outlined), findsNothing);
      expect(find.byTooltip('Maze help'), findsNothing);
      expect(find.byIcon(Icons.lock), findsNothing);
      await tap(find.byTooltip('Parts guide'));
      await capture('parts');
      await tap(find.byTooltip('Close'));
      await capture('first-light-opening');
      await tester.tap(find.byTooltip('Step'));
      await tester.pumpAndSettle();
      expect(find.text('Beat 1'), findsOneWidget);
      expect(find.byType(TrayPartFace), findsNothing);
      await tester.tap(find.byTooltip('Rewind'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: straight, matching: find.text('×2')),
        findsOneWidget,
      );
      await fit('straight', 2, 3, 1);
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('Open joint at F4.');
      await tester.tap(find.byTooltip('Rewind'));
      await tester.pumpAndSettle();
      await fit('straight', 5, 3, 1);
      expect(straight, findsNothing);
      await fit('lift', 5, 3, 1);
      expect(
        find.descendant(of: straight, matching: find.text('×1')),
        findsOneWidget,
      );
      await fit('straight', 5, 3, 1);
      expect(straight, findsNothing);
      // Changing appearance from an assembled board must preserve its build.
      final other = style.usesWatercolourPaper
          ? SheetStyle.fiberConsole
          : SheetStyle.paperSheet;
      for (final next in [other, style]) {
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Themes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(next.name));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(tester.element(find.byType(PuzzleConsole)).sheet, next);
        expect(straight, findsNothing);
      }
      await capture('first-light-assembled');
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('The receiver lit up.');
      expect(find.text('Beat 7'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsOneWidget,
      );
      await capture('first-light-crossing');
      await tester.tap(find.byTooltip('Edit launch build'));
      await tester.pumpAndSettle();
      await fit('elbow', 2, 3, 3);
      await fit('elbow', 5, 3, 4);
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('The receiver lit up.');
      expect(find.text('Beat 11'), findsOneWidget);
      await capture('first-light-detour');
      await tester.tap(find.byTooltip('Back to group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Underpass'));
      await tester.pumpAndSettle();
      expect(find.text(MazeSheet.underpass.number), findsOneWidget);
      expect(find.byTooltip('Maze help'), findsNothing);
      checkBoardCentre(MazeSheet.underpass, const Cell(2, 4), const Cell(5, 3));
      await capture('underpass-opening');
      await fit('elbow', 2, 4, 3);
      await fit('elbow', 5, 3, 3);
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('The receiver lit up.');
      expect(find.text('Beat 9'), findsOneWidget);
      await tester.tap(find.byTooltip('Edit launch build'));
      await tester.pumpAndSettle();
      await fit('elbow', 2, 4, 3);
      await fit('elbow', 5, 3, 1);
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('Open joint at G4.');
      await capture('underpass-open-joint');
      await tester.tap(find.byTooltip('Rewind'));
      await tester.pumpAndSettle();
      await fit('elbow', 6, 3, 2);
      await capture('underpass-assembled');
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('The receiver lit up.');
      expect(find.text('Beat 21'), findsOneWidget);
      await capture('underpass-return');
      await tester.tap(find.byTooltip('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      await revealSheet('Switchback');
      await tester.tap(find.text('Switchback'));
      await tester.pumpAndSettle();
      checkProgress();
      checkBoardCentre(
        MazeSheet.switchback,
        const Cell(5, 4),
        const Cell(9, 8),
      );
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fit board'));
      await tester.pumpAndSettle();
      checkBoardCentre(
        MazeSheet.switchback,
        const Cell(5, 4),
        const Cell(9, 8),
      );
      expect(find.text('Deliver the token to A.'), findsOneWidget);
      for (final label in ['B0', 'T1', 'A1']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsNothing,
      );
      for (final tool in MazeSheet.switchback.stock.keys) {
        final button = find.byKey(ValueKey('tool-${tool.name}'));
        final frame = tester.getRect(
          find.ancestor(
            of: button,
            matching: find.byType(SingleChildScrollView),
          ),
        );
        final tile = tester.getRect(button);
        expect(frame.inflate(.01).contains(tile.topLeft), isTrue);
        expect(frame.inflate(.01).contains(tile.bottomRight), isTrue);
        final size = tile.size;
        expect(size, traySizes.putIfAbsent(tool, () => size));
        expect(size.height, greaterThanOrEqualTo(PartsTray.tileHeight));
      }
      await capture('opening');
      expect(find.byTooltip('Maze help'), findsNothing);
      for (final m in placements(clockLoop)) {
        await fit(m.tool.name, m.x, m.y, m.taps);
      }
      await capture('assembled');
      await tester.tap(find.byTooltip('Play'));
      await waitFor(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
      );
      await capture('first-delivery');
      await waitForBoardResult(
        'Archived. The returning bit recovered the token after Dock B.',
      );
      expect(find.text('Beat 60'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsNWidgets(3),
      );
      await capture('archive');
      for (final (solution, beats, result) in [
        (
          dockFirst,
          42,
          'Archived. The returning bit recovered the token after Dock B.',
        ),
        (
          tokenFirst,
          40,
          'Archived. The token travelled through Dock B with the bit.',
        ),
      ]) {
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await revealSheet('Switchback');
        await tester.tap(find.text('Switchback'));
        await tester.pumpAndSettle();
        for (final m in placements(solution)) {
          await fit(m.tool.name, m.x, m.y, m.taps);
        }
        await tester.tap(find.byTooltip('Play'));
        await waitForBoardResult(result);
        expect(find.text('Beat $beats'), findsOneWidget);
      }
      await tap(find.byTooltip('Back to group'));
      await revealSheet('Return passage');
      await tap(find.text('Return passage'));
      await capture('return-passage-opening');
      for (final (tool, cell, taps) in groupBuilds[17]!.first) {
        await fit(tool.name, cell.x, cell.y, taps);
      }
      await capture('return-passage-built');
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult(
        'Archived. The token travelled through Dock B with the bit.',
      );
      expect(find.text('Beat 76'), findsOneWidget);
      await capture('return-passage-solved');
      await tap(find.byTooltip('Back to group'));
      await tap(await revealSheet('Loop exchange'));
      for (final (tool, cell, taps) in groupBuilds[18]!.first) {
        await fit(tool.name, cell.x, cell.y, taps);
      }
      for (final letter in ['A', 'B', 'C']) {
        await tap(find.byKey(ValueKey('rotor-$letter')));
      }
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('All assigned receivers lit up.');
      expect(find.text('Beat 64'), findsOneWidget);
      await tap(find.byTooltip('Back to group'));
      await tap(await revealSheet('Night shift'));
      for (final (tool, cell, taps) in groupBuilds[20]!.first) {
        await fit(tool.name, cell.x, cell.y, taps);
      }
      for (final letter in ['A', 'B', 'D']) {
        await tap(find.byKey(ValueKey('rotor-$letter')));
      }
      await capture('night-shift-built');
      await tester.tap(find.byTooltip('Play'));
      await waitForBoardResult('All assigned receivers lit up.');
      expect(find.text('Beat 164'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsNWidgets(4),
      );
      await capture('night-shift-solved');
      await tap(find.byTooltip('Edit launch build'));
      expect(
        find.byWidgetPredicate((w) => w is PuzzleDigitSocket && w.filled),
        findsNothing,
      );
      expect(find.text('Beat 0'), findsOneWidget);
      await tap(find.byTooltip('Back to group'));
      await revealSheet('First light');
      for (final sheet in puzzleSet.sheets) {
        await tap(await revealSheet(sheet.title));
        expect(find.text(sheet.number), findsOneWidget);
        await capture('sheet-${sheet.number}-opening');
        await tap(find.byTooltip('Back to group'));
      }
      await tap(find.byTooltip('Return to title'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Puzzle Set'), findsOneWidget);
    await revealSheet('First light');
    for (final sheet in puzzleSet.sheets) {
      final row = await revealSheet(sheet.title);
      if ([
        '1.1',
        '1.2',
        '1.8',
        '1.20',
        'exchange',
        'night',
      ].contains(sheet.progressId)) {
        expect(
          find.descendant(of: row, matching: find.text('DONE')),
          findsOneWidget,
        );
      }
      expect(find.text(sheet.number), findsOneWidget);
      expect(find.text(sheet.title), findsOneWidget);
    }
  });
}
