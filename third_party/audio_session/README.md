# audio_session 0.2.4

These sources come from the [published audio_session package](https://pub.dev/packages/audio_session/versions/0.2.4) and retain its MIT license.

The iOS interruption handler reads the supported suspension reason on
iOS 14.5–15, retains the older key on earlier versions, and omits the
status on iOS 16 and later, where the suspension notification no longer
occurs. The Dart API and other platform implementations come from the
published package. Remove the override when an upstream release includes
the fix.
