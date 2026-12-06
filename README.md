# Dark Port

Dark Port is an offline fiber-routing puzzle game. Choose **Play** to open **Puzzle Set**, the first group. All twenty-two puzzles are available from the start.

| Sheets | What the player builds |
| --- | --- |
| 1.0 · Second Pass | Fit three pieces to deliver a 1. The perimeter passage also picks up a token. |
| 1.0b · Return Crossing | Place two crossings and three directional clocks. Each clock has several mounts on its stretch. Travel to East on one track and return to West on the other. |
| 1.1–1.5 | Pair four-port junctions, trace a crossing, set a two-passage insert, invert a bit and predict a whole-plate turn. |
| 1.6–1.10 | Choose the clock site, route the dock and pickup in either order, and reuse a connection after its state changes. |
| 1.11–1.17 | Match transfer ports, prepare a second delivery and bring a token home across independently turning plates. Switchback at 1.15 has two fixed side plates around its open construction grid. |
| 1.18–1.20 | Route two, three and four numbered sources to their assigned receivers. The last two boards have three unequal plates. Night shift puts four independent inserts on the middle one. |

The [sheet-by-sheet route record](switchback-maze-plan.md#group-1--puzzle-set) gives the reference builds and their measured beats.

A small dot marks each fiber end that can meet another as a plate or insert turns. The dots coincide when the ends align.

Drag a fitted piece to move it, or drop it anywhere it cannot fit to return it to the tray. Pinch or scroll to zoom, drag the background to pan, or use the magnifier for Fit and magnifications up to 10×. Back returns to the set. Home returns to the title. The set records completed sheets on this device. The Watercolour and Fiber Console themes share the same board geometry and tray. [Game rules](prd.md).

## Play on iPhone

Run `flutter pub get` and `flutter devices` from this directory. With an iPhone connected and Developer Mode enabled, sign in to the developer team in Xcode Settings → Accounts and run `flutter run --flavor DarkPort -d <device-id>`. The iOS bundle ID and Android application ID are both `group.kleinfour.games.darkport`.

Use the same command for a booted iOS simulator. For Android, run `flutter run -d <device-id>`.

## Archive for iPhone and iPad

Open `ios/DarkPort.xcworkspace` in Xcode. Device builds use automatic development signing with the team in `ios/Flutter/Signing.xcconfig`. To select a different team locally, set `DEVELOPMENT_TEAM` in the ignored `ios/Flutter/Signing.local.xcconfig`.

Run `bin/archive` from the checkout. It builds and verifies a development-signed release archive in `build/ios/archives/`. Use `--open` to open it in Organizer for App Store Connect distribution. The shared history in the main checkout's `build/ios/archive-history.jsonl` records archive attempts and observed test compilations across worktrees.

The next build number is the highest saved or successfully archived number, plus one for each `bin/test` run with newly observed compilation, plus one for the archive itself. An archive with an automatic build number or `--save-version` marks those test builds as counted after verification. Successful automatic increments update `pubspec.yaml`. Use `--major`, `--minor`, or `--patch` to increment the release version. Explicit `--version` and `--build-number` overrides persist only with `--save-version`.

## Verify

Run `flutter analyze` and `flutter test`. The tests cover all 49 reference builds, all sixteen two-plate orientations, both themes and short landscape screens. Run `flutter test --flavor DarkPort -d <device-id> integration_test/junction_maze_test.dart` for the iPhone walkthrough of Second Pass, Return Crossing, First light, Underpass, Turn the insert, Switchback, Return passage, Loop exchange and Night shift.
