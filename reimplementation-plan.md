# Revision 5 reimplementation plan

This plan moves Dark Port from the revision 4 build (a nine-lesson Tutorial plus 28 Signal Routing puzzles) to the [revision 5 PRD](prd.md#slot-catalogue). Revision 5’s first release has eight groups of single-idea boards in short sections. Side puzzles branch off them: optional puzzles, Workbench side paths and notebook challenges. That makes 170 boards in all. It also brings the [component model](prd.md#component-model) with tone chords, unlock windows, par scores and ring-based radio loss. Groups 6–10 follow the same pattern later.

## Goals and constraints

- **Player-facing goal.** Every board rests on one nameable insight, built on the open grid, inside a group that explores one medium in depth. See [Puzzle design](prd.md#puzzle-design).
- **Composition over special cases.** New behaviors are primitives or named compositions with complete rules. Named parts such as the alarm blocker share one evaluator with their composition. Main-path boards never require the Workbench.
- **Keep main playable.** Each phase lands as reviewed commits on a `codex/revision-5-*` branch and is promoted only with explicit authorization. Until phase 9 the revision 4 Tutorial and Signal Routing group stay available, and finished revision 5 groups appear in the group path in front of them.
- **No save migrations.** The game is unreleased. Revision 5 writes a new save file and starts empty, with no compatibility code for revision 4 saves.
- **Documentation travels with code.** Each change that alters a component, rule or board updates the PRD, level register, README, Parts guide and in-game Hint in the same commit. That includes Spanish and Brazilian Portuguese strings in `assets/l10n/`.
- **Verification.** Every phase ends with `flutter analyze`, `bin/test` and the relevant integration walkthrough on an iOS simulator. Each authored board needs a reference replay, its failure checks and a solver report before it is registered.

## Code map

| Concern | Current location | Revision 5 change |
| --- | --- | --- |
| Endless registry | `lib/endless_levels.dart`: `EndlessLevel` enum with `legacy` entries, `EndlessGroup` with one value, per-level switches for lessons and stars | Data-driven slot records, one file per group under `lib/groups/` |
| Lesson model | `lib/tutorial.dart`: `TutorialLesson`, `OpticalLesson`, `WiredLesson`, `AssemblyLesson`, `requiredLessons`, `practiceLessons` | Keep the lesson classes. Add progressive hints. Retire the Tutorial lists in phase 9 |
| Progress and saves | `lib/tutorial_progress.dart` (`TutorialProgress`, `GameStore`, `journey-v13.json`), `lib/game_save.dart` | Windowed unlocks, par results, `journey-v14.json` |
| Group and puzzle paths | `lib/endless_picker.dart`, `lib/drawing_path.dart`, `lib/tutorial_picker.dart`, `lib/game_shell.dart` | Several groups, optional branches and stars. Title **Tutorial** becomes **How to play** |
| Score marks | `lib/solution_stars.dart`, `lib/achievements.dart`, `lib/achievements_screen.dart` | Board marks box with completion, par and optional stars |
| Optics | `lib/optical_bay.dart` (`OpticalLevel`, `traceOptics`, `OpticalTrace.solves`), `lib/optical_room.dart` | No rule change. Group 1 is new data |
| Wired and radio | `lib/signal_board.dart`, `lib/signal_playfield.dart`, `lib/radio_propagation.dart` | Feed states on signal boards, ring-based radio loss, joined arrivals at antennas, Join, Pass, Block and Filter devices, and receiver outputs |
| Workbench | `lib/assembly.dart`, `lib/assembly_workbench.dart`, `lib/workbench_screen.dart` | The interlock shares its rule with the board Pass. Cases stay optional |
| Boards | `lib/wired_boards.dart`, `lib/endless_boards.dart`, `lib/light_bridge_boards.dart`, `lib/routing_challenge_boards.dart`, `lib/advanced_routing_boards.dart`, `lib/workbench_boards.dart`, `lib/handoff_boards.dart`, `lib/routing_release_boards.dart` | Reused, reworked or retired according to each group’s *Source* column |
| Guides | `lib/lesson_guide.dart`, `lib/part_guide.dart`, `lib/puzzle_console.dart` | Hint levels, par lines, How to play |
| Solver and tests | `test/support/free_grid_search.dart`, `test/free_grid_solver_test.dart`, `test/puzzle_solver_test.dart`, `test/revised_routing_test.dart`, `test/tutorial_progress_test.dart`, `integration_test/` | Insight signatures, par minimums, near misses, per-group test files |

## Phase 0 · Foundations

Branch `codex/revision-5-foundations`. Expect one commit per numbered step below.

### 0.1 Data-driven group registry

1. Add `EndlessSlot` with: stable `id` (the lesson ID), `group`, `section`, `label` (`'1.3'` or `'1.A'`), `role` (`intro`, `test`, `twist`, `review`, `capstone`, `optional`), the assumption a twist breaks, a reframe’s seed slot, a callback’s retrieved idea and its teaching slot, the section’s prerequisite groups, optional `parent` for optional slots, `lesson`, `par` (a list of `ParMeasure` with values) and `stars` (an optional map from solution ID to condition with a classifier).
2. Give `EndlessGroup` the values `light`, `wire`, `power`, `radio`, `crossing`, `tones`, `control`, `send` and `signalRouting`. Every puzzle belongs to a numbered group. `signalRouting` is the revision 4 group, kept until phase 9 and shown last. Each group lists its slots in `lib/groups/<group>_group.dart`.
3. Replace the `EndlessLevel` switches (`lesson`, `solutionConditions`, `solutionFor`, `isNightLights`) with slot fields. Keep revision 4 slots as `EndlessSlot` records in `lib/groups/signal_routing_group.dart` so their tests keep passing.
4. Update `endless_picker.dart` and `drawing_path.dart` so the group path shows several groups and optional slots branch below their parent.

**Tests.** A registry test checks that IDs are unique and that every optional slot has a parent in its group. The other checks depend on the kind of group:
- **Sectioned main groups (1–7, then 8–12 once sectioned).** One capstone. Sections of three to five main slots, each running intro, up to three tests, at least one twist and a review. Only a final section may skip its intro. 15–20 main slots. From group 2’s second section on, every section names at least one callback board. Every reframe names a seed slot earlier on the main path, and each group from 3 on has at least one reframe.
- **Planned main groups not yet sectioned (8–12 today).** Unique, ordered slots only. Authoring a group’s boards fails the test until it has sections.
- **Side puzzles.** Every side slot names its parent board. A Workbench side path runs in order and names the main board that opens it. Each sectioned group has exactly three notebook challenges, opened by the capstone, with no intros and held to the capstone budget. From group 2 on, each challenge names two source groups.
- **Revision 4.** Warnings only.

### 0.2 Unlock windows

Implement the PRD rule in `TutorialProgress`:

- A section opens with its intro alone. The intro opens the section’s tests.
- A twist needs the intro and at least one test, or only the intro when the section has no tests. A review needs every other board in its section but one.
- A reframe also needs its seed, and a callback needs the board that taught its idea.
- The next section needs the current section’s intro and twist, plus all but one of its other boards.
- The group capstone needs every intro and twist in the group, plus all but two of its other main slots.
- The next group needs every intro and twist of the current group.
- A section that declares only earlier groups as prerequisites opens early. 5.1–5.4 open when group 3 opens.
- An optional slot opens when its parent is solved. A Workbench side path opens after its named main board, one board at a time. Notebook challenges open with the capstone’s solve. No side slot gates anything.
- `signalRouting` opens with group 1 during the transition.

**Tests.** A new `test/group_unlock_test.dart` checks these cases:
- walking a group in order and out of order;
- skipping a test, and confirming that a skipped intro or twist blocks the next group;
- a reframe locked behind its seed;
- the early opening of 5.1–5.4;
- the section gates, the capstone gate, the optional parents, the Workbench side paths and the notebook challenges;
- reloading the save.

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
3. **Receiver outputs.** Let an authored receiver forward what it accepts. Add the radio pickup device for 5.12.
4. **Complete rules.** Give every refused output-to-input pairing a stated reason, including the *loop* diagnostic.
5. **Payload shape.** Shape the delivery payload so it can later hold a tone set or a word of bits. Phase 6 fills in tones.
6. **Latent rules.** Build every rule into the one evaluator from the start. Boards may hide parts, but no board switches a rule on or off. The only exception is the transitional radio-loss field. Add a test that replays every registered board on the current evaluator, so a reframe can never break an earlier solution.

**Tests.** Include a table test of every primitive against quiet, weak, accepted, wrong-channel and joined inputs. Equivalence tests check each named composition against its primitives.

### 0.7 Progressive hints

Add `hints: [pointAt, rule, move]` to `TutorialLesson`, falling back to `notes`. The Hint dialog keeps guidance hidden on every opening until the player taps **Show hint**. That tap restores the last revealed hint if there is one. **Next hint** advances one level. Remember the highest level reached per board for playtest metrics. The first-visit bubble shows the goal and controls.

**Tests.** Widget tests cover the hint progression and its persistence.

**Exit gate for phase 0.** The game plays exactly as before, with revision 4 content shown through the new registry, par lines visible on revision 4 boards and the new save file in use. Run analyze, `bin/test` and `integration_test/endless_test.dart`.

## Phase S · Crossing slice

Run this after phase 0 and before any group is authored at scale. It tests the game’s central idea on devices, using boards that mostly exist already.

1. **Slice.** A short path in the revision 5 registry:
   - **Light:** 1.1 and 1.5, from Tutorial 01 and 02.
   - **Cable:** 2.1, from Tutorial 04.
   - **Radio:** 4.1, from Tutorial 09.
   - **Crossing:** 5.1 Corner Mirror, 5.5 Over the Fence and 5.11 First Conversion, from revision 4 1.1, 1.2 and 1.13.
   - **Combined:** one draft of 5.18 Where to Switch, where light, cable and radio each carry the signal across one obstacle.

   Use the revision 4 radio rule if phase 4 hasn’t landed.
2. **Playtest.** Six to eight players on an iPhone and an Android phone, narrated and recorded. Measure time and hints. Ask whether choosing where to change medium felt like the interesting decision, and which board they would replay.
3. **Gate.** Scale up group authoring only if most players solve the combined board without level-3 hints and name the medium change as what made it work. Otherwise revisit the media rules or the crossing boards before phase 1.

## Authoring loop for every group phase

Each group phase lands one commit per section on its branch. A section commit holds the section’s boards, lessons, three hint levels, es and pt strings, tests and register entries.

1. **Check the loop.** Confirm the section runs intro, tests, twist and review, and that every board asks for a decision its neighbor didn’t. Name its callback board and the earlier idea it retrieves. For a reframe, confirm its seed board shows the consequence harmlessly and that the diagnostic names the cause. Confirm the twist’s first plausible move fails for the reason its row names, and that each board fits the PRD complexity budget. Split any board that needs two new things.
2. **Draft and report.** Draft the fixture and run `bin/report`. Fix shortcuts with visible geometry, size the tray to the minimum fixture and record par.
3. **Register.** Record each board’s insight, the assumption its twist breaks, any seed or callback, par, failure checks, search domain and counts. Update the callback ledger and each idea’s chunked weight.
4. **Test.** Cover the reference replay, insight-only wins, par minimum and failure checks. Run an exhaustive free-grid search where tractable and record a bounded domain elsewhere.
5. **Playtest the group.** Five or more players start from a fresh save. When a player fails a callback because they forgot the idea, add an earlier, easier callback, not a hint. After a reframe, ask whether the player can point to the seed when replaying it. Every board falls in its PRD target range, most players name the registered insight, and most players try the twist’s failing move first. Then author the group’s three notebook challenges.

## Phase 1 · Group 1 · Light

Branch `codex/revision-5-light`. Group 1 uses only `OpticalLevel` features that already exist, so the phase needs no engine change:

- several lasers through `additionalSources`;
- mirrors and splitters;
- `blocks` for baffles;
- directional `OpticalReceiver` with `requiredPower`;
- `alarms` and `dark`;
- free-grid placement (empty `mounts`).

1. `lib/groups/light_group.dart` holds the Light fixtures and registry.
   - Start 1.1, 1.5 and 1.13 from `reflectionLesson`, `splittingLesson` and `sealedOpticalBay`.
   - Combine E10 and E12 into 1.9, adapt E11 for 1.11, and adapt the optical half of E16 for 1.8.
2. Use the existing 12-tile floor for intro boards and up to 14 × 8 tiles elsewhere. Check each board at 667 × 375 and 568 × 320.
3. `integration_test/light_group_test.dart` plays the Light main path through Sealed Bay from a fresh save, including an alarm trip and recovery.

## Phase 2 · Group 2 · Wire

Branch `codex/revision-5-wire`.

1. Move `patchLead` to 2.1. Build 2.5 Long Reach from the relay lesson fixture in PRD Appendix A.
2. Rework the wired legs of E06 and E07 into 2.11 Shielded Lead and 2.14 Trunk Line, with no radio.
3. Author the remaining boards of sections A–E, the capstone 2.16 Mixed Leads and the optional 2.A–2.B.

## Phase 3 · Group 3 · Power

Branch `codex/revision-5-power`.

1. Move `splitRatings` to 3.1, `benchPad` to 3.5, `keepalive` to 3.12, `testLine` to 3.15 and `fanOut` to 3.A. Change their IDs only if the board changes.
2. For 3.2, use the pure-wired Night Lights board (`nightLightsBoard`, E04). Its lead par is 4.
3. Author 3.9–3.11 with the Join device from phase 0.6.
4. **Feed states** for 3.13 Either Feed:
   - Add `feedStates: List<Set<String>>` to `SignalBoard`. The board solves only when every state passes on the same arrangement.
   - The Puzzle tab shows a state selector for previews and a pass or fail mark per state.
   - Reuse the assembly feed-state pattern from `lib/assembly.dart`.
5. Replay the adjustable-pad handoff widget tests for 3.12 and 3.15 at the README’s small screen sizes.

## Phase 4 · Group 4 · Radio and ring loss

Branch `codex/revision-5-radio`.

1. **Rule switch.**
   - Add `RadioLoss.perStep5` and `RadioLoss.perRing10` to `lib/radio_propagation.dart`, with `radioStrength(emitted, distance, loss)`. Ring *k* = ⌈distance − ε⌉ and strength = max(0, emitted − 10k).
   - Give `SignalBoard` and `OpticalLevel` a `radioLoss` field that defaults to `perStep5`, so revision 4 boards are unchanged.
2. **Ring labels.** On `perRing10` boards, label each coverage ring with the strength it delivers.
3. **Joined arrivals.** Today both evaluators keep one arrival per antenna. `SignalBoard.evaluate` stores one delivery per broadcaster–antenna link, and `_receive` in `lib/optical_bay.dart` keeps the best hop. Join every same-channel arrival at an antenna instead. Strengths add, the source becomes *joined* unless it is shared, and other channels are ignored. Guards check the joined total, and a radio pickup forwards it. 4.6 Two Masts, One Feed relies on this rule. Replay every revision 4 board afterwards and record any reading that changes.
4. **Rework revision 4 boards.**
   - Tutorial 09 becomes 4.1.
   - E05 becomes 4.2.
   - E02 becomes 4.4 without its channels and 4.5 with them.
   - E03 becomes 4.9, E07 becomes 4.10, E06 becomes 4.12 and E08 becomes 4.14.

   Author the rest of sections A–D. Retune every antenna minimum.
5. Test both ring boundaries, ring *k* at exactly *k* steps and just beyond it, and the antenna band’s upper limit for 4.3. Test two weak same-channel arrivals passing together, a guard tripped only by the joined total, and an other-channel arrival that changes nothing.

## Phase 5 · Group 5 · Crossing Over

Branch `codex/revision-5-crossing`.

1. Re-home the light-bridge and converter boards from `lib/light_bridge_boards.dart`, `lib/routing_challenge_boards.dart` and `lib/advanced_routing_boards.dart` on `perRing10`:
   - 1.1, 1.9 and 1.6 become 5.1, 5.2 and 5.4.
   - 1.2 becomes 5.5, and 1.3 folds into 5.7.
   - 1.13, 1.14, 1.15 and 1.17 become 5.11–5.14. 1.16 folds into 5.15.
   - 1.19 and 1.20 become 5.17 and 5.19.
   - 1.18 becomes the optional 5.A.
2. Section C uses the radio pickup from phase 0.6.
3. 5.18 Where to Switch must show at least two signatures in one registered insight family, `medium-choice`.
4. **Workbench side path 5.B–5.G.** Re-home the optical case boards 1.21–1.26 and open the path after 5.15. Update the Workbench tutorial copy, the README Workbench section and the Parts guide.

## Phase 6 · Group 6 · Tones

Branch `codex/revision-5-tones`.

1. **Payload.** Extend the delivery payload in `lib/signal_board.dart` and the optical trace in `lib/optical_bay.dart` to carry a tone set. Sources declare one tone, Joins take the union, and every other part copies it.
2. **Parts.**
   - Add the tone filter. It passes only its set tones, with an equal share of the strength per tone.
   - Add the dichroic mirror as an `OpticKind`.
   - Joined arrivals from phase 4 now also compile their tones.
3. **Diagnostics.** Receivers report *noisy* or *incomplete* chords and name the extra or missing tone.
4. **Presentation.**
   - Give each tone a colour, numeral and shape in every symbol set, and an optional pitch.
   - Draw a chord on every live trace.
   - Verify every board with sound and colour cues off.
5. **Tests.** Table-test unions, filters, splits, pads, medium adapters and overlapping broadcasts, including strength per tone.

## Phase 7 · Group 7 · Control

Branch `codex/revision-5-control`.

1. Add Pass, Block and Filter as `SignalDeviceKind` values. Share one rule function between the board Pass and the Workbench interlock.
2. Rebuild 1.27 as 7.5 and 1.28 as 7.17 with the gates placed directly on the board, retuning 7.17’s mast for ring loss.
3. Author the remaining sections. Every feed state needs its own failure check.
4. 7.A accepts either loose primitives or a fitted saved design. Test both.
5. **Workbench side path 7.B–7.E.** It opens after 7.5.
   - 7.B Build a Splitter needs a three-output wired case.
   - 7.C and 7.D are the case versions of 1.27 and 1.28.
   - 7.E Made to Fit needs two fabrication sockets. It is a stretch slot and can ship later.

## Phase 8 · Group 8 · Send and Keys

Branch `codex/revision-5-send`.

1. Build **On Send** for revision 5 boards, the Switch and Relabel primitives, keyed sockets as receiver Filters, note receivers as tone receivers, and the keyed AND gate and Key latch as named compositions.
2. Give group 8 sections and twists in the PRD before authoring, then author 8.1–8.8 and 8.A from the campaign fixtures.

## Phase 9 · Retire the Tutorial and revision 4 group

Branch `codex/revision-5-retire`.

1. Remove `tutorial_picker.dart`, the `requiredLessons` and `practiceLessons` lists, `restartTutorial` and the Tutorial save fields.
2. Turn the title-screen **Tutorial** into **How to play**, opening the Parts guide’s Controls tab with links to the teaching intro slots.
3. Remove the `signalRouting` group, its legacy slots and any board constant no revision 5 slot references.
4. Replace `integration_test/onboarding_test.dart` with a groups 1–3 walkthrough. Update `test/tutorial_walkthrough_test.dart` and `test/tutorial_progress_test.dart`.
5. Rewrite the README play guide and the register’s current-sequence section. Remove revision 4 sections that are no longer playable. Update the PRD *Current build* paragraph.

**Gate.** Full `bin/test`, all integration walkthroughs on iOS and Android, an airplane-mode first launch and relaunch after process termination.

## Phase 10 · Tune and beta

Run the closed beta in two waves. The first wave starts once groups 1–5 pass their playtest gates, since those groups carry the media and the crossings. The second wave adds groups 6–8. Notebook challenges join as they are authored and never gate either wave. In each wave, playtest from a fresh save. Plot median time per slot in order. Confirm difficulty rises through each section, dips at each intro and drops at each group’s intro. Fix outliers, then prepare the closed beta build.

## Later phases

Groups 9–12 follow the same loop after their planned parts are built: data parts, coherent optics, radio links and quantum benches.

- Group 9 needs the Delay primitive and the **On Tick** evaluator. Prototype ticks and Delay loops on a single bench first, and keep the buffer, counter and pulse source as trials until a player can build each one from primitives.
- Before authoring, give each group sections, twists, par measures and *Source* columns in the PRD.
- The hand-authored Station Map campaign starts after group 10’s Dark Port board is playable.

## Risks

| Risk | Mitigation |
| --- | --- |
| The free-grid search becomes intractable with three or more loose parts on larger boards | Place optics only where a beam can reach them, park the rest, use board symmetry and cache traces. Record bounded domains honestly in the register |
| Open boards make the intended insight easy to bypass | The insight classifier fails the build on any off-insight win. Fix with visible geometry |
| Larger boards are hard to read on small phones | 14 × 8 tile cap, zoom, layout checks at 568 × 320 and 150 % text |
| Par feels like pressure | Show par only after the first solve, and never gate progress on it |
| Ticked boards and loops make diagnostics hard to read | Limit ticks to group 9 and later, show each tick on a still screen, and step at the player’s pace |
| Ring loss changes feel arbitrary next to revision 4 boards during the transition | Boards carry their loss rule. Revision 4 boards stay on 5 u per step until phase 9 removes them |
| Content volume of 109 new boards in groups 1–7, including side puzzles | Most new boards are small single-idea fixtures. Author group 1 first, use its playtest results to calibrate section length, and land one section per commit |
| Tones read poorly without colour or sound | Pair every tone with a numeral and a shape, show chords in text, and test with colour and sound cues off |
| Reframes feel like rule changes | Every reframe meets the five fair-reframe conditions in the PRD, including a named seed and a replay of every earlier board |
| Twists feel like tricks | Each twist breaks an assumption the section’s own tests built, and the playtest checks that players try the failing move first |

## Decisions to confirm

1. Radio loss of 10 u per ring. The alternative is 5 u per ring, which keeps current numbers closer but makes thresholds finer.
2. Whether to split group 9 into Data and Timing before it is authored.
3. Whether tone chords should later replace channel numbers, or channels stay as addresses and tones as content, as this revision specifies.

## Progress

- [x] PRD revision 5 and this plan
- [x] First Reflection playable in Light with the new registry, save, Parts par and hints
- [x] Complete the Mirrors section with 1.2–1.4 and its test, twist and review unlocks
- [x] Complete the Splitters section with 1.5–1.9, exact power and a two-branch baffle review
- [x] Complete Two Beams with 1.10–1.12, independent crossings, both mirror faces and summed latch readings
- [x] Complete Alarms with 1.13–1.15, live handoffs and alarm trip recovery in the walkthrough
- [x] Complete Guards with 1.16–1.18, body screening and the Sealed Bay capstone
- [x] Author and verify Light’s optional puzzles and Vale’s Notebook challenges (1.A–1.E)
- [ ] Phase 0 · Foundations
- [ ] Phase S · Crossing slice
- [ ] Phase 1 · Group 1 · Light
- [ ] Phase 2 · Group 2 · Wire
- [ ] Phase 3 · Group 3 · Power
- [ ] Phase 4 · Group 4 · Radio
- [ ] Phase 5 · Group 5 · Crossing Over
- [ ] Phase 6 · Group 6 · Tones
- [ ] Phase 7 · Group 7 · Control
- [ ] Phase 8 · Group 8 · Send and Keys
- [ ] Phase 9 · Retire the Tutorial and revision 4 group
- [ ] Phase 10 · Tune and beta
