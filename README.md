# Dark Port

Dark Port is an offline fiber-routing puzzle game. Choose **Play** to open **Puzzle Set**, the first group. All three puzzles are available from the start.

| Sheet | Puzzle | Objective |
| --- | --- | --- |
| 1.1 | First light | Connect two gaps to light R1. |
| 1.2 | Underpass | Trace two crossings and guide the pulse to the receiver. |
| 1.8 | Switchback | Register a 0 at the dock, pick up the token on a 1, and deliver it to the archive. |

Back returns to the set. Home returns to the title. The set records completed sheets on this device. The Watercolour and Fiber Console themes share the same board geometry and tray. [Game rules](prd.md).

## Play on iPhone

Run `flutter pub get` and `flutter devices` from this directory. With an iPhone connected and Developer Mode enabled, sign in to the developer team in Xcode Settings → Accounts and run `flutter run --flavor DarkPort -d <device-id>`. The iOS bundle ID and Android application ID are both `group.kleinfour.games.darkport`.

Use the same command for a booted iOS simulator. For Android, run `flutter run -d <device-id>`.

## Archive for iPhone and iPad

Open `ios/DarkPort.xcworkspace` in Xcode. Device builds use automatic development signing with the team in `ios/Flutter/Signing.xcconfig`. To select a different team locally, set `DEVELOPMENT_TEAM` in the ignored `ios/Flutter/Signing.local.xcconfig`.

Run `bin/archive` from the checkout. It builds and verifies a development-signed release archive in `build/ios/archives/`. Use `--open` to open it in Organizer for App Store Connect distribution. The shared history in the main checkout's `build/ios/archive-history.jsonl` records archive attempts and observed test compilations across worktrees.

The next build number is the highest saved or successfully archived number, plus one for each `bin/test` run with newly observed compilation, plus one for the archive itself. An archive with an automatic build number or `--save-version` marks those test builds as counted after verification. Successful automatic increments update `pubspec.yaml`. Use `--major`, `--minor`, or `--patch` to increment the release version. Explicit `--version` and `--build-number` overrides persist only with `--save-version`.

## Verify

Run `flutter analyze` and `flutter test`. To replay the seven reference builds through the player controls in both themes, run `flutter test --flavor DarkPort -d <device-id> integration_test/junction_maze_test.dart` on an iPhone simulator.
