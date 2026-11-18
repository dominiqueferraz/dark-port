import 'dart:io';

import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import '../test/revised_routing_test.dart' show playCurrentOpening;

import 'support/landscape.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets('native walkthrough solves Endless 1.1–1.2', (tester) async {
    await useLandscape(tester);
    final support = await getApplicationSupportDirectory();
    final temp = await support.createTemp('endless-walkthrough-');
    try {
      final save = File('${temp.path}/progress.json');
      await playCurrentOpening(tester, GameStore(locate: () async => save));
    } finally {
      await temp.delete(recursive: true);
    }
  });
}
