import 'dart:io';

import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/assembly_workbench_test.dart' show playAssemblyWorkbench;
import '../test/workbench_test.dart' show playWorkbench;

import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  workbenchTest('native Workbench tutorial and blueprint reuse', playWorkbench);
  workbenchTest(
    'native mixed Workbench assembly and fiber',
    playAssemblyWorkbench,
  );
}

void workbenchTest(
  String description,
  Future<void> Function(WidgetTester, GameStore) play,
) {
  testWidgets(description, (tester) async {
    await useLandscape(tester);
    final support = await getApplicationSupportDirectory();
    final directory = await support.createTemp('workbench-walkthrough-');
    try {
      final save = File('${directory.path}/journey.json');
      await play(tester, GameStore(locate: () async => save));
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
