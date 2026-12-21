@Tags(['archive'])
library;

import 'package:audio_session/audio_session.dart';
import 'package:dark_port/platform/game_audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android requests game audio without an Apple category', () {
    final session = gameAudioSession(TargetPlatform.android);
    expect(session.androidAudioAttributes?.usage, AndroidAudioUsage.game);
    expect(
      session.androidAudioAttributes?.contentType,
      AndroidAudioContentType.music,
    );
    expect(session.avAudioSessionCategory, isNull);
  });

  test('iOS uses ambient audio without Android attributes', () {
    final session = gameAudioSession(TargetPlatform.iOS);
    expect(session.avAudioSessionCategory, AVAudioSessionCategory.ambient);
    expect(session.androidAudioAttributes, isNull);
  });
}
