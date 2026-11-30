import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

enum GameLanguage {
  system('system', null, ''),
  english('en', Locale('en'), 'English'),
  portuguese('pt-BR', Locale('pt', 'BR'), 'Português (Brasil)'),
  spanish('es', Locale('es'), 'Español');

  const GameLanguage(this.id, this.locale, this.label);

  final String id;
  final Locale? locale;
  final String label;

  static const supportedLocales = [
    Locale('en'),
    Locale('pt', 'BR'),
    Locale('es'),
  ];

  static GameLanguage byId(Object? id) =>
      values.firstWhere((language) => language.id == id, orElse: () => system);
}

class GameStrings {
  const GameStrings._(this._messages);

  final Map<String, String> _messages;

  static const delegate = _GameStringsDelegate();
  static const _english = GameStrings._({});
  static final _placeholder = RegExp(r'\{(\w+)\}');

  static GameStrings of(BuildContext context) =>
      Localizations.of<GameStrings>(context, GameStrings) ?? _english;

  String translate(String message, [Map<String, Object> values = const {}]) {
    final template = _messages[message] ?? message;
    if (values.isEmpty) return template;
    return template.replaceAllMapped(
      _placeholder,
      (match) => values[match[1]]?.toString() ?? match[0]!,
    );
  }
}

extension GameStringsContext on BuildContext {
  String t(String message, [Map<String, Object> values = const {}]) =>
      GameStrings.of(this).translate(message, values);
}

class _GameStringsDelegate extends LocalizationsDelegate<GameStrings> {
  const _GameStringsDelegate();

  static final _loaded = {'en': GameStrings._english};

  @override
  bool isSupported(Locale locale) => GameLanguage.supportedLocales.any(
    (supported) => supported.languageCode == locale.languageCode,
  );

  @override
  Future<GameStrings> load(Locale locale) {
    final language = locale.languageCode;
    if (_loaded[language] case final strings?) {
      return SynchronousFuture(strings);
    }
    return rootBundle.loadString('assets/l10n/$language.json').then((source) {
      final messages = jsonDecode(source) as Map<String, dynamic>;
      return _loaded[language] = GameStrings._(messages.cast<String, String>());
    });
  }

  @override
  bool shouldReload(_GameStringsDelegate old) => false;
}
