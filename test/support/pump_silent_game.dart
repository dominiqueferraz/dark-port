import 'package:dark_port/localization.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpSilentGame(WidgetTester tester, GameStore store) =>
    tester.pumpWidget(
      DarkPort(store: store, settings: _EnglishSettings(), audioEnabled: false),
    );

class _EnglishSettings extends SettingsStore {
  var _choice = const SheetLookChoice(language: GameLanguage.english);

  @override
  Future<SheetLookChoice> load() async => _choice;

  @override
  Future<void> write(SheetLookChoice choice) async => _choice = choice;
}
