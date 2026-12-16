import 'package:dark_port/main.dart';
import 'package:dark_port/maze_store.dart';
import 'package:dark_port/title_cover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launch uses the device save directory', (tester) async {
    // Surface native storage errors directly instead of stopping at Retry.
    await MazeStore().loadProgress();
    await tester.pumpWidget(const DarkPort());
    await tester.pumpAndSettle();
    expect(find.byType(TitleCover), findsOneWidget);
  });
}
