import 'dart:io';

import 'package:dark_port/main.dart';
import 'package:dark_port/machine_store.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Play opens the prototype sheets and a saved Bend survives relaunch',
    (tester) async {
      await useLandscape(tester);
      final dir = await Directory.systemTemp.createTemp('machine-walkthrough');
      addTearDown(() => dir.delete(recursive: true));
      final store = MachineStore(
        locate: () async => File('${dir.path}/machine.json'),
      );
      final settings = SettingsStore(
        locate: () async => File('${dir.path}/settings.json'),
      );
      Future<void> launch() async {
        await tester.pumpWidget(
          DarkPort(store: store, settings: settings, audioEnabled: false),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('open-bend')));
        await tester.pump();
      }

      Future<void> awaitResult() async {
        final result = find.text('All sinks filled'),
            deadline = DateTime.now().add(const Duration(seconds: 10));
        while (result.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(result, findsOneWidget);
      }

      await launch();
      // Send the bit south before it reaches the sink's column.
      await tester.tap(find.byKey(const ValueKey('cell-2-1')));
      final deadline = DateTime.now().add(const Duration(seconds: 12));
      while (find.text('Run incomplete').evaluate().isEmpty &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(find.text('Sink A'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Adjust machine'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cell-5-1')));
      await awaitResult();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Behind'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await launch();
      await awaitResult();
    },
  );
}
