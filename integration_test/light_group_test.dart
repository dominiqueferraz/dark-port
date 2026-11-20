import 'dart:io';

import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/light_walkthrough.dart';
import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets('native walkthrough solves and replays Light 1.1', (
    tester,
  ) async {
    await useLandscape(tester);
    final support = await getApplicationSupportDirectory();
    final temp = await support.createTemp('light-walkthrough-');
    try {
      final save = File('${temp.path}/journey-v14.json');
      await playFirstReflection(tester, GameStore(locate: () async => save));
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
