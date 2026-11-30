# Dark Port

An offline, landscape-only puzzle game for iOS and Android. Choose **Play → Light** to start at **1.1 First Reflection**. **How to play** opens the Parts guide on **Controls** as a reference.

The proposed Machine redesign starts with one appearance and a new set of bit-routing puzzles. See the [redesign plan](machine-redesign-plan.md) for the first playable build, its playtest and the later theme rollout.

Light has 23 puzzles on one numbered path. It introduces reflection, splitting, shared beams, alarms and guards before **1.23 Sealed Bay**. See the [Endless level register](endless-level-register.md) for all reference solves.

Finishing Light unlocks **Play → Bits**. Bits has 38 puzzles on one path. Each line carries one bit. A black dot marks zero at 0 V and a white dot marks one at 5 V. Optical sources and powered repeater outputs in Bits deliver 100 u. After an edit or send, the dots move along the affected beams. Splitters and repeaters make two separate copies. Build words from parallel lanes and compare bits with AND and XOR. A beam can carry a lit zero. In Send Again, turn the upper mirror to power the register and capture the bit automatically. Move or turn the other mirror to cut the data feed, then tap the register to send the saved bit. Return both mirrors to the tray before sending to finish with zero active Parts.

Wire is group 3 and opens after Bits. Existing access is preserved. Its 31 puzzles teach reach, relays, walls and lead types, then move from optical bridges to wired splitters. Bit-matching pickups return in **3.25–3.27**. Set a pad, compare feed states, and transfer a live alarm before the **3.31 Test Line** capstone. **3.24 Night Lights** awards distinct route stars for a balanced split and a cascade.

Finishing Wire opens **Play → Radio**. Radio has 20 puzzles from **4.1 Antenna Test** through **4.20 Cell Plan**. Place loose broadcasters from the tray and patch them to a feed. Tap or drag a powered broadcaster to see its coverage and the strength in each ring. Each ring costs 10 u. Use **State** to compare power and channel. Tap an antenna to see which arrivals it counts. In Walls, use a trunk lead to feed a mast across concrete, turn light into a pickup with a mirror, then combine a relay and a pad. **Relay Mast** and **Coverage Golf** have two-lead par routes. The final section brings back bit-matching pickups, both faces of a mirror and alarm handoffs before Cell Plan.

The first visit to an intro or the Send Again sheet shows a short lesson bubble over the board. Tap **Start lesson** to play. On later visits, open **Hint** or the **Parts guide** for help. Drag a loose part until the placement ring shows where it will snap. Puzzle groups provide a tray wherever parts can be stowed. Drag parts between the tray and the grid. Stowing a wired part frees its attached leads. The tray starts open below the information panel. Tap anywhere on the tray header to open or collapse it. State lists deployed equipment only, using the same reference letters as the grid and tray. Tap a mirror or splitter to turn it a quarter turn. Bolted optics turn in place. Use **State** to compare live readings with the targets. If an alarm trips, undo the last edit or reset the room.

Use the open-book button for the **Parts guide**. **This puzzle** lists the components on the board, and the category tabs collect those discovered on puzzles you’ve opened. **Hint** shows the goal and how to earn each available star. Every board awards a completion star. Boards with winning routes of different costs can also award a par star for the more efficient solve. Light and Bits count active Parts. Wire and Radio count Leads, and Cable Golf measures total cable length. Reveal one hint at a time. **Long Way Round** and **Night Lights** award route stars.

Dismiss the result to return to the solved board. **Next** opens the next available puzzle. **Finish group** and **Finish puzzle** return to the path. In-progress boards resume from their last committed edit, and completed boards replay from their starting layout.

Open **Workbench** from the title to build and test mixed assemblies. Use **Add part**, fit a module to an empty mount, and tap an output socket and an input socket to connect them. Workbench uses optical fiber at optical sockets. **Blueprints** holds your saved designs. Open **Workbench → Tutorial** to learn how to build, aim and test a splitter.

Open **Settings → General** to adjust text size or choose English, Brazilian Portuguese, Spanish or the device language. **Appearance** controls the sheet and part symbols. The game saves locally. **Settings → Progress → Reset progress** clears puzzle progress, discovered parts, achievements and saved blueprints after confirmation. Existing Light progress and Workbench designs in `journey-v14.json` carry forward.

Under **Settings → Appearance**, Light, Blueprint, Paper, and Aged paper share a **Part Symbols** choice of Drafting, Schematic, or Pictogram. Glass, Night Survey, Harbor Workshop, and Brass each use their own parts and hide the picker. Returning to a standard sheet restores your previous choice.

Choose **Glass** under **Style** for a charcoal sheet with fine mineral grain and copper circuitry etched beneath the grid, ice-blue signals and amber alarm beams. Its **Glass parts** give the mirrors polished faces and the components beveled housings. On the board, Glass parts glow as they receive energy, from cool blue to warm amber at higher power. The Parts guide uses the selected symbols and explains the glow.

Choose **Night Survey** for an ink-navy map with faint blue river and contour lines beneath the full working area, including in Workbench. A bound ivory notebook holds the Puzzle and Parts pages. Live signals are ice blue, with violet for alternate feeds and alarm beams. Its **Survey parts** distinguish wired component families by silhouette and show splitter ratios inside the symbol.

Choose **Harbor Workshop** for an illustrated dockside repair bench with weathered steel, rope, raised buttons, and an inset teal grid. **Workshop parts** give the optical, wired, radio, and Workbench hardware illustrated housings with chipped enamel and recessed faces. The game draws live faces, lamps, bolts, and sockets over the housings. The Parts guide uses the same drawings and shows the cables, barriers, and fittings. Mint light and orange alarm beams narrow after a split. Each reflected branch keeps its width, and **Parts** shows the exact readings.

Choose **Brass** under **Settings → Appearance → Style** for a Victorian submarine console with a bronze-rimmed window, steam fittings and a blue-black iron panel. A drawn bronze rail and pipe collars frame the main console. Mounting dots and letter badges take the place of ruled lines and drafting notes. The style selects compact **Brass parts**, for wired, optical, radio and Workbench puzzles. Wired receivers have analog gauges, splitters have machined housings with lit windows, optics use brass-mounted lenses and prisms, and radio equipment uses copper masts and brass dishes. Stronger wired feeds draw wider, brighter tracers and larger arrows. Check **Parts** for exact readings and targets.

## Add a puzzle

Author boards under [lib/groups/](lib/groups/) using the shared lesson and board models. Assign a stable ID, a group and role, required outcomes and progressive hints. Offer par when a valid solve meets the target and another valid solve exceeds it. Give intro boards first-visit notes. Register reference replays, failure checks and search bounds in the [level register](endless-level-register.md).

## Play on iPhone

Run `flutter pub get` and `flutter devices` from this directory. With an iPhone connected and Developer Mode enabled, sign in to the developer team in Xcode Settings → Accounts and run `flutter run --flavor DarkPort -d <device-id>`. The iOS bundle ID and Android application ID are both `group.kleinfour.games.darkport`.

Use the same command for a booted iOS simulator. For Android, run `flutter run -d <device-id>`.

## Archive for iPhone and iPad

Open `ios/DarkPort.xcworkspace` in Xcode. Device builds use automatic development signing with the team in `ios/Flutter/Signing.xcconfig`. To select a different team locally, set `DEVELOPMENT_TEAM` in the ignored `ios/Flutter/Signing.local.xcconfig`.

Run `bin/archive` from the checkout. It builds and verifies a development-signed release archive in `build/ios/archives/`. Use `--open` to open it in Organizer for App Store Connect distribution. The shared history in the main checkout's `build/ios/archive-history.jsonl` records archive attempts and observed test compilations across worktrees.

The next build number is the highest saved or successfully archived number, plus one for each `bin/test` run with newly observed compilation, plus one for the archive itself. An archive with an automatic build number or `--save-version` marks those test builds as counted after verification. Successful automatic increments update `pubspec.yaml`. Use `--major`, `--minor`, or `--patch` to increment the release version. Explicit `--version` and `--build-number` overrides persist only with `--save-version`.

## Verify

Run `flutter analyze` and `bin/test`. The test wrapper forwards Flutter test arguments and records one build per invocation that reaches compilation. The suite covers the 23 Light, 38 Bits, 31 Wire and 20 Radio fixtures, unlocks, par, hints, replays, existing saves, and Workbench assemblies.

### Puzzle UI regression harness

Run this when changing a level, a part drawing, or a puzzle control. The default
`bin/test` run also includes it.

```sh
bin/test test/puzzle_ui_catalog_test.dart test/puzzle_ui_commands_test.dart test/puzzle_ui_golden_test.dart
```

- The catalog tests open and render every registered level and its reference
  solve at compact phone size in every supported style and symbol combination.
  They also exercise reference levels at notched-phone and tablet sizes with
  enlarged tablet text. Both sections of combined optical and wired levels are
  checked. The board and playing area have fixed per-theme bounds, with checks
  for grid proportions, instrument placement, and cable endpoints.
- The command tests exercise real input, including fit, pinch, bounded pan, tab
  and tray changes, placement and cancellation, rotation, cable preview and
  confirmation, disconnect, undo, redo, reset, and solve-gated advancement.
- The [visual baselines](test/goldens/puzzle_ui/) use independent reference boards
  and every symbol in the Parts guide. A level edit should leave these images
  and the fixed layout bounds alone. For an intentional shared appearance
  change, run `bin/test --update-goldens test/puzzle_ui_golden_test.dart` on
  macOS with the project's Flutter SDK. Review the corresponding image and
  the colors, alignment and legibility of the affected parts before accepting
  the new baseline. Flutter writes visual differences alongside failing images.

### Native walkthroughs

The native walkthroughs cover How to play and Light in `integration_test/light_group_test.dart`, all 38 Bits puzzles in `integration_test/bits_group_test.dart`, the full Wire path in `integration_test/wire_group_test.dart`, and the Workbench lesson and blueprint reuse in `integration_test/workbench_test.dart`. Run a walkthrough on iOS with `bin/test <test-file> --flavor DarkPort -d <device-id>`. For Android, omit the flavor flag. The walkthroughs use local save storage.

## Art references

The [current drafting references](art/reference/README.md) cover sheet finishes, optical symbols, part leaders and measurements.

The local `design-review/` folder holds earlier concepts, prototypes and the original PRD for review.
