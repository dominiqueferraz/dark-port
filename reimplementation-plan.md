# Revision 5 reimplementation plan

This plan moves Dark Port from the revision 4 build (a nine-lesson Tutorial plus 28 Signal Routing puzzles) to the [revision 5 PRD](prd.md#slot-catalogue). Revision 5’s first release has seven groups of single-idea boards in short sections. Practice, Notebook and fabrication puzzles receive numbered positions. That makes 179 planned boards in all. It also brings the [component model](prd.md#component-model) with bit payloads, sequential unlocks, par scores and ring-based radio loss. The preview implements Light, the full Bits group, Wire through Test Line, and Radio’s Coverage, Channels and Walls sections. Phase 3 continues with power teaching across those groups.

## Goals and constraints

- **Player-facing goal.** Every board rests on one nameable insight, built on the open grid, inside a group that explores one medium or signal behavior in depth. See [Puzzle design](prd.md#puzzle-design).
- **Composition over special cases.** New behaviors are primitives or named compositions with complete rules. Named parts such as the alarm blocker share one evaluator with their composition. Numbered boards provide their required parts and loaner blueprints. The standalone Workbench tutorial stays on the title screen.
- **Keep main playable.** Each phase lands as reviewed commits on a `codex/revision-5-*` branch and is promoted only with explicit authorization.
- **Save compatibility.** Revision 5 starts fresh from revision 4. Keep compatible revision 5 progress on updates, including the insertion of Bits before Wire.
- **Documentation travels with code.** Each change that alters a component, rule or board updates the PRD, level register, README, Parts guide and in-game Hint in the same commit. That includes Spanish and Brazilian Portuguese strings in `assets/l10n/`.
- **Verification.** Every phase ends with `flutter analyze`, `bin/test` and the relevant integration walkthrough on an iOS simulator. Each authored board needs a reference replay, its failure checks and a solver report before it is registered.

## Code map

| Concern | Current location | Revision 5 change |
| --- | --- | --- |
| Endless registry | `lib/endless_levels.dart`: `EndlessLevel` and `EndlessGroup` | Data-driven slot records, one file per group under `lib/groups/` |
| Lesson model | `lib/tutorial.dart`: `TutorialLesson`, `OpticalLesson`, `WiredLesson`, `AssemblyLesson` | Shared lesson types include progressive hints |
| Progress and saves | `lib/tutorial_progress.dart` (`TutorialProgress`, `GameStore`, `journey-v14.json`), `lib/game_save.dart` | Sequential unlocks, par results, `journey-v14.json` |
| Group and puzzle paths | `lib/endless_picker.dart`, `lib/drawing_path.dart`, `lib/game_shell.dart` | Numbered paths, saved progress and stars. The title opens **How to play** |
| Score marks | `lib/solution_stars.dart`, `lib/achievements.dart`, `lib/achievements_screen.dart` | Board marks box with completion, par and optional stars |
| Optics | `lib/optical_bay.dart` (`OpticalLevel`, `traceOptics`, `OpticalTrace.solves`), `lib/optical_room.dart` | Group 1 establishes optical routing. Group 2 carries a bit payload through the same trace |
| Wired and radio | `lib/signal_board.dart`, `lib/signal_playfield.dart`, `lib/radio_propagation.dart` | Feed states on signal boards, ring-based radio loss, joined arrivals at antennas, Join, Pass, Block and Filter devices, and receiver outputs |
| Workbench | `lib/assembly.dart`, `lib/assembly_workbench.dart`, `lib/workbench_screen.dart` | The interlock shares its rule with the board Pass. Cases stay optional |
| Boards | `lib/groups/light_group.dart`, `lib/groups/light_practice_boards.dart`, `lib/workbench_boards.dart` | Reused, reworked or retired according to each group’s *Source* column |
| Guides | `lib/lesson_guide.dart`, `lib/part_guide.dart`, `lib/puzzle_console.dart` | Hint levels, par lines, How to play |
| Solver and tests | `test/support/free_grid_search.dart`, `test/light_group_test.dart`, `test/tutorial_progress_test.dart`, `integration_test/` | Insight signatures, par minimums, near misses, per-group test files |

## Phase 0 · Foundations

Branch `codex/revision-5-foundations`. Expect one commit per numbered step below.

### 0.1 Data-driven group registry

1. Register each puzzle by its stable lesson ID, group, section, number, role, lesson, par and any bonus criteria. Record twists, seeds and callbacks in the PRD and register.
2. Keep groups in progression order and each group’s fixtures in its registry. The picker and drawing path use the same registry order.

**Tests.** Check unique IDs and consecutive numbers, an ordered runnable path, and each group’s capstone. Verify each reframe follows its seed and each section includes earlier ideas. Author and order the planned groups when their sections and fixtures are ready.

### 0.2 Progression

Open the first Light puzzle on a fresh save. Each later puzzle opens after the preceding puzzles, and each later group opens upon completing the preceding groups. Preserve stable IDs, old results and any access already earned. Next returns to an unfinished earlier puzzle when no later puzzle is available. Par and route stars are separate from completion.

**Tests.** Walk the groups in order, reject skipped puzzles from a fresh save and reload a save made before renumbering. Verify that par and route stars never gate a numbered puzzle.

### 0.3 Revision 5 save file

Bump `TutorialProgress.saveVersion` to 14 so `GameStore` writes `journey-v14.json`. Extend `EndlessResult` with `bestPar: Map<ParMeasure, int>`. Remove `fourCableRecord` and fold it into Night Lights’ lead par. Keep the Four-Cable Record achievement and read it from par. Add no migration code.

**Tests.** `test/game_save_test.dart` round-trips par results, and a fresh install starts empty.

### 0.4 Par scoring and board marks

1. Add a `ParMeasure` enum with `parts`, `leads`, `cable` and `sparePower`. Each board declares exactly one, and par is the solver’s minimum for it. Compute each measure from the solved state:
   - **Parts** comes from optical layouts (loose optics that a live beam segment touches) and from signal boards (loose devices that carry a delivery).
   - **Leads** and **Cable** come from installed links and their measured length.
   - **Spare power** is total source output less the strength absorbed by non-forwarding receivers. The registry rejects it on boards with radio or forwarding receivers, where readings double-count.
2. Show one completion star on every Endless board, a par star where a target is declared, and bonus stars for authored routes that require a different decision. Hint lists the par target and star conditions.
3. Add the **Group Complete** and **On Par** achievements.

**Tests.** Unit tests compute each measure for fixed arrangements. They cover parked parts that don’t count, a Join and a splitter that conserve spare power, and the registry rejecting spare power on a radio board. Widget tests cover the marks box and the Hint par line.

### 0.5 Solver reports for authoring

1. Extract the search in `test/support/free_grid_search.dart` into a reusable `BoardSearch` that returns every winning arrangement within a recorded domain.
2. For each slot, declare an `insight` classifier, a pure function from a winning state to a signature string (for example `two-turn-detour` or `spare-half-in-baffle`). Also declare the near-miss goals to report.
3. Add `test/support/board_report.dart` and a `bin/report <slot-id>` wrapper. The report prints the win count, a count for each signature, solver minimums for the declared par measures, and arrangements that pass every goal but one. That makes shortcuts and decoys visible during authoring.
4. Add a per-slot test helper that asserts:
   - every win carries the registered signature;
   - declared par equals the solver minimum;
   - each registered failure check fails for its stated reason;
   - the search bounds are recorded in the register;
   - every report is labelled **exhaustive**, covering the full free-grid domain of positions, turns, flips, leads and settings, or **bounded**, with the domain it covered. Only an exhaustive report may claim that no other solution exists.
5. **Edit sequences for live-line boards.** For boards with an alarm or live line, a final layout can’t prove a valid solve. Search committed edit sequences from the starting layout, keeping every intermediate state live. Extend `test/support/alarm_replay.dart` to optical boards. The report shows that a legal order exists and, for twists such as 1.14 Hold the Line, that the obvious order trips the alarm.

**Tests.** Run the helper against the revision 4 boards that already have exhaustive proofs: E09, E10, E04 and E06. Also run the sequence search against Tutorial 03 and Keepalive.

### 0.6 Component model foundations

1. **One split rule.** Every splitter divides equally across its outputs, used or not. Re-express the half-power filter as a two-way split with one sealed output, and confirm that every revision 4 replay still passes.
2. **Join.** Make the alarm blocker a Join device feeding a band check, and add the channel clash and joined-source diagnostics. Keepalive and Test Line replays must pass unchanged.
3. **Receiver outputs.** Let an authored receiver forward what it accepts. Add the radio pickup device for 5.8.
4. **Complete rules.** Give every refused output-to-input pairing a stated reason, including the *loop* diagnostic.
5. **Payload shape.** Phase 2 defines the shared one-bit and four-bit payloads, including conflict. Later phases use the same rules at wired and radio ports.
6. **Latent rules.** Build every rule into the one evaluator from the start. Boards may hide parts, but no board switches a rule on or off. The only exception is the transitional radio-loss field. Add a test that replays every registered board on the current evaluator, so a reframe can never break an earlier solution.

**Tests.** Include a table test of every primitive against quiet, weak, accepted, wrong-channel and joined inputs. Equivalence tests check each named composition against its primitives.

### 0.7 Progressive hints

Add `hints: [pointAt, rule, move]` to `TutorialLesson`, falling back to `notes`. The Hint dialog keeps guidance hidden on every opening until the player taps **Show hint**. That tap restores the last revealed hint if there is one. **Next hint** advances one level. Remember the highest level reached per board for playtest metrics. The first-visit bubble shows the goal and controls.

**Tests.** Widget tests cover the hint progression and its persistence.

**Exit gate for phase 0.** The game plays exactly as before, with revision 4 content shown through the new registry, par lines visible on revision 4 boards and the new save file in use. Run analyze, `bin/test` and the then-current Signal Routing walkthrough.

## Phase S · Crossing slice

Run this after phase 0 and before any group is authored at scale. It tests the game’s central idea on devices, using boards that mostly exist already.

1. **Slice.** A short path in the revision 5 registry:
   - **Light:** 1.1 and 1.6, from Tutorial 01 and 02.
   - **Cable:** 3.1, from Tutorial 04.
   - **Radio:** 4.1, from Tutorial 09.
   - **Crossing:** 5.1 Corner Mirror, 5.5 Over the Fence and 5.11 First Conversion, from revision 4 1.1, 1.2 and 1.13.
   - **Combined:** one draft of 5.18 Where to Switch, where light, cable and radio each carry the signal across one obstacle.

   Use the revision 4 radio rule if Phase 4 hasn’t landed.
2. **Playtest.** Six to eight players on an iPhone and an Android phone, narrated and recorded. Measure time and hints. Ask whether choosing where to change medium felt like the interesting decision, and which board they would replay.
3. **Gate.** Scale up group authoring only if most players solve the combined board without level-3 hints and name the medium change as what made it work. Otherwise revisit the media rules or the crossing boards before phase 1.

## Authoring loop for every group phase

Each group phase lands one commit per section on its branch. A section commit holds the section’s boards, lessons, three hint levels, es and pt strings, tests and register entries.

1. **Check the loop.** Confirm the section runs intro, tests, twist and review, and that every board asks for a decision its neighbor didn’t. Use the first five slots to establish the group’s rules. Starting at .6, record a required callback to an earlier numbered group on every new or redesigned board in a group with predecessors. Rotate the earlier parts and decisions across consecutive boards. For a reframe, confirm its seed board shows the consequence harmlessly and that the diagnostic names the cause. Confirm the twist’s first plausible move fails for the reason its row names, and that each board fits the PRD complexity budget. Split any board that needs two new things.
2. **Draft and report.** Draft the fixture and run `bin/report`. Fix shortcuts with visible geometry, size the tray to the minimum fixture and record par.
3. **Register.** Record each board’s insight, the assumption its twist breaks, any seed or callback, par, failure checks, search domain and counts. Update the callback ledger and each idea’s chunked weight.
4. **Test.** Cover the reference replay, insight-only wins, par minimum and failure checks. Run an exhaustive free-grid search where tractable and record a bounded domain elsewhere. For an optional earlier-part shortcut, replay the longer route with the shortcut part unused and replay the efficient route. Check the required callback and the current group’s insight on both, then record the saved leads, parts or distance.
5. **Playtest the group.** Five or more players start from a fresh save. When a player fails a callback because they forgot the idea, add an earlier, easier callback, not a hint. After a reframe, ask whether the player can point to the seed when replaying it. Every board falls in its PRD target range, most players name the registered insight, and most players try the twist’s failing move first. Put review and Notebook fixtures on the numbered path before the capstone.

## Phase 1 · Group 1 · Light

Branch `codex/revision-5-light`. Group 1 uses only `OpticalLevel` features that already exist, so the phase needs no engine change:

- several lasers through `additionalSources`;
- mirrors and splitters;
- `blocks` for baffles;
- directional `OpticalReceiver` with `requiredPower`;
- `alarms` and `dark`;
- free-grid placement (empty `mounts`).

1. `lib/groups/light_group.dart` holds the Light fixtures and registry.
   - Rework the original reflection and splitting fixtures for 1.1 and 1.6, and use `sealedOpticalBay` for 1.13.
   - Combine E10 and E12 into 1.9, adapt E11 for 1.11, and adapt the optical half of E16 for 1.8.
2. Use the existing 12-tile floor for intro boards and up to 14 × 8 tiles elsewhere. Check each board at 667 × 375 and 568 × 320.
3. `integration_test/light_group_test.dart` checks How to play and solves all 23 Light boards from a fresh save through Play, including the five first-visit bubbles and alarm recovery.

## Phase 2 · Group 2 · Bits

The current build implements all 38 [Bits puzzles](prd.md#group-2--bits) in numbered order and places Wire at group 3. Brownout follows Shared Supply. Reuse Light’s optical playfield, first-visit lesson bubbles and Parts par. Most boards in A–H evaluate on commit. 2.3 introduces automatic capture from a separate power input and tap-to-send on the board. Section D copies a bit across separate outputs and uses a legal-grid search to verify that Audit Pair needs both faces of one mirror. Section I uses Send for ordered deliveries.

1. **Optical slice.** Give each line one optional bit and implement source editing, matcher diagnostics and shared arrivals in the optical trace. The main path rehearses Branch and Return and Invert before the four Build a Word boards (2.19–2.22). The word-building boards start with one zero. Players copy it and choose where to invert it before routing the resulting bits to four separate matcher inputs. The routing optics are loose, including those that start on a beam. Reserve bolts on routing tools for trigger or alarm constraints. The matcher evaluates lane order and displays each arrival. In 2.2 A Lit Blank, compare plain light and a delivered zero at the same power. In 2.3 Send Again, start with a live `0` entering an empty, unpowered register. Turn the power mirror to capture automatically, clear the data route, then tap the register to send the saved bit to the remote matcher. Require input quiet at the successful Send. Returning both mirrors to the tray makes the zero-Parts route possible. Light, Bits and Wire use the shared tray on boards with stowable parts. Stowing a wired part releases its attached leads in the same edit. Dock the tray below the information panel and start with it open. Keep it accessible in both tabs. Keep reference letters stable as parts move between the grid and tray. State lists deployed equipment. Match the PRD’s four readings from start to solve and use Undo to restore each committed action. In 2.4, require a splitter and mirror to deliver two copies at once. Resolve multi-input parts from arrivals on the same evaluation and diagnose optical cycles that use powered parts. Quiet, lit without data, a valid zero and an unresolved conflict need distinct readings in State and in the trace inspector.
2. **Copy and repeat.** Use one payload rule for splitting, optical repeats and later wired repeats. Prototype 2.25 Boost One Branch and check that no route can replace the repeater with a splitter or power both targets by repeating before the fork. Use 2.24 Two Copies, One Reading to test arrivals at one matcher and 2.26 Around Both Sides to test arrivals at different receivers.
3. **Logic.** Reuse the implemented inline inverter and add AND and XOR on the optical evaluator. Use standard distinctive AND, XOR and NOT symbols. Keep A, B and the result readable on the board and in State. Author 2.30 Shared Permit and 2.33 Change Detector to check multiple named input cases on one layout. Compare all four valid pairs and a quiet input before scaling. For 2.34 Either Input, verify the OR composition with all four pairs and demonstrate how to read its intermediate results from the part guide or Hint.
4. **Storage and ordered sends.** Build the register and shared On Send action in the opening slice. The register captures valid data automatically on the committed route while its power aperture is live. Timed capture can follow in later fixtures. Send reads the stored slot at the register’s configured output strength. Persist slots with in-progress board state and show Input, Stored and the latest send as separate readings. Verify that quiet, invalid, and unpowered inputs preserve stored data, that valid data while powered replaces it, and that Undo and Reset restore the correct slot. Add the optical selector in 2.35–2.38. In 2.37 Two Saved Copies, require one stored copy in each register and both inputs quiet on Send. Test replacing one slot while the other retains its old value. In 2.38 Three Desks, require both sends to use the saved one with capture power cut while the live input carries zero. Show accepted steps separately and verify destination, order, idle receivers and clearing on edits or replacement of a stored bit. Reuse the sequence evaluator for wired selectors in Phase 7.
5. **Playtest and author.** Start from a fresh save. Ask players to predict where the copies will arrive and what remains stored after the input changes. Check that they can tell a live input, a saved value and a previous delivery apart. Playtest one board from the opening, the repeater, the gates and the ordered-send sections before scaling up. Test the longer path across multiple sessions and track where players stop, need hints or forget a prerequisite. Revisit 2.11 Audit Pair and 2.17 Audit Register to check that both mirror faces and a staged alarm edit still matter with bit payloads. In each Bits section after the opening, record the Light callback on the main path. Check a plausible near miss that gets the data right but fails the route, strength, guard or live alarm. Use the solver to reject wins that skip the named optical decision, and replay the intermediate edits on live-alarm boards. Give each board a reference replay, par, failure checks and solver search bounds. Update the Parts guide, lesson bubbles, hints and Spanish and Brazilian Portuguese strings with each section.
6. **Progress and saves.** On a fresh save, finish Light to open Bits and finish Bits to open Wire. Preserve existing access for saves with Wire already unlocked, and preserve every compatible Wire and Light snapshot, hint and result by stable ID. When freeing the Bits routing optics, retain solved layouts and recalculate their Parts scores. Test an upgrade from the current Light and Wire build and verify the sheet number in the picker, console and result.
7. **Verification.** Check all 16 patterns at the four-lane word matcher. Test both values for NOT, all AND and XOR truth-table rows, invalid inputs, both repeater outputs and every ordered-send step. Verify that no final arrangement passes without the required deliveries. Replay all Light and Wire fixtures. Run a fresh-save Bits walkthrough on iOS and check 667 × 375 and 568 × 320 at default and large text. Every cue must be readable with colour, sound and animation off.

## Phase 3 · Power across Light, Bits and Wire

The numbered paths now include the former practice, Notebook and optimization boards. Stable IDs preserve their saved progress, and fresh saves follow the new order. Completion, par and route stars remain separate.

1. **Light.** The 23 playable puzzles establish reflection, halves and quarters, two arrivals and live alarm handoffs. Spare Power remains a future numbered insert after One Mirror, One Splitter and needs Spare power par.
2. **Bits.** The 38 playable puzzles rehearse branch copying and inversion before the word boards. Brownout reinforces the distinction between strength and data. Live Copy builds toward Audit Register and Live Handoff.
3. **Wire.** The 31 playable puzzles put optical bridges near the first cable reach problems. 3.21–3.24 introduce wired splits, practice four outputs, expose unused shares and compare the Night Lights routes. 3.25–3.27 bring back Light and Bits through bit-matching pickups. 3.28–3.31 teach one pad edit, three feed states and a staged live handoff before Test Line.
4. **Validation.** Check both Night Lights route stars, independent pad and Pilot changes, safe and unsafe handoff orders, each feed case, offline reload and stable progress. Replay all boards, including the earlier practice fixtures on the main path. Observe first-time players before tuning difficulty further.

## Phase 4 · Group 4 · Radio and ring loss

Branch `codex/revision-5-radio`.

1. **Rule switch.**
   - The broadcaster evaluator uses `RadioLoss.perStep5` and `RadioLoss.perRing10` from `lib/radio_propagation.dart`, with `radioStrength(emitted, distance, loss)`. Ring *k* = ⌈distance − ε⌉ and strength = max(0, emitted − 10k).
   - `SignalBoard.radioLoss` defaults to `perStep5`. Radio fixtures opt into `perRing10`. Apply the shared ring loss to the directional converter when authoring its Crossing Over fixtures.
2. **Ring labels.** On `perRing10` boards, powered broadcasters label the coverage rings with delivered strength.
3. **Joined arrivals.** The Radio antenna adds every same-channel broadcaster arrival. State displays the total and the antenna inspection lists contributing masts and ignored channels. Guards check the joined total. Apply the shared bit agreement and conflict rules when authoring the directional converter and radio pickup in Crossing Over.
4. **Rework revision 4 boards.**
   - Tutorial 09 becomes 4.1.
   - E05 becomes 4.2.
   - E02 becomes 4.4 without its channels and 4.5 with them.
   - E03 becomes 4.9, E07 becomes 4.10, E06 becomes 4.12 and E08 becomes 4.14.

   4.1–4.12 are playable. Coverage deploys its loose masts from the tray. Channels includes Shared Air. Walls revisits trunk feeds, mirror-fed pickups, cable relays and pads. Quiet Sector and Padded Mast retain [validated drafts](endless-level-register.md#radio-twist-validation) outside the numbered path. Keep Cell Plan last at 4.20.
5. Test both ring boundaries, ring *k* at exactly *k* steps and just beyond it, and the antenna band’s upper limit for 4.3. Test two weak same-channel arrivals passing together, a guard tripped only by the joined total, and an other-channel arrival that changes nothing.

For the remaining Radio boards, rotate the earlier usage. Start Guards with the live-target and dark-guard pairing from 1.19 Keep It Dark, then reuse screening from 1.20 Own Shadow and pad loss from 3.28 Bench Pad. Carry a different decision into each review. Candidate callbacks include unequal splitter shares from Wire, a bit-matching power pickup and the two working faces of a Light mirror. Record the actual requirement as each fixture is built. Relay Mast is the reference for an optional shortcut with the same core goal and a verified par gain.

## Phase 5 · Group 5 · Crossing Over

Branch `codex/revision-5-crossing`.

1. Re-home the light-bridge and converter boards from `lib/light_bridge_boards.dart`, `lib/routing_challenge_boards.dart` and `lib/advanced_routing_boards.dart` on `perRing10`:
   - 1.1, 1.9 and 1.6 become 5.1, 5.2 and 5.4.
   - 1.2 becomes 5.5, and 1.3 folds into 5.7.
   - 1.13, 1.14, 1.15 and 1.17 become 5.11–5.14. 1.16 folds into 5.15.
   - 1.19 and 1.20 become 5.17 and 5.19.
   - 1.18 becomes Service and Inspection, provisionally 5.20.
2. Section C uses the radio pickup from phase 0.6. Carry the Bits payload through each media adapter and exercise equal and conflicting arrivals at a pickup.
3. 5.18 Where to Switch must show at least two signatures in one registered insight family, `medium-choice`.
4. **Numbered Workbench practice.** Re-home the optical case boards 1.21–1.26 as numbered practice around Converter Bench. Reorder the proposed numbers during authoring. Update the Workbench tutorial copy, the README Workbench section and the Parts guide.

## Phase 6 · Group 6 · Control

Branch `codex/revision-5-control`.

1. Add Pass, Block and Filter as `SignalDeviceKind` values. Share one rule function between the board Pass and the Workbench interlock.
2. Rebuild 1.27 as 6.5 and 1.28 as 6.17 with the gates placed directly on the board, retuning 6.17’s mast for ring loss.
3. Author the remaining sections. Every feed state needs its own failure check.
4. Shortcut (provisionally 6.18) accepts either loose primitives or a fitted saved design. Test both.
5. **Numbered Workbench practice.** Introduce it after Twin Release and place Dimmed Release Case after the plain circuit.
   - Build a Splitter (provisionally 6.19) needs a three-output wired case.
   - Twin Release Case and Dimmed Release Case are the case versions of 1.27 and 1.28.
   - Made to Fit (provisionally 6.22) needs two fabrication sockets. It can ship later if the sockets need more development.

## Phase 7 · Group 7 · Send and Keys

Branch `codex/revision-5-send`.

1. Reuse On Send and Switch from Bits for wired selectors. Add Relabel, keyed sockets as receiver Filters and note receivers with labelled, optional audio feedback. Build the keyed AND gate and Key latch from the specified wired primitives.
2. Give group 7 sections and twists in the PRD before authoring, then author 7.1–7.9 from the campaign fixtures.

## Phase 8 · Retire the Tutorial and revision 4 group

Implemented on `codex/revision-5-light` alongside the completed Light fixtures. Wire is playable and its planned numbering change is tracked in Phase 2. The redistribution follows in Phase 3.

1. Remove the separate Tutorial and revision 4 Signal Routing boards, picker, scoring and saved state.
2. Open the Parts guide on Controls from **How to play**. Show the teaching bubbles over the Light intro boards on the first visit through Play.
3. Keep the Workbench and shared component engines. Read registered Light progress and Workbench libraries from existing revision 5 saves.
4. Exercise How to play in the Light walkthrough and test mixed saves. Update the README, level register and PRD.

**Gate.** Full `bin/test`, all integration walkthroughs on iOS and Android, an airplane-mode first launch and relaunch after process termination.

## Phase 9 · Tune and beta

Run the closed beta in two waves. The first wave starts once groups 1–5 pass their playtest gates, since those groups carry the media, bits and the crossings. The second wave adds groups 6–7. Notebook challenges join as they are authored and never gate either wave. In each wave, playtest from a fresh save. Plot median time per slot in order. Confirm difficulty rises through each section, dips at each intro and drops at each group’s intro. Fix outliers, then prepare the closed beta build.

## Later phases

Groups 8–11 follow the same loop after their planned parts are built: packets and timing, coherent optics, radio links and quantum benches.

The [In Step feasibility check](test/coherent_loop_test.dart) uses actual traced mirror paths and a bench-only merge calculation. It proves the constructive and destructive outputs, failure when either mirror is missing, and a carrier-to-radio target using the existing ring-loss rule. The playable Group 9 work still needs a delay plate, a phase-aware merge, and diagnostics for cancelled, blocked and unlit paths.

- Group 8 applies the Bits repeater and selector to wired packet fan-out, media handoffs and channel checks. It also needs the Delay primitive and the **On Tick** evaluator. Prototype ticks and Delay loops on a single bench first, and keep the buffer, counter and pulse source as trials until a player can build each one from primitives.
- Before authoring, give each group sections, twists, par measures and *Source* columns in the PRD.
- The hand-authored Station Map campaign starts after group 9’s Dark Port board is playable.

## Risks

| Risk | Mitigation |
| --- | --- |
| The free-grid search becomes intractable with three or more loose parts on larger boards | Place optics only where a beam can reach them, park the rest, use board symmetry and cache traces. Record bounded domains honestly in the register |
| Open boards make the intended insight easy to bypass | The insight classifier fails the build on any off-insight win. Fix with visible geometry |
| Larger boards are hard to read on small phones | 14 × 8 tile cap, zoom, layout checks at 568 × 320 and 150 % text |
| Par feels like pressure | Show par only after the first solve, and never gate progress on it |
| Ticked boards and loops make diagnostics hard to read | Limit ticks to group 8 and later, show each tick on a still screen, and step at the player’s pace |
| Ring loss changes feel arbitrary next to revision 4 boards during the transition | Boards carry their loss rule. Revision 4 boards stay on 5 u per step until Phase 8 removes them |
| Long numbered paths across the first six groups | Most new boards are small single-idea fixtures. Author group 1 first, use its playtest results to calibrate section length, and land one section per commit |
| Players confuse a zero with a quiet input or miss the relevant lane | Label quiet, no data and delivered values. Keep the expected and received strips together and test on a small screen with colour and animation cues off |
| Reframes feel like rule changes | Every reframe meets the five fair-reframe conditions in the PRD, including a named seed and a replay of every earlier board |
| Twists feel like tricks | Each twist breaks an assumption the section’s own tests built, and the playtest checks that players try the failing move first |

## Decisions to confirm

1. Radio Coverage prototypes 10 u per ring. Confirm the pacing with first-time play before authoring the remaining sections.
2. Whether to split group 8 into Packets and Timing before it is authored.

## Progress

- [x] PRD revision 5 and this plan
- [x] First Reflection playable in Light with the new registry, save, Parts par and hints
- [x] Complete the Mirrors section with 1.2–1.4 and its test, twist and review unlocks
- [x] Complete the Splitters section with 1.5–1.9, exact power and a two-branch baffle review
- [x] Complete Two Beams with 1.10–1.12, independent crossings, both mirror faces and summed latch readings
- [x] Complete Alarms with 1.13–1.15, live handoffs and alarm trip recovery in the walkthrough
- [x] Complete Guards, body screening and the Sealed Bay capstone
- [x] Author and verify Light’s five practice and Notebook puzzles
- [ ] Phase 0 · Foundations
- [ ] Phase S · Crossing slice
- [ ] Playtest Light with five players starting from fresh saves
- [x] Author and verify the 31 numbered Wire puzzles
- [x] Make Bits 2.1–2.5 playable and preserve existing Wire access
- [x] Complete Bits 2.1–2.38, with branch and inverter practice before word matching
- [x] Add bit-matching pickups to Wire’s main path and open Borrowed Reach earlier
- [x] Integrate former side puzzles into the numbered Light, Bits and Wire paths
- [ ] Playtest Bits across multiple sessions
- [ ] Playtest Wire with five players starting from fresh saves
- [ ] Phase 3 · Redistribute Power across Light, Bits and Wire
- [x] Prototype 4.1–4.4 with ring loss, labelled coverage and joined antenna readings
- [x] Verify the three Radio twist fixtures with arrangement search and widget replays
- [x] Author 4.5–4.8 Channels and replay the combined Radio path
- [x] Author 4.9–4.12 Walls and prove the trunk, mirror, relay and pad requirements
- [ ] Phase 4 · Finish Group 4 · Radio through 4.20 Cell Plan
- [ ] Phase 5 · Group 5 · Crossing Over
- [ ] Phase 6 · Group 6 · Control
- [ ] Phase 7 · Group 7 · Send and Keys
- [x] Retire the Tutorial and revision 4 group and add How to play
- [ ] Phase 8 · Platform and offline validation
- [ ] Phase 9 · Tune and beta
