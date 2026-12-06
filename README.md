# Dark Port

Dark Port is an orbital space station. Route bits through its instruments in this offline landscape puzzle for iOS and Android. Choose **Play** to open **Endless Mode**, then select a group to see its sheets. The 90 sheets are grouped into **Routing**, **Feedback**, **Reach**, **Antennas**, **Memory**, **Switching**, **Logic**, **Control**, **Timing** and **Streams**. Earning the completion star opens the next sheet, including the first sheet of the next group. Each source sends a single bit. Place and turn parts on the running board until every sink fills in the order shown.

Choose **Maze prototype → 1.1 First light** to build a route across two gaps on a fixed plate and light the receiver. Try the crossing or the upper passage. **1.8 Switchback** adds a turntable, directional clips and a token to deliver. Build before pressing Play on either sheet. The maze uses the campaign navigation bar and shows the sheet number between Home and Help. Each target digit fills beside the objective as it is reached. The three stars beside the readings are disabled. Step sits beside the beat count. Open Maze help for placement, rotation and playback instructions. [Maze rules](prd.md#maze-prototype).

Start with **Bend**. Tap Next to advance each tip. After closing the placement tip, tap the outlined cell above A to place Turn. Close the rotation tip, then tap Turn to point down and start the first beat. Watch the bit reach the sink. An empty board waits for a placement. On a saved board, tap Play or change a part to start. Reset and Retry also wait for the first placement. The tutorial remembers your step if you leave. Later sheets introduce each unfamiliar piece of equipment when you first encounter it. Follow the moving ink drop to see where each bit travels. Tap an empty cell or drag from the tray to place a part in its tray orientation. Tap a placed part to rotate it, or drag it to move it. Drag it back to the tray during an attempt to return it to stock. When zoomed in, drag empty space with one finger to scroll. Undo and Redo step through the current sheet’s saved edits. Erase returns all placed parts to the tray in one undoable edit. Reset starts a fresh attempt with empty history and keeps your stars. Tap the chevrons below the tray to cycle through the speeds. Slow shows `>`, Normal shows `>>` and Fast shows `>>>`.

Read the objective under the sheet title. Each sink has a row of required digits that fill as bits arrive. Tap the three stars beside the readings to see the award conditions. Both trays show the component symbol, name and remaining quantity. In Watercolour, press and hold a part to read its rule. Earned stars are red. The completion dialog shows all stars earned for that sheet across solves. Retry starts a fresh arrangement, Home returns to the title and Next opens the following sheet. An incomplete-run dialog shows each unfinished sink’s symbol in a sentence with its remaining digits. Close it with the × in its upper-right corner to resume editing. Each sheet awards up to three stars across winning runs. Fill every sink for the first star. One bonus is collecting the data token. The other rewards a decision specific to the sheet, such as choosing a passage or entry side, saving parts or charge, or coordinating deliveries. Timing stars measure how bits arrive at sinks. A winning run earns each bonus it meets. The first star is “Complete the objective”, followed by the sheet challenge and the token. Place parts around the token to route a bit through it. Its cell stays reserved after pickup, and the token returns when the run restarts. During play, Home returns to the title and Back to group opens the current group with your sheet in view. The picker and the upper-right corner of the puzzle brief mark started sheets “In progress” and give completed sheets a “Done” badge. During a run, the beat count replaces the status beside the sheet title. Saved arrangements reopen at beat zero. Tap Play below the tray to run a saved arrangement again. Adding or changing a part starts the run automatically. Tap Reset to start from an empty board. The gear to the right of the sheet number opens Settings for theme, language, text size, audio and local progress. Back returns to the current puzzle. Tap About below the buttons on the title screen for the game version. Under Open-source licenses, choose a library or font to read its notices. Back returns to your place in the list. Settings → Themes offers two light themes. Watercolour uses painted instruments and matching brushwork for the maze fibers and junctions. The menus and info panels use white surfaces, charcoal text and grey controls. Fiber Console pairs an ivory board with a dark burgundy turntable. A bright tip and a short red trail show the signal travelling along the prototype’s curved fibers. Both themes show the board without a drafting frame or rulers. Home shows the station’s habitat ring and docking hub. Each group has a painted view of the station or one of its systems.

Read the [Machine rules](prd.md), the [sheet register](endless-level-register.md) and the [redesign plan](machine-redesign-plan.md). How to play on the title screen and the question mark beside the Parts guide open the same five illustrated steps. The guide groups equipment you have discovered into Board, Routing, Memory, Signals and Logic tabs, with the symbol and rule for each item.

Read the [teaching sequence](endless-level-register.md#teaching-sequence) for all ten groups. After Night Watch, Memory introduces Register and Buffer, Switching adds Toggle and Sorter, and Logic teaches AND, OR and XOR. Logic ends with a half adder. Control uses Relay and Edge Detector to select pulses. Timing pairs Delay with the Coincidence Gate to align arrivals. Streams uses the Queue to interleave two feeds.

Each puzzle group shares a score across its sheets. Routing runs on a five-beat bass sequence. Feedback sets hollow drums and offbeat chords against their echoes. Reach is a slow duet of bowed voices with no fixed beat. In Antennas, nine radio calls fill the rests in a four-note harp tune. A few calls answer in pairs or triples. During the particle shower, each harp note sets off a spray of higher notes. Control reprises Routing, Memory and Streams reprise Reach, Switching and Timing reprise Feedback, and Logic reprises Antennas. Settings → Audio controls music and board effects separately.

## Play on iPhone

Run `flutter pub get` and `flutter devices` from this directory. With an iPhone connected and Developer Mode enabled, sign in to the developer team in Xcode Settings → Accounts and run `flutter run --flavor DarkPort -d <device-id>`. The iOS bundle ID and Android application ID are both `group.kleinfour.games.darkport`.

Use the same command for a booted iOS simulator. For Android, run `flutter run -d <device-id>`.

## Archive for iPhone and iPad

Open `ios/DarkPort.xcworkspace` in Xcode. Device builds use automatic development signing with the team in `ios/Flutter/Signing.xcconfig`. To select a different team locally, set `DEVELOPMENT_TEAM` in the ignored `ios/Flutter/Signing.local.xcconfig`.

Run `bin/archive` from the checkout. It builds and verifies a development-signed release archive in `build/ios/archives/`. Use `--open` to open it in Organizer for App Store Connect distribution. The shared history in the main checkout's `build/ios/archive-history.jsonl` records archive attempts and observed test compilations across worktrees.

The next build number is the highest saved or successfully archived number, plus one for each `bin/test` run with newly observed compilation, plus one for the archive itself. An archive with an automatic build number or `--save-version` marks those test builds as counted after verification. Successful automatic increments update `pubspec.yaml`. Use `--major`, `--minor`, or `--patch` to increment the release version. Explicit `--version` and `--build-number` overrides persist only with `--save-version`.

## Verify

Run `flutter analyze` and `bin/test`. The suite replays the standard and token solutions beat by beat, checks exact star awards on the three winning routes for every sheet, solves all 90 boards through their controls and checks saves, settings, tray commands and the Watercolour and Fiber Console visual baselines.

Run `bin/test integration_test/machine_test.dart --flavor DarkPort -d <device-id>` on an iPhone simulator. For Android omit the flavor flag. The walkthrough opens Bend through Play, solves it, advances and verifies the saved machine after relaunch. Two saved-game scenarios open Memory and Streams and solve their first sheets with Register and Queue.

## Tune a sheet

From the checkout root, run the tuning harness with the Dart SDK bundled with Flutter. Use the sheet ID in the catalog.

```sh
dart tool/tune_levels.dart audit
dart tool/tune_levels.dart replay return-feed challenge
dart tool/tune_levels.dart tune return-feed standard
dart tool/tune_levels.dart search exchange 1 1000
```

`audit` checks every empty board, validates the objective translations, and compares the three winning routes with their recorded finishing beats, exact awards, stock and standard part count. Add a sheet ID to check one board. `replay` prints the moving bits and sink counts beat by beat, including accepted deliveries for direction, cadence and reach challenges. Both `replay` and `tune` accept a named route (standard, token or challenge) or a path to a JSON arrangement. For example, `{"3,2":["M",1]}` places a mirror at D3 on Exchange. Edit the level JSON and rerun either command to try new walls, stock, token positions or targets.

`tune` compares the starting layout with every legal single-piece edit, including moving and aiming a piece. `search` starts empty and enumerates placements in board order, up to the specified part and layout limits. Both commands print the quickest winning arrangement found for each objective and break ties by part count. A beat limit or layout budget appears in the report. The listed routes are verified examples within those bounds.

To export opening and solved phone views for every sheet, run `bin/test test/machine_room_test.dart --plain-name 'opens and clears through the tray and grid' --dart-define=MACHINE_CAPTURE_DIR=build/level-audit`. Each pair of PNGs uses the sheet number and stable ID.
