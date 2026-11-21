import 'package:dark_port/localization.dart';
import 'package:dark_port/main.dart';
import 'package:dark_port/sheet_style.dart';
import 'package:dark_port/tutorial_progress.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpSilentGame(
  WidgetTester tester,
  GameStore store, {
  SheetStyle style = SheetStyle.fallback,
}) => tester.pumpWidget(
  DarkPort(
    store: store,
    settings: _EnglishSettings(style),
    audioEnabled: false,
  ),
);

class _EnglishSettings extends SettingsStore {
  _EnglishSettings(SheetStyle style)
    : _choice = SheetLookChoice(style: style, language: GameLanguage.english);

  SheetLookChoice _choice;

  @override
  Future<SheetLookChoice> load() async => _choice;

  @override
  Future<void> write(SheetLookChoice choice) async => _choice = choice;
}
