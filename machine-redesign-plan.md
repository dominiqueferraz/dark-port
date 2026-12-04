# Dark Port Machine redesign plan

Build a landscape phone puzzle in which the board is running as soon as it opens. A source emits one bit. A sink keeps the next value it needs. Every bit stops there, even after the sink fills. The first design question for the player is spatial. How do you feed a sink when that same sink blocks the way to the next one?

**First appearance.** Use **Paper** for the sheet and **Schematic** for every part drawing. Dark Port is an orbital station. Its illustrated group cards depict the docking hub, coolant circuit, transfer arm and communications array. The watercolour Paper appearance uses separate sprites for each housing, wall, source, sink and token. Ink symbols and simulation feedback stay live. Paper is the current default sheet, and this exact pairing has a [phone rendering baseline](test/goldens/machine/in-line.png). Use it from the picker through the result, including tray previews, hints and the Parts guide. Resolve this appearance locally to Machine so opening the preview preserves the player's saved preferences. Offer appearance selection once the later adaptations are ready.

**Playable catalog.** Play opens **Endless Mode**. Its ten groups contain 90 authored sheets and 18 placeable parts. The local tuning harness replays, compares edits and searches bounded arrangements with the Flutter game’s evaluator. The old 112-board catalog, simulation engines and Workbench have been retired. Bend pauses the machine while speech bubbles guide the first solve. Later sheets introduce unfamiliar equipment on first encounter. Night Watch closes Antennas. The next three groups teach storage, switching and two-input logic. Sum and Carry closes Logic with a half adder. Control teaches opening and closing a Relay and detecting rising edges. Timing aligns arrivals with Delay and Coincidence Gate. Streams interleaves two feeds with Queue. The smaller Route and Loop concept below remains future authoring work. The [active PRD](prd.md) and [register](endless-level-register.md) describe the playable build.

## 1. Establish the rules from the prototype

Use the supplied `machine-proto.zip`. Its `src/rules.js` defines a beat, `src/levels.json` stores the 16 boards and their two reference arrangements, and `src/app.js` shows what a player edit commits. The archive’s rule and level check reproduced its audit when this plan was written. All 15 rule checks and all 16 level checks passed. *Broadcast* and *Standing By* still have hand-built references because the solver only places one receiving antenna.

1. Capture replay fixtures from the JavaScript reference before changing rules. Record the board, stock, placements, orientations, bit cells, directions and values, sink fills, token pickup and finishing beat. Include a rejected arrival, a front-face hit, a branch, an exhausted run and a repeating loop.
2. Implement a pure Dart beat evaluator. Issue one bit per source per run, advance one cell per beat and merge arrivals with identical cell, direction and value. Make sources and walls solid. A sink accepts its next ordered value from any side and consumes every arrival. A Turn or Copy hit from the front stops the bit. Keep drawings, gestures and wall-clock time outside the evaluator.
3. Verify Turn and Copy first so *In Line* can go on a phone early. Complete replay parity for Mirror, NOT, Repeater and Antenna against the remaining fixtures before changing any prototype rule. All six parts are available in the playable prototype catalog. Retain the fixtures when authoring the later groups.

**Verified in the prototype build.** The Dart replays match the recorded beats for both reference arrangements on all 16 boards. Record any proposed rule change separately with a fixture that shows its effect. A bounded search can verify a winning arrangement without establishing its minimum cost.

## 2. Make one sheet playable on a phone

| Work | Observable result on *In Line* |
| --- | --- |
| Reuse the [puzzle console](lib/puzzle_console.dart), [board viewport](lib/board_viewport.dart) and [parts tray](lib/parts_tray.dart). Draw the Machine cells, bodies and symbols using their shared coordinates. | At fit and zoom, the drop preview lands on the cell the player touched. A filled sink still looks solid. The Copy drawing shows both outputs, and the Turn shows its blocked face. |
| Support drag from tray, tap to place, press and drag to aim, tap to rotate, drag to move or remove, Undo and Clear. Track committed edits through the existing history pattern. | A canceled drag leaves the machine running. One committed edit restarts it from the source with empty sinks. Undo restores both arrangement and stock. |
| Run a fixed beat at 2, 3 or 5 beats per second. Draw moving bits, the data token and individual sink slots. Repeat an exhausted run after 0.9 seconds. | Changing speed preserves the sequence. A player can see where a bit stopped, adjust the machine immediately and read a rejection with sound muted. Reduced motion uses discrete steps. |
| Award completion on the beat the final slot fills. Award each optional star independently when its single condition is met on a winning run. | The result opens once. Players can watch the machine with the panel open, dismiss it, rebuild for another star and retain stars from both clears. |

Use the picker, title, result and settings through their normal entry points. Keep the one-sentence goal visible. Teach the controls on Bend and introduce new equipment on first encounter. The Parts guide groups revealed symbols and their rules by category. The illustrated How to play sequence is accessible from the title and from the play screen beside the guide. Later hints can point at an unfinished sink before revealing a part or placement. Ship the English, Brazilian Portuguese and Spanish text together. With five to eight casual players on phones, watch *In Line* for sink obstruction and prototype *Again* for discovery of a sustaining loop. Record the move or hint that made each idea clear.

## 3. Author and validate Route and Loop

| Group | What players discover | Evidence to keep |
| --- | --- | --- |
| **1 · Route** | Open with a bend and a detour around a source. Introduce Copy where an inline sink consumes the original bit. Later sheets change which sink to approach first, where to branch, or which wall forces the approach. | For each sheet, identify the decision its predecessor did not ask for. Replay the obvious blocked route as well as a winning one. Use *In Line*, *Side by Side* and *Narrow Way* as starting fixtures. |
| **2 · Loop** | A source emits once, but a bit can return to a Copy and feed a multi-slot sink repeatedly. The first five sheets teach loop entry, circulation and delivery. From 2.6, require a Route decision on every winning route. | For example, a full sink on the return leg cuts the loop. Record the Route sheet that taught sink solidity and the placement it changes here. Vary callbacks across sheets. Finish with a board that admits several working machines. |

Give each sheet a stable ID, fixture revision, tray, objective, par, data token, progressive hints and stored replays. Reserve a straight stretch for each token and verify that the token replay collects it. Audit the standard, token and challenge solutions for their exact awards. Keep a challenge-only win for every sheet, and record when the token replay earns both bonuses. Use timing to test delivery order, simultaneous reception or a change in feedback cadence. Start with a playable opening batch. Carry sequential unlocks across group boundaries. Each completion star opens the next sheet. Walk the path from a fresh save and after resuming, including the case where a player leaves a difficult sheet unfinished. Bonus stars never gate progress.

Give Machine its own versioned save keyed by stable sheet IDs. Restore the last layout, accumulated stars and unlocks. Test interruption during an edit, background/resume, relaunch and reopening a completed machine. Existing journey progress belongs to the old path. Machine starts fresh and retains language, text, sound and appearance preferences.

Extend the bounded Dart search with pruning for deeper layouts. Replay every completion and star route, reject empty-board clears, and test whether removing a part kind changes par or star feasibility. Compare par with and without solid bodies. Target a lower par with pass-through bodies on at least two thirds of sheets and distinct star and par machines on at least half. Record search bounds and distinguish verified minima from hand-built references. Where the layout supports an efficient shortcut, replay it and the longer clear and record what the player saves. Keep the register, PRD, Parts guide and lesson text together with the fixtures they describe.

**Decision after Loop.** On phones, check whether players can explain which body changed their route and build or recognize a loop in *Again*. Use the PRD’s proposed 80% Route completion target and record hint use and quits by sheet. If players cannot read the obstruction or do not enjoy experimenting with two parts, revise the opening sheets and repeat the playtest before adding content or art.

## 4. Expand the mechanics and replace the existing path

1. Once Route and Loop pass on phones, add **Reflect** (12 sheets, Mirror) and **Value** (14, NOT and ordered values). Follow with **Range** (12, reach and Repeater) and **Air** (14, Antenna). Extend the solver to multiple receiving antennas before accepting Air par values. Use the same Paper/Schematic drawings across every new sheet and every help surface.
2. Run `flutter analyze`, `bin/test` and native walkthroughs on iOS and Android. Check every registered sheet at phone size, large text, reduced motion, muted audio and offline launch. On a mid-range Android phone, profile 40 moving bits against the 60 fps target and check that a drop starts its new run immediately.
3. The cutover to the 16 prototype sheets is complete. Expand the Machine register as new teaching groups become playable and keep existing Machine progress keyed by sheet ID.

## 5. Adapt every theme and symbol set

Begin after the Machine controls, symbols and feedback have passed the phone checks in Paper/Schematic. Reuse the same evaluator, board coordinates, hit areas and replay fixtures throughout. Adapt each appearance to show blocked faces, outgoing directions, bit values, remaining reach, antenna range, open and filled slots, refused bits, token pickup and completion.

| Delivery order | Appearance work |
| --- | --- |
| Standard sheets | Adapt Schematic to **Light**, **Blueprint** and **Aged paper**. Add **Drafting** and **Pictogram** for all four standard sheets, including **Paper**. Review ink, line weights, worn textures and route contrast on each surface. |
| Dedicated looks | Adapt **Glass / Glass parts**, **Night Survey / Survey parts**, **Harbor Workshop / Workshop parts** and **Brass / Brass parts**. Give each part its matching housing and directional marks. Carry feedback into each theme’s own console, tray, guide, picker and result panel. |
| Appearance settings | Restore the full picker after the combinations pass. Standard sheets remember the selected symbol family. Dedicated looks select their own parts and preserve the previous standard choice for the return trip. |

**Done when** the catalog harness renders the opening and solved state of every Machine sheet in all **16 supported combinations** (four standard sheets × three symbol sets, plus four dedicated looks). Review visual baselines for board, controls, tray and guide. Check refusal, filled slots and a branch or loop in motion on landscape phones, including enlarged text and monochrome readability. Switch appearance on a saved machine and verify its layout, finishing beat and earned stars.

**Later content.** The original 104-sheet proposal included 14-sheet Memory and Logic groups. The playable extension has seven Memory sheets, seven Switching sheets and eight Logic sheets. Queue remains a proposal. Admit a part when it changes at least two earlier parts’ uses and has a rule players can explain in one sentence. Every admitted part needs artwork and help across the full appearance catalog.
