import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

AudioSessionConfiguration gameAudioSession(TargetPlatform platform) =>
    switch (platform) {
      TargetPlatform.android => const AudioSessionConfiguration(
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.game,
        ),
      ),
      TargetPlatform.iOS => const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.ambient,
      ),
      _ => const AudioSessionConfiguration(),
    };
