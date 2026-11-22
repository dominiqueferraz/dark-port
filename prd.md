# Dark Port · Product requirements

Revision 5 · 21 November 2026 · Based on Dominique Ferraz’s original PRD.

## Product

Dark Port is an offline landscape-only puzzle game for iOS and Android. Players route light, wired signals and radio through station equipment. A solve can bring an antenna online, open a latch or play an ordered set of notes. Players learn each rule by changing a fixture and reading the result.

What makes Dark Port distinct is that each medium has its own geometry. Light travels in straight lines and stops at the first thing in its way. A cable bends around anything but only spans its sender’s reach. Radio fills whole rings, weakens with distance and ignores light-only parts. Each medium crosses an obstacle that stops another. The best puzzles ask where a signal should change medium and how one limited supply of power should be shared. Parts compose: a few primitives with complete rules combine into larger behaviors, as described in the [component model](#component-model). Signals also carry content. Group 2 introduces bits on light beams. Players route and duplicate bits, compute new values with logic gates and send the same data to different destinations in order. Later groups carry the same data across cable and radio.

**Endless is the default game.** Choose **Play** on the title screen to open the puzzle register and resume saved progress. Ship authored puzzles in numbered groups. Each group teaches one medium, one signal behavior or one way of combining media. It explores that idea across many puzzles before the next group adds another. Completed sheets use red ink. The campaign comes later and reuses the tested boards and components for the missing crew story and the Station Map.

**Revision 5.** This revision organizes the first release into seven groups and 179 boards, folds the Tutorial into the group openings and moves most boards to open-grid construction. It adds a learning framework, a composable component model with bit payloads, ring-based radio loss and par scores. The [reimplementation plan](reimplementation-plan.md) sequences the work and lists its checks.

**Current build.** Endless offers 23 **Light** puzzles, 37 **Bits** puzzles and 20 **Wire** puzzles. The level register records their main and side paths. **How to play** opens the Parts guide on Controls. Light and Bits use Parts par. Wire uses Leads par and Cable par on Cable Golf. Workbench offers mixed assemblies with fiber-coupled splitters, a blueprint library and a replayable fabrication lesson. The [level register](endless-level-register.md) records the playable fixtures. The *Source* column names the revision 4 fixture that a revised slot reuses or reworks.

**Bits progression.** Its first lesson opens after Light’s required intros and twists. Wire is group 3 and its stable IDs carry forward. Existing saves with Wire already unlocked keep access. Wire opens after the required Bits intros and twists.

**Status.** *Playable* means the board or part is in the mobile build. *Carryover* means a planned slot reuses a revision 4 fixture largely as designed. *Playable in Wire* flags an existing Wire fixture carried forward to this revision. *Rework* means the slot reuses an earlier fixture with a changed board, tray or rule. *New* means a new board built from playable parts. *Planned* means it needs a part or rule that is not yet playable. *Trial* means a mechanism to test before it graduates to the main path.

## Puzzle design

These principles apply to every authored board. A board that breaks one needs a stated reason in its register entry.

1. **One idea per puzzle.** Each puzzle rests on one insight the player can name after the solve, such as “the mirror’s back face turns the other beam” or “the guard stays dark if the spare half lands in the baffle”. The solver checks that every winning arrangement uses that insight. Many positions may win. Shortcuts that skip the insight are defects.
2. **Construct, don’t select.** Keep as many routing parts movable as possible. Use the tray for loose parts the player should place. Start a loose part on the grid only when its position helps teach the board. Bolt a routing part only when a trigger or alarm requires it to stay in place, and record that requirement in the fixture register. Fixed sources and goal apertures define the routes the player builds. Use authored marks only in an intro puzzle or where a single position is the lesson. Use visible geometry such as a wall, lane or housing to block shortcuts. Board sizes, trays and obstacles should give the player real decisions. A board that can be solved by trying every mark in turn is too small.
3. **Make parts do two jobs.** The strongest boards make one part serve two goals or get in the way of another route. Examples are a mirror with two working faces, a beam that crosses the best broadcaster position, a part body that screens a guard and one feed shared between cable and radio.
4. **Readable numbers.** A player should be able to predict a reading from the board without a calculator. Use sources of 100 u, 120 u or 60 u, shares of ½, ⅓ and ¼, and whole-ring radio loss. Use exact readings or wide bands. Use a narrow band only when arithmetic is the lesson.
5. **One new thing per board.** A board adds at most one new part, rule or constraint type to what the player already knows. If a design needs two new things, it becomes two boards. Bits has 31 main boards so routing, logic and ordered sends each get their own sections.
6. **Every board asks for a new decision.** A board must ask the player to decide something the previous board didn’t. A mirrored, shifted or reskinned layout of the same decision is not a board: fold it into its neighbor. Teaching one thing at a time does not mean one board per variation.
7. **Complexity budget.** Count a board’s active ideas: each part type the solution needs and each constraint type in play, such as approach, exact power, alarm, guard, reach, wall, channel or feed state. An intro uses at most two, a test or twist three, a review four and a group capstone five. Chunked ideas count as half, as described in the [learning framework](#learning-framework). An intro has one or two goals, and a capstone at most four. A board over budget is split.
8. **New idea, test, twist, grow.** Every section runs this loop, and the [learning framework](#learning-framework) sets how ideas recur and reframe across sections. An **Intro** shows one new rule with one safe change. Up to three **Test** boards each show a different consequence of it, adding no parts. A short section may go straight from its intro to the twist when the intro already exercised the rule. At least one **Twist** breaks an assumption the section has just built. Its row names that assumption as “Breaks …”, and the board’s plausible first move is the one that fails. A **Review** grows the idea by combining it with the section’s earlier boards. The group **Capstone** grows it further, combining the group’s sections and earlier-group ideas that players have already rehearsed on its path. A group’s final section may skip its intro when it adds nothing new.
9. **Goals, not solutions.** The objective states what must be true at the end. The Hint dialog starts with the goal and any star requirements. Tap **Show hint** to reveal guidance, then **Next hint** to see more. Hint level 1 points at the relevant part or reading. Level 2 names the rule. Only level 3 describes the move. Never name the trap in the brief.
10. **Robustness boards.** Some boards check one arrangement against several feed states or sends. Bits checks several input pairs or ordered sends on one optical layout. Wire and Control apply the same idea to which feeds are present. Send and Keys applies it to keyed sends.
11. **Act on the diagnostic.** Every board makes at least one component’s rule matter through placement, orientation, wiring or configuration. Give the player a short objective and a diagnostic they can act on, whether the obstacle is a concrete shield, a cable detour, a wrong mirror diagonal or a signal that arrives too weak. Use shared parts, limited stock, exact strength bands and protected endpoints only where they change the winning solution.
12. **Compose, don’t special-case.** A new behavior enters as a primitive or a named composition of primitives, never as a part with a one-off rule. Every board can be solved with the parts on the board. The Workbench is an optional, reusable way to package a combination.
13. **Minimum fixture.** Issue the fewest components that support the registered goals, distinct solutions, par and teaching checks. Every part needs a job, though a part can be a decoy whose job is a plausible wrong route.

## Learning framework

Combine familiar rules as soon as players can use them. A new part can have a short introduction, then the main path puts it into a route where an earlier rule changes the winning move. In Bits, 2.3 Send Again uses a familiar mirror to cut the input after storing a bit. The stored bit still reaches its destination on Send. 2.4 Copy Light teaches two simultaneous deliveries. Packing, gates and ordered sends build on those actions.

Power develops across **Light → Bits → Wire**. Light establishes fractions, strength bands, added arrivals and live alarms. Bits revisits fractions and joined arrivals with a second reading for data, then contrasts splitting with powered copies. Wire transfers those rules to sockets, where output count sets each share, pads take off a fixed amount and a live handoff must stay in band at every edit.

The player gets stronger by understanding more, not by collecting tools. A solved idea becomes something the player can use without thinking, later boards use it in new contexts, and later layers show what it implied all along. The framework has four parts. The first three apply to every Endless group. The fourth belongs to the campaign.

### 1 · Chunking

Experience lets a player handle more steps with less working memory, so a familiar idea costs less than a new one. The [complexity budget](#puzzle-design) counts an idea fully in its own group. After it has appeared in two callbacks it counts as half. It never counts as zero, so boards stay readable. A later board can therefore ask for more steps without feeling harder, as long as only one of them is new. Hint text stops re-explaining an idea once it is chunked. Hint level 2 can still name it.

#### Checking the difficulty ramp

Grade the reasoning required for a first clear on the route a player can actually unlock. Use five bands from guided action, single inference and linked decisions through a multi-step plan and synthesis. Consider the starting arrangement, the brief, the rules the player has already rehearsed, the choices they need to make and any order they must preserve. Record the grade separately from the board’s par and the component budget.

Review every playable main and side board. Grade a bonus or par route separately when it asks for a different decision, such as the lower gap in Long Way Round or the shortest circuit in Cable Golf. Walk the required route from a fresh save and try the permitted skips. A section can reset to one guided action before building to a twist and review. If a required board jumps ahead of practice, move the practice forward or simplify the starting fixture. Light teaches one split before quarter shares. Bits teaches copying a branch and selective inversion before asking for a four-lane word.

### 2 · Callbacks

A callback is a board in a later section that needs an earlier insight in a new context. Portal reintroduced its fling move after playtesters forgot it, and spaced, mixed practice is a standard learning technique. Its benefit is not universal, so the rules below limit where mixing happens.

- **Schedule.** After its own section, each idea returns in the next section, then in the next group whose media allow it, then at least once more before the first release ends.
- **Where.** From group 2’s second section on, every section has at least one Test, Review or Capstone that is a callback. An intro can reuse a familiar action to demonstrate its one new rule. Keep a separate callback in the section’s practice so the player applies the earlier idea independently.
- **Role.** The earlier insight is needed but is not the hard part. The section’s new idea stays the focus, and the callback counts at its chunked weight.
- **Retrieval, not a reminder.** The brief does not re-explain the earlier idea. The diagnostic names what failed, as everywhere else.
- **Ledger.** The level register keeps a ledger listing, for each taught idea, the boards that use it. An idea with fewer than two callbacks is a candidate for cutting, since few ideas used in many puzzles beats many ideas used once.
- **Playtests.** When a player fails a callback because they forgot the idea, add an earlier, easier callback. Don’t add a hint.


| Group | Calls back to |
| --- | --- |
| 2 · Bits | Group 1: directional approaches from 2.3 and baffles from 2.4, shared apertures in 2.5–2.7, both mirror faces at 2.10, live alarms at 2.14, and guard avoidance at 2.21 |
| 3 · Wire | Group 1 baffle detours, approaches and splitters. Group 2 lit zero, plain light and branch inversion. Pickups unlock cable power at 3.17–3.19. Wired live handoffs follow in 3.24. |
| 4 · Radio | Group 3: reach, splitting, pads and trunk leads |
| 5 · Crossing Over | Groups 1, 3 and 4: approach, both faces, alarms, guards, cable reach and radio coverage |
| 6 · Control | Group 2 bit matching, gates and input cases, group 3 live handoffs and pads, group 4 guards and group 5 pickups |

### 3 · Fair reframes

A reframing twist shows that an earlier rule always had a consequence the player hadn’t needed yet. Good puzzle games keep the rules fixed and revise the player’s understanding of them. The Witness’s environmental puzzles were visible from the start, and Baba Is You’s rules are always on screen. A reframe that feels like a rule change breaks trust, so every reframe must meet all five conditions:

1. **Latent.** The consequence follows from rules the game has already shown in full. The evaluator implements every rule from the first board, so a later group reveals behavior. It never switches behavior on.
2. **Seeded.** An earlier board, the *seed*, shows the consequence happening where it is harmless or helpful. The reframe’s row names its seed. A player who replays the seed afterwards sees that the clue was there.
3. **Diagnosable.** When the reframe bites, the diagnostic names the cause in the board’s own terms, such as *Bit conflict · Laser A carries 0, Laser B carries 1*.
4. **Retroactively consistent.** No earlier registered solution stops working. Tests replay every earlier board on the current evaluator after each rule change.
5. **Then ordinary.** After the reframe, the following boards use the consequence on purpose. It stops being a surprise and becomes vocabulary, with its own callbacks and chunking.

A *consequence twist* inside a section breaks an assumption that section’s own tests built, and needs no seed beyond those tests. A reframe retrieves an earlier rule and must name a seed. Use a required seed or provide a required rehearsal of the same rule. Each group from 3 on contains at least one reframe.


| Reframe | Seed | What the seed showed |
| --- | --- | --- |
| 2.6 Conflicting Light | 2.5 Same Bit Twice | Two agreeing arrivals add power and preserve their bit. 1.12 shows optical power addition earlier. |
| 3.9 Close but Walled | 1.2 Around the Baffle | A blocker forces a longer route |
| 4.7 Deaf Antenna | 3.1 Patch Lead | Every reading names its channel |
| 5.3 Dark Pickup | 3.6 Dead Relay | A legal lead carries nothing until its sender has a feed |
| 6.13 Joined Keys | 3.24 Keepalive | Mixed sources read as joined during the handoff. The final source check accepts Beacon alone. |
| 6.16 Padded Enable | 3.23 Bench Pad | The lesson preview shows the pad take a test feed down to zero. |

#### Discovery and payoff

Start a twist with a plausible move the player can justify. Show which part of that move worked and where it failed. The near feed in Close but Walled is a reasonable first choice. Draw its rejected detour beside the measured length and reach so the player can see why the farther feed works. In Conflicting Light, hold the 200 u reading constant so the bit conflict is the visible difference. Use Same Bit Twice as the required rehearsal for joined arrivals.

Give the player a moment to see the insight work. In Both Faces, one mirror serves both routes. In Own Shadow, the beam stops at the mirror housing and the guard goes dark. In Send Again, the saved bit travels after the input goes quiet. Let that delivery land before showing approval. In Send to One, let an early A send succeed. When the player edits the B route, explain that the edit cleared the accepted sequence. Set the goal in the brief and reveal the explanation through the board and progressive Hint. Dark Is Missing and Compare Copies ask for a lit zero. The gate inputs and output let the player work out how to get it.

Place optional discoveries where the player can apply a recent idea. Borrowed Reach opens after Two Rooms while the player is thinking about how to cross a gap. Mirror Register follows Audit Pair. Use later Notebook challenges for a new decision with familiar parts. Live Handoff builds on Live Copy by making the player transfer the live alarm before diverting the bit beam.

### 4 · Mastery remixes · campaign

Harder remixes of familiar boards, in the style of Celeste’s B-sides and Mario’s special worlds, are reserved for the campaign. There they can reuse Endless geometry with tighter limits and later layers. Endless uses Vale’s Notebook challenges to combine ideas from two groups on new boards. Place them at the point where players have rehearsed the ideas they need.

## Component model

Dark Port grows by composition. A small set of primitives with complete rules combine into larger behaviors, so later puzzles ask for a behavior and the player assembles it from parts they already understand. The game is still a puzzle game with authored boards. Each group introduces a few parts, the campaign issues them as kit, and every board can be solved with the parts it issues. Composition shapes what new parts are and how they combine. It does not require the player to design parts.

### One signal, one port model

- **Signal.** Every delivery has the same fields: strength, channel, source and payload. Group 2 introduces one optional bit per line. Light can also carry strength alone. Coherent benches add phase. A part reads signals at its inputs and writes signals at its outputs.
- **Media move signals between ports.** Light, cable and radio are three ways to carry a signal from an output to an input, each with its own geometry. A part’s ports are optical apertures, wired sockets or radio antennas. Media adapters join them: the light emitter (cable to light), the light pickup (light to cable), the broadcaster (cable to radio), the converter (light to radio) and the radio pickup (radio to cable).
- **Receivers can forward.** Any goal receiver can be authored with an output that forwards what it accepted. A latch can open a door and also pass its reading on. The radio pickup is the radio version of the light pickup. A rejected reading is never forwarded.
- **Arrivals at one input join.** Where an antenna, aperture or input takes multiple arrivals on its accepted channel, strengths add. The source is *joined* unless all arrivals share a source. A guard measures the joined strength and a pickup forwards the joined delivery when it accepts. Other channels are ignored at that input. See [Bit payloads](#bit-payloads) for data agreement and conflict. 1.12 teaches optical addition, 2.5–2.7 teach data agreement and 4.6 applies addition to radio.
- **Only powered parts create strength.** Lasers, transmitters and powered parts with their own supply, such as the packet repeater and the trial amplifier, are the only sources of new units. Every other part preserves, divides or removes strength.

### Primitives

| Primitive | Rule | Current parts that already are it | First taught |
| --- | --- | --- | --- |
| **Route** | Carries a signal unchanged. Light turns at a mirror, cable spans the sender’s reach and a relay restarts reach. | Mirror, patch, shielded and trunk leads, relay | 1.1, 3.1, 3.5 |
| **Split** | Divides strength equally across its outputs, used or not, in every medium. Copies channel, source and payload to each output. | Optical splitter (two outputs), wired two-, three- and four-way splitters, fan-out. The half-power filter is a two-way split with one output sealed. | 1.5, 3.20 |
| **Pad** | Subtracts its loss, stopping at zero. | Attenuator, 25 u pad | 3.23 |
| **Join** | Adds strengths. Different input channels clash and the output stays quiet. Matching channels use the shared arrival rule for source and payload agreement. | Alarm blocker inputs. Two incoherent beams entering one aperture or same-channel broadcasts at one antenna also join. | 1.12, payload 2.5–2.7, wired alarm blocker 3.24 |
| **Pass** | Forwards input A unchanged while input B carries any strength. B is absorbed. | Workbench interlock | 6.1 |
| **Block** | Forwards input A unchanged while input B is quiet. | New | 6.6 |
| **Filter** | Forwards a delivery only when the authored channel, source or exact payload matches. Otherwise it stays quiet with a mismatch diagnostic. | Keyed socket, source-keyed converter, data matcher | Payload 2.1, channel and source 6.10–6.11 |
| **Match a word** | Checks four separate bits on the same evaluation in lane order. | Four-lane word matcher | 2.8 |
| **Invert** | Complements one delivered bit. | NOT gate, shown as a bit inverter | 2.11 |
| **AND** | Takes two valid bits on separate inputs and emits `1` only when both are `1`. The other valid input pairs emit `0`. | Powered AND gate | 2.22 |
| **XOR** | Takes two valid bits on separate inputs and emits `1` when their values differ. Equal values emit `0`. | Powered XOR gate | 2.25 |
| **Store and replay** | Automatically captures valid data while powered and emits a copy on each Send. | Powered optical register | 2.3 |
| **Switch** | Sends its whole input to output A or output B according to its lever. The other output is quiet. | Optical selector, then wired selector switch | 2.28, wired 7.1 |
| **Relabel** | Forwards a signal with a new channel. | Planned channel converter | 7.7 |
| **Delay** | Outputs on tick *t + 1* what reached its input on tick *t*. | New, for ticked boards | 8.9 |

Coherent optics keep their own merge rule in group 9. Where coherent beams meet at a splitter, amplitudes combine instead of strengths adding.

**Complete rules.** Every pairing of an output and an input either delivers by these rules or is refused with a stated reason. No combination is undefined. Boards without a Delay evaluate once per commit or explicit action and reject live propagation cycles with a *loop* diagnostic. Boards with a Delay are ticked. **Step** advances one tick, and a loop is legal only when it passes through a Delay.

### Named compositions

Some issued parts are compositions with a name, a compact symbol and a campaign kit slot. Each must behave exactly like its composition. The Parts guide can open the symbol to show the primitives inside. A puzzle can issue either the named part or its primitives.

| Named part | Composition |
| --- | --- |
| Alarm blocker | Join into a receiver with a 25–35 u band that forwards while accepted |
| Keyed AND gate | Filter A into a Pass whose control is Filter B, then a Relabel to `KEY` |
| Key latch | Receiver with a `KEY` Filter |
| Radio repeater | Radio pickup into a broadcaster or directional converter |
| Radio transceiver | Broadcaster and radio pickup in one housing with a mode lever |
| One-packet buffer | A Join feeds a powered Delay loop that captures into an empty slot, and a Pass gate releases the word · Trial |
| Arrival counter | Chain of Delay loops · Trial |
| Pulse source | Delay loop with a Block that cuts each slot · Trial |
| Half-power filter | Two-way split with one output sealed |
| Powered repeater | Check for valid data, split to two outputs and regenerate each copy at its port’s configured strength |
| OR gate | Two input inverters feeding AND, then one output inverter. First built from loose parts in Either Input |

New behaviors enter the game as primitives or named compositions. A rule that can’t be expressed this way needs a stated reason in the PRD before it is built.

### Workbench

The Workbench is an optional tool, not a requirement. A player can package any combination of primitives into a case, save it as a blueprint and fit it on any board whose ports match. A fitted case behaves exactly like its contents. Main-path boards never require the Workbench. Fabrication puzzles form Workbench side paths in groups 5 and 6, and some main boards accept a saved design as a shortcut. Cases inside cases are planned. In the campaign, saved blueprints join the kit alongside the issued parts as a bonus.

## Achievements

Open **Achievements** from the title screen. List every available achievement with its icon, condition and earned or unearned status. Board-specific achievements also appear beside the board’s score marks in a small box inside the upper-left of the playing area. An earned icon fills with the sheet’s stamp color. Tap it to read the condition and status.

Grant credit from committed play and read it from local progress. Undo, replay and Reset preserve achievements earned in this save. Add catalog entries when their qualifying events can be verified.

| Achievement | Kind | Condition | Status |
| --- | --- | --- | --- |
| First Signal | Progress | Solve any Endless puzzle. | Available |
| Open the Bay | Group progress | Complete **1.13 The Interlock** with the Alarm live after every edit. | Planned |
| Group Complete | Group progress | Complete every main puzzle in a group. One award per group. | Planned |
| On Par | Efficiency | Meet par on every main puzzle in a group. One award per group. | Planned |
| Carrier Handoff | Discovery | Complete an Endless puzzle that needs a successful optical-to-radio conversion. | Planned |
| Made to Fit | Workshop | Complete two distinct authored puzzles while using the same saved blueprint. | Planned |

## How to play

**How to play** opens the Parts guide’s **Controls** tab. Start playing from **Play → Light** at **1.1 First Reflection**. Each Light and Wire intro opens a teaching bubble over the board on the first visit. Tap **Start lesson** to begin. Hint and the Parts guide are available during play and replay. Workbench keeps its hands-on tutorial inside the Workbench.

The revision 4 Tutorial lessons are carried forward as teaching puzzles in groups 1, 3 and 4. Keepalive introduces the wired alarm panel in a first-visit bubble before the handoff. Each Bits intro uses the same first-visit bubble pattern as Light, with its goal and one action to try.

| Revision 4 lesson | Revised slot |
| --- | --- |
| 01 First reflection | 1.1 First Reflection |
| 02 A divided beam | 1.6 A Divided Beam |
| 03 The interlock | 1.13 The Interlock |
| 04 Patch Lead | 3.1 Patch Lead |
| 05 Split Ratings | 3.20 Split Ratings |
| 05A Four-way fan-out | 3.E Four-way Fan-out |
| 06 Bench Pad | 3.23 Bench Pad |
| 07 Keepalive | 3.24 Keepalive |
| 08 Test Line | 3.25 Test Line |
| 09 Antenna Test | 4.1 Antenna Test |

Each intro puzzle keeps its lesson’s teaching fixture and completion check, recorded in [Appendix F](#appendix-f--revision-4-tutorial-and-signal-routing-catalogue), unless its revised row says otherwise.

## Endless mode

### Navigation and progress

- **Title → Play → Endless groups → group puzzles → board.** Groups form a horizontally scrolling linked path of numbered squares. A group opens a puzzle path using linked boxes and connectors. Optional puzzles branch below the main path.
- **Numbering.** Show the group and slot on the path and the drawing, such as **1.1** or **4.10**. Side puzzles use the group and a letter, such as **2.A**, and branch from their parent puzzle. Every puzzle belongs to a numbered group. Stable board IDs carry saves and never change with numbering. Campaign chapter references in this document are written as *campaign 3.1* and are never shown in the game.
- **Unlocking.** Unlocks follow what each board assumes, then leave choice among the practice boards.
  - **Sections.** A section opens with its intro alone. Solving the intro opens its tests together. A twist opens once the intro and at least one test are solved, so the assumption it breaks has had time to form. In a section with no tests, the twist opens after the intro. A review opens after its twist, with at most one unfinished test in that section.
  - **Dependencies.** Ensure a player reaches a reframe after its seed or a required rehearsal of the same rule. A required callback also needs prior teaching on the routes that reach it. Add an explicit prerequisite where section unlocks would let the player skip that teaching. Quarter Shares follows Half Power, and Two Branches, Two Bends follows Quarter Shares.
  - **Next section.** It opens when the current section’s intro and twist are solved, plus all but one of its other boards.
  - **Group capstone.** It opens when every intro and twist in the group is solved, plus all but two of its other main boards.
  - **Next group.** It opens when every intro and twist of the current group is solved. Tests and reviews can be left for later, so a stuck practice board never blocks progress. A stuck teaching board is helped by progressive Hint, never skipped.
  - **Early sections.** A section that needs only earlier groups can open before its own group does. Group 5’s light-bridge section, 5.1–5.4, needs only light and cable. It opens once Wire’s required intros and twists are solved, alongside Radio.
  - **Side puzzles.** An optional puzzle opens when the main puzzle it branches from is solved. A Workbench side path opens after the main board its first row names, and each of its boards opens the next. Vale’s Notebook challenges generally open from the group capstone. Wire branches from Two Rooms and Mixed Leads. Live Handoff also needs Live Copy. Side puzzles never gate a section or a group.
- **Group shape.** Groups 1–6 use sections of three to five main boards. Most have 15–20 main boards in all. Bits has 31. Wire has 19 playable main boards and six more planned for wired strength and handoffs. Groups 7–11 get sections before they are authored. Each section explores one sub-idea through the loop in [Puzzle design](#puzzle-design): intro, tests, twist and review. The group capstone ends the last section and combines the ideas that the group has already rehearsed. Split Dispatch combines the two skills introduced in the pickup section with the earlier Wire lead lessons. Difficulty rises gently through each section, dips at each new intro and drops at the next group’s intro. Each section introduces at most one new part or rule. The Bits opening teaches bit readings, then introduces automatic capture and sending with loose mirrors in 2.3. Keepalive uses the alarm blocker to apply the same strength addition and live handoff rules already taught in Light and Bits. Side puzzles branch off the path where their ideas belong:
  - up to four **optional** puzzles, such as par puzzles or alternate solutions;
  - a **Workbench** side path in groups 5 and 6, where cases first fit;
  - three **notebook challenges** after the capstone. Wire’s Borrowed Reach opens at Two Rooms. Long Corridor and Two Exits open at Mixed Leads. From group 2 on, each combines the group just finished with an earlier one and names both. They have no intro, are held to the capstone budget and are authored with each group’s playtest.
- **Teaching order.** Each puzzle opens directly to its board. A main puzzle may assume only rules taught earlier in its group, in an earlier group or in its own brief. Optional puzzles may assume anything taught on the main path before them. Keep the Workbench lesson available from the first fabrication board.
- **Standalone fixtures.** Issue required parts, leads and loaner blueprints on the board. Give Dispatch Code its header and Dark Port its channel, header and optical targets. Keep campaign discoveries separate from Endless completion.
- **Saves and replay.** Save by stable board ID and fixture revision. A completed board reopens from its initial layout for replay. Revision 5 uses `journey-v14.json`. Loading that file keeps registered Light, Bits and Wire boards, best scores, hints, discoveries and Workbench designs. Earlier save versions have separate files.

### Scoring

- **Completion.** The first committed solve earns one star and stamps the board **APPROVED**. Saved completions count toward this star.
- **Par.** Each board declares one par measure. **Parts** counts loose parts that carry, turn or stop a live signal in the solved arrangement. **Leads** counts installed cables. **Cable** measures their total length, and **Spare power** is defined below. Par is the solver’s minimum for that measure, so at least one solve can reach it. A board may show a second measure for information. The declared measure alone determines the star. Hint shows the player’s best next to the target. Meeting or beating the target earns a par star. Par never blocks progress.
- **Spare power.** Total source output less the strength absorbed by terminal receivers, which are receivers that don’t forward. Declare it only on boards where strength is conserved: no radio, since coverage delivers to every antenna in range, and no forwarding receivers, whose readings pass on and would count twice. Joins and splitters conserve strength and are allowed.
- **Bonus stars.** Give an extra star for an authored route that asks for a materially different decision. Examples include the service gap in Long Way Round, Night Lights’ balanced and cascade routes, and Service and Inspection’s three lead types. A qualifying first solve can earn both the completion star and a bonus. Hint lists each condition separately from the instructions. Edit order, repeat solves and unused parts earn no extra stars. The level register records each playable board’s qualifying routes.
- **Star display.** Show completion, par and bonus stars together on the puzzle path and on the board in a compact box. Start at its upper-left corner and use clear space if a live route crosses that corner. Hint labels the stars in that order and explains how to earn each one. Tapping the box opens Hint, including after a solve.

### Slot catalogue

The tables below specify revision 5. Main roles are **Intro**, **Test**, **Twist**, **Review** and **Capstone**, following the loop in [Puzzle design](#puzzle-design). Side roles are **Optional**, **Workbench** and **Challenge**. *Source* names the current fixture by its revision 4 slot or Tutorial sheet, as listed in [Appendix F](#appendix-f--revision-4-tutorial-and-signal-routing-catalogue). Every row states the goal and the idea it tests. The register will record each board’s insight, par values, failure checks and solver proof when it is authored.

#### Group 1 · Light

**The rule.** Light travels straight until something turns or stops it. Beams pass through each other. Both faces of a mirror turn light 90°. A splitter sends half straight and turns half. A latch adds the light entering its marked opening. Every part body, housing and baffle is in the way, including the player’s own parts. A split always spends both shares, and an alarm must stay live through every edit.

**Section A · Mirrors.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 1.1 | **First Reflection** | Intro | Light the latch with one mirror. Both diagonals turn the beam, and only one turns it toward the latch. | Playable rework · Tutorial 01 |
| 1.2 | **Around the Baffle** | Test | Two mirrors take the beam below a baffle and up into the latch. Three crossing rows work. | Playable · new fixture |
| 1.3 | **Back Door** | Twist | Breaks “any beam that reaches the latch lights it”. The latch faces away, so overshoot it and come back. | Playable · new fixture |
| 1.4 | **Long Way Round** | Review | Use three mirrors to reach the latch. The upper route threads between the baffles. A bonus route turns down first to use the lower service gap. | Playable · new fixture |

**Section B · Splitters.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 1.5 | **Straight and Turned** | Intro | Two latches, one splitter, no mirror. Find the spot and turn that send each half home. | Playable · new fixture |
| 1.6 | **A Divided Beam** | Test | Light two latches with one loose splitter and one loose mirror. A mirror placed first takes the whole beam, so split first. | Playable rework · Tutorial 02 |
| 1.7 | **Half Power** | Twist | Breaks “lit is enough”. The latch needs exactly 50 u, and the starting mirror supplies 100 u. | Playable · new fixture |
| 1.8 | **Quarter Shares** | Test | Opens after Half Power. Deliver 50, 25 and 25 u. Halve the turned branch to keep the straight one at 50 u. | Playable rework · optical part of 1.16 |
| 1.9 | **Two Branches, Two Bends** | Review | Opens after Quarter Shares. Take both halves around opposite ends of one baffle. Split before the baffle closes the lower lane, then bend each branch into its latch. | Playable rework · 1.10 and 1.12 combined |

**Section C · Two beams.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 1.10 | **Crossing Lanes** | Intro | Turn the second beam into its latch after it crosses the first beam. Placing the mirror at the crossing intercepts both beams. | Playable · new fixture |
| 1.11 | **Both Faces** | Twist | Breaks “a mirror serves one beam”. Turn opposing 100 u and 50 u beams into their respective latches with a single mirror. The other diagonal swaps the readings. | Playable rework · 1.11 |
| 1.12 | **One Mirror, One Splitter** | Review | Center the splitter and mirror on their respective beams so two parallel 50 u beams enter one latch. The remaining half feeds a second latch. Two beams in one aperture add. Conflicting Light retrieves the same addition rule after Same Bit Twice rehearses it. | Playable · new fixture |

**Section D · Alarms.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 1.13 | **The Interlock** | Intro | Branch the alarm’s own beam to light both latches while the Alarm stays lit after every edit. | Playable · Tutorial 03 |
| 1.14 | **Hold the Line** | Twist | Breaks “only the final layout matters”. Transfer the alarm to the 50 u laser before turning the 100 u laser to the latch. | Playable · new fixture |
| 1.15 | **Alarm Watch** | Review | Stage a split, hand off the alarm, then divert the original feed. The split also supplies a 25 u latch. | Playable · new fixture |

**Section E · Guards.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 1.16 | **Keep It Dark** | Intro | Both latches start at 50 u. Redirect the spare half that lights the guard. A lit guard blocks completion and the player can keep editing. | Playable · new fixture |
| 1.17 | **Own Shadow** | Twist | Breaks “parts are only for steering”. A mirror’s housing screens the guard where the beam passes outside its reflecting face. | Playable · new fixture |
| 1.18 | **Sealed Bay** | Capstone | Hand off the live alarm, satisfy the 50 u and 100 u latches, and route the spare half past the guard. | Playable · new fixture |
| 1.A | **Four Lamps** | Optional | Split both halves of one laser to feed four 25 u latches. Opens after Quarter Shares. | Playable · new fixture |
| 1.B | **Hall of Mirrors** | Optional | Reach a far corner through four baffles using three of the four mirrors. Opens after Long Way Round. | Playable · new fixture |
| 1.C | **Return Signal** | Challenge | Turn both opposing beams with one mirror and extend the stronger route with a second turn. | Playable · Vale’s Notebook |
| 1.D | **Spare Quarter** | Challenge | Move the second split to a clear row because both sides of the starting row light a guard. | Playable · Vale’s Notebook |
| 1.E | **Dark Handoff** | Challenge | Transfer the live alarm and then divert the original feed to clear the guard. | Playable · Vale’s Notebook |
| 1.F | **Spare Power** | Optional | Opens after One Mirror, One Splitter. Feed a 50–75 u latch and an exact 25 u latch from 100 u. Recover the spare quarter at the first latch for par. Par: Spare power. | New |

All three Vale’s Notebook challenges open after Sealed Bay.

#### Group 2 · Bits

**The rule.** A lit beam can carry one bit, `[0]` or `[1]`. A four-bit word uses four separate lanes in order. Darkness, light with no data and a delivered zero have distinct readings. Mirrors preserve the bit. A two-output splitter propagates one copy on each output and divides strength. A powered repeater produces two copies at full output strength. A logic gate changes a bit, or computes one bit from two separate inputs. A selector sends one bit to different destinations across successive sends. The opening teaches matchers and storage. Copy Light and Branch Out establish how one bit reaches several places. Later puzzles build new values by choosing which copies to invert and where to send them.

**Section A · One bit.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.1 | **One Bit** | Intro | An editable source sends `1` along a fixed route to a matcher expecting `0`. Tap the laser. The new bit travels along the beam at the same signal strength and the matcher fills its circle when it accepts the zero. | Playable · optical adaptation of campaign 6.1 |
| 2.2 | **A Lit Blank** | Test | Steer one of two equally strong beams into a matcher that expects `0`. The plain beam reads **No data** and leaves the matcher’s ring open. Turn the beam labelled `0` into the same opening to pass. | Playable |
| 2.3 | **Send Again** | Twist | Breaks “once the source goes quiet, its bit is gone”. One loose mirror starts by feeding `0` into an unpowered register. Turn the second mirror to feed the power jack and capture the bit automatically. Cut the data route by moving or turning its mirror, then tap the register to send its saved `0`. The remote matcher must accept while the register’s data input is quiet. Callback to 1.1. | Playable |
| 2.4 | **Copy Light** | Review | Split a 100 u beam carrying `0` so both 50 u branches show a complete `[0]`. Send the straight copy into the near aperture and turn the second copy around a baffle with a mirror. A mirror first takes all the power and leaves one matcher quiet. Callback to 1.6 and 1.9. | Playable |

**Send Again fixture.** The register’s output already faces the remote matcher. Two loose mirrors start on the data and power lanes. The first-visit instruction explains automatic capture and shows where to tap to send. For Parts par, return both mirrors to the tray after capture and send from the unpowered register.

| Player action | Data input | Power | Stored value | Remote matcher |
| --- | --- | --- | --- | --- |
| Open the board | `[0]` | Off | Empty | Quiet |
| Turn the power mirror | `[0]` | On | `[0]` | Quiet |
| Return both mirrors to the tray | Quiet | Off | `[0]` | Quiet |
| Tap the register to send | Quiet | Off | `[0]` | Accepted `[0]` |

**Section B · Shared arrivals.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.5 | **Same Bit Twice** | Intro | Use the loose mirror to turn a second `1` into a matcher. Two agreeing arrivals add their strength and still read one bit, `1`. The slashed disk becomes solid at 200 u. | Playable |
| 2.6 | **Conflicting Light** | Twist | Reframe, seed 2.5 and callback to 1.12. Breaks “reaching the right total is enough”. A second beam carrying `1` makes the `0` matcher bright enough and causes a conflict. Move the shared mirror from the `1` feed to the plain beam. The plain share restores the same total strength while preserving the zero. Callback to 1.3. | Playable |
| 2.7 | **Shared Supply** | Review | Two matchers need different bits and more power than their own beams supply. Position one splitter so the straight and turned plain shares enter their marked openings alongside the labelled beams. The wrong turn boosts only one matcher. Callback to 1.5, 1.12 and 2.6. | Playable |

**Section C · Branch and return.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.8 | **Branch Out** | Intro | Start with a one on the straight branch. Turn the second splitter so one of the first copies supplies two more matchers. Each outlet carries one bit with its own share of strength. | Playable |
| 2.9 | **Wrong Lane** | Twist | The lower lane delivers a one at 100 u. Its matcher needs a zero at 50 u. Split the upper zero and use the second copy to replace the lower reading while leaving the first copy on its own route. Callback to 1.7 and 1.10. | Playable |
| 2.10 | **Audit Pair** | Review | Two separate bit feeds approach a shared mirror from opposite sides. Turn the one and the lit zero into their matchers with both faces of the mirror. The other diagonal swaps their readings at equal strength. Callback to 1.11 and 2.2. | Playable |

**Section D · Invert.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.11 | **Bit Inverter** | Intro | Turn a fixed `0` beam into the marked input of a bolted inverter with one mirror. Its aligned output feeds the matcher with `1` at the same strength. | Playable |
| 2.12 | **Before or After** | Test | Send `0` to one matcher and `1` to the other from a single fixed `0` source. The straight half fits the local aperture. Turn the other half into the inverter to feed the remote matcher. Inverting before the split sends `1` to the matcher that needs `0`. Callback to 1.6 and 2.4. | Playable |
| 2.13 | **A Quiet Input** | Twist | Breaks “an unlit input counts as 0 and inverts to 1”. The inverter aimed at the matcher starts quiet. Move and turn it to accept the incoming `0`, then use a mirror at the corner to turn its output toward the matcher. | Playable |
| 2.14 | **Audit Register** | Review | Keep the one feeding the alarm live through every edit. Split the branch again for the recorder and the audit matcher. Invert only the upward copy. Turning the full beam first trips the alarm. Callback to 1.13, 1.15 and 2.12. | Playable |

**Section E · Build a word.**

Start word-building boards with one or two seed bits. Make the player decide which copies share a path when a tool changes their value. Keep every routing part loose. In Only One, show a working copy branch and leave one splitter in the tray. In Two for One, issue the mirrors and inverter in the tray so the player completes both turns and chooses where to invert. In Alternating Bits, start with one split and leave the remaining routing tools in the tray. Show mismatches at the destination so trying a route reveals what that route actually does.

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.15 | **Only One** | Intro | Build `0010` from a single zero. A third split can fill the missing lane, but the inverter in the common path turns every copy into a one. Find a branch that reaches only the lane that needs to change. Callback to 2.8 and 2.12. | Playable |
| 2.16 | **Two for One** | Twist | Build `1100` from a single zero with one inverter. Turn both branches into the matcher. Follow the two destinations that need ones back to the path they still share and invert there before the fork. | Playable |
| 2.17 | **Alternating Bits** | Review | Build `0101` from a single zero. The upper and lower pairs in the source tree land in alternating positions. Route a copy around the screen to the far mirror and find the one shared path that should carry ones. Callback to 1.9 and 2.4. | Playable |

**Section F · Repeat a signal.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.18 | **Powered Copy** | Intro | Send a 100 u beam carrying `0` through a powered repeater. Its two exits each emit a 100 u copy. The two matchers need at least 75 u, so the splitter in the starting position leaves both weak. | Playable |
| 2.19 | **Two Copies, One Reading** | Test | Send two powered copies of one bit through separate passages to the same aperture. The copies agree, and both arrivals are needed to reach the target strength. The beams stay independent at the crossing. Callback to 1.10, 1.12 and 2.5. | Playable |
| 2.20 | **Boost One Branch** | Twist | Breaks “put the repeater before the fork”. One matcher needs exactly 50 u and the other needs at least 75 u. Split the 100 u source and repeat only the far branch at 100 u. Repeating before the split gives 50 u to each matcher and leaves the far branch weak. | Playable |
| 2.21 | **Around Both Sides** | Review | Deliver the same bit to two receivers behind opposite ends of a baffle while the guard stays dark. The starting repeater points one copy at the guard. Move it and give the copies separate routes. Callback to 1.9 and 1.16. | Playable |

**Section G · AND.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.22 | **Both Ones** | Intro | One input of a prepositioned AND gate already carries a valid bit. Turn the second feed into its own input. Compare `11 → 1` with `10 → 0` on the printed input strip. | Playable |
| 2.23 | **Dark Is Missing** | Twist | Breaks “one zero settles the result”. A lit `0` reaches one gate input. The obvious turn puts light on the first opening and the gate stays quiet. Bring a valid bit in from the marked side to produce a lit `0`. Callback to 1.3. | Playable |
| 2.24 | **Shared Permit** | Review | Split one permit between two AND gates that take separate local requests. Use the two ends of a baffle to keep each branch aligned with its gate’s permit input. On one layout, a live permit lets either request deliver its own `1`. With permit `0`, both outputs must deliver `0`. Callback to 1.9 and 2.4. | Playable |

**Section H · XOR.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.25 | **Exactly One** | Intro | Turn a second bit into a prepositioned XOR gate and read the labelled output. Different bits produce `1` and equal bits produce `0`. | Playable |
| 2.26 | **Compare Copies** | Twist | Breaks “two lit ones make a one”. Split a single source and feed both copies to XOR for a lit `0`. The short route reaches one opening and leaves the other input quiet. Send the turned copy around to its own opening. Callback to 1.12 and 2.5. | Playable |
| 2.27 | **Change Detector** | Review | Split the live bit between a local monitor and XOR. Its branch crosses the reference beam, which must reach its own input. Position the turn beyond the crossing so the mirror leaves the reference path clear. The far monitor must show the difference across all four input pairs. Callback to 1.10, 2.4 and 2.22. | Playable |

**Section I · Send it again.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 2.28 | **Same Bit, Two Stops** | Intro | A register starts with `[0]` saved and its input dark. Send to A, switch the selector and send again to B. Both desks receive the saved bit on their turn. The register still shows `[0]` afterward. | Playable |
| 2.29 | **Send to One** | Twist | Breaks “I can build the second route after the first send”. Route A starts ready. B needs a return through two mirrors. A routing edit clears accepted sends. Build B before sending to A and B on the same layout. Callback to 1.3. | Playable |
| 2.30 | **Two Saved Copies** | Review | Split one `0` feed to two powered registers on opposite sides of a baffle so each captures a copy. Move the feed mirror clear so both inputs go dark. Send from both registers to their own desks on the same action. Both desks need a delivered `0`. Storing in only one register leaves the other desk quiet. Callback to 1.9, 2.3 and 2.4. | Playable |
| 2.31 | **Three Desks** | Capstone | Save a one, cut capture power and change the live input to zero. Send the saved one to the local desk on A, then through the repeater to two remote desks on B. A splitter leaves the remote copies too weak. Each inactive desk must stay quiet on its off-send. Callback to 1.9, 2.3, 2.20 and 2.29. | Playable |
| 2.A | **Compact Copy** | Optional | Opens after Alternating Bits. Build the target word from one seed bit around a screen with the fewest live parts. Par: Parts. | Playable |
| 2.B | **Mirror Register** | Optional | Opens after Audit Pair. Bits + Light. One mirror turns two opposing bit feeds into different word matcher lanes. Both faces have to work at once. | Playable · Vale’s Notebook |
| 2.C | **Dark Audit** | Challenge | Bits + Light. Copy one bit to a recorder and an audit matcher. Route the spare outlet of the bolted splitter away from both guards. | Playable · Vale’s Notebook |
| 2.D | **Live Copy** | Challenge | Bits + Light. Keep the alarm lit through every edit while routing a split copy of its bit to a separate matcher. The direct diversion drops the alarm. | Playable · Vale’s Notebook |
| 2.E | **Brownout** | Optional | Opens after Shared Supply. Split a 100 u beam carrying `0` for two matchers. One takes exactly 50 u. The other needs 100 u, so send it one 50 u share of a plain beam and aim the spare share past the guard. Leaving the plain beam unsplit overfeeds the far matcher. A spare share on the wrong column lights the guard. Par is measured in Parts. | Playable |
| 2.F | **Either Input** | Optional | Opens after Shared Permit. Build OR from the issued AND and three inverters. The target checks all four input pairs. Find where the two inverted inputs can meet and preserve a clear return path for the final inversion. | Playable |
| 2.G | **Live Handoff** | Challenge | Bits + Light. Route the standby beam into the live alarm before diverting and splitting the bit beam for two matchers. Opens after Live Copy. | Playable · Vale’s Notebook |

Dark Audit and Live Copy open after Three Desks. Live Handoff also requires Live Copy. Most boards in A–H evaluate on commit. 2.3 captures automatically while powered. A tap on the register sends its saved bit. Section I evaluates on Send and several boards use a stored value. Keep opening fixtures short and most source values fixed. At the end of each section, show the next lesson and any open practice puzzles. The group and section unlock rules apply throughout. Give the player room to place parts on reviews and twists. From Copy Light onward, each twist or review names the Light move the solve depends on. Use marked approaches, obstructed lanes and shared turns so the placement that gives the right bits can still fail on light. Alternate tight routing, equal-strength comparisons and staged edits as the sections progress. Use a different layout for each decision.

#### Group 3 · Wire

**The rule.** A cable joins one output to one input within the sender’s reach, measured port to port. An input takes one lead. A relay restarts reach. Walls stop patch leads except at matching feedthroughs. A shielded lead crosses interference up to four units. A trunk lead runs six units between aligned sockets. Splitters share strength equally over their physical outputs, and pads subtract a fixed loss. An alarm blocker adds its two feeds, and their total must stay in band through every edit.

**Section A · Leads.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.1 | **Patch Lead** | Intro | Power Lamp B with 90–110 u. Moving the feed shows the lead inside and outside reach, and a lead out of reach goes dashed. | Playable in Wire · Tutorial 04 |
| 3.2 | **Right Socket** | Test | Reach depends on which side of each part its socket is on. Mirror both bolted parts so their sockets face one another and a single lead fits. | Playable in Wire · new fixture |
| 3.3 | **Swap the Feed** | Twist | Breaks “leave a working lead alone”. The free feed can reach the near lamp only. Hand off that lamp to free the long-range transmitter for the far lamp. | Playable in Wire · new fixture |
| 3.4 | **Two Lamps** | Review | Find where the two output reaches overlap their respective lamp inputs. Only the upper output can serve the upper lamp while the other output also reaches the lower lamp. | Playable in Wire · new fixture |

**Section B · Relays.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.5 | **Long Reach** | Intro | Deliver 30 u to Lamp C with one relay and two leads. The relay’s starting position is in reach of the feed, and the lamp is beyond its output’s reach. | Playable in Wire · campaign 3.1 |
| 3.6 | **Dead Relay** | Twist | Breaks “a relay is a source”. The lamp’s installed lead is legal and quiet. Supply the relay from the remaining output while keeping the other lamp powered. | Playable in Wire · new fixture |
| 3.7 | **Relay Chain** | Review | Arrange two relays across three cable legs. Each leg has its own reach. Callback to 3.1. | Playable in Wire · new fixture |

**Section C · Walls.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.8 | **Feedthrough** | Intro | Preview the bent route through an opening above the two sockets. The detour counts toward reach. | Playable in Wire · new fixture |
| 3.9 | **Close but Walled** | Twist | Reframe, seed 1.2. Breaks “near on the grid means short”. Choose the transmitter closer to the opening so the detour fits its reach. | Playable in Wire · new fixture |
| 3.10 | **Two Rooms** | Review | Feed a local lamp directly and place a relay in the far room after the opening. Callback to 3.5. | Playable in Wire · new fixture |

**Section D · Shielded leads.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.11 | **Shielded Lead** | Intro | Power a lamp on each side of an interference strip with one patch lead and one shielded lead. Choose which leg crosses. | Playable in Wire · new fixture |
| 3.12 | **Shield Cap** | Twist | Breaks “a shielded lead reaches like a patch lead”. Move a relay before the strip to bring the shielded leg within four units. | Playable in Wire · new fixture |
| 3.13 | **Noisy Corridor** | Review | Put a relay in the clear pocket between two noisy strips. Both legs need shielding and one must cross a matching opening. Callback to 3.8. | Playable in Wire · new fixture |

**Section E · Trunk leads.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.14 | **Trunk Line** | Intro | Choose the output that lines up with the trunk feedthrough and the lamp. The other jack is higher and cannot make a straight run. | Playable in Wire · new fixture |
| 3.15 | **Out of Line** | Twist | Breaks “a trunk bends like a patch lead”. Align the relay with the trunk opening and use a patch lead for the offset to the lamp. | Playable in Wire · new fixture |
| 3.16 | **Mixed Leads** | Review | Build one route through a patch feedthrough, across interference and through a trunk feedthrough. Two relays separate the three leg types. Callback to 3.12. | Playable in Wire · new fixture |

**Section F · Bit-matching pickups.** Opens after Mixed Leads. Put the Light and Bits callbacks on Wire’s main path. Start with an installed cable and one editable bit. Then ask the player to build the optical and wired routes, and finish by combining split strength, selective inversion and lead choice.

In these fixtures the bit travels in the Optical view. A pickup with a bit target passes the received strength to the Wired view when its bit and strength requirements are met. A wrong bit, plain light, a conflict or an unmet strength target leaves the cable quiet even when the inlet is lit. The Optical view explains the rejection and the Wired view shows the result at the cable and lamp.

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.17 | **Lit Zero** | Intro | Change the live bit to zero to power the installed lamp circuit through its pickup. Callback to 2.1. | Playable |
| 3.18 | **Across the Gap** | Twist | Breaks “a lit pickup can power its cable”. Replace plain light with a reflected lit zero, then wire the pickup to the lamp. Callbacks to 1.1 and 2.2. | Playable |
| 3.19 | **Split Dispatch** | Capstone in the current path | Deliver zero and one at 50 u to two pickups by turning and inverting only one branch. Use a trunk through the partition and a patch for the local lamp. Callbacks to 1.5, 2.12 and 3.15. Becomes a review when sections G and H are playable. | Playable |

**Section G · Wired splitters.** Planned. Opens after Split Dispatch.

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.20 | **Split Ratings** | Intro | Deliver 90–110 u and 45–60 u from Beacon. A second split turns a 100 u share into two 50 u shares. | Carryover · Tutorial 05 |
| 3.21 | **Unused Share** | Twist | Breaks “an empty socket saves power”. Two loads need exactly 100 u from 300 u. The two-way sends too much. Wire two of the three-way’s outputs and verify the first reading holds as the second load connects. | New |
| 3.22 | **Night Lights** | Review | Feed three 75–150 u loads from 300 u by balancing or cascading splits within reach. Callback to 1.8 and 3.1. Par: 4 leads. Award a bonus for each distinct split. | Carryover · revision 4 legacy board E04 |

**Section H · Pads and live handoffs.** Planned.

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 3.23 | **Bench Pad** | Intro | Bring the Meter to exactly 30 u from 40 u. Compare the fixed loss with a splitter’s fraction. In the lesson preview, show the same pad bringing a 10 u test signal to zero. | Rework · Tutorial 06 with a lesson preview |
| 3.24 | **Keepalive** | Twist | Breaks “pad changes can come in any order”. Transfer the alarm blocker to Beacon while the combined inputs stay at 25–35 u. Then give Service 30 u from Pilot. Use the live handoff from 1.14 and added arrivals from 1.12 and 2.5. The combined reading shows joined sources during the transfer and Beacon alone at the end. | Carryover · Tutorial 07 |
| 3.25 | **Test Line** | Capstone | Keep the alarm at 25–35 u and finish its handoff to Beacon. Deliver 45–60 u to Terminal, 90–110 u to Recorder and 30 u from Pilot to Service. Combine splitter placement, cable reach and the staged pad changes from Keepalive. Callback to 3.20 and 3.24. | Carryover · Tutorial 08 |
| 3.A | **Cable Golf** | Optional | Feed four loads with as little cable as possible. Opens after Two Rooms. Cable par is 5.22 units. | Playable in Wire · new fixture |
| 3.B | **Long Corridor** | Challenge | Wire revisits Light’s detour reasoning from 1.2. Run a cable route through three rooms with two relays and every lead type while powering a local lamp. Opens after Mixed Leads. | Playable in Wire · new fixture |
| 3.C | **Borrowed Reach** | Challenge | Wire + Light. Bridge a wired reach gap by turning an optical beam into a pickup. Opens after Two Rooms. | Playable in Wire · wire + light |
| 3.D | **Two Exits** | Challenge | Wire + Light. The fixture explains the pickups. Split a beam before its pickups and wire both halves onward. Opens after Mixed Leads. | Playable in Wire · wire + light |
| 3.E | **Four-way Fan-out** | Optional | Opens after Split Ratings. Cable four loads to 75 u each and watch the first reading hold as the other loads connect. | Carryover · Tutorial 05A |
| 3.F | **Either Feed** | Optional | Opens after Test Line. One arrangement keeps a load in band with A alone, B alone and both. | Trial · requires feed states on signal boards |

#### Group 4 · Radio

**The rule.** A broadcaster covers whole rings around it. A receiver in ring *k* is between *k − 1* and *k* steps away, boundary included, and receives the emitted strength less 10 u per ring. Concrete stops radio. Mesh lets it through. A receiver hears only its own channel.

**Section A · Coverage.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 4.1 | **Antenna Test** | Intro | Move the broadcaster until the antenna sits inside its rings and the reading meets the minimum. | Rework · Tutorial 09 |
| 4.2 | **Fading Signal** | Test | One mast for two antennas on opposite sides with different minimums. | Rework · 1.5 |
| 4.3 | **Too Close** | Twist | Breaks “closer is always better”. The antenna has a top to its band. | New |
| 4.4 | **Cable and Coverage** | Review | The feed’s reach limits where the mast can stand. | Rework · revision 4 legacy board E02 without channels |

**Section B · Channels.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 4.5 | **Edge of Coverage** | Intro | Of three feeds, only the farthest is on the antenna’s channel. | Rework · revision 4 legacy board E02 |
| 4.6 | **Two Masts, One Feed** | Test | Split one feed between two masts whose rings overlap at the far antenna. Each copy keeps the channel, and the overlap adds their strengths. Group 8 reuses this same-channel join rule for data. | New |
| 4.7 | **Deaf Antenna** | Twist | Reframe, seed 3.1. Breaks “an antenna hears every mast”. Overlapping rings on another channel do no harm. | New |
| 4.8 | **Channel Map** | Review | Two feeds on 12 and 9 and three antennas. | New |

**Section C · Walls.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 4.9 | **Blind Corner** | Intro | Concrete hides the antenna from the near spots. Go round the edge. | Rework · revision 4 legacy board E03 |
| 4.10 | **Two Masts** | Test | One mast per side of a wall, the far one fed by a trunk lead. | Rework · 1.7 |
| 4.11 | **Through the Mesh** | Twist | Breaks “every wall stops radio”. The spot behind the mesh beats the long way round. | New |
| 4.12 | **Relay Mast** | Review | The only covering spot is beyond the feed’s reach. Bring the cable with a relay. | Rework · revision 4 legacy board E06 |

**Section D · Guards.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 4.13 | **Quiet Antenna** | Intro | Cover the antenna while a same-channel guard stays outside every ring. | New |
| 4.14 | **Quiet Sector** | Test | The nearest spot exposes the guard. Let the concrete screen it. | Rework · 1.8 |
| 4.15 | **Padded Mast** | Twist | Breaks “more power is safer”. Pad the feed so the outer ring falls short of the guard. | New |
| 4.16 | **Cell Plan** | Capstone | Two feeds, three antennas, one guard and a concrete wall, with a splitter and a relay. | New |
| 4.A | **Coverage Golf** | Optional | Cover five antennas with as few broadcasters as possible. Par: Parts. | New |
| 4.B | **Crowded Air** | Challenge | Three channels, six antennas, two guards. | New |
| 4.C–4.D | **Vale’s Notebook** | Challenge | Two more challenges, each combining radio with power or wire. | New |

#### Group 5 · Crossing Over

**The rule.** An emitter turns a cable delivery into light. A pickup turns light from its marked side back into a cable delivery. A converter launches accepted light as a straight radio hop. A radio pickup turns an accepted arrival back into a cable delivery. Source, channel and payload survive every change. Light jumps gaps, cable bends round walls and radio passes mesh.

**Section A · Light bridges.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 5.1 | **Corner Mirror** | Intro | Feed a remote load through a cable, light and cable bridge. The pickup’s short lead decides where to catch the beam. | Carryover · 1.1 |
| 5.2 | **Split Bridge** | Test | Split one beam across two pickups, each feeding a half-power load. | Carryover · 1.9 |
| 5.3 | **Dark Pickup** | Twist | Reframe, seed 3.6. Breaks “a legal lead always delivers”. A pickup with no accepted beam supplies nothing. | New |
| 5.4 | **Relay Shelf** | Review | Light crosses the gap that cable can’t, then a relay restarts reach to cross the wall light can’t. | Carryover · 1.6 |

**Section B · Light into radio.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 5.5 | **Over the Fence** | Intro | A mesh fence stops the beam. Catch it with a pickup and broadcast across. | Rework · 1.2 |
| 5.6 | **Wrong Side** | Twist | Breaks “a pickup takes light from anywhere”. The fence leaves only the back of the pickup in view. | New |
| 5.7 | **Fence and Corner** | Review | A fence and a concrete corner on one route from laser to antenna. | Rework · 1.3 |

**Section C · Radio pickups.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 5.8 | **Second Hop** | Intro | A shield hides the far antenna. A radio pickup catches the first hop and a second mast broadcasts again. | New |
| 5.9 | **Echo Guard** | Twist | Breaks “a repeat is free”. The second mast’s rings reach the guard. | New |
| 5.10 | **Relay by Air** | Review | Three hops around two shields. | New |

**Section D · Converters.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 5.11 | **First Conversion** | Intro | Keep a local sensor at 50 u and convert the other half to radio. | Rework · 1.13 |
| 5.12 | **Mesh Window** | Test | The obvious launch hits concrete. Launch through the mesh. | Rework · 1.14 |
| 5.13 | **Around the Shield** | Test | The closest clear launch loses an optical branch. | Rework · 1.15 |
| 5.14 | **Crossed Channels** | Twist | Breaks “the straight pairing is right”. Only the crossed pairing matches both antennas. | Rework · 1.17 |
| 5.15 | **Converter Bench** | Review | Two converters and two local 25 u sensors from one beam. | Rework · 1.16 |

**Section E · Keyed light.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 5.16 | **Keyed Converter** | Intro | A converter accepts only its own laser’s light. | New |
| 5.17 | **One Mirror, Two Windows** | Twist | Breaks “right power and angle is enough”. The swapped pairing reaches both apertures and is rejected. | Rework · 1.19 |
| 5.18 | **Where to Switch** | Review | One feed, one remote load and three obstacles. Several orders of media win. Par: Parts. | New |
| 5.19 | **Dual Handoff** | Capstone | Two local sensors, two keyed antenna arrivals and a protected receiver, sharing one mirror. | Rework · 1.20 |
| 5.A | **Service and Inspection** | Optional | Three bonus stars, one for each mast lead type. | Rework · 1.18 |
| 5.B | **Diagonal Latch** | Workbench | Opens after 5.15 Converter Bench. Fit the lesson blueprint or a loaner so the straight and 45° ports reach both latches with 50 u. | Carryover · 1.21 |
| 5.C | **Twin Latches** | Workbench | Breaks “one case fits all”. The design from 5.B serves only one latch. | Carryover · 1.22 |
| 5.D | **Offset Latch** | Workbench | Build a 45°/90° case and turn the side branch into a pickup. | Carryover · 1.23 |
| 5.E | **Split the Split** | Workbench | Reserve 50 u for the diagonal latch and get two 25 u branches. | Carryover · 1.25 |
| 5.F | **Split and Dim** | Workbench | Hold the straight latch at 50 u and a reflected pickup at 25 u with an inline filter. | Carryover · 1.26 |
| 5.G | **Return Fold** | Workbench | Keep the diagonal latch lit and fold the side branch into a converter. | Carryover · 1.24 |
| 5.H | **Long Haul** | Challenge | Light, cable and radio twice each on one route. | New |
| 5.I–5.J | **Vale’s Notebook** | Challenge | Two more challenges, each combining crossing with radio or power. | New |

#### Group 6 · Control

**The rule.** A Pass forwards a signal while its control input is live. A Block forwards it while its control input is quiet. A Filter forwards only a matching channel, source or exact bit payload. A board tests one arrangement under every authored feed state. The first such fixture explains the state selector and shows the result for each state. Every part goes directly on the board and the Workbench is never required.

**Section A · Pass.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 6.1 | **Pass Gate** | Intro | The lamp may draw power only while Enable is live. | New |
| 6.2 | **Enable from Afar** | Test | Enable arrives as light. A pickup brings it to the gate. | New |
| 6.3 | **Both Keys** | Test | Power the lamp only when A and B are both live. Two Pass gates in series. | New |
| 6.4 | **One Key, Two Lamps** | Twist | Breaks “gate the feed”. Split the control, not the feed. | New |
| 6.5 | **Twin Release** | Review | Both outputs read 50 u only when both feeds are live. | Rework · 1.27, built on the board |

**Section B · Block.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 6.6 | **Block Gate** | Intro | The test lamp goes dark whenever Service draws power. | New |
| 6.7 | **Guarded Mast** | Test | The mast falls silent while the guard’s feed is live. | New |
| 6.8 | **Stuck Open** | Twist | Breaks “a quiet control is safe”. A cut control line opens a Block. | New |
| 6.9 | **Never Both** | Review | Lamp X with A alone, lamp Y with B alone, and never both in any feed state. | New |

**Section C · Filters.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 6.10 | **Channel Filter** | Intro | One cable carries 12 or 9 by feed state. Filters give each lamp its channel. | New |
| 6.11 | **Source Filter** | Test | Only Pilot’s feed may reach Service. | New |
| 6.12 | **Bit Gate** | Test | The gate opens only for a delivered `[0]`. A quiet or unlabelled control leaves it shut. | New |
| 6.13 | **Joined Keys** | Twist | Reframe, seed 3.24. Breaks “a filter checks one feed”. A joined control fails the source filter. | New |
| 6.14 | **Sorting Line** | Review | Two channels and two bit values on one cable, sorted to four lamps across the supplied feed states. | New |

**Section D · Release.**

| Slot | Puzzle | Role | Goal and idea | Source |
| --- | --- | --- | --- | --- |
| 6.15 | **Keyed Release** | Test | The gate opens only for the right channel and bit pattern on the control line. | New |
| 6.16 | **Padded Enable** | Twist | Reframe, seed 3.23. Breaks “a pad only changes the lamp”. Padding the enable line to zero shuts the gate. | New |
| 6.17 | **Dimmed Release** | Capstone | Gate and pad the 100 u leg to 75 u and feed a mast that clears the guard. Every feed state must pass. | Rework · 1.28, built on the board |
| 6.A | **Shortcut** | Optional | Solve a larger Both Keys board twice over, with saved gates or from the tray. | New |
| 6.B | **Build a Splitter** | Workbench | Opens after 6.5 Twin Release. Build and save a three-way case that gives three 100 u shares from 300 u. | Planned · campaign 4.2 |
| 6.C | **Twin Release Case** | Workbench | Solve 6.5’s goals with one fitted case. | Carryover · 1.27 |
| 6.D | **Dimmed Release Case** | Workbench | Opens after 6.17. Solve its gate and pad inside one case. | Rework · 1.28, retuned for ring loss |
| 6.E | **Made to Fit** | Workbench | Fit one saved design to two sockets on the same board. | Planned · needs two fabrication sockets |
| 6.F | **Full Interlock** | Challenge | Four feed states, three gates, one guard. | New |
| 6.G–6.H | **Vale’s Notebook** | Challenge | Two more challenges, each combining control with bits or radio. | New |

#### Content scale

| Group | Main | Side | Total |
| --- | ---: | ---: | ---: |
| 1 · Light | 18 | 6 | 24 |
| 2 · Bits | 31 | 7 | 38 |
| 3 · Wire | 25 | 6 | 31 |
| 4 · Radio | 16 | 4 | 20 |
| 5 · Crossing Over | 19 | 10 | 29 |
| 6 · Control | 17 | 8 | 25 |
| 7 · Send and Keys | 8 | 4 | 12 |
| **First release** | **134** | **45** | **179** |
| 8–11 · later groups | 36 | | 36 |
| **Specified in all** | **170** | **45** | **215** |

The first release ships groups 1–7. Side puzzles include optional puzzles, Workbench paths in groups 5 and 6, and three Notebook challenges per group. Group 7 reuses Switch and adds Relabel. Groups 8–11 have 36 boards between them and will get sections, twists and challenges before they are authored. Endless grows through new groups and new decisions. Harder remixes of familiar boards are reserved for the campaign, as part 4 of the [learning framework](#learning-framework) describes.

#### Group 7 · Send and Keys

Apply the ordered sends taught in 2.28 to wired networks and authorisation checks. Channels are already familiar from group 4, so keyed sockets apply the same check to a wired input through a Filter. The campaign references are the original story fixtures.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 7.1 | Switchboard | Campaign 3.2. Cable both outputs and send A then B on one arrangement. The selected port gets full strength and the other stays quiet on each send. |
| 7.2 | Marked Sockets | Campaign 3.3. Carry two channels through crossed routes and a shared corridor. The short straight pairing fails on channel. The crossed pairing must also meet both reach limits. |
| 7.3 | Service Corridors | Campaign 3.4. Deliver the map handshake before access through a relay and keyed sockets. The inactive leg stays quiet on each send. Lock in both routes before the handshake. |
| 7.4 | Tone Check | Campaign 4.1. Route an in-band feed to the labelled note receiver. Sending lights the note’s lamp and can play its pitch. |
| 7.5 | Vale’s Melody | Campaign 4.3. Feed three labelled note positions together from a stock three-way splitter. The far note needs a relay in a narrow cable run. All three readings must fit their bands on one send to reveal the ordered phrase. |
| 7.6 | Key Check | Campaign 5.1. Send KEY to the latch while keeping a monitor quiet. A shorter valid cable path carries an authorisation channel that the latch rejects. |
| 7.7 | Build a Gate | Campaign 5.2. Compose the keyed gate on the board: Filter A into a Pass controlled by Filter B, then a Relabel to `KEY`. Check both matching feeds together, each alone and the swapped pairing. Issue KEY only when both inputs accept. The named Keyed AND gate joins the kit after this solve. A player can also package the design in the Workbench. |
| 7.8 | Relay Archive | Campaign 5.3. Capstone. Route both authorisations via one relay and one short leg. Send KEY to the latch while keeping the protected socket quiet. Removing either authorisation must close the latch on the same fixture. |
| 7.A | Cold Start | Optional variant of 7.8. Issue a loaner gate and two relays. Both input legs need extensions through different corridor types. Keep the guard and the three feed-state checks. |
| 7.B–7.D | Vale’s Notebook | Challenges after 7.8 Relay Archive, each combining send with control or bits. |

#### Group 8 · Packets and Timing

Carry bits over wired, optical and radio routes and through ordered sends. Where a fixture assembles a word, each named lane has its own physical path. The later puzzles check value, channel and timing independently. From 8.9 the group adds the Delay primitive and ticked boards. Build an automatic buffer, counting and pulse timing from Delay loops with Pass and Block. Release empties the buffer. The player can send a saved value from the Bits register more than once. The buffer, counter and pulse source become named compositions in the kit once the player has built each one. If playtests show fatigue across 14 slots, split 8.11–8.14 into their own group.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 8.1 | Word Handoff | Carry the fixed word `0100` on four wired lanes to a four-input matcher. Use a relay wherever a lane exceeds reach. An equally strong nearby bank provides `0010`. |
| 8.2 | Word Bridge | Take `0010` across a gap on four independent optical paths. Each path has its own emitter and pickup. Compare the four lanes at both interfaces and at the matcher. |
| 8.3 | Audit Lane | Tap two separate lanes of the incoming header with splitters. Keep the original lanes connected and route the `b2` copy and a specified zero to separate keyed monitors. |
| 8.4 | Dispatch Code | Send the four separate lanes of `0100` on A. Send only the audit bit on B using the same committed wiring. Editing the route clears sequence progress. |
| 8.5 | Channel Converter | Translate channel 12 to 7 while carrying one bit. The direct route has the correct bit and strength but the keyed target requires the translated channel. |
| 8.6 | Two Channels | Send one bit on channel 12 directly, then on channel 7 through a converter. Both targets have strength bands and the inactive receiver is quiet on each send. |
| 8.7 | Packet Repeater | Apply the Bits repeater rule to a wired one. Send one copy to a local audit receiver and the other to a remote receiver behind a feedthrough. The remote leg needs its own relay. |
| 8.8 | Full Strength Copies | Both keyed receivers need the same bit and at least 35 u. Feed a 40 u repeater and translate its channel on only the far branch. Splitting after the converter loses power. |
| 8.9 | Store and Forward | Build a one-bit store from a Delay loop held by a Pass gate. Capture the first bit, change the source while the slot is full, then release the retained bit. A second release leaves the receiver quiet. |
| 8.10 | Out of Order | Accept the later bit over a direct leg before releasing the first stored bit through a converter. Require the right channel, value and ordinal at both arrivals without rewiring. |
| 8.11 | Count the Arrivals | Accept two valid deliveries in three sends through a selector. A rejected channel or bit uses one slot without increasing the count. |
| 8.12 | Split the Count | Send two valid arrivals to A and one to B in a common three-send window. A long leg takes a relay and each target has its own channel requirement. |
| 8.13 | Pulse Timing | Enable bursts and step through three numbered slots. Put the correct channel on slots 1 and 2 and a spare channel on slot 3. For the solve, send two valid arrivals and leave the third slot silent. Inspect a wrong-channel burst as a separate comparison. |
| 8.14 | The Quiet Slot | Deliver the keyed word to A in slots 1 and 3. Keep A quiet in slot 2 and deliver B’s separate keyed burst only then. Build the switched and converted legs before stepping the sequence. |

#### Group 9 · Coherent Optics and Power

Return to mirror placement with phase and exact output conditions. Use the established two-path route to control wired sends, then add overload constraints.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 9.1 | In Step | Campaign 7.1. Tune a prewired loop for 100 u at the carrier and a dark relay port. Compare the two 50 u readings one quarter-step away. |
| 9.2 | Two Paths | Campaign 7.2. Rebuild both legs with loose mirrors and a bolted plate. Keep the dark output by recombination. A missing leg gives 25 u at each exit. |
| 9.3 | Interlock Check | Campaign 7.3. Route both partial beams to the merge and cable Enable. A bright carrier with a live relay port and a dark port with a weak carrier each fail the interlock. |
| 9.4 | Frequency Check | Campaign 7.4. Hold the optical enable conditions and set the channel independently of the fixed header. Reach the private keyed receiver while the public branch stays quiet. |
| 9.5 | Dark Port | Campaign 7.5. Rebuild the screened loop with no full-beam bypass. Keep the relay port dark and send the header on four enabled paths at the supplied channel. Require phase, cable reach and the keyed header on one fixture. |
| 9.6 | Two Antennas | Work with a bolted delay. Recombine around the screen to keep one output dark, then divide the useful output across two launch paths. Both antennas must meet their channel and strength requirements. |
| 9.7 | Power Bench | **Trial.** Compare unamplified, overloaded and legal split-power readings at a rated mirror. Reach the target band by amplifying before splitting. |
| 9.8 | Door Cutting | **Trial.** Split 400 u before either rated mirror and recombine at the door. Keep both mirrors at or below 250 u while the door receives at least 350 u. Use the side output as a phase diagnostic. |

#### Group 10 · Radio Links

Advance from bidirectional links to compound routes with independent failure points. Preserve the whole delivery whenever a link transports data.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 10.1 | Send and Receive | Wire short local legs across a radio-only gap. Set complementary transceiver modes and headings. Verify the original delivery at the remote cable. |
| 10.2 | Request and Reply | Wire both directions before the first send. Complete a keyed request and a different reply on the same pair by reversing modes and headings. Keep the idle outputs quiet. |
| 10.3 | Radio Repeater | Put a directional repeater where both hops fit. Preserve the source, channel and bit. Moving closer to either endpoint breaks the other hop. |
| 10.4 | Around the Screen | Place and aim a repeater for two clear hops around a shield. Feed a local audit receiver over a short cable while keeping a protected antenna quiet. A mount that clears both hops can expose the guard. |
| 10.5 | Long-range Link | Choose the matched bridge endpoints and fit two short local cable legs across a gap. The closer apparent link is a wrong pair. Verify source, channel, strength and bit at the receiver. |
| 10.6 | Local and Remote | Send a local audit word, then send that word over the bridge through a remote broadcaster. Meet the far antenna minimum after loss and keep the protected antenna quiet without rewiring. |
| 10.7 | Base Stations | Use both local cell boundaries and the fixed backhaul to deliver a keyed word. An intact backhaul still fails when either endpoint is outside its own cell. |
| 10.8 | The Far Cell | Combine uplink, backhaul and far-cell distribution. Cover two intended receivers and keep a third matching receiver quiet. Tuning the far route can undermine the near uplink or expose the guard. |

#### Group 11 · Quantum Benches

Each slot is a trial. Verify predicted outcomes and report routing separately. Later benches also require the beam or cable skills already taught in other groups.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 11.1 | Paired Signal | Deliver both measured reports and choose matching analyser bases. Score the paired reports and predicted correlation. Samples give feedback. |
| 11.2 | Route the Reports | Route both reports over constrained leads and a relay to keyed inputs. Preserve trial IDs and align the bases. Two reports from different trials cannot form a pair. |
| 11.3 | Which Path | Build a balanced path with a mirror turn and tune the delay to favour one detector. Add the path marker and compare the predicted equal split at the same delay settings. |
| 11.4 | Delayed Comparison | Match archived hits with partner reports over a constrained report path. Recover the two complementary distributions and recombine them to verify the original unsorted totals. |
| 11.5 | Teleportation | Route both classical correction bits on short keyed leads to the proper inputs. Check recovery for all four supplied outcomes on the same arrangement, including **00** as two delivered zeros. |
| 11.6 | Quantum Switch | Make coherent paths apply A then B and B then A, align a mirror-fed merge and route detector reports to the terminal. Distinguish both supplied operation pairs by their predicted output ports on one fixture. |

Groups 7–11 will get roles, sections, par measures and *Source* columns when they are authored. Apply the puzzle design principles above to each, especially the section loop and one new thing per board. The original **Bounce**, **Through the Wall**, **Share**, **In Step**, **Dark Port** and **Two Antennas** prototypes correspond to 1.1–1.4, 5.11–5.13, 1.5–1.6, 9.1, 9.5 and 9.6 respectively. [Appendix A](#appendix-a--routing-fixtures-and-teaching) provides authoring and test fixtures.

## Build order

The [reimplementation plan](reimplementation-plan.md) gives the phases, files, tests and gates for each step.

### Now · Revision 5 foundations and the first release

1. Build the multi-group registry, unlock windows, optional slots, par scoring and the revision 5 save file. Test an offline upgrade with a revision 4 save on disk and verify that revision 5 starts fresh and that progress made after the upgrade survives relaunch.
2. Extend the solver to report each board’s winning arrangements by insight signature, its par values and its plausible near misses.
3. Build a short crossing slice from existing boards and playtest it on devices: one lesson each for light, cable and radio, then boards that combine all three. This tests whether changing medium is fun before content scales up.
4. Author and verify group 1 · Light, then playtest it from a fresh save before converting the other groups.

5. Build **group 2 · Bits** next. Prototype One Bit, Send Again, Copy Light, Conflicting Light and Only One on the optical board. Then test powered copies, AND and XOR, and resending stored data to different destinations. Author the full group in sections after those decisions play well on a phone.
6. Move the registered Wire fixtures to **group 3** in the Bits build, keeping their stable IDs. Once Bits is complete, add the planned strength exercises in Light and Bits and the splitting, pads and handoffs in Wire. Build Radio and Crossing Over next with ring-based loss and bit-preserving adapters. Finish with Control and Send and Keys.
7. Keep the Parts guide, Hint text, README and level register aligned with each group as it ships. The separate Tutorial and revision 4 Signal Routing group have been retired.

### Next · Groups 8–11

Build group 8’s packet and timing boards on the bit payloads from group 2. Build group 9’s coherent fixture before adding its interlock and power trials. Group 10 reuses the radio and data foundations for two-way and multi-hop links. Start quantum benches only after the paired-report mechanics and relevant optical and data prerequisites can be tested.

Ship each group with a beginning, a result and a replay. Verify that the new group joins the group path in order and existing saves reopen the same puzzle and earned credit after an offline update. Run a closed beta and prepare a store build around the groups that pass their playtest gates.

### Later · Campaign

Reuse the solved and tested boards. Start with a hand-authored Station Map whose rooms hold group capstones and story rooms, and whose wiring is itself a meta-puzzle. Add the opening, notebook and clues. Treat generated station cycles as a later experiment that must prove a second cycle is fun before story rooms depend on it. Deliver the crew rescue and finale as campaign progress. Keep Endless available through **Play** on the title screen throughout.

### Future mechanics for Endless and campaign levels

- **Programmable boards.** Introduce boards that accept player-written programs at two levels. Basic boards run a small machine language with instructions to read inputs, branch and write to outputs. More capable boards accept a higher-level language with named variables, conditionals and loops. Build on the data and timing puzzles by having programs read routed signals and produce outputs that the level checks. Let the player step through execution and inspect the inputs and outputs as they change.
- **Physical movement.** Add switches, doors, elevators and similar mechanisms that change where the player or a movable object can go within a level. A switch can send a control signal, a door can open a passage and an elevator can connect floors. Make the resulting movement part of the solve. For example, route power to an elevator, carry a component to the upper floor and use it to complete a second circuit.

#### Music and wave components

Explore components that generate signals the player can route and transform. Use **Send** to evaluate a fixed set of time slots from the committed arrangement. Receivers check the resulting pattern and show which part of it matches the target.

| Component idea | What the player controls | What the board shows |
| --- | --- | --- |
| **Note generator and sequencer** | Choose a note for a generator or enter notes and rests into a short sequence. Wire a trigger to play it. | A grid of labelled notes and rests, with an optional audible preview. |
| **Wave generator** | Set a repeating signal’s frequency and amplitude from a few marked choices. | A static trace with frequency and amplitude readings. |
| **Signal processors** | Route a pattern through a delay, a note transposer or a frequency filter. | Input and output compared on the same grid, trace or frequency scale. |
| **Spectrum analyser** | Route a wave to a device that transforms its time-domain signal into frequency bands. Connect a band output to a tuned receiver. | The input trace and labelled band strengths, with the target band marked. |

Build the first music lesson on **Tone Check** and the timed burst boards. Start with a prewired sequencer and a receiver that expects a three-slot phrase. A follow-up can ask the player to route a separate note through a delay so it lands after a rest. A wave lesson can compare two signals of equal amplitude at different frequencies. A later board can supply a wave that contains both frequencies and ask the player to filter out one, using the spectrum analyser to verify that the target band still arrives.

Use the same evaluated pattern for the receiver checks, visual cues and audio playback. Test a phrase with the correct notes in the wrong order and a wave with enough strength in the wrong band. Verify that the lessons can be completed with sound and animation off.

## Core rules

These rules hold on every board. Groups introduce new parts while reusing these rules. Units are game units, written `u`.

### Boards, placement and editing

- A board has **anchored** and **loose** parts. An anchored version of a loose part keeps the same body shape and size, with two bolts drawn on the body. Travel rings and pivot marks indicate loose parts where the symbol set uses them. Anchored mirrors and optical splitters can turn in place, and anchored wired parts with flippable sockets can mirror them in place. Drag a loose part to any free grid position. Grid centers, intersections and authored positions are snap points. During a drag, a ring shows where the part will snap and whether that position is valid. Release at a valid position to place the part. As it moves, preview the primary cable output’s reach, broadcaster coverage or the updated optical path, according to the device. A cancelled drag restores the start state. An in-progress drag is never saved and cancels when the app loses focus.
- **Tray.** Light, Bits and Wire use the same tray on every board with loose parts that can be stowed. Drag parts between the tray and the grid. An off-board part preserves its orientation and reference letter. It occupies no grid space, carries no signal and contributes zero active Parts. Keep fixed parts, wired goals and alarm blockers on the grid. Stowing a wired part frees its attached leads. Save tray membership with the layout. Undo restores the part and its leads together. Redo and Reset restore the corresponding tray contents.
- Each committed move, rotation, flip, link, disconnect, setting change, send or reset is one command and one undo step. **Undo**, **Redo** and **Reset** are always available.
- **Minimum fixture.** Give every level the fewest components that support its registered goals, distinct routes, optional records and teaching checks. Apply this to fixed equipment, trays, variants and practice boards. Size any issued lead stock to those same requirements. Assign each part a role and reuse existing parts for comparisons wherever possible. Remove any part whose absence leaves every registered route and check intact. Record counts and roles in the [level register](endless-level-register.md).
- Every board ships with a winning reference replay. Test plausible bypasses for the taught rule. Use the full free-grid search domain before claiming that a search is exhaustive.

### When a board evaluates

| Mode | Used by | Behavior |
| --- | --- | --- |
| **On commit** | Default for groups 1–6. Also used for the optics in group 9 | Every committed edit re-evaluates the route. Previews predict the result during a drag. A solved arrangement completes the board. Feed-state fixtures check every authored input state against that same arrangement. |
| **On Tick** | Boards with a Delay, from 8.9 | **Step** advances one tick. Each part reads its inputs from the previous tick, and a Delay releases what it held. Loops through a Delay are legal. Reset returns to tick 0. Previews show the next tick. |
| **On Send** | 2.3 Send Again introduces register replay. 2.28 Same Bit, Two Stops teaches ordered selector sends. | Edits change the arrangement and refresh input previews. **Send** evaluates once from the committed arrangement and applies its effects once. Each destination shows what arrived on the last send until the next edit or send. Inline readouts may preview the route before sending. |

Devices resolve their same-send inputs together and then deliver downstream. Boards without a Delay reject cycles. See the [component model](#component-model) for the primitives and their complete rules.

**Live lines.** A board with an alarm line starts with it powered. Every committed arrangement must keep it powered. Interrupting it fails the attempt even if the new arrangement meets every goal. Show a warning in the drag preview. Transmitter output and pad loss changes apply independently and can trip the alarm. Unsafe disconnects, flips and pad bypasses are rejected with a message. A pad bypass swaps both leads in one edit. A committed interruption can be undone or reset.

**Sequences.** A board can require two or more authored sends on one committed arrangement. Each step names its expected destinations, payloads and any ports that must stay quiet. Show the current send’s live readings separately from the accepted steps. A port accepted on an earlier send can be quiet on the current send. Turning a selector lever updates the next route preview and preserves the accepted steps. A route edit, a source value change, a committed capture that replaces a stored value, Reset or an unexpected send clears accepted steps. Undo and redo restore the arrangement, the stored values and accepted steps together. A repeater emits during the current send. Each send evaluates the current input afresh. A fixture that stores several bits uses a separate slot and output per lane.

### Light

- A laser sends a ray in its authored direction at its rated strength. The standard laser emits 100 u. Service and Inspection uses a 240 u laser to supply its two 120 u branches. Each leg needs a clear, straight sightline from the laser or previous optic. The ray stops at the first object or the board edge.
- A **mirror** reflects across its diagonal and preserves power. This turns an axis-aligned ray 90°. Tap to change the diagonal.
- An **optical splitter** sends half the incident light straight and half along the turned direction.
- A **fabricated optical case** emits the power delivered to its two output sockets in their configured directions. Its internal parts set the power, such as a splitter sending half to each branch and an inline filter halving one branch again. With a vertical input, a 45° port moves one grid step sideways for each step forward. A latch checks the diagonal approach along with the delivered power.
- A **baffle** blocks any ray that strikes it and occupies space.
- A **light receiver**, **light pickup** or **optical-to-radio converter** accepts a direct hit on its input aperture from the marked direction. A hit on the housing stops the ray. A laser casing, an antenna and the housing outside a mirror or splitter aperture also block light. Sealed Bay latches and the Alarm accept any reading above zero. Later sensors use a threshold or a dark condition.
- Independent rays cross without interacting. Draw a gap at the crossing.

**Coherent benches** (group 9) add phase, shown as a clock hand.

- The laser starts with its hand at 12. A splitter’s turned branch advances the hand one quarter-step. A **delay plate** adds zero to three quarter-steps. Mirrors add none. Path length does not affect phase.
- When two coherent rays meet at a splitter, amplitudes add at each exit. For equal contributions: aligned hands give the full sum, opposite hands give dark, perpendicular hands give half.
- In the balanced 100 u loop introduced at 9.1 In Step, the plate setting alone decides the two exits:

| Plate | Carrier sensor | Relay port |
| --- | ---: | ---: |
| +0 | 0 | 100 |
| +1 or +3 | 50 | 50 |
| +2 | 100 | 0 |

- With one leg missing, 50 u reaches the merge and each exit reads 25.

### Bit payloads

Each positive-strength line can carry one bit. An unlabelled delivery has strength without a bit, and a quiet input has no delivery. One word combines several simultaneous, individually routed bits at a matcher. A leading zero is a lit zero on its own lane. The bit travels independently of strength, channel and source. Optical beams carrying bits use finer strokes than unlabelled beams of the same strength. A black dot marks zero at 0 V and a white dot marks one at 5 V. Active sources, gate outputs, register outputs and repeater outlets in Bits use a 100 u optical strength rating. On a route change or send, the dots travel along the affected paths, split at branches and change value at the gate output. Matchers update as bits arrive. After the last moving dot reaches its destination, the value markers fade in at their fixed positions on the affected beams. With reduced motion, the board shows those markers immediately. Sources, targets and State keep their numeric readings.

- **Transport.** Mirrors, relays, Switch, Pass, Block, pads and medium adapters preserve a delivered bit. A splitter sends one copy of the bit down each output and divides strength. Each branch can travel, split again or change value independently. Relabel changes only the channel. When strength reaches zero, the delivery ends.
- **Shared inputs.** Apply channel and geometry first. Unlabelled power can add strength without changing the bit. Matching bits agree and add strength. Disagreeing bits give a conflict. An unresolved conflict cannot pass a bit matcher or enable a data processor. Crossings away from a port leave the intersecting lines independent.
- **Four-lane matching.** A word matcher reads four separate directional inputs on one evaluation in the order `b3 b2 b1 b0`. Show the target digits and the received word. When a new arrival changes a bit, briefly highlight its lane as the word updates. A quiet or unlabelled lane reads as a dash. Mark disagreement with a cross and a valid mismatch with a slash.
- **Powered copies.** A repeater accepts one valid bit and produces a separate copy at each of its two outputs. Each output has its own strength from the power supply. Quiet, unlabelled and conflicting input produce quiet output. Optical feedback cuts the processor outputs and reports an optical loop.
- **Binary gates.** AND and XOR require a valid bit at each of two distinct inputs on the same evaluation. Quiet, unlabelled and conflicting inputs leave the output quiet. Each valid pair gives a delivered bit at the gate’s authored strength and channel. Use the conventional distinctive shapes. AND has a flat input edge and rounded output edge. XOR uses the OR outline with an extra curve at the inputs. Either Input composes OR from AND and NOT.
- **Invert.** NOT changes a delivered zero to one or a one to zero at the same strength. The standard triangle points to the output bubble. Tap between horizontal and vertical alignment. The input direction must match the arrow through the symbol. Quiet, unlabelled and conflicting input produce quiet output.
- **Match.** A bit matcher checks the bit value along with its authored strength, channel and approach. An open ring marks a quiet or unlabelled input. A slash marks a valid mismatch, a cross marks a conflict and a solid disk marks acceptance. State shows the value and strength. Keep the bit, result and lane labels legible with colour, animation and sound off.

| A | B | AND | XOR | OR |
| --- | --- | --- | --- | --- |
| 0 | 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 1 | 1 |
| 1 | 0 | 0 | 1 | 1 |
| 1 | 1 | 1 | 0 | 1 |

On gate boards that declare input cases, preview any labelled case with a board control and score all cases on the same placement. Case inputs are delivered bits, including zeros. Introduce the table on a ready-made route. Later boards require the player to place or feed the gates. Pass and Block in Control still respond to the presence of power. A lit `0` counts as live at a Pass control input.

### Copying, storing and sending again

| Action | What happens to a delivered `[0]` | What the player sees |
| --- | --- | --- |
| **Split** a live beam | 100 u carrying `[0]` becomes two 50 u beams, each with `[0]`. Both go quiet when the input goes quiet. | Matching dots on both branches. State shows each bit and strength. |
| **Power** a register with a live `[0]` input | The slot saves `[0]` as soon as both feeds arrive. The data or power can then go quiet. | A separate power indicator, a data circle that fills on arrival, and a linked **Stored** label. Empty and stored zero have distinct labels. |
| **Send** from a register | The register emits a fresh delivery carrying its stored `[0]`. It can send that bit again through a different route. | The same value remains in **Stored**. A new output reading appears only on Send. |
| **Repeat** a delivery | A 100 u optical input carrying `[0]` can produce two full 100 u copies on the same evaluation. If the input goes quiet, both outputs go quiet. | The bit and full strength at both apertures. |

A register captures one valid bit. On a committed edit, a live power jack and a valid bit automatically load or replace the slot. Quiet, invalid or unpowered inputs preserve the previous value. Two powered registers fed by the same splitter capture and retain their own copies. Capture leaves the output quiet. Later fixtures can introduce timed capture windows.

**Send** evaluates the route with each register’s saved data as an output, at its configured strength and channel. In 2.3, tap the register itself to send. Capture power can be disconnected once the bit is saved. The register is the source of that delivery. An empty register emits nothing. The evaluation leaves the saved value available for later sends. A route edit can change the next delivery or its history. A new valid data arrival replaces the stored value while capture power is live. Reset restores the starting contents. Save in-progress slots after committed actions and restore them on reload. A stored value appears in the part reading independently of the latest send and the sequence checks.

### Wired signals

A **delivery** has four fields. Each is checked and displayed separately.

| Field | Values | First matters in |
| --- | --- | --- |
| **Strength** | Units. Receivers accept an inclusive band, which may be an exact value. | 3.1 Patch Lead |
| **Source** | The originating transmitter’s name. Some receivers require one source. | 4.10 Joined Source |
| **Channel** | A label: `12` service bus, `9` spare corridor channel, `A` and `B` archive authorisations, `KEY` gate output, `7` private link. Keyed sockets accept one channel. | 4.5 Edge of Coverage teaches channel matching for every medium. 7.2 Marked Sockets adds keyed wired sockets. |
| **Payload** | One optional bit per cable. A word uses a separate cable per bit. | 2.1 One Bit, 2.15 Only One |

- **Cables.** Tap an output and an input in either order. Sockets accept taps near the jack. A dot marks the selected socket. A square marks the socket to tap to confirm a preview. Tap another socket on the same part to switch the selected end. A tap on the part body can choose a valid socket for the connection. Both parts deselect when the cable is installed. Double-tap the cable on the board to detach it. Connecting to an occupied standard input replaces the old cable in one undoable edit. The alarm blocker accepts a new feed on an empty input. Bypassing the last attenuator on an active feed can reuse its occupied input when the resulting total stays in band. Report occupied output, invalid direction, out of range and cycle errors separately.
- **Cable reach.** Cable reach is the Manhattan distance between the two actual ports, limit included. Each sender has its own reach. Selecting an output shades a diamond centered on that socket and labels it with the output name and cable reach. A cable that falls out of reach stays attached, is drawn dashed and delivers nothing. It delivers again, unchanged, when the ports return to reach. A rejected connection states the measured distance and the reach.
- **Flip.** Double-tap the body of a flippable wired part to mirror its ports left to right, including on bolted parts. Existing cables follow their sockets. A single tap still selects the part or socket for wiring.
- **Strength arithmetic.** A wired splitter divides by its number of physical outputs, used or not. Each attenuator subtracts the loss shown on its face. Pads wired in series add their losses. Output stops at zero. A relay, a selector and a cable preserve strength. The alarm blocker adds its two inputs.
- **Power settings.** Hold an adjustable wired part to open a compact bubble with the board’s lettering. Place it close to the selected part and give neighboring parts clearance. Wired attenuators offer 0, 10 and 20 u of loss and start at 10 u on the tutorial boards. Pilot offers 10, 20 and 30 u of output. The bubble marks the current setting. Every output or loss choice applies independently, and the attempt fails if the resulting signal takes a live alarm out of band. A change can be undone or redone.
- **Diagnostics.** Every receiver states one of quiet, weak, strong, wrong channel, wrong source or accepted, in text, with current and target readings side by side. A connected mismatch stays visible for diagnosis.

```text
Header outputs          Four cables           Matcher inputs
 b3 [0]          ────────────────────────────          b3
 b2 [1]          ────────────────────────────          b2
 b1 [0]          ────────────────────────────          b1
 b0 [0]          ────────────────────────────          b0
```

Optical beams and wired deliveries have their own path checks. A mixed fixture passes deliveries between them at declared interfaces. In group 9 the optical interlock drives the private transmitter’s **Enable** input. The optical-to-radio converter in group 5 uses accepted light as the strength of a directional radio transmission.

### Light bridge

**Taught in 5.1 Corner Mirror.** A cabled light emitter launches a beam in its fixed direction with the strength of its wired input. A mirror turns the beam and preserves its strength. A light pickup accepts the beam from its marked approach and supplies its strength at a wired output. Flipping a light emitter or pickup mirrors its cable socket. The optical aperture keeps its authored aim. The original source, channel and payload survive the bridge. The opening fixtures have no payload or phase requirement and use one accepted beam per pickup.

The near lead checks the feed’s reach. The far lead checks the pickup’s own reach. The beam spans the gap while both leads keep their original reach. An emitter with no valid input emits no light. A pickup with no accepted beam supplies no delivery even with a legal outgoing lead. Evaluate the complete wired, optical and radio chain from source to targets on each commit. Reject feedback loops. Show the reading at each transition and the first failed cable, aperture, coverage or channel check.

### Radio and cable routing

- **Radio coverage.** A broadcaster covers whole rings around its centre, out to its radius. A receiver whose straight-line distance is more than *k − 1* and at most *k* grid steps is in ring *k*. On a clear path within the radius it receives `max(0, emitted units − 10 × k)`. Directional converter hops are axial, so their distance is already a whole number of steps. Use square grid cells on broadcaster boards. Tap or drag the broadcaster to show concentric rings at one-step intervals, each labelled with the strength it delivers. The shading fades ring by ring, and the antenna reports actual arrival and channel. Directional converters draw a dashed hop while transmitting. Compare range, material, channel and strength independently. Concrete stops radio and light. Mesh passes radio and stops light. Same-channel arrivals at one antenna join and their strengths add, as the [component model](#one-signal-one-port-model) describes. Revision 4 boards read only the strongest arrival until phase 5 of the plan.
- **Patch leads.** Ordinary sheets install a lead after both sockets are selected. Patch Lead, Night Lights and sheets with specialty leads show the route, its two selected sockets, type and distance before installation. Tap the same second socket again to confirm or tap the board background to cancel. The preview uses no stock. Use sender reach. Measure the orthogonal distance between the two selected ports. Where a sheet has cable obstacles, derive the route from the ports, walls and feedthroughs. Measure the shortest available route through matching wall openings, including detours outside the two endpoints’ rows.
- **Socket clearance.** Lead each cable straight out of its output and into its input for a short distance, then round the turns. Route around neighboring pins, including unused ones. Keep any overpass gap away from the sockets. On open boards, use the same port-to-port distance for reach even when the rendered lead curves.
- **Shielded leads.** Use sender reach capped at four units. These can cross interference zones and use matching feedthroughs. **Trunk leads** use sender reach capped at six units and require aligned sockets, with any wall crossing at a matching feedthrough.
- **Placement and feedback.** Count installed leads against stock. On boards with limited stock, show one inventory symbol per lead. Use solid symbols for available leads and dashed symbols for installed leads. Each wall opening lists the lead types it accepts. The route determines the lead type. Use patch leads for ordinary routes and specialty leads where required. Show the matching symbol in the preview and explain every type in the Parts guide. Recheck length and each segment after a move. Draw the rejected detour for a cable that exceeds reach and show its required length and limit. Teach lead types at 3.11–3.15, then combine all three in 3.16 Mixed Leads, 3.B Long Corridor and later in 5.A Service and Inspection.

### Interference wording and feedback

- A laser starts with its hand at 12. A turned branch from a splitter advances the dial by one quarter-step. A delay plate adds zero to three quarter-steps, and mirrors add none. Path length does not affect phase in this model.
- Describe **one output** of a splitter at a time. Equal contributions with aligned hands make that output brightest. Opposite hands make it dark when the contributions are equally strong. Perpendicular hands give half the brightness of the aligned case for that output. Show how the other output changes as the player turns the plate.
- Add amplitudes within the same coherent group. Add intensities across observer marks or separate incoming directions at a target. Radio travels straight and ignores light-only parts. Before introducing new source or radio-combining mechanics, define their behavior explicitly and test it.
- A quarter-step rotates the dial by 90°. A combined beam can have an intermediate angle. Show its actual angle, or show the incoming hands and measured outcome. When opposing contributions are unequal, describe the result as partial cancellation and show the remainder. Explain phase and intensity from the simulator’s output so the board, meters and text agree.
- Distinguish blocked, cancelled and unlit paths in the inspector. For marked light, pair the violet tint with a beam pattern and a text label. Give numerical and textual goal states even when the board animation is paused.

## Workshop and reusable tools

### Workbench

The Workbench is optional on every main-path board. See the [component model](#workbench). Open **Workbench** from the title screen or a compatible puzzle. Every component uses the same case, mounts, parts picker, and connection controls. Tap a mount or choose **Add part** to install a component, drag it to another mount, or hold it to change or remove it. Select a part to turn it 90° or mirror its socket positions. Moving, turning, and flipping preserve its connections.

The case has up to three sockets on each side. Use the edge plus buttons to add sockets and hold the last socket on either side to remove it. Authored fixtures provide their sockets. Tap an output and then an input to connect them. A socket holds one lead. Connections at optical sockets use fiber and appear as outlined curves. Fiber carries the full power along the connection and bends between sockets. Unconnected components and outputs receive no power. Tap a test input row to toggle the feed. Output rows show the delivered power and any fixture target.

The **Interlock** forwards input 1 while input 2 is powered. The **Fan-out** and **Optical splitter** send half the input to each output, including when only one output is connected. The **25 u pad** subtracts 25 u, with a floor of zero. The **Half-power filter** has one input and one output. Mount it and connect it inline to halve a branch again. Wired fixtures evaluate the assembled case across their authored sets of live feeds.

### Fabrication and optical fixtures

**Blueprints** previews saved assemblies and **Load blueprint** opens one for editing in the same Workbench. **Save blueprint** lets the player enter a part name and pick an icon. **Customize** creates a copy with a different name or icon. The blueprint preserves the case sockets, aims, heading, components, and connections. Existing custom splitter designs open with their original interface as mounted and connected parts.

Fabrication levels begin with an empty case and the **Fabrication required** prompt. In optical puzzles, park the empty case away from the beam and let the player position the fitted part. Open **Workbench** to build a case or **Insert part** to browse compatible blueprints. **Fit to puzzle** installs the case with its saved name and icon. Optical fixtures accept one input and two connected outputs with distinct aims. Tap a socket’s label to adjust its aim by 45°. The input accepts straight or 45° to either side, and outputs can also turn 90°. Select **Case heading** to rotate the external interface by 90°. In an optical puzzle, a beam must reach the case from the matching input direction. The case evaluates its internal circuit at the actual incoming power and emits the resulting power in the two output directions. Tap the fitted case to mirror the interface, or drag it anywhere on the free grid. The Workbench side paths in groups 5 and 7 hold the fabrication puzzles.

### Workbench tutorial

Choose **Tutorial** in the title-screen Workbench to practice fabrication. The first visit to build on an optical fixture also opens the lesson if there is no saved case that can light both latches. Start with an empty case. Mount a splitter, connect case input A to the part’s input, and connect the part’s two outputs to case sockets 1 and 2. Leave the first output straight and turn the second one step right. Press **Test** and save once both latches receive 50 u. Use **Fit to puzzle** when building from a puzzle. From the title-screen Workbench, closing the lesson returns to the assembly draft.


### Planned campaign and wired designs

**6.B Build a Splitter** adds a wired fan-out core. Pick a core, snap on a port, press Test to see the bench reading change, then press Save. **7.7 Build a Gate** uses the same controls. The future campaign can also add saved blueprints to the Station Map kit.

Players collect compatible cores and ports on the group’s workshop and challenge boards. In the workshop they choose a core, add the ports that give it its behavior and test the assembled tool with sample inputs. The inspector shows valid combinations, how many inputs and outputs the build has, and what it sends. A saved design appears in the player’s tool library. On a puzzle board, the player places a design from the library on a clear placement node and wires it into the route.

| Design | Assembly | Behavior |
| --- | --- | --- |
| Two-way or three-way signal splitter | Fan-out core, one input port and two or three output ports. | Sends the same channel on each connected output. Each output receives an equal share of the strength based on the splitter’s output count. An unused output dissipates its share. The number of outputs matters when a board constrains links, strength or tool size. |
| Two-input AND gate | AND core, two keyed input ports and one output port. | Sends **Key** on its one output when both inputs receive their required channels in the same transmission. Empty, duplicate or wrong channels leave the output quiet. |

The library stores designs as reusable blueprints. Equipping one does not consume it or its components, and the player can reuse it on compatible boards. Per-board component limits control how many instances a puzzle accepts. Components in the first prototype unlock assembly options once acquired. Give players the pieces for a required design before the first puzzle that needs it, with compatible loaner parts issued on the board. Workshop testing can be entered directly from an open puzzle and returns the player to the same arrangement.

Use the three-way splitter on **7.5 Vale’s Melody**. **3.22 Night Lights** supplies its anchored three-way and two two-ways for its two routes from the first attempt. Use the AND gate on **7.8 Relay Archive** and its two-relay variant **7.A Cold Start**. Check blueprint reuse on both fixtures after reopening the app.

A saved fan-out design uses the stock splitter’s reach for its output count: six units with two outputs and four with three. The gate’s Key output has a reach of three.

## Notebook and discoveries

Endless can add the Rules and Replays pages as standalone references. Each puzzle’s first solve can record the rule it taught, using the readings from that puzzle. The future campaign adds Records and Roster. In its opening the player finds Vale’s notebook behind the Sealed Bay flap.

| Section | Contents | Written when |
| --- | --- | --- |
| **Rules** | One page per rule in Vale’s voice, with the numbers from the board that taught it. The entries are listed under each board in the [campaign board references](#board-references). | On that board’s first solve. |
| **Records** | The exact clues, as text and symbols that read with sound off. | On the capstone that reveals them. |
| **Roster** | The six names and their status. | Arrival. Updated at 2.5 and 7.5. |
| **Replays** | Every completed board, replayable from its saved fixture with no effect on the live station. | On completion. |

For the future campaign, the finale depends on the Records below. They persist across cycles, replay and board reset. Endless gives the relevant readings and inputs directly on each fixture.

| Record | Campaign source | Exact content | Campaign use |
| --- | --- | --- | --- |
| **Vale’s note** | Beyond the bay | “Keep the blocker live. Once Beacon takes over, use Pilot to call us on Service.” | 2.4, 2.5 |
| **The last roll call** | Campaign 2.5 Test Line | Six names answered. “Switch to the private channel. I’m taking us off the air.” Two taps on Service. | Motive for chapter 3 |
| **Calibration recording** | Campaign 4.3 Vale’s Melody | Private receiver: **channel 7**. Acknowledgement: **II · III · I**, drawn as three lamp positions in order. | 7.4, 7.5 |
| **Maintenance record** | Campaign 5.3 Relay Archive | Header **`0100`**. “Keep the relay port dark while the carrier sensor is lit.” The account of the fault. | 6.4, 7.3, 7.5 |
| **Dispatcher log** | Campaign 6.1 One Bit | The refused all-clears on the public line. | Story only |

## Component reference

Each entry gives the part’s rule and how to read it on the board. Campaign references use the original chapter numbers. References marked Endless use the slot catalogue. Use the [Endless slot catalogue](#slot-catalogue) for the revised introduction and reuse order. Validate each new part in a lesson and a later application.

The sketches show a light path, a wired path and a directional radio hop. The data tiles show the value carried by a live route. On the board, every labelled input and output has its own hit area.

```text
Light        laser ━━━━━ ╱ mirror
                         ┃
                         ▼ sensor

Cable        transmitter ○──────○ receiver
Radio        antenna    ))) · · ·  antenna
Data         bit source  ○────[0]──────○ matcher
```

### Optical parts

| Part | Status | Rule | Campaign board references | Reads as |
| --- | --- | --- | --- | --- |
| **Laser** | Playable | Fixed source. Sends a ray at its rated strength in its authored direction. On coherent benches its phase starts at 12 o’clock. | Taught in campaign 1.1. Returns in all of chapter 7. | Aperture in a housing, directional ray and `100 u` label. |
| **Cabled light emitter and light pickup** | Playable | The emitter launches light from a wired delivery. The pickup supplies a local wired output from an accepted beam. | Endless from 6.1. | Mark the input, aperture and output separately. Show current strength and the pickup’s cable reach. |
| **Mirror** | Playable | Reflects a ray across its diagonal. Tap to change the diagonal. Preserves phase. | The player’s steering tool. Taught 1.1. Returns 1.2, 1.3, 7.2, 7.5. | Diagonal face in a round mount or hatched slab, depending on the symbol set. Two bolts on the body mark the anchored version. |
| **Optical splitter** | Playable | Half the light goes straight, half turns. Tap it to rotate in place, including on a bolted mount. | Makes two goals from one beam. Taught 1.2. Returns 1.3 and as the coherent splitter. | Divided face with straight and turned exits. Dimmer rays and readings show both shares. |
| **Fabricated optical case** | Playable | Delivers the power routed through its internal assembly. Tap to mirror its socket directions. | Endless 5.B–5.G. | Diamond socket with a filled centre when a blueprint is fitted. The parts list shows the active port angles. |
| **Optical splitter module** | Playable | Sends half the input to each output through fiber. | Workbench assemblies. | Module with an OPT label, one input, and two output sockets. |
| **Optical fiber** | Playable | Connects an optical socket to another Workbench socket without sightline or loss. | Workbench assemblies. | Outlined curved path between sockets. |
| **Half-power filter** | Playable | Passes half its input to its single output. | Workbench assemblies, including Split and Dim. | Module with an input, an output, and a ½ label. |
| **Light receiver** | Playable | Measures incident light from its authored approach. Latches and the Alarm accept anything above zero. Later fixtures can require an exact reading or a dark port. | Every optical goal. Latch 1.1, Alarm 1.3, carrier sensor and relay port 7.1. | Slotted sensor, lit or dark, with reading and target. The telemetry names each latch and the Alarm. |
| **Baffle** | Playable | Blocks light and occupies space. | Forces a route around. Appears 1.3 and 7.5. In chapter 7 it proves that blocking is not cancelling. | Solid hatched barrier. Mark the stop at the face where a path is blocked. |
| **Delay plate** | Planned | Adds 0–3 quarter-steps of phase on a coherent path without changing the path. Bolted plates have an authored setting. | The one control that decides which exit is bright. Taught 7.1. Returns 7.3, 7.5. | Double ring with `+0` to `+3`. Show the phase hand and both outcome meters. |
| **Coherent splitter and merge** | Planned | Divides a ray into equal intensities and adds one quarter-step to the turned branch. Where coherent paths rejoin, amplitudes combine at each exit. | Turns the Sealed Bay splitter into the interferometer. Taught 7.1. Returns 7.2–7.5. | Splitter face with a coherence badge. At a selected merge, show the two incoming hands and each exit’s reading. |
| **Optical interlock interface** | Planned | Reads the carrier sensor and the relay port. Drives **Enable** while the carrier sensor meets its threshold and the relay port meets its dark condition. | Passes an optical condition to a wired source. Taught 7.3. Returns 7.4, 7.5. | Two labelled sensor inputs and an Enable output. The inspector states which condition is unmet. |

### Wired parts

| Part | Status | Rule | Campaign board references | Reads as |
| --- | --- | --- | --- | --- |
| **Cable and ports** | Playable | One output to one input within the sender’s reach. Preserves the delivery. Double-tap a flippable part’s body to mirror its ports. Crossings keep routes independent. | Endless 3.1 teaches connecting leads. In 3.2, mirroring brings sockets within reach. In 3.3, a new lead replaces the occupied input’s lead. | Directional connectors and rounded leads. Live traces thicken and glow with delivered units. Fade near the reach limit, dash beyond it, gap at an overpass. |
| **Transmitter** | Playable | Supplies its authored strength, channel and source at each output. A transmitter with two outputs supplies the full marked strength at both. Pilot’s output is adjustable independently of pad loss. | Endless 3.1 has a basic feed and 3.4 uses two outputs. Beacon is bulk power. Pilot is the one sender Service trusts. Auxiliary is the wrong-source foil. | Round sender with one dot per output. State shows strength per output when there are two. On keyed boards pair the channel with a shape. |
| **Receiver** | Playable | Checks channel, source and an inclusive strength band. Terminal, Recorder and Service are named fixtures. | Every wired goal. Readings at the loads also show failed attempts. Taught in Endless 3.1 and campaign 2.1. | Slotted face with current and target readings. Quiet, weak, strong, mismatched or accepted in text. |
| **Signal splitter** | Playable | Two, three or four outputs. Each gets an equal share of the total by physical output count. Unwired outputs dissipate theirs. | Endless 3.20 and campaign 2.2 teach strength control and fan-out. The campaign reuses it in 2.5 and the workshop design in 4.3. | Multiport body with a fork. Draw each actual port. The blueprint below the symbol shows ½, ⅓ or ¼ per output. The State tab shows the live strength per output in u, including 0 u when quiet. |
| **Attenuator** | Playable | One in, one out. Hold to set each pad’s wired loss independently to 0, 10 or 20 u. Pads wired in series add their losses. Delivery stops at zero or below. | Endless 3.23 and campaign 2.3 teach strength matching. Campaign 2.4 and 2.5 use it for staged handoffs. | Tapered body, stepped-down trace and current loss on the part. |
| **Alarm blocker** | Playable · named composition | A Join into a band check. Adds strength on inputs A and B. Accepts 25–35 on channel 12. The capstone requires the final feed to come solely from Beacon. | Endless 3.24 and campaign 2.4 teach the wired live line. The campaign reuses it in 2.5. | Two input dots with feed readings, a combined meter and the accepted band. The blocker reading’s diagnostic names the active sources during handoff. |
| **Relay** | Playable | One in, one out. Extends reach while preserving source, channel and strength. The data design also preserves payload. | Taught in Endless 3.5 Long Reach. The campaign reuses it from campaign 3.1. | Two aligned sockets and a forward chevron. Readings on both legs match. |
| **Selector switch** | Planned · Switch primitive | One input, two attached outputs. Forwards the intact delivery through the selected output on Send. | One line, two destinations, in sequence. Taught 3.2. Returns 3.4, 6.4 and as the junction selector on the Station Map. | A/B lever with both cables visible. Selected leg marked in text and with a solid trace. |
| **Keyed socket** | Planned · Filter on a receiver input | Accepts only its labelled channel and reports a mismatch at the socket. | Makes channel a requirement. Taught 3.3. Returns 3.4, 5.1–5.3, 7.4, 7.5. | Number or letter with a matching shape on the socket and on the arriving pulse. |
| **Note receiver and audio terminal** | Planned | A note receiver checks its assigned channel and strength. The terminal plays the authored sequence when all notes are fed on one send. | Carries the channel clue and the acknowledgement the player recognises in 7.4. Taught 4.1. Returns 4.3. | Note labels light individually. Ordered visual cue with replay alongside the audio. |
| **Keyed AND gate and Key latch** | Planned · named compositions | Filter A into a Pass controlled by Filter B, then a Relabel to `KEY`. A and B must arrive at their matching inputs on one send. The gate emits `KEY` on its own output. The latch opens on `KEY`. | The archive’s lock, and the model for Enable. Latch taught 5.1, gate 5.2. Returns 5.3. | Two labelled input indicators into an AND face and one Key socket. A separate latch indicator. |

### Workshop parts

| Part | Status | Rule | Campaign board references | Reads as |
| --- | --- | --- | --- | --- |
| **Fan-out core** | Planned | One input and two or three standard outputs. Produces the matching strength split. | The player’s first built tool. 4.2, used in 4.3. | Fork emblem with sockets that appear as ports are fitted. Bench values update with the port count. |
| **AND core** | Planned | Two differently keyed inputs and one Key output. Implements the same-send condition. | The second built tool. 5.2, used in 5.3. | AND face with an A/B position diagram. Preview missing and matched inputs. |
| **Standard and keyed port modules** | Planned | Attach to compatible core positions as inputs or outputs. A keyed input adds its channel condition. | Port count and keys are the design decisions. | Snap-in connector with an arrow, direction text and a channel shape when keyed. |


### Data parts

Optical and wired housings use the same payload rules. Bits introduces the optical parts. Later groups and the campaign reuse them through wired sockets and media adapters.

| Part | Status | Rule | First use and reuse | Reads as |
| --- | --- | --- | --- | --- |
| **Bit source** | Optical playable. Wired planned. | Emits one fixed or editable bit on a live line. A word source bank has a separate outlet per lane. | 2.1 One Bit. | Show the bit next to its source and strength in State. |
| **Bit matcher** | Optical playable. Wired planned. | Checks the received bit along with its strength and channel. | 2.1 One Bit. | Show received and expected bits with a labelled failure. |
| **Four-lane word matcher** | Optical playable. Wired planned. | Checks four separate lit bits as one ordered word. | 2.15 Only One. Campaign 6.2. | Four target digits, input rings and a readout on the housing. An empty lane shows a dash. |
| **Bit inverter (NOT)** | Optical playable. | Complements one bit at the incoming strength. | 2.11–2.17. | Standard triangle and output bubble, with an outgoing bit reading. |
| **Optical register** | Optical playable. | Captures one bit when the separate power input is live. Sends a copy of that bit. | 2.3 Send Again and the final sends. | Power lamp, stored-bit label and tappable send mark. |
| **Powered repeater** | Optical playable. Wired planned. | Sends a copy of one bit at each of its two outputs at the configured strength. | 2.18 Powered Copy. Wired form in 8.7–8.8. | Two separate bit and strength readings. |
| **AND and XOR gates** | Optical playable. | Read one valid bit on each input and emit the result as one bit. | 2.22 Both Ones and 2.25 Exactly One. | Conventional distinctive gate shapes with A and B inputs and a result reading, including a lit zero. |
| **Optical selector** | Optical playable. Wired planned. | Forwards the complete delivery through the lever’s selected output. | 2.28 Same Bit, Two Stops. Wired version in 7.1. | A/B lever and labelled active exit, with accepted sends listed separately. |
| **Optical and wired splitters** | Optical bit copying playable. Wired data planned. | Copy one bit to each separate output and divide strength. | 2.4 Copy Light and 2.8 Branch Out. | Identical bits at separate outlets, each with its share of strength. |
| **Private transmitter** | Planned. | Four named bit paths share a channel control and an Enable input. Each line carries its own bit while Enable holds. | Campaign 7.3–7.5. | A four-lane header display, channel badge and Enable lamp. |

### Radio, power and other Endless parts

The slot catalogue assigns these parts to Endless fixtures. Test each planned rule with its lesson and application before shipping.

| Part | Stage | Mechanics | Visualisation |
| --- | --- | --- | --- |
| Baffle, concrete and mesh | Playable | The baffle blocks light and occupies space. In mixed fixtures, concrete blocks both light and radio and mesh blocks light while passing radio. | Solid hatched barriers and an open grid for mesh. Mark the stop at the face where a path is blocked. |
| Optical-to-radio converter and antenna target | Planned for group 5 | Converts an accepted beam to a straight radio path in the authored direction. The antenna reports arrival. Keyed converters in 5.16–5.19 check the originating laser. Radio ignores light-only parts and passes the mesh in its fixture. | Optical aperture joined to a radio glyph. Use a dashed radio path and a labelled antenna socket. |
| Observer or path marker | Trial | Makes marked and unmarked paths distinguishable. Classical targets sum their intensities across marks. The quantum fixture shows the corresponding loss of interference in its balanced setup. | Marker ring, labelled path pattern and violet accent. The pattern and text identify the mark with colour off. |
| Amplifier | Trial | Multiplies incident intensity by four and preserves phase in **Door Cutting**. | `×4` gain plate with incoming and outgoing light readings. |
| Rated mirror | Trial | Reflects as usual at up to 250 incident units. A reading above 250 fails the attempt in **Door Cutting**. | Mirror with a `250 u max` plate and an overload mark. |
| Power-rated door and side output | Trial | The door absorbs light and opens at 350 incident units or more. The side output reports residual light. | Door threshold meter and a separate side-output reading. |
| Broadcaster and wireless receiver | Playable. Introduced in 4.1 Antenna Test. | Broadcaster takes one wired input and transmits across a circular coverage area, inclusive of the boundary. Each coverage ring costs 10 u. The protected receiver in 4.13 requires zero delivery on the monitored channel. The guard in 5.A allows signal below 40 u. | Concentric coverage rings and live receiver readings. |
| Radio transceiver | Trial · named composition | **Transmit** takes a cable input and emits a directional radio hop. **Receive** accepts a directional radio hop and supplies a cable output. Each mode carries the same source, channel, strength and payload through the conversion. | Label Cable and Radio ports and show the selected mode and direction. |
| Radio repeater | Trial · named composition | Accepts a valid radio delivery and retransmits it in its set direction on the same send. The second hop starts at the repeater and uses its own reach. Source, channel and payload are preserved, with an authored output strength. Both hops must clear their path checks. | Two labelled radio legs with independent reach readings. Mark the leg that is blocked, out of reach or waiting for input. |
| Wired packet repeater | Planned · wired form of 2.18 | Accepts one valid wired payload and emits two copies through independent wired ports on the same send. Preserves source, channel and bit. Each output has an authored strength and reach. | Show one incoming bit and the two independent outputs. |
| Long-range bridge | Trial | A matched antenna pair transports an intact delivery across a fixed gap. Each side uses local wiring. | Matching antenna badges and a dashed hop between them. Each side shows its local connection state. |
| Base station | Trial | Receives local radio within a marked cell and hands it to a paired station over an authored backhaul. The receiver must be eligible in the far station’s own cell. Preserve the delivery across the link. The first fixture establishes one direction per send. | Show the two cell outlines, the distinct backhaul and each terminal’s coverage and channel status. |
| Channel converter | Trial | Accepts one specified channel and forwards the same payload, strength and source on another authored channel. | One labelled socket per side with a change indicator between them. Show both channel labels at once. |
| One-packet buffer | Trial · named composition | A live power input enables automatic capture of one valid packet into an empty slot. Later arrivals while full leave the existing packet in place. **Release** sends the stored packet into the connected route and clears the slot on a committed release. Reset empties the slot. | A one-slot register with Empty or Full and a readable saved bit. Show capture power and the Release control on the board. |
| Arrival counter | Trial · named composition | Counts valid arrivals on its input across an authored number of explicit sends. One arrival counts once per send. Reset clears the window and count. | Count and target with one mark per accepted send. The inspector lists the arrivals in order. |
| Pulse source and timed receiver | Trial · named composition | On the timing bench, an enabled slot emits one burst on **Step**. The receiver records arrival or quiet for each numbered slot. The solve checks the ordered pattern and Reset clears the record. | Numbered slots show the authored pattern and the observed arrivals side by side. The player steps by slot at their own pace. |

### Quantum trial parts

| Part | Mechanics | Visualisation |
| --- | --- | --- |
| Pair source and single-photon source | Prepare a new pair or one simulated photon per trial. Pair members share a trial ID. | Source badge with the trial number and separate outgoing quantum paths. |
| Analyser and detector | Analyser selects the measurement basis. Detector records one local result per trial as a measured bit. | Straight/Diagonal labels on the analyser. A detector flash has a static `0` or `1` report beside it. |
| Comparison terminal and archive | Collect both reports by trial ID, identify missing reports and compare or sort existing records. | Two columns of detector reports with shared trial badges and matched totals. |
| Joint measurement and correction modules | In the teleportation fixture, the joint measurement produces two classical bits. The correction module uses them and the supplied entangled partner to recover the input state. | A two-tile report path drawn separately from the prepared-system path. Mark the selected correction. |
| Coherent operation modules | In the quantum-switch fixture, operations A and B apply in the order encountered along each prepared path. Recombination exposes the relative-phase outcome. | Label both paths with their operation order and show the detector result after recombination. |

### Signal paths and blockers

The route determines what can carry a delivery and what can stop it. Laser light and radio are both electromagnetic, with separate path rules in the game. A pulse is a brief burst that can travel along a path. Test Line’s travelling pulse shows where a live delivery flows. the 8.13 Pulse Timing trial gives individual bursts numbered send slots.

| Path | Stage | What determines arrival |
| --- | --- | --- |
| **Free-space light** | Playable | The ray travels straight between optics, turns at a mirror and stops at the bay’s baffle. A sensor must receive it from the authored direction. |
| **Wired signal** | Playable | A cable links specific ports within their reach. A connected cable can stop delivering when a part moves out of reach. Receivers apply their channel, source and strength checks to an arriving signal. |
| **Directional radio** | Playable | A hop must reach a compatible antenna along a straight line. A concrete shield stops light and radio in these fixtures. The mesh fixture stops light and passes radio. Display the material’s blocked paths on inspection and draw a stop marker where the hop meets a shield. |
| **Radio coverage** | Playable | A compatible receiver can be reached anywhere in the footprint, including the boundary. A direct radio path crossing the concrete shield in Blind Corner fails even inside the footprint. An antenna can be reached from an origin beyond the shield’s edge. |
| **Backhaul between stations** | Trial | A fixed pair carries an accepted delivery between two local radio cells. Inspect each local path separately from the fixed link. |

Keep medium, channel, payload and timing legible as separate properties. A wired-to-radio transceiver changes the path while preserving the message. A channel converter changes the channel while preserving the message and path type. A signal shield interrupts a path. The Test Line **Alarm blocker** is the name of the powered two-input safety receiver.

## Later Endless fixture designs

The lesson and application in each row have separate numbered slots. These are isolated prototypes for the rules. Apply the additional routing, receiver and sequence constraints in the revised catalogue when authoring the full boards.

| Endless slots | New mechanic and first lesson | Application and progression |
| --- | --- | --- |
| **8.5–8.6 · Channel Converter** | Swap one authored channel for another at a converter while carrying the same bit. Compare its input and output labels and payloads. | Send a bit to exact-match receivers on two channels, one direct via the selector and one through the converter. Builds on 7.2 Marked Sockets and 2.15 Only One. The source stays fixed and an inline device changes the label. |
| **8.7–8.8 · Packet Repeater** | A powered repeater takes one bit and emits a copy on each of its two wired outputs at their configured strength. | Feed two keyed receivers at least 35 u from a 40 u repeater. Relabel only the far branch. Builds on 2.18 Powered Copy and Test Line’s receiver bands. |
| **8.9–8.10 · Store and Forward** | Use a one-bit buffer to hold a bit and release it later. Change the source bit while the powered buffer is full. Read the original bit in the slot. | Store the first bit, deliver the second directly, and release the first to complete the two-send sequence. Builds on Bits’ stored sends and Dispatch Code’s sequence. A Release empties the wired buffer. |
| **8.11–8.12 · Count the Arrivals** | Send to an arrival counter over a small fixed window. Compare a quiet or wrong-channel send with a valid arrival. | Deliver a specific count to each of two destinations through a selector over a shared send window. Builds on Switchboard and same-send validation, with a result that depends on several sends. Recirculating networks are a research question for later. |
| **8.13–8.14 · Pulse Timing** | A pulse source has three numbered send slots. Toggle a slot to emit one burst and step through the slots to see when it arrives. | Send keyed bursts in slots 1 and 3 to the first receiver and use slot 2 for the second receiver. Check arrival and quiet in both rows, in order. Builds on Count the Arrivals by making the position of each arrival matter. |
| **9.7–9.8 · Power Bench** | A rated mirror fails above its incident-light limit. Start with one mirror and a fixed amplifier fixture. Compare the incident readings at the same mirror with and without the amplifier in the path. | **Door Cutting** uses a coherent split-and-rejoin fixture to keep each mirror within its limit while the door gets enough power. Builds on In Step’s redistribution between outputs. |
| **10.1–10.2 · Send and Receive** | Set a transceiver to **Transmit** to turn a cable delivery into a radio hop. Set its partner to **Receive** to recover the same delivery on cable. Inspect the channel and payload on both sides. | Wire a terminal on each side of a radio-only gap. Send a request across, then swap the two modes and send a reply. Builds on 4.5 Edge of Coverage, 5.11 First Conversion and 7.1 Switchboard’s separate sends. |
| **10.3–10.4 · Radio Repeater** | Place a repeater where the first radio hop reaches it. It retransmits the same delivery from its own location. | Place the repeater beside an opening in a shield so the two hops can go around the shield’s edge. The direct path is blocked even though it is within reach. Builds on Long Reach’s two-leg route and the barriers in 5.12 Mesh Window and 5.13 Around the Shield. |
| **10.5–10.6 · Long-range Link** | Route a delivery through a matched antenna pair with two short local cables. Observe the same channel, strength and payload across an otherwise unreachable gap. | Combine the bridge with a local broadcaster on the far side. Use a selector to test the local branch and bridge branch on separate sends. Builds on the one-output relay and the coverage set. |
| **10.7–10.8 · Base Stations** | A base station accepts an uplink from a terminal in its local radio cell and hands it to a paired station over a fixed link. The paired station delivers it in its own cell. | Place or select stations so the sending terminal and intended receiver each have local coverage. Keep a protected receiver outside the far cell. Builds on Radio Coverage and Long-range Link. The long-distance leg is fixed, so the puzzle depends on both local cells. |
| **11.1–11.2 · Paired Signal** | **Paired Signal** teaches paired reports and same-basis correlation on a fixed fixture. The player brings both measured bits to a comparison terminal. | Steer each report over an ordinary cable route and use the analyser settings to meet the correlation target. Builds on 2.1 One Bit’s `0` and `1` deliveries. Each follow-up introduces its own rule after a focused playtest. |

### Release and validation

1. For each numbered slot, record the new behavior, its prerequisite and one winning replay. Include a failure that isolates the new rule. Verify optional goals and run the fixture on a small phone with static diagnostics and sound off.
2. For radio, test an in-range hop stopped by a shield, a clear hop carrying too little strength, both directions of a transceiver link, a repeater missing its first hop, and a valid backhaul with one endpoint outside a cell.
3. For data, test missing, wrong-channel and valid arrivals. Verify both strengths and both copies of the packet on a repeater. Check that two pulses in the wrong slots fail the timing goal.
4. Bundle accepted fixtures and their replays in app updates. Give each fixture stable IDs and versions. Preserve completed boards and earned credit across compatible updates. Use a new save file for an incompatible progression revision.

### Group 11 · Quantum bench prototypes

Vale’s optical bench teaches phase with classical beams. The quantum lab builds on that lesson with individual detection events, paired outcomes and records the player can route over ordinary station cables. Give the player an action to try, a result to compare and a short notebook explanation.

#### 11.1 Paired Signal and 11.2 Route the Reports

1. A **pair source** prepares one entangled pair per trial and feeds two analysers. Each analyser has two labelled orientations, **Straight** and **Diagonal**, representing the Z and X measurement bases. Each detector produces one local result, 0 or 1.
2. The player sets the orientations and wires both detector reports to a **comparison terminal**. The terminal pairs reports by trial number. It identifies a missing report and shows separate totals for each detector and for matched pairs.
3. For the authored Bell state Φ⁺, either detector on its own has equal probabilities of 0 and 1. With both analysers in the same orientation, paired results agree. With different orientations, all four pairs of outcomes are equally probable. Show the predicted distribution alongside a short, reproducible sample batch.
4. The goal is to bring both reports to the terminal and configure the analysers so paired results always agree in the ideal model. Completion checks the wiring and predicted correlation. The sample batch provides feedback and can be replayed. Once solved, the comparison terminal sends a calibration signal over a normal cable to unlock Vale’s lab note.

Changing one analyser alters what the two reports can reveal together. Each detector’s own 50/50 distribution holds across the other analyser’s settings, and the terminal learns the correlation when both records arrive over cables. Use a shared trial badge to identify a pair and animate only the physical paths and report cables. Matching outcomes in these two settings are a lesson about the authored state. A Bell test would need additional settings. [IBM on entangled states and measurements](https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/multiple-systems/quantum-information) · [IBM’s CHSH experiment](https://quantum.cloud.ibm.com/docs/en/tutorials/chsh-inequality)

**Playtest gate.** Verify the exact joint probabilities for all four analyser combinations, both local distributions, and terminal behavior with a missing or mismatched trial ID. Check that either matching orientation solves regardless of the sample drawn. Watch whether players can predict what changing one analyser does to the paired results and explain why the lab needs both reports.

#### Follow-up benches

| Effect | Puzzle to try | Builds on |
| --- | --- | --- |
| **11.3 Which Path** | Turn the familiar delay plate to steer detections to a target. Each simulated photon registers at one detector in the ideal bench. Add a path marker that makes the two routes fully distinguishable. In the balanced fixture, the two detectors then have equal probabilities for every delay setting. | In Step’s two output meters and Paired Signal’s distinction between an individual detection and the predicted distribution. |
| **11.4 Delayed Comparison** | Record the first detector’s hits, then choose how to measure the partner and route its report to the archive. One setting reveals path labels. The other lets the player sort the same first-detector records into two groups with complementary interference patterns. Recombine the groups to recover the unsorted totals. Keep the timeline visible so the player sees when the comparison becomes available. | The path marks from the preceding bench and Paired Signal’s requirement to match two reports by trial ID. |
| **11.5 Teleportation** | Supply an entangled pair, perform a joint measurement at the sender and route its two classical result bits to the receiver. The player’s route enables the receiver to apply the appropriate correction and restore the input state there. Teach this with four known correction outcomes before combining it with a wiring constraint. | Paired Signal’s separation of quantum paths and report cables, plus Data Deck’s ordered bit fields. |
| **11.6 Quantum Switch** | In an advanced bench, send two coherent paths through the same operations in different orders, A then B and B then A. Recombine the paths and inspect which detector fires to identify the relative phase. Use a known commuting pair and a known anticommuting pair as fixtures. | The split-and-rejoin geometry from In Step and the individual detections from the single-photon bench. |

Use separate port labels for quantum paths and detector reports. A workshop splitter can copy a measured report. Quantum paths carry the prepared system through the authored operations, and a fresh trial supplies a new preparation. [Which-path and erasure experiment](https://journals.aps.org/prl/abstract/9.1103/PhysRevLett.75.3034) · [Delayed-choice experiment](https://journals.aps.org/prx/abstract/9.1103/PhysRevX.9.021055) · [Quantum teleportation protocol](https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/entanglement-in-action/quantum-teleportation) · [Quantum switch experiment](https://www.nature.com/articles/ncomms8913) · [No-cloning theorem](https://quantum.cloud.ibm.com/learning/en/courses/basics-of-quantum-information/quantum-circuits/limitations-on-quantum-information)

### 9.8 Door Cutting · Power trial

Treat power and heat as game units. Show current value and threshold together. The source emits 100 light units. A ×4 amplifier preserves phase and multiplies intensity by four, which means doubling complex amplitude. The first splitter sends 200 units into each branch. In the pictured route, the two-quarter-step plate on the turned branch sends the full 400 units to the door at the second splitter and leaves the side output dark.

| Part | Rule for the prototype |
| --- | --- |
| Door | Opens at **350 units or more** of incident light. It absorbs the beam for this bench. |
| Rated mirror | Cracks **above 250 units** of incident light. Exactly 250 is safe. In this bench, only the two routing mirrors carry the rating. |
| Splitter | Uses the existing coherent rule. It has no heat constraint on this bench, so the first splitter can accept 400 units. |
| Side output | Displays its reading when inspected. Give it a threshold only if keeping it dark becomes a separate objective. |

While editing, the meters predict the result. Each committed edit evaluates the arrangement once and animates the result. Measure incident light on each rated part before it acts. A mirror overload fails the attempt even if the door also reaches its threshold in the same evaluation. Retain the arrangement for the next edit and update the result when the player commits a change. This first bench needs no elapsed-time heat buildup or persistent damage. Treat reachable recirculating light as an unsupported arrangement for this power prototype. Use an explicit cycle result so the existing path cutoff cannot silently determine a thermal outcome.

Acceptance examples for the pictured route, with the side output visible during inspection.

| Delay | Door | Side output | Each mirror | Outcome |
| --- | ---: | ---: | ---: | --- |
| 0 quarter-steps | 0 | 400 | 200 | Door closed |
| 1 or 3 quarter-steps | 200 | 200 | 200 | Door closed |
| 2 quarter-steps | 400 | 0 | 200 | Door open |

Add threshold tests at 350 and 250, immediately below and above each, and with a simultaneous door hit and mirror overload. Decide on any wider damage or timing model after the lesson is playable.

## Visual direction

Use the same drafting sheets, part symbols and type across Tutorial and Endless. Match the selected paper and symbol styles on both puzzle paths and on the board. The [current drafting references](art/reference/README.md) show the source artwork and representative playable sheets.

- **Drafting marks.** Use DINish Condensed for the sheet lettering, letter the grid along its upper edge, and give each part a distinct letter on its board and repeat it in State. When a part name includes a letter, use that same letter in its callout. Use the shared callout layout on optical and wired boards. Keep notes clear of ports and live paths. Draw incidence arcs where a live ray reflects and mark rays leaving the board with an arrow. Keep blueprint lines decorative. Show wall feedthroughs as openings in the wall. Show the physical parts, live traces and selected cable previews. Show a placement ring only during a drag to indicate the current drop point. On wired sheets, label an inspected lead with the board’s jack-to-jack measurement in tiles. [DINish](https://github.com/playbeing/dinish)
- **Optical details.** On the Drafting sheet, a fixed mirror has a plain circular outline and a movable mirror has a dashed travel ring. Extend the reflecting face toward the circled part letter where there is room, put a short axis mark on the free side of a reflection, and attach the laser’s leader to the edge of its casing.
- **Sheet finishes.** Paper, Aged paper, and Blueprint use the background gradations from their artwork references and lighter rules inside the sheet. Aged paper and Blueprint soften the printed ink and add subtle wear. Light uses a flat background. These four sheets share a Part Symbols picker with Drafting, Schematic and Pictogram. Remember that choice when switching sheets. Glass, Night Survey, Harbor Workshop and Brass each use their own exclusive parts and hide the picker. Glass uses a charcoal mineral finish with faint copper circuit traces that follow the edges and cross beneath the playing grid. Use ice-blue signal traces and amber alarm beams.
- **Glass parts.** Use polished lenses for mirrors, beveled prisms for optical splitters, and glass housings for wired parts and Workbench modules. Retain reflecting faces, socket positions, lit targets and the two bolts on anchored parts. Use the shared symbol renderers in the Parts guide and appearance previews. On the board, derive the glow from source output or received energy. Use cool light at low power and brighter amber at high power. Update the glow from live optical, wired and radio readings and active Workbench test feeds. The Parts guide explains the glow alongside the exact readings and targets in State.
- **Night Survey.** Set a bound ivory notebook beside the two-dimensional ink-navy survey map. Use rounded, stacked pages, a brass binding loop, and raised Puzzle and State tabs. Print the puzzle title and objective on the page. Draw the river and contours faintly beneath the entire playfield and Workbench area. Mark the grid with survey dots. Render main signals in ice blue and alternate feeds and alarm beams in violet. Survey parts use circles for transmitters, rectangles for receivers, trapezoids for splitters, octagons for alarm blockers, and capsules for attenuators. Put the fraction inside a wired splitter and the live reading beneath it. Preserve sockets, bolts, unit readings and the existing signal direction and strength cues.
- **Harbor Workshop.** Offer a cartoon repair bench alongside Glass, with illustrated steel panels and rope around a recessed teal grid. Shade the upper and left edges of the playing surface and give the toolbar individual raised buttons. Tuck the small mooring bollard over the lower-right rim when the puzzle panel has room for it. Workshop parts share illustrated three-quarter-view housings across the board, Parts guide, and previews for optical, wired, radio, and fabricated parts and all five Workbench modules. Draw reflecting faces, live lamps, fixing bolts, branch marks, and sockets from game state. Use drawn paths and fittings for cables and fiber, and scale the illustrated wall, mesh, and feedthrough treatments to the board geometry. Draw exposed light on optical and hybrid boards with a heavier full-power stroke and fine, readable branches after each split. A mirror retains the incoming branch's width. The Parts guide and Divided Beam lesson explain what the thinner paths mean.
- **Brass.** Use a Victorian submarine console with a blue-black pressure hull, bronze fittings, a visible piston and an observation window into the sea. Surround the main console with a procedural bronze rail and pipe collars outside the controls and playfield. On Brass, use mounting dots, compact letter badges and live paths. Omit decorative leaders, angle arcs, witness marks, travel rings, cable length notes and obstacle callouts. Keep functional leaders for bit labels. Brass uses its own part symbols. Draw compact wired parts with analog receiver dials, brass binding posts for splitters, a coil or pilot lamp for sources, and a knurled knob for attenuators. Receiver needles follow incoming power. Give the two-, three- and four-way splitters distinct machined housings, one illuminated window per output when fed, and a bronze collar on each output arm. Keep the fraction on the housing and live output below it. Seat beam-splitting prisms in octagonal mounts without obscuring the reflecting face. Use a 3.1 logical-pixel core for full-power optical beams on Brass. Clear crossings within the beam layer so the panel shows through naturally. State shows the exact reading and target. Use lacquered contacts for relays, copper whip masts for broadcasters, brass dishes for antennas, and separate housings for wired cases, emitters and pickups. Draw the actual reflecting face over brass-mounted mirror and prism artwork. Keep source and receiver apertures and optical-to-radio direction marks aligned with live routes. Use compact housings in the Workbench picker, mounts and Parts guide for the interlock, fan-out, pad, optical splitter and filter. Show brass feedthrough collars, distinguish iron baffles from mesh and amber interference hatching, and identify optical fiber by its blue-green core. Use thin continuous cable tracers with a warm coral normal feed and gold alternate feed. Scale trace width, brightness and arrow size to the delivered strength on the board’s shared scale. Keep the faintest live leads visible and retain the out-of-range dash and reach fading.
- **Path strength and reach.** Show the units carried by each live segment through its thickness and glow. On wired boards, larger deliveries draw thicker traces and larger travelling pulses. Use a shared scale based on the board’s strongest rated transmitter so split and attenuated branches can be compared even as source settings change. Compress the scale to keep low-unit feeds visible. Continue to fade cables near the reach limit and draw out-of-range cables as neutral dashes. Use exact readings at devices for thresholds and retain thickness cues with reduced motion.
- **Result stamps.** Show **APPROVED** when the entire puzzle passes and **FAILED** when an alarm trips or an assembly fails its fixture test. Show the stamp in the result dialog. On dismissal, open Puzzle and center the larger APPROVED stamp over the goal. Use an opaque backing to cover the text beneath the stamp without shifting the goal text. Put FAILED at the right of a separate row directly below the goal. Wrap the reason and recovery instructions to its left and underneath it. Use the same placement across circuits. Clear it when the current board returns to an unfinished state. In the Workbench tutorial, stamp the result of **Test**, put the blueprint save instruction below the stamped goal, and clear the stamp when the design or feeds change. Use angled ink on drawing sheets and the Night Survey notebook, a tinted indicator on Glass, and a framed status plate on Harbor Workshop and Brass. Use the theme’s approval and warning colors with explicit result text.
- **Sealed Bay.** Keep the laser, latches and anchored mirrors at their authored positions. Drag loose parts until a placement ring appears. Tap any mirror or optical splitter to rotate it in place. Lay out the movable parts around the initial beam. Draw the straight rays on their actual approach and exit sides, with a bright, thick core at full power and visibly thinner, dimmer branches after each split. Leave a visible gap where independent rays cross. The telemetry shows received light in units relative to the 100-unit laser. A latch or alarm that needs light requires a reading above zero.
- **Shared optics.** Align the reflecting face with the projected grid. On drafting sheets, draw one angle mark per optic at a live point of reflection. Keep rays on their projected lanes. Draw one inlet bar centered on the aperture whenever a receiver accepts an off-center lane, including when only one beam arrives. Run register beams up to the corresponding drawn data, power or output jack.
- **Test Line.** Foreground signals use coral for Beacon and pale gold for Pilot. The board starts with the Recorder above the three-way splitter and the Terminal to its right. The four-way splitter has two right-side outputs and one each at the top and bottom. Move the alarm branch into reach to route it below the main split.

### Shared puzzle layout

Use the shared puzzle console for every puzzle group and theme. Give the left pane to the playable board, with the information panel on the right and equal vertical safe margins. Apply the active sheet’s colors and part symbols across both panels.

- **Board controls.** Draw the grid at full height within its original margins. Place the star box over clear space inside the grid, starting at the upper-left corner. Route part callouts around it. Tapping the stars opens Hint. Keep the magnifier at the board’s upper-right edge as the player zooms or pans.
- **Zoom.** Start with the whole grid visible. Pinch to zoom up to 3× and drag open space to pan within the board edges. The magnifier jumps to 2× and changes to **Fit board**. The information panel and tray stay in place. Apply the same zoom gestures in Tutorial, Endless and the Workbench. Keep zoom and pan as view state.
- **Puzzle and State.** Open each puzzle on **Puzzle**. Show its title, sheet number, objective and exact requirements. Keep the goal text larger than live readings and keep solution guidance in Hint. **State** lists deployed equipment and live target and alarm readings in a scrollable table, with wired lead stock below. Use the grid, tray and State for matching reference letters. Retain part names and readings for assistive technology. Use u for wired strength and loss, with 0 u for quiet signals. Show the splitter fraction on or below its symbol and the live strength per output in State. Use a word for fabrication state and symbol-only marks for passive optics.
- **Tray.** Show the shared tray on every puzzle with stowable parts. Start it open at the bottom of the information panel so it is visible in both tabs. Keep the tray and its header out of the board’s layout and zoom area. Use drafting registration corners to mark each slot and match the grid’s circled part letters and themed symbols. The entire header, including empty space, toggles the tray. Use a downward disclosure arrow when open and a right-pointing arrow when collapsed. Show the stored-part count when the collapsed tray holds parts. Keep accepting returned parts while collapsed.
- **Toolbar and feedback.** Share the toolbar above both tabs. Put **Next** at its right end on the Endless main path and enable it only while the board passes. Use **Finish group** at the capstone and **Finish puzzle** on side puzzles. Show alarm recovery under the goal. Keep puzzle-specific controls and feedback with the board. Dismiss the solve result to return to the current board and advance through the toolbar.
- **Verification.** Run the all-puzzle layout checks when changing the console, tray or playable board. Check both information tabs and both tray states on phone and tablet layouts, including enlarged text. Verify the header’s full-width touch area and the grid’s dimensions when the tray opens or closes.

## Mobile interaction and presentation

The group path, puzzle path and board are the current screens. Group 2 keeps play on the optical board. Bits parts appear in **This puzzle** and **Optical** as they are discovered. The Station Map belongs to the later campaign.

- **New components.** Give every component a compact housing and a representation in each theme and selectable symbol set. Reuse the representations in State and the Parts guide. Keep touch targets generous.
- **Bit labels.** Attach each bit label to its laser, beam branch, receiver, or register with a short leader. Place labels in clear space away from hardware, live routes, other labels, and result marks.
- **Bit travel.** When a committed edit changes a bit’s route or value, send a visible bit tile along the drawn beam. Fork the tile at a splitter. Flip the tile as it passes through an inverter. Replace the travelling tile at its destination with the received bit label and the new input mark. Let the arrival appear before opening the solve dialog. With reduced motion, show the resulting values and marks immediately.

- **Parts guide.** Use the same open-book icon in puzzle and Workbench toolbars. Open on **This puzzle**, with a symbol and short rule for each part type in the current fixture. Show **Optical**, **Wired**, **Radio** and **Cables** tabs as the player encounters parts in those categories. Opening a board reveals its parts even before the first edit. In Light, show both shares and the joined strength at a latch. In Bits, show optical strength and logic voltage separately. Explain lit zero, no data, conflict, lane order, independent repeater outputs, gate inputs and the send record in the relevant entries. For the register, explain power-gated automatic capture, retained data and how to tap the housing to send. In Wire, label physical splitter outputs, show pad loss and output, and show each alarm input alongside the combined band and source. In 5.1 describe the emitter and pickup ports, readings and local reach. In 4.1 Antenna Test explain the broadcaster’s rings, the antenna’s channel and the 10 u loss per ring. Save discoveries across groups and retain them through Reset and replay. Add a **Controls** tab for board zoom, placement, rotation, wiring, readings, undo and reset as applicable.
- Give each optic a generous hit area independent of the painted block. Tap a rotatable optic to turn it and drag a loose optic to move it. Commit on a valid drop. A cancelled drag restores the start state and each completed move or rotation adds one undo step. On benches with adjustable delays, give the delay plate an explicit adjustment control.
- On signal boards, use tap-to-connect as the primary interaction. Use the board to show cable connections and the readings panel for measurements. Detach cables with a double-tap on the board or the screen reader’s disconnect action on the source part. Keep **Undo** available for changes to wiring and tools. Give moving pulses a static equivalent with drawn cable paths and receiver readings. Pair melody playback with ordered visual cues and keep sound settings available from the board.
- In the later campaign the Station Map uses the wired board’s gestures: tap a door, then a feed socket, and drag kit parts to placement dots. Each room shows its name, band, current feed and state in text: dark, strong, weak, woken, restored or latched. Keep the front’s position and the restores left before its next climb visible. Expose the same rooms, readings and kit in a semantic list on a phone.
- Keep the brief short, use the freed space for a larger board, and show one selected part or merge readout at a time. Keep receivers and their states visible. When Clocks is on, prioritise the two incoming hands at the selected merge. Make the unlit exit visible with a dashed stub or icon when explaining cancellation.
- On a board with a delay plate, label it with two rings or a **+2** marker and show the predicted output during edits. Give the sensor an explicit reading or remove it from the default view. Show the solved-route explanation after a committed edit meets the goal. Put **Undo** within thumb reach and keep **Reset** separate from the progression action.
- Verify the densest board at phone scale. Verify part selection and drag placement at full view and while zoomed. Give frequent controls platform-sized hit areas and test larger text, reduced motion, VoiceOver and TalkBack. Provide keyboard access and a semantic part list with placement controls for the board. [Apple game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls) · [Android accessibility](https://developer.android.com/guide/topics/ui/accessibility/apps)

## Technical direction

**Dart and Flutter for iOS and Android.** Use Flutter custom painting for the board and beams, with widgets for screens, controls, touch targets, receiver labels and the inspector. Keep the simulation in pure Dart. Bundle fonts, art, levels and audio locally. Use a versioned local save keyed by stable board and blueprint IDs. Pause decorative animation and audio in the background. [Flutter games toolkit](https://docs.flutter.dev/resources/games-toolkit)

| Layer | Responsibility |
| --- | --- |
| Simulation | Keep optical and network solvers deterministic and independent of rendering. The network evaluator returns delivery fields, payloads, paths and diagnostics. The optics solver returns beam segments, incident power, merge contributions and goals. Evaluate a send from one committed arrangement, then apply its station effects once. |
| Levels and solver | Define versioned board data with stable IDs, devices, initial positions, allowed moves, goals, hints and a winning fixture. Run the same solvers in the app and in Dart tests. Record the bounds of any search that tests whether a mechanic is necessary. |
| Campaign cycle and station · later | Generate the plan from a cycle seed and the player’s profile, built outward from a guaranteed line. Evaluate the Station Map with the wired evaluator, with rooms as devices. Apply the safing front as a pure function of committed commands. Persist the cycle separately from the profile. Check sampled seeds for every reachable mastery state in tests. |
| Game state | Apply link, disconnect, equip, move, rotate, delay, undo, reset and send as discrete commands. Store in-progress boards, blueprints, Endless results, route credit and settings locally. Give the later campaign its own discovery and story progress. Record the fixture version for each saved arrangement. Keep previews and animations outside saved state. Use saved blueprint versions for existing boards so later workshop edits cannot silently change their behavior. |
| Presentation and platform | Render a snapshot of state in Flutter. Expose receiver states, controls and the inspector through Flutter semantics. Keep storage and lifecycle calls separate from the simulation. |

The first device pass should include a small iPhone and a representative lower-end Android phone. Test first launch in airplane mode, crowded selection and placement, drag cancellation, short-screen layout, large text, background/resume, and restoration after process termination. For App Store review, ship the finished, self-contained game with enough content and polish to stand on its own. [Apple App Review Guidelines §4.2](https://developer.apple.com/app-store/review/guidelines/#minimum-functionality)

## Validation and measurements

- **Per-board measurements.** In every playtest, record time to solve, resets, undo count, hint level reached and abandonment for each board. Give each slot a target range by role: intro boards solve in under two minutes without Hint, facet boards in two to six minutes, and capstones in up to fifteen minutes with at most hint level 1. A board outside its range moves, splits or is reworked before the group ships. Plot each group’s medians in slot order and check that difficulty rises through the group and drops at the next intro.
- **Insight checks.** After each solve, ask the player to state what made it work. A board passes when most players name its registered insight. Answers like “I tried every spot” mark a board that is still selection rather than construction. On a twist, record the first attempted move and ask what changed the player’s prediction. On an optional route, check whether the player can name the extra decision that earned the star.
- **Difficulty evidence.** Use the five-band design audit to flag ordering and fixture problems before playtesting. Replays verify geometry, rules, saves and unlocks. Use first-time players’ decisions, solve times and hint use to judge the experienced ramp and whether a discovery lands.
- Playtest Light from a fresh save. Check whether players can predict a beam’s path, explain why the spare half matters and recover from an alarm trip. In Bits, ask players to predict the reading before editing, trace why a bright matcher fails and explain which lane they need. Try One Bit, A Lit Blank, Send Again, Conflicting Light and Only One with colour cues, animation and sound off. At Send Again, ask what will remain in the register when its input goes dark and what the remote matcher will read on the next Send. Then watch players apply that prediction to a fresh routing fixture. Playtest 4.1–4.2 for ring loss and 5.1–5.3 for diagnosing a quiet bridge stage. Use 2.20 to check whether players can predict where to regenerate a copy, 2.26 to check whether they can predict what XOR does with two copies of one source and 2.31 to check whether they can distinguish current arrivals from the send record. Sample the playable capstones 1.18, 2.31 and 3.19. At Across the Gap, ask which view can explain a quiet lamp with a bright pickup. Sample the planned capstones 3.25, 4.16, 5.19 and 6.17 as they become playable. In Wire, check that players can predict the unused share and the next alarm reading before changing a pad.
- For Bits, test quiet, unlabelled light, `0`, `1`, conflicting arrivals, a missing zero lane, wrong value and insufficient power. Check all 16 lane patterns at the four-input matcher. Verify that both split branches propagate exactly one copy of the input bit, that identical arrivals agree and that an inverter cannot create a bit from a quiet input. Check all four valid input pairs and every invalid input on AND and XOR. Test a quiet repeater input, lit zeros on both outputs and a split before and after regeneration. Test sending from an empty register, a saved zero after the input goes quiet or changes to one, two independent saved copies, capture attempts with quiet, conflicting or unpowered inputs, repeated Sends, replacement in just one slot, undo, reset and offline reload. Check wrong destinations, wrong order, repeated sends to the same destination, every silent requirement and the effect of edits or undo on accepted steps. Replay every Light board and its alarm recovery after changing the optical evaluator. For later groups, verify payload preservation across each adapter and compare a wrong channel with a wrong value. In Dispatch Code, check that changing source values or wiring clears the sequence and that switching A to B preserves it. On the final board vary channel, header and optical conditions independently.
- In the later campaign, regenerate a fixed seed and profile and compare the plan. For every reachable mastery state, sample seeds and check that each plan’s guaranteed line is accepted by the evaluator and that every story room becomes reachable. On the Station Map test both edges of a room’s band, a feed that reads strong until padded, a door just out of reach, a rewire that darkens a room with a board in progress, the front passing an unrestored room, an alarm trip that triggers a climb, and relaunch in the middle of a cycle. Verify that ending a cycle keeps the notebook, mastery, blueprints and latches and discards everything else.
- For every shipped bench, replay the registered winning configurations and check the minimum component budget by removing candidate spares one at a time. For lessons, test whether the taught behavior is necessary within the legal move space and inspect representative alternate wins for shortcuts. For a strength band, test both exact bounds, values just outside them, and a missing signal. Verify that each challenge’s optional goal is attainable. Record the assumptions and limits of any search.
- For an Endless group update, enter from a fresh save, finish a lesson and its application with loaner parts, then resume an older set after installing a new one. Compare progress and blueprint behavior before and after the update, including on an offline launch.
- Start with observations and manual records for the closed beta. Decide separately whether public-release measurement warrants event collection. Core play and saves work offline.

## Future campaign

The story, Station Map, and cycles are reserved for campaign development after the Endless work. The sections below preserve the mechanics, narrative and original chapter references for that phase.

**Revision 5 direction.** Build the first campaign as a hand-authored Station Map. Its rooms hold the Endless capstones and the story rooms, and wiring the map is itself a puzzle. Mastery remixes of Endless boards, from the [learning framework](#4--mastery-remixes--campaign), belong to the campaign. Generated boards rarely keep the authored insight that makes a puzzle satisfying, so keep station cycles and solver-generated variants as a later mode, reached after the rescue, once a prototype shows that a second cycle is fun. Campaign chapter numbers below are story references and never appear in the game. Endless slot numbers follow revision 5.

### Story

#### What happened

The player never sees this as one block of text. It is the truth every scene, record and notebook page must agree with.

1. **The fault.** The station protects itself by *safing*: on an alarm it latches its doors and holds them until an all-clear arrives on the control line. A fault in the **public relay** began feeding the station’s own safing command back into that line. Every all-clear the crew sent came back as another safing command. The command is still going round the control loop. Each time it comes past, every door that is not held on manual power latches again, and the pattern of latched bulkheads is different each time. These are the station’s **cycles**.
2. **The last check-in.** When the doors first latched, Vale, the signals lead, made the last public check-in and left the bay’s optical panel on manual power for whoever came to investigate. *“If we go quiet, come to the bay. I left the light on.”*
3. **The roll call.** With doors re-latching behind them, Vale called the roll on the Test Line recorder. All six answered. Her last words on the public line were *“Switch to the private channel. I’m taking us off the air.”*
4. **The shutdown.** Vale isolated the public relay by shutting down the optical bench that feeds it. She pulled the bench’s mirrors and delay plate so it could not be relit by accident. That bench also supplies the carrier for the **private service link**, so the link went down with it. This is the deliberate shutdown the player uncovers.
5. **The refuge.** She led the crew to the shielded service refuge. Its hatch latches once under safing and then ignores the control line. It releases from inside only after a **verified all-clear dispatch** arrives on the private service link. The transmitter for that link is at the optical bench, outside the refuge. Someone outside has to send it.
6. **Two records.** The private link was built for a relay fault and its settings are deliberately stored in two places. The **calibration recording** holds the private receiver’s channel. The **maintenance record** holds the dispatch header and the optical condition that enables the transmitter. Vale left Pilot holding the Test Line alarm blocker, wrote the note beside it, and left her notebook behind the bay’s inspection flap.
7. **Arrival.** The player docks during the missed check-in. Inside the refuge, the crew can still press the test key on the Service bell line. That line carries a bare ring with no voice or data, which is why the first reply is two taps.

#### Cast and terms

| Name | What it is |
| --- | --- |
| **You** | The responder who docks after the missed check-in. Unnamed, never shown. |
| **Vale** | Signals lead and the sixth name on the roster. The PRD refers to Vale as she. Her notebook explains every rule in her voice. |
| **The crew** | Six people including Vale. Placeholder roster in roll-call order: Imre, Sato, Brandt, Noor, Quill, Vale. Only Vale’s name is fixed. Final names are a writing task before campaign recording. |
| **Safing** | The station’s protective response. Doors latch and hold for an all-clear. Sealed Bay’s Alarm and Test Line’s alarm blocker are the two places the player handles it directly: letting either line drop looks like a new fault and re-latches the room. |
| **Public relay** | The faulty station relay. Isolated, and it stays isolated at the end pending repair. |
| **Service bus · channel 12** | The local wired bus on the benches and corridors. Safe to use. Strength-only on Test Line, so it rings but cannot talk. |
| **Private service link · channel 7** | The isolated link to the refuge. Needs the channel from the calibration recording and the header from the maintenance record. |
| **Relay port** | The exit of the optical bench that feeds the public relay. It must stay dark. This is the dark port of the title. |
| **Carrier sensor** | The other exit of the same bench. When it is bright and the relay port is dark, the private transmitter is enabled. |
| **Refuge** | Where the six are. Sealed until the all-clear dispatch arrives. |
| **Cycle** | One pass of the safing command round the control loop. The station re-latches, the player returns to the bay and the rooms beyond Test Line are laid out afresh. |
| **Trunk** | The power network the player wires from Beacon to wake rooms on the Station Map. |

#### What the player learns, in order

Each beat answers one question and raises the next. The exact clue is always written to the notebook so the finale can be completed with sound off.

| When | The player sees | Question answered | Question raised |
| --- | --- | --- | --- |
| Arrival · planned | Six names on the roster, hiss on the headset, a sealed bay with a powered optical panel. Vale’s last check-in. | | Is anyone aboard? |
| 1.1 First reflection | A flap drops open. Inside is Vale’s notebook, open at a sketch of one beam branching into two. | | Why did she expect a stranger to need this? |
| 1.3 The interlock | Two bolts draw back. Beyond the bay: six headsets on their hooks, a warm bench, Vale’s note beside the blocker. | The crew left in order, not in panic. | Where did they go? |
| 2.5 Test Line | The last roll call. All six answer. Vale takes them off the air. You call on Service and two taps come back. | Someone is alive and listening. | Where is the other end of the Service line, and why only taps? |
| 3.1 Long Reach | A corridor relay wakes and places the taps beyond the next junction. | The reply is aboard and close. | What is past the junction? |
| 3.4 Service Corridors | The Station Map now shows what lies above deck 6: the **Refuge · sealed · awaiting all-clear dispatch** and the **Private link · offline · needs receiver calibration and maintenance record**. | Where the crew is and what is missing. | What do the two records say? |
| 4.3 Vale’s Melody | Vale’s calibration recording. The private receiver listens on **channel 7** and answers a good test with three notes, **II · III · I**. | The channel. | |
| 5.3 Relay Archive | Vale’s maintenance record. It shows the repeated safing command, the relay shutdown and the move to the refuge. It gives the dispatch header **`0100`** and the instruction **“Keep the relay port dark while the carrier sensor is lit.”** | What happened, the header and the optical condition. | How to send a dispatch that the relay cannot hear. |
| 6.1 One Bit | The dispatcher log lists the crew’s refused all-clears. Each was sent on the public line and came back as a safing command. | Why the public line cannot be used. | |
| 6.4 Dispatch Code | The dispatcher accepts the header and arms the private line. The Optical bench can now appear on a plan. | The header is right. | Can the link come up without waking the relay? |
| 7.1 In Step | With both paths still lit, the relay port goes dark as the carrier sensor brightens. | A port can be dark without being blocked. | |
| 7.4 Frequency Check | The local test set answers channel 7 with **II · III · I** and stays silent on 12. | The channel is right. | |
| 7.5 Dark Port | The private terminal receives a live reply. Six IDs check in. Vale explains the fault and opens the hatch. | Everything. | |

#### Scene script

This is the planned campaign script. The playable tutorial uses teaching copy on the same puzzle fixtures.

| Scene | Status | Text |
| --- | --- | --- |
| **The silent station** (Arrival) | Planned | “You call the station as you dock. Six names on the crew roster, and only the hiss of your headset.” · “The bay is sealed. Its optical panel still has enough power to run the latch tests.” · “You replay Vale’s last check-in. ‘If we go quiet, come to the bay. I left the light on.’” · Action: **Inspect the panel**. |
| 1.1 solve | Planned | “The latch clicks. A flap drops open. Inside, Vale has drawn two arrows branching from a single beam.” Planned addition: the sketch is the first page of her notebook, and the Notebook tab appears here. |
| 1.2 solve | Planned | “Both test latches click. The panel switches to the live interlock. The lamp marked Alarm is already lit.” |
| 1.3 solve | Planned | “The alarm lamp holds steady. You hear two heavy bolts draw back.” |
| **Beyond the bay** | Planned | “Beyond the bay door, six headsets hang from their hooks. The test bench is still warm.” · “The Terminal and Recorder are dark. A single cable runs from Pilot to the alarm blocker. Vale has left a note beside it.” · “‘Keep the blocker live. Once Beacon takes over, use Pilot to call us on Service.’ — Vale” · Action: **Open Test Line**. |
| 2.5 solve · **The last roll call** | Planned | “The Recorder plays the last roll call. All six answer. Vale speaks last. ‘Switch to the private channel. I’m taking us off the air.’” · “You call on Service. Two taps come back through your headset.” |
| 3.4 solve | Planned | “Above the top deck, the map draws one more compartment. It is marked Refuge. Its hatch reads Sealed.” |
| 4.3 solve · **Calibration recording** | Planned | Vale, over three notes: “Private receiver, channel seven. If you hear this back, you have the right one.” |
| 5.3 solve · **Maintenance record** | Planned | “Relay returns our own safing command. Every all-clear comes back as an alarm. Bench shut down, relay isolated. Moving all six to the refuge. All-clear header zero-one-zero-zero, private link only. Keep the relay port dark while the carrier sensor is lit. — Vale” |
| 7.5 solve · **Ending** | Planned | Replay the two taps in the headset. Vale answers, “All six here. We’re opening the hatch from inside.” Show the six names from the arrival roster changing to **Safe**. The public relay stays isolated pending repair and the map marks the private route open. From here the player can return to the Station Map, replay a completed puzzle from the notebook, or choose **Play** on the title screen to open Endless. |

**Story across cycles.** Beats fire once, when their story room is first solved, and their order is fixed by the conditions in **Station cycles**. The first echo arrives after the last roll call: the lights drop, the doors latch and the player is back at Test Line with Vale’s notebook still in hand. The public relay stays isolated after the ending, so the station can continue cycling while the crew repairs it.

**Where story appears.** The room brief gives a practical objective. The equipment gives feedback while the player works. On a committed solve, the latch, recording or terminal reveals the consequence. Use a short full-screen transition only at a physical move between rooms, such as Arrival and Beyond the bay. A replay shows the room’s discoveries again and leaves the station map and notebook untouched.

### Station cycles

This section defines how the game is structured. The story, the core rules and the components are unchanged. What changes is delivery: after a fixed opening, every cycle latches the station into a new plan, and the player brings it back by wiring power to its rooms with the same rules the puzzles use. Each room’s puzzle is chosen to fit what that player has already learned. Every number in this section is a starting value for tuning.

#### The idea: the station is the board

The Station Map is a wired board. Its devices are rooms.

- **Beacon** is the source: 300 u on channel 12, as on Test Line.
- **A room** is a receiver with a wake band. Fed inside its band, it wakes and the player can enter it.
- **A restored room** is one whose puzzle has been solved. It becomes a splitter: it divides its feed equally across its doors, used or not, exactly as a wired splitter divides across its outputs.
- **A door** is an output. Opening a door means cabling it to the feed socket of another room within reach.
- **Kit parts** are loose parts the player places between rooms: pads, relays and splitters, with the rules they have on any board.

There are no cards and no luck at a door. The whole plan is visible when the cycle starts, and the cycle is a routing problem the player solves in stages, one room’s puzzle at a time. A player who has finished Test Line already knows every rule the station layer uses.

```text
deck 2      Workroom 45–60          Archive 90–110
                 ▲ 50                    ▲ 100
deck 1      Corridor · 2 doors      Passage · 1 door      Supply 20–60
                 ▲ 100                   ▲ 100                ▲ 100 → pad −50 → 50
hub         Test Line · 3 doors ─────────┴────────────────────┘
                 ▲ 300
            Beacon
```

#### The loop

1. **The echo arrives.** The safing command comes round the control loop and every room beyond Test Line latches. The Station Map shows the new plan: which rooms exist this cycle, where they sit, their bands, doors and rewards.
2. **Route power.** The player cables the hub’s doors to rooms in reach and adds kit parts where a feed is too strong or too far.
3. **Enter a woken room and solve its board.** The room is restored. It pays out its reward and its doors go live.
4. **Extend the network** from the new doors, deck by deck.
5. **The cycle ends** when the safing front passes the top deck, when nothing more can be woken, or when the player chooses **Return to the bay**.
6. **Knowledge carries over.** The plan and the wiring are gone. The notebook, the tools and the player’s mastery are kept.

A cycle holds eight to twelve rooms and should take 10 to 20 minutes.

#### Station rules

These are the core wired rules at station scale. The station layer evaluates on commit, like Test Line.

| Rule | At station scale |
| --- | --- |
| **Strength** | Beacon supplies 300 u. The Test Line hub has three doors, so each carries 100 u. A restored room divides what it receives by its door count. |
| **Bands** | A room wakes only inside its band. A feed above the band reads **strong** and the room stays dark, so a narrow room close to the hub needs a pad or another split in front of it. |
| **Reach** | A door reaches three plan units and Beacon reaches four, measured port to port. A relay from the kit restarts reach. |
| **Rewiring** | Free and undoable at any time. A room that falls out of band goes dark and stops forwarding. Its board keeps its state for the rest of the cycle and it wakes again when its feed returns. |
| **Entering** | The player can enter any woken room from the map. There is no walking. |
| **Second sources** | A restored Supply room is a transmitter. Its door emits a fresh 60 u feed under its own name. |

Because strength divides at every restored room, the network cannot grow forever. Reaching a high deck with a strong feed means choosing a line of one-door rooms, spending the kit’s relay there, or restoring a Supply room on the way. That choice is the cycle.

#### The safing front

The echo does not latch the whole station at once. It climbs.

- The front starts below deck 1. After every three rooms restored, it climbs one deck.
- Any room on a deck the front has passed that is **not yet restored** latches for the rest of the cycle.
- Restored rooms keep forwarding. Nothing the player has finished is taken away.
- Tripping an alarm line inside a room counts as one restore toward the next climb. Undo, Reset and retries inside a board are free.

The front makes the player choose between restoring wide on the low decks for kit parts and going up while the upper rooms are still open.

#### Room types

Every room shows its type, wake band, doors, the packs its board uses with a tier pip for each, and its reward.

| Room type | Wake band | Doors | Board | Reward when restored |
| --- | --- | ---: | --- | --- |
| **Bench** | Self-powered | 1 | The lesson for one pack | Mastery 1 and the notebook page. Forwards whatever it is fed. |
| **Corridor** | Wide, 20–150 | 2–3 | An application of one pack | Its doors |
| **Passage** | Wide, 20–150 | 1 | An application of one pack | One door that forwards the feed undivided |
| **Workroom** | Narrow, such as 45–60 | 1–2 | An application or challenge, often two packs | A kit part for this cycle |
| **Supply room** | 20–60 | 1 | An application built around a transmitter | A fresh 60 u source at its door |
| **Brake room** | Narrow | 1 | A challenge | Holds the front for three more restores |
| **Workshop** | 20–60 | 1 | A build board | A permanent blueprint |
| **Story room** | Narrow and high, such as 90–110 | 1–2 | A fixed authored capstone | A record or a latch |

#### The kit

The kit is what the player places on the Station Map. A part enters the kit only after its pack reaches mastery 1, so the station layer never needs an untaught rule.

| Kit part | Source | Rule |
| --- | --- | --- |
| **Pad** | One per cycle once Loss is taught. More from Workrooms. | Subtracts 0, 25 or 50 u. |
| **Relay** | One per cycle once Relays is taught. More from Workrooms. | One in, one out. Restarts reach and preserves the feed. |
| **Stock splitter** | Workrooms. | A two-way. Divides by two, used or not. |
| **Blueprints** | Permanent, from the workshop. One of each per cycle. | The player’s own three-way and, later, other designs. This is why a workshop design matters in every cycle. |
| **Junction selector** | Permanent, from the Junction story room. | Replaces one hub door. Sends the hub’s whole feed down branch A or branch B on Send. The other branch goes dark and keeps its state. |

#### What persists and what resets

| Kept across cycles | Reset each cycle |
| --- | --- |
| The notebook: rules, records, roster, replays | The plan: which rooms exist and where |
| Mastery of each mechanic pack | All station wiring and room states |
| Workshop blueprints and the junction selector | Kit parts won from Workrooms |
| **Latches**, a short list of permanent station changes: bay open, Pilot free, junction online, dispatcher armed, refuge open | Board arrangements |
| The list of board variants already seen | The safing front |

The clue values are fixed for a save. Channel 7 and header `0100` are things the player knows, and knowing them is the progression.

#### How a plan is generated

A plan is built from the cycle’s seed and the player’s profile. The same seed and profile always give the same plan.

1. **Decks.** The story uses six decks. Deck 1 is nearest the bay. The refuge sits above deck 6 once the junction latch is set.
2. **Eligible rooms only.** A room can appear only if the player’s mastery meets every pack its board assumes.
3. **One new idea at a time.** At most one Bench per plan, and none while two or more packs sit at mastery 1.
4. **Tier by deck.** Decks 1–2 hold single-pack rooms. Decks 3–4 add two-pack rooms. Decks 5–6 add challenges and three-pack rooms.
5. **Built from a solution.** The generator first lays down a guaranteed line: a set of rooms, doors and kit placements that the station evaluator accepts using only the kit the player is certain to hold. It then adds optional rooms around that line. A plan is never shipped to the player unless its guaranteed line restores at least six rooms and reaches any story room that is due.
6. **Story.** A story room whose conditions are met appears on the next plan, on its deck, on the guaranteed line.
7. **Variety.** No board variant the player has seen in the last five cycles while an unseen one exists. No plan repeats the previous plan’s hub layout.

#### Mechanic packs

A pack is one mechanic, packaged so it can be added to the game without touching anything else. The campaign can draw its mechanic packs from tested Endless fixtures. Pack mastery supplies room eligibility in the later campaign. Endless groups use their own authored paths.

| A pack declares | Purpose |
| --- | --- |
| ID, version and name | Saves and updates |
| The rule and its notebook page | What is taught |
| Parts it introduces, and whether they join the kit | What enters trays, the kit and the component reference |
| Packs it assumes, each with a minimum mastery | When it may appear |
| One lesson, several application templates, several challenge templates | The three tiers |
| Room types that can host it | Where it appears |

**Mastery** is tracked per pack.

| Mastery | Reached by | Rooms now generated for that pack |
| --- | --- | --- |
| 0 · Unknown | | Its Bench, once its prerequisites are met |
| 1 · Taught | Solving the lesson | Applications |
| 2 · Practised | Solving two different applications | Applications combined with other packs, and challenges |
| 3 · Fluent | Solving a challenge | Everything, including its optional goals |

A room’s board is picked at the tier one above the player’s mastery, capped by the room’s deck. A two-pack board needs both packs at mastery 2. This is how the same room type gives a new player a gentle relay puzzle and a fluent player a tight one.

#### Campaign teaching packs and story rooms

The [board references](#board-references) describe the 27 campaign fixtures. Groups 1 and 3 supply the opening. Later rooms reuse Bits, Wire, Control and the Send, Packet and Coherent Optics groups. Each lesson board becomes its pack’s lesson. Each capstone becomes a story room.

| Pack | Assumes | Lesson boards | Where it is taught |
| --- | --- | --- | --- |
| Mirrors | | 1.1 | Opening |
| Beam splitters | Mirrors | 1.2 | Opening |
| Live lines | Beam splitters | 1.3 | Opening |
| Leads and reach | | 2.1 | Opening |
| Wired splitters | Leads | 2.2 | Opening |
| Loss | Leads | 2.3 | Opening |
| Handoff | Loss, Live lines | 2.4 | Opening |
| Relays | Leads | 3.1 | Bench |
| Selectors and Send | Wired splitters | 3.2 | Bench |
| Keyed sockets | Leads | 3.3 | Bench |
| Notes and fan-out | Wired splitters | 4.1, 4.2 | Bench, then Workshop |
| Keys and gates | Keyed sockets | 5.1, 5.2 | Bench, then Workshop |
| Bits | Selectors and Send | 6.1 | Bench |
| Words | Bits | 6.2, 6.3 | Bench |
| Phase | Mirrors, Beam splitters | 7.1, 7.2 | Bench |
| Enable | Phase, Keys and gates | 7.3 | Bench |
| Channel dial | Keyed sockets, Words | 7.4 | Bench |
| Story room | Board | Appears when | Deck | Wake band | Pays out |
| --- | --- | --- | ---: | --- | --- |
| **Test Line** | 2.5 | Opening | Hub | | Latch: Pilot free. The last roll call. |
| **Junction** | 3.4 | Relays, Selectors and Keyed sockets at mastery 1 | 2 | 45–60 | Latch: junction online. The junction selector joins the kit and the refuge appears above deck 6. |
| **Calibration terminal** | 4.3 | Notes and fan-out at mastery 1, junction online | 3 | 90–110 | Record: channel 7 and the three notes |
| **Relay archive** | 5.3 | Keys and gates and Relays at mastery 1, junction online | 3 | 90–110 | Record: header `0100` and the dark condition |
| **Dispatcher** | 6.4 | Words at mastery 1, junction online | 4 | 45–60 | Latch: dispatcher armed. It can appear before the archive is found, but its board cannot be solved without the header. |
| **Optical bench** | 7.5 | Phase, Enable and Channel dial at mastery 1, dispatcher armed | 6 | 100–120 | The ending. It needs the laser’s full 100 u. |

The final cycle is the one where the player brings 100 u to deck 6 before the front gets there, knows both records and sends the dispatch. A hub door gives exactly 100 u, so that feed must arrive undivided, or the junction selector must swing the hub’s whole 300 u onto that branch and the player must trim it on the way up. The order of the story beats is fixed by these conditions even though the plan around them is different every time.

#### Teach mode

Teaching is a guarantee and a place.

- **The guarantee.** No board and no plan ever needs a rule the player has not been taught. The generation rules enforce it, and a campaign check proves it for every reachable mastery state.
- **The opening.** Sealed Bay and Test Line play in a fixed order using the boards from groups 1 and 3. Each opening board opens with a guide bubble on the first visit. It explains the goal and relevant mechanics. Hint makes the same guidance available on later visits. The planned cycle zero introduces the fixed, prewired Station Map so the player can see how rooms wake in sequence.
- **The first three plans** teach the station layer one rule at a time, each reusing a Test Line lesson. Plan one needs only doors cabled within reach. Plan two has a room that reads strong until it is fed from a restored two-door room. Plan three needs the pad.
- **Benches.** After that, a new pack arrives as a Bench. It is self-powered, anchors everything except the new behavior and does not move the front.
- **Practice.** Use the published Endless slots for stand-alone play. The campaign can use an equivalent verified lesson solve as evidence for mastery 1 and credit story discoveries when their rooms are restored.
- **Replays.** The Endless group path offers replays of every completed puzzle. Each replay opens a fresh board. The planned notebook extends this to solved campaign variants.

#### Post-rescue station play

After the rescue the station can continue cycling while the crew makes repairs. Reopening wings could expand this campaign loop using existing Endless fixtures as room boards.

- **Wings.** Each rescued crew member reopens a wing of the station, and each wing is a family of packs. The radio wing holds Radio Coverage, Through the Wall, Send and Receive, Radio Repeater, Long-range Link and Base Stations. The data wing holds Channel Converter, Packet Repeater, Store and Forward, Count the Arrivals and Pulse Timing. The power wing holds Power Bench and Door Cutting. Vale’s wing holds the quantum benches.
- **Growth.** A new pack ships in an update, appears as a Bench when its prerequisites are met and then joins the room pool. If it declares a kit part, that part joins the station layer too. Nothing else in the game needs to change. Campaign room eligibility and Endless group releases can grow independently.
- **Height.** Plans gain a deck for every wing reopened. With no final room, the goal is the highest deck restored. The game also records most rooms restored in one cycle and fluency per pack.
- **Conditions.** Past deck 6 a cycle may start with one condition that changes the economy, such as a 240 u Beacon or a front that climbs every two restores with richer Supply rooms.
- **Station-scale mechanics.** Later packs can bring their rule to the map as well as to boards. Keyed rooms wake only on a channel that another room exports. A broadcaster wakes every room inside its coverage radius. Trial these only after the base station layer is fun.

#### Board templates and variants

A room that repeats the same board is finished after one visit, so every application and challenge is a **template** with several verified **variants**.

- **A template** fixes what the puzzle is: the parts in play, the tray, the goals and the rule that must be necessary.
- **A variant** fills in the numbers and the layout: strengths, bands, reaches, positions from an authored set, mirrored or rotated arrangements and channel labels.
- **Variants are made offline.** A generator proposes parameters and a solver accepts a variant only if it finds a winning replay, every must-not-pass case fails and the shortest solution length is inside the template’s range. Accepted variants ship as data with their replay. No board is generated on the phone.
- **Lessons and story rooms are single authored boards.** A lesson is a controlled demonstration and a story room is a set piece.

| Campaign prototype per-pack target | Count |
| --- | ---: |
| Lesson | 1 or 2 boards |
| Application templates | 3, with 8 variants each |
| Challenge templates | 2, with 6 variants each |

That is roughly 36 boards per pack from five templates. Across the ten packs taught in the loop it is about 50 templates to author, before generating and checking variants.

```text
pack    relays · v1
  assumes   leads ≥ 1
  parts     relay (joins kit)
  lesson    corridors.reach
  hosts     corridor, passage, workroom, supply

template  relays.two-legs · application
  fixture   feed (anchored) · lamp (anchored) · relay ×1 (loose)
  goal      lamp accepts feed strength
  must fail direct cable
  params    feed reach 3–4 · gap 5–7 · layout {a, b, c} × mirrored
  length    2–4 commands
```

#### What this needs from the code

- **The station layer reuses the wired evaluator.** A room is a new device kind: a receiver with a band that, once restored, forwards `strength ÷ doors` from each door. `SignalBoard.evaluate` already divides by output count, checks reach port to port and reports weak, strong and accepted. The Station Map is a `SignalBoard` whose anchored devices are rooms and whose loose devices are the kit.
- **Profile and cycle are separate saves.** The profile holds the notebook, mastery, blueprints, latches, variant history and the installed pack versions. The cycle holds the seed, the plan, the station wiring, each room’s state and board arrangement, the kit and the front. Ending a cycle discards the cycle save.
- **Boards are data.** The tutorial registry in `lib/tutorial.dart` defines the playable boards, teaching order and optional prerequisites with stable IDs. The optical and wired renderers use those definitions. A later campaign registry adds variant and mastery metadata and supplies the tested boards to cycle state.
- **Plans are generated on the phone, boards are not.** Plan generation is constructive and checked by the evaluator, so it needs no search.
- **Three checks run in tests.** Per variant: the replay wins and the must-not-pass cases fail. Per pack: its prerequisites form no loop. Per campaign: for every reachable mastery state, a sample of seeds each yields a plan whose guaranteed line is accepted, and every story room becomes reachable.

#### Risks to test first

1. **Is a second cycle fun?** This decides whether the later campaign uses the cycle structure. Prototype the station layer with six wired packs and grey-box rooms before building story rooms.
2. **Two puzzles at once.** The station layer sits on top of every room puzzle. If testers spend more time on the map than in rooms, cut plans to six rooms and widen the bands.
3. **Seeing everything may stall players.** If a full plan causes long pauses before the first move, show only the decks next to the front.
4. **The front may be one limit too many.** Strength division already ends a cycle. If players ignore the front, remove it.
5. **Content volume.** If the solver cannot produce eight good variants per template, cycles will repeat. Measure this on the Relays pack before committing to the counts above.
6. **A long opening.** Cycle zero is eight boards before the first choice. If testers stall, start the station layer after Sealed Bay and teach the Test Line packs as Benches.

### Board references

These 27 references preserve the original campaign fixtures and story beats. The eight opening designs have counterparts in groups 1 and 3. Later fixtures have assigned Endless slots in groups 2, 3 and 6–9. The campaign will reuse those boards as Benches and story rooms according to [Station cycles](#station-cycles). Numbers in this section are campaign chapter references.

The planned campaign begins with Vale’s last check-in and ends when the player makes contact with the six missing crew members. The eight Sealed Bay and Test Line boards form the shared opening. The Tutorial also has a separate Antenna Test. The campaign reveals below describe the original story fixtures. When the campaign reuses a revised Endless design, carry its tested interaction and difficulty constraints forward while preserving the story targets and reveals.

```text
Sealed Bay → Test Line → Service Corridors
                              ├─ Vale’s Melody ──┐
                              └─ Relay Archive ──┴─ Data Deck → Dark Port
```

This is the dependency order of the story rooms. The Junction puts the refuge on the map and lets both record rooms appear on later plans. Each record’s packs issue their own parts, so either can come first. The Melody gives the channel. The Archive gives the header and the optical condition. The Dispatcher’s board cannot be solved without the header. Data Deck uses the header. Dark Port uses the channel, the header and the optical condition on one send.

#### How a chapter ramps

1. **One new thing per board.** A lesson anchors or prewires everything except the new behavior. If a board needs a second new idea, it becomes a second board.
2. **See it, need it, combine it.** The player first makes one safe change that shows the rule. The board then cannot be solved without the rule. The chapter capstone combines it with earlier tools and adds nothing new.
3. **Every capstone moves the story.** Lessons reveal bench results. Capstones reveal a scene, a record or a room.
4. **The notebook gets the rule after the solve,** in Vale’s words, with the exact numbers the player just saw.

#### The ramp at a glance

| Campaign ref. | Board | Endless slot | Status | Evaluates | The one new thing | Leans on | Reveal |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1.1 | First reflection | 1.1 | Playable | Commit | A mirror turns a ray | | Vale’s notebook |
| 1.2 | A divided beam | 1.6 | Playable | Commit | A splitter halves a ray | 1.1 | Live interlock panel |
| 1.3 | The interlock | 1.13 | Playable | Commit | A live line must stay powered | 1.1, 1.2 | The bay opens |
| 2.1 | Patch Lead | 3.1 | Playable in Wire | Commit | A cable delivers only within reach | | Bench has power |
| 2.2 | Split Ratings | 3.20 | Planned carryover | Commit | A wired splitter divides by its output count | 1.2, 2.1 | Both bench loads run |
| 2.3 | Bench Pad | 3.23 | Planned carryover | Commit | An attenuator subtracts its selected loss | 2.1 | Meter reads true |
| 2.4 | Keepalive | 3.24 | Planned carryover | Commit | Two feeds add, so a live line can change hands | 1.3, 2.3 | Pilot is free |
| 2.5 | **Test Line** | 3.25 | Planned carryover | Commit | Capstone | 2.1–2.4 | The last roll call, two taps |
| 3.1 | Long Reach | 3.5 | Playable in Wire | Commit | A relay restarts reach | 2.1 | Taps located past the junction |
| 3.2 | Switchboard | 7.1 | Planned | Send | A selector sends everything one way, on Send | 2.2 | Either corridor can be queried |
| 3.3 | Marked Sockets | 7.2 | Planned | Send | A keyed socket accepts one channel | 2.4 | The matching route is found |
| 3.4 | **Service Corridors** | 7.3 | Planned | Send | Capstone | 3.1–3.3 | Junction online, refuge on the map |
| 4.1 | Tone Check | 7.4 | Planned | Send | A note receiver answers in sound and in sight | 2.1 | Three note positions |
| 4.2 | Build a Splitter | 6.B | Planned | Workshop | A tool is a core plus ports | 2.2 | Saved three-way design |
| 4.3 | **Vale’s Melody** | 7.5 | Planned | Send | Capstone | 4.1, 4.2 | Channel 7 and the three notes |
| 5.1 | Key Check | 7.6 | Planned | Send | A latch opens only for the KEY channel | 3.3 | Archive self-test passes |
| 5.2 | Build a Gate | 7.7 | Planned | Workshop | An AND gate needs both inputs on one send | 5.1, 3.3 | Saved gate design |
| 5.3 | **Relay Archive** | 7.8 | Planned | Send | Capstone | 5.2, 3.1 | Header `0100` and the dark condition |
| 6.1 | One Bit | 2.1 | Planned | Send | A delivered `0` is distinct from `1`, unlabelled power and quiet | 2.1 | Refused all-clears in the log |
| 6.2 | Draft Header | 2.15 | Planned | Send | Four lanes carry one ordered word | 6.1, 5.2 | Word format |
| 6.3 | Audit Lane | 2.8 | Planned | Send | A splitter can copy one lane of a parallel word | 6.2 | `b2` is the audit lane |
| 6.4 | **Dispatch Code** | 8.4 | Planned | Send | Capstone | 6.1–6.3, 3.2 | Private line armed |
| 7.1 | In Step | 9.1 | Planned | Commit | A delay plate moves light between two exits | 1.2 | A port goes dark unblocked |
| 7.2 | Two Paths | 9.2 | Planned | Commit | Cancelling needs both paths at the merge | 7.1, 1.1 | The bench Vale took apart |
| 7.3 | Interlock Check | 9.3 | Planned | Commit + Send | Two optical readings enable a transmitter | 7.2, 5.2 | Transmitter can run isolated |
| 7.4 | Frequency Check | 9.4 | Planned | Send | A transmitter’s channel is a setting | 3.3, 6.4 | Three notes come back on 7 |
| 7.5 | **Dark Port** | 9.5 | Planned | Commit + Send | Capstone | Everything | Contact |

Stable board IDs follow `chapter.board`, for example `bay.reflection`, `line.patch`, `line.capstone`, `corridors.reach`, `melody.capstone`, `archive.gate`, `deck.dispatch`, `port.capstone`. Tutorial saves use the stable IDs. The current progression loads its own save file and starts from the first required lesson when that file is absent.

#### 1 · Sealed Bay

**Room brief.** The bay’s optical panel has power. Use its manual light path to open the door. **Issued:** nothing to carry. The fixed laser emits 100 u. Receivers respond above zero.

**1.1 First reflection** · playable
- **New rule.** A mirror turns a ray 90° according to its diagonal and the incoming direction.
- **Fixture.** Laser, one anchored mirror that demonstrates the turn, one loose mirror, one latch.
- **Player does.** Drags the loose mirror into the path and taps to rotate it until the beam reaches the latch. The traced path updates with each placement.
- **Solve reveals.** The latch opens a flap with Vale’s sketch of one beam branching into two. The Notebook tab appears.
- **Notebook.** *Mirrors.* A mirror turns the whole beam. Tap to face it the other way.

**1.2 A divided beam** · playable
- **New rule.** A splitter sends half the light straight and half along the turned path.
- **Fixture.** Laser, one loose splitter, one anchored mirror, Latch A and Latch B.
- **Player does.** Keeps the straight branch on Latch A and sends the turned branch through the anchored mirror to Latch B.
- **Reads.** 50 u at each latch.
- **Solve reveals.** The test latches click and the panel switches to the live interlock. The Alarm is already lit.
- **Notebook.** *Splitters.* Half goes on, half turns. Read the turned half like a mirror.

**1.3 The interlock** · playable capstone
- **New rule.** A live receiver must stay powered through every committed edit.
- **Fixture.** Laser, Alarm, Latch A, Latch B, a baffle, two loose splitters, one loose mirror.
- **Player does.** Keeps the straight branch of the first splitter on Alarm. Uses the other branch, the second splitter and the mirror to reach both latches. Both clear rows above the baffle work, and the two splitters can exchange roles. Uses the preview before committing, and Undo or Reset after an interruption.
- **Reads.** 50 u on Alarm, 25 u on each latch.
- **Must not pass.** An arrangement that lights both latches after the Alarm has dropped.
- **Solve reveals.** Both bolts withdraw. **Beyond the bay** plays.
- **Notebook.** *Live lines.* The station reads a dropped line as a fault and locks down. Branch off a live line. Never move it.
- **Known exception.** This board also introduces the baffle. It is self-explanatory at the point of contact and the board is already tuned, so it stays.

#### 2 · Test Line

**Room brief.** The Recorder holds the last check-in. The Terminal is down, and the only transmitter that can call Service is busy keeping the alarm blocker live. Each bench issues the parts in its fixture below. Everything is on channel 12. All boards evaluate on commit.

**2.1 Patch Lead** · playable
- **New rule.** A cable carries the sender’s delivery only while its two ports are within the sender’s reach.
- **Fixture.** One loose bench transmitter, 100 u, reach 3. Lamp A is anchored and already cabled to the transmitter, 5 units away, so the lead is dashed and the lamp is quiet. Lamp B, the goal, is anchored further along and accepts 90–110.
- **Player does.** Drags the transmitter toward Lamp A. The dashed lead turns solid and Lamp A reads 100. Double-taps the cable to disconnect it, taps the output and Lamp B’s input, and moves the transmitter into reach.
- **Reads.** Measured distance against reach on a rejected or dashed lead, for example “Needs 5 length units. Output reaches 3.” Lamp B shows 100 against 90–110.
- **Must not pass.** Any arrangement with the Lamp B lead beyond 3 units.
- **Solve reveals.** The powered indicator confirms the bench can carry a signal.
- **Notebook.** *Leads.* Plugged in is not the same as delivering. Count the squares between the two ports.

**2.2 Split Ratings** · playable
- **New rule.** A wired splitter divides strength by its number of physical outputs, even when some are unused. Each splitter type has its own reach: six, four and seven units for the 2-, 3- and 4-way.
- **Fixture.** Beacon, 300 u, anchored. One loose two-way and one loose three-way splitter. Load A accepts 90–110. Load B accepts 45–60.
- **Player does.** Compares the two-way’s 150 u and the three-way’s 100 u at Load A. Adds a second cable to the three-way and sees the first reading hold. Splits that second branch through the two-way and feeds Load B at 50 u.
- **Reads.** 100 at Load A, 50 at Load B.
- **Must not pass.** A two-way first gives 150, too strong for A. Wiring a 100 u branch straight to B also exceeds its band. The three-way must come first.
- **Solve reveals.** Both bench loads accept their feeds. These are the Recorder and Terminal bands of the capstone.
- **Notebook.** *Splitters on a wire.* Count the sockets, not the cables. An empty socket still takes its share.

**2.3 Bench Pad** · playable
- **New rule.** Hold an Attenuator to choose how much it subtracts.
- **Fixture.** A 40 u transmitter at the right and a meter that needs exactly 30 at the left, both anchored. One loose Attenuator starts off the feed line with its output facing right. The in-line dot brings the flipped ports within reach.
- **Player does.** Drags the Attenuator until the in-line mount shows a placement ring, double-taps its body to flip its ports, and cables it between Feed and Meter. The 10 u setting delivers 30 u.
- **Must not pass.** With every part in its starting orientation, the Attenuator cannot reach the Meter from any legal mount. Flipping both the Feed and Meter provides another way to make the in-line route. A loss of 0 u or 20 u sends the wrong strength.
- **Solve reveals.** The meter confirms the fine adjustment needed during a handoff.
- **Notebook.** *Loss.* A splitter gives you a fraction. A pad takes off an exact amount.

**2.4 Keepalive** · playable
- **New rule.** The alarm blocker adds its two inputs, so a second feed can take over a live line in safe steps. A receiver can also require one specific source.
- **Fixture.** Alarm blocker, accepts 25–35 and must finish on Beacon alone. Pilot supplies 30 on input A, prewired. A 25 u Beacon test feed is prewired through two 10 u attenuators in series. Service needs exactly 30 from Pilot. Auxiliary also sends 30.
- **Player does.** Connects the pad closest to the blocker to input B. Holds Pilot and selects 20 u, then holds one pad and selects 0 u loss. Repeats with Pilot at 10 u and the other pad at 0 u loss. Double-taps Pilot’s cable to input A, connects Pilot to Service and restores its output to 30 u. A player can also bypass the pads in safe steps. Trying Auxiliary on Service reads “Needs Pilot”.
- **Reads.** Blocker total **30 → 35 → 25 → 35 → 25 → 35 → 25**. At the disconnect Pilot is at 10 and Beacon at 25.
- **Must not pass.** A change to Pilot’s output or a pad’s loss that takes the blocker outside its band fails the attempt. Disconnecting A while B is below 25 is rejected. Auxiliary on Service and a solve with Pilot still on the blocker both fail the goals.
- **Solve reveals.** The blocker stays live as Pilot becomes available. The Service inspector names the source it needs.
- **Notebook.** *Handing over.* Bring the new feed up as you bring the old one down. The total never leaves the band. Some sockets only answer to one sender.

**2.5 Test Line** · playable capstone
- **Combines.** Splitter ratios, reach, loss, flip, the live handoff and source identity.
- **Fixture.** Beacon 300 u reach 9 and Pilot 30 u reach 3 on blocker input A. One each of the loose 2-, 3- and 4-way splitters and two loose attenuators with reach 5, each starting at 10 u loss. Recorder accepts 90–110, Terminal 45–60, Service exactly 30 from Pilot, blocker 25–35 and must end solely on Beacon.
- **Player does.** Positions and wires the splitters from Beacon to meet the Recorder and Terminal bands. The four-way gives the blocker branch 25 u. The pads in series drop it to 5 u so it can join Pilot’s 30 u. Reduces Pilot’s output and each pad’s loss in safe steps, then reuses Pilot’s single output for Service at exactly 30 u.
- **Solve reveals.** **The last roll call**, then two taps on Service.
- **Notebook.** *Service line.* A bell circuit. It rings. It cannot carry a word.

**Winning replay for Test Line.** Move the four-way to `(2.5, 4.5)` and the first attenuator to `(2.5, 6.5)`. Double-tap it and the second attenuator at `(3.5, 6.5)` to mirror their ports. Connect Beacon’s 300 u feed to the three-way. Route the three-way’s side output through the two-way to Terminal at 50 u. Route its top output straight to Recorder at 100 u, and its bottom output to the four-way. Connect the four-way’s bottom output to the second attenuator, the second attenuator to the first, and the first to blocker input B. That feed delivers 5 u. Hold Pilot and select 20 u, then hold the first pad and select 0 u loss. Repeat with Pilot at 10 u and the second pad at 0 u loss. Disconnect Pilot from A. The blocker totals go **30 → 35 → 25 → 35 → 25 → 35 → 25**. Connect Pilot to Service and restore it to 30 u.

**Optional · Four-way fan-out** · playable
- **Fixture.** A fixed 300 u Beacon, a 4-way splitter and four loads that each require 75 u.
- **Player does.** Wires the splitter, reads the first load, then uses the other three physical ports. The first load holds at 75 u as the remaining cables are added.
- **Progression.** Available after Split Ratings. Bench Pad is also available at that point.

#### 3 · Service Corridors

**Room brief.** Follow the tap response through a dead section of the station. **Issued:** the service feed, a relay, a selector and keyed sockets. The feed is channel 12 at a fixed 30 u, so strength is never the problem in this chapter.

**3.1 Long Reach** · planned · evaluates on commit
- **New rule.** A relay has one input and one output. It preserves source, channel and strength, and its output starts a fresh reach.
- **Fixture.** Service feed, 30 u, reach 3, anchored. A corridor lamp anchored 5 units away, accepts exactly 30. One loose relay, reach 3.
- **Player does.** Places the relay so each leg reaches and compares the reading on both sides with the feed’s output.
- **Must not pass.** A direct cable. The feed and lamp are both anchored beyond reach.
- **Solve reveals.** A corridor relay wakes and places the two taps beyond the next junction.
- **Notebook.** *Relays.* Same signal, new starting point.

**3.2 Switchboard** · planned · first Send board in the campaign
- **New rule.** A selector forwards the whole delivery through one of two cabled outputs, chosen by its lever, when the player presses **Send**. Each destination keeps what arrived on the last send.
- **Fixture.** Service feed into an anchored selector. Lamp A and Lamp B each accept exactly 30. A two-way splitter sits in the tray for comparison.
- **Player does.** Cables A and B once. Predicts which lamp will light, sends, moves the lever and sends again. Swapping in the splitter feeds both lamps 15 and both read weak.
- **Must not pass.** The splitter. Both lamps need the full 30.
- **Solve reveals.** Either branch of the corridor system can be queried from one service line.
- **Notebook.** *Selectors.* A splitter shares. A selector chooses. Nothing moves until you send.

**3.3 Marked Sockets** · planned
- **New rule.** A keyed socket accepts only its labelled channel. Channel is checked separately from reach and strength.
- **Fixture.** Two anchored feeds, channel 12 and channel 9, both 30 u. Two anchored sockets marked 9 and 12, placed so that each feed sits opposite the wrong socket. All four pairings are within reach.
- **Player does.** Cables straight across, sends and reads “Wrong channel · carries 12, expects 9” at both sockets. Crosses the cables and sends again.
- **Must not pass.** The straight-across wiring, which is valid for reach and strength.
- **Solve reveals.** The matching socket identifies the route back to the map terminal.
- **Notebook.** *Channels.* Right strength, right distance, wrong label: still nothing. Match the number and the shape.

**3.4 Service Corridors** · planned capstone
- **Combines.** Relay reach, channel matching and an ordered pair of selector sends.
- **Fixture.** Service feed, one loose relay, one loose selector. The map terminal and the access receiver are both keyed 12. A socket keyed 9 sits closer to the selector than the access receiver and can be cabled.
- **Player does.** Relays the feed to the selector. Sends through A to wake the map terminal, then through B to the access receiver. The access receiver logs its handshake only while the terminal’s last send is recorded.
- **Must not pass.** A direct cable to the selector, a send to B first, or the nearer channel-9 socket.
- **Solve reveals.** The junction comes online. The Station Map shows the refuge and the private link above deck 6, and the junction selector joins the kit.
- **Notebook.** *The junction.* The same lever, on the station’s own doors. Swing the whole feed down one branch, then the other.

Both successful sends must come from the same arrangement. An unexpected send, a route edit or Reset clears the sequence. The player can change the selected output while both cables remain attached. Once the junction is online, the same selector sits at the hub of the Station Map.

#### 4 · Vale’s Melody

**Room brief.** The calibration terminal stores the private receiver’s settings behind a test sequence. Bring its three note lines up together. **Issued:** Beacon, cables, the fan-out core and standard port modules.

**4.1 Tone Check** · planned
- **New rule.** A correctly fed note receiver answers with a tone and a labelled visual cue. Both carry the same information.
- **Fixture.** A 100 u transmitter and note receiver II, accepts 90–110, within reach. One cable.
- **Player does.** Cables it and sends. Mutes and sends again to compare the visual cue with playback.
- **Solve reveals.** The terminal’s test strip names the first tone and shows three note positions for the full calibration.
- **Notebook.** *Notes.* Every sound on this station has a lamp that says the same thing.

**4.2 Build a Splitter** · planned · workshop
- **New rule.** A tool is a core plus ports, and a fan-out’s physical port count sets its output strength.
- **Fixture.** Workshop bench with Beacon at 300 u and three test lamps that accept 90–110.
- **Player does.** Fits one input and two outputs to the fan-out core and measures 150 per branch. Adds the third output and measures 100. Saves the three-output design.
- **Must not pass.** Saving is allowed with two outputs, and that design cannot solve the capstone. The bench shows why before the player leaves.
- **Solve reveals.** The workshop stores the design alongside the outputs it tested. If this is the player’s first workshop board, the four-step primer runs first (see **Workshop**).
- **Notebook.** *Fan-out.* Three sockets, a third each.

**4.3 Vale’s Melody** · planned capstone
- **Combines.** The saved three-way, reach and a single send.
- **Fixture.** Beacon 300 u, anchored. Note receivers I, II and III, each 90–110, spread so that only a central region of dots puts all three within the design’s reach of 4. The tray holds one fan-out design.
- **Player does.** Equips the three-way, positions it so three 100 u branches reach the three receivers, and sends once.
- **Must not pass.** The two-output design, which delivers 150. A second fan-out, which the tray does not allow.
- **Solve reveals.** The terminal plays the stored order **II · III · I** and Vale’s calibration recording names **channel 7** for the private receiver. The notebook keeps the channel and the ordered visual sequence. The sequence returns in 7.4 as the private receiver’s acknowledgement.

**1.4 Night Lights** accepts this design on replay and supplies standard splitters on the first attempt.

#### 5 · Relay Archive

**Room brief.** Retrieve the maintenance record from a locked local archive. **Issued:** the A and B transmitters, cables, a relay, the AND core and keyed port modules. These are issued here whichever branch the player visits first.

**5.1 Key Check** · planned
- **New rule.** A latch opens only on a delivery carrying the `KEY` channel. Channels can be credentials as well as routes.
- **Fixture.** The bench’s Test Key source, the A transmitter and one latch keyed `KEY`.
- **Player does.** Cables A to the latch, sends and reads “Wrong channel · carries A, expects KEY”. Cables Test Key and sends.
- **Solve reveals.** The self-test authorises work on the real archive latch. Test Key stays on this bench and never enters a tray.
- **Notebook.** *Keys.* The archive does not care how strong you are. It cares who you are.

**5.2 Build a Gate** · planned · workshop
- **New rule.** A keyed AND gate emits `KEY` on its own output only when A and B arrive at their matching inputs on the same send.
- **Fixture.** Workshop bench with A and B sources and a test latch.
- **Player does.** Fits the A input, the B input and the Key output to the AND core. Sends with A alone, then with the inputs swapped, then with both correct. Checks the Key output and the latch separately, since Key must still be cabled to the latch.
- **Reads.** Received and expected channel at each input, then whether Key reached the latch.
- **Solve reveals.** The gate design is saved for the next board. If this is the player’s first workshop board, the primer runs first.
- **Notebook.** *Both or nothing.* The gate waits for the pair. One on its own is silence.

**5.3 Relay Archive** · planned capstone
- **Combines.** The saved gate, a relay and a Key delivery through a separate output.
- **Fixture.** A and B transmitters anchored on opposite sides. The archive latch is anchored. One loose gate, one loose relay. From every legal dot for the gate, at least one authorisation leg is out of reach.
- **Player does.** Equips the gate, relays the leg that cannot reach, puts both feeds on their matching inputs, carries Key to the latch and sends.
- **Must not pass.** Any arrangement without both the gate and the relay, including at the closest legal positions.
- **Solve reveals.** Vale’s maintenance record. It gives the dispatch header **`0100`** and the instruction to keep the relay port dark while the carrier sensor is lit. It leaves the channel to the calibration recording.

**Endless 7.A Cold Start** branches from Relay Archive and requires a relay on each input.

#### 6 · Data Deck

**Room brief.** The private transmitter’s dispatcher needs a verified four-bit header before the line can be armed. **Issued:** bit sources, splitters, a four-output bit bank and a four-input matcher as fixtures. Channel and strength are fixed and valid on the teaching boards so the player can inspect the data field alone. **Entry:** see the Dispatcher’s conditions in **Station cycles**.

**6.1 One Bit** · planned
- **New rule.** A delivered `0`, a delivered `1` and an empty input are three different states.
- **Fixture.** One bit source showing `1`, uncabled. A matcher that expects `[0]`.
- **Player does.** Sends with no cable and reads **Empty**. Cables it, sends and reads `[1]` as a mismatch. Taps the source tile to `0` and sends.
- **Must not pass.** An empty input counted as `0`.
- **Solve reveals.** The dispatcher log opens and lists the refused all-clears.
- **Notebook.** *Zero is something.* A zero arrived. Empty means nothing did.

**6.2 Draft Header** · planned
- **New rule.** The ordered positions `b3 b2 b1 b0` include lit zeros. The header receiver checks the lanes together.
- **Fixture.** One zero source, a splitter tree, an inverter and a four-lane matcher expecting `0010`.
- **Player does.** Copies the seed bit to the four inputs and flips the copy that supplies `b1`.
- **Solve reveals.** The dispatcher highlights the four independently editable outlets on the source bank.
- **Notebook.** *Words.* Four lanes in order. The zeros in front count.

**6.3 Audit Lane** · planned
- **New rule.** Copy one lane from a header while its main path stays connected.
- **Fixture.** Four separate sources labelled `b3` through `b0` carry `0100` into a header matcher. Issue a splitter, an audit cable and a monitor that expects `[1]`.
- **Player does.** Places the splitter on `b2` and routes a copy to the audit monitor while the header matcher keeps all four arrivals.
- **Must not pass.** Any other lane. In `0100` only `b2` is `1`.
- **Solve reveals.** The panel names `b2` as the audit lane for the dispatch header.
- **Notebook.** *Audit lane.* One copied bit leaves the main header unchanged.

**6.4 Dispatch Code** · planned capstone
- **Combines.** Four editable bit sources, a two-route switch bank and a four-lane matcher.
- **Fixture.** Four independent source outlets, a switch bank, a matcher expecting `0100` and the `b2` audit display.
- **Player does.** Builds the header from the maintenance record. Sends the four separate lanes through A to the header matcher. On B, only the `b2` outlet goes to the audit display.
- **Must not pass.** `0010`, the word from 6.2, which is the header with its lanes reversed. A changed word between sends.
- **Solve reveals.** The dispatcher accepts the header and audit bit and arms the private line. The Optical bench can now appear on a plan.

The two sends must use the same committed arrangement and four source settings. Switching A to B preserves sequence progress. A source value or route edit, Reset or unexpected send clears it. The finale’s transmitter has four labelled physical inputs for the same header lanes.

#### 7 · Dark Port

**Room brief.** Bring up the private service link while the relay port stays dark. The maintenance record gives the optical condition and the header. The calibration recording gives the channel. The optical and wired halves of the board meet at the transmitter’s Enable input. **Issued:** a delay plate and coherent optics as fixtures. **Entry:** an armed dispatcher.

All five boards use the balanced 100 u loop from **Core rules**. The first splitter is anchored directly in front of the laser on every board, so no single ray after it carries more than 50 u. The carrier sensor needs at least 95 u and the relay port at most 1 u. Only interference can meet both.

**7.1 In Step** · planned · evaluates on commit
- **New rule.** A delay plate changes phase on one path. Where the two paths merge, the plate setting moves light from one exit to the other.
- **Fixture.** The whole loop is anchored. The plate starts at +0, which puts all 100 u on the relay port.
- **Player does.** Steps the plate through its four settings and reads the two meters, with optional Clocks showing the two incoming hands at the merge. Both incoming paths stay lit throughout.
- **Reads.** 0/100, 50/50, 100/0, 50/50 for carrier sensor and relay port.
- **Solve reveals.** The relay port goes dark as the carrier sensor brightens. Nothing blocked it.
- **Notebook.** *In step.* Two beams that arrive out of step cancel. The light is not lost. It leaves by the other exit.

**7.2 Two Paths** · planned · evaluates on commit
- **New rule.** Cancellation needs both paths to arrive at the merge.
- **Fixture.** Laser, first splitter, merge splitter and both sensors anchored. The plate is bolted at +2. Two loose mirrors. This is the bench as Vale left it.
- **Player does.** Places one mirror and reads 25 and 25. Places the second so both paths meet at the merge and reads 100 and 0.
- **Must not pass.** One path alone, which leaves 25 u on the relay port.
- **Solve reveals.** The notebook marks where Vale pulled the mirrors.
- **Notebook.** *Both legs.* One beam cannot cancel itself. Blocking a leg does not darken the port. It lights it.

**7.3 Interlock Check** · planned · optics on commit, transmitter on Send
- **New rule.** The optical interlock reads both sensors and enables a separate wired transmitter only while the carrier sensor is bright and the relay port is dark.
- **Fixture.** The anchored loop with an adjustable plate at +0. The interlock interface, a transmitter with an Enable input and a local test lamp.
- **Player does.** Inspects Enable, which names the unmet condition. Sets the plate to +2 and sends.
- **Must not pass.** A send at +0, +1 or +3. The transmitter stays disabled.
- **Solve reveals.** The safety check confirms the private transmitter can run with the public relay isolated.
- **Notebook.** *Enable.* Two readings, one permission. The same both-or-nothing as the archive gate.

**7.4 Frequency Check** · planned
- **New rule.** A transmitter bank’s channel is a setting that changes independently of its bit lanes.
- **Fixture.** The loop bolted at +2 so Enable holds. The transmitter’s word is fixed at `0100`. Its four fixed bit outlets carry the header. The shared channel control offers 12 and 7. The local test set has four inputs keyed to the private channel.
- **Player does.** Sends on 12 and reads “Wrong channel”. Sets 7, sends, and gets **II · III · I** back in sound and in lamps.
- **Solve reveals.** A local test confirms Vale’s channel without contacting the refuge yet.
- **Notebook.** *The private channel.* Seven. The bus is twelve.

**7.5 Dark Port** · planned capstone
- **Combines.** Coherent routing, the delay plate, Enable, a keyed delivery and an exact payload.
- **Fixture.** A 7 × 9 board. Optical half: laser, first splitter, merge, carrier sensor, relay port and a baffle anchored, with two loose mirrors and a loose delay plate. Wired half: the private transmitter with Enable, a 16-position channel dial and four named bit paths, a four-lane relay bank, and the private terminal keyed 7 beyond direct reach.
- **Player does.** Places the mirrors so both paths reach the merge and sets the plate so the relay port is dark and the carrier sensor is bright. Sets channel 7 and `0100`, patches all four transmitter lanes through the relay bank to the private terminal and sends while Enable holds.
- **Must not pass.** A blocked or missing leg. A single branch aimed at the carrier sensor. Channel 12. Any other word. A send with Enable off.
- **Solve reveals.** The private terminal receives a live reply. Six crew IDs check in. Vale explains the public relay fault and confirms the crew can release the refuge hatch from inside now that the all-clear has arrived. The **Ending** plays.

Vary the channel, the header and the optical condition independently in tests. The final terminal requires channel 7, header `0100` and both optical conditions on the same send.

## Appendix A · Routing fixtures and teaching

The examples below specify reference fixtures for authoring and testing. Coordinates use board-length units and give the position of each named port, aperture or antenna. Columns increase to the right and rows increase downwards. Use a small number of printed placement marks to suggest places to try. The free grid is available throughout a puzzle. The [slot catalogue](#slot-catalogue) gives the planned place and goal for each revised fixture. The numbered [campaign board references](#board-references) preserve their story versions.

### Revision 4 opening fixtures

These reference fixtures were playable in revision 4 and use its 5 u per grid step radio loss. Retune their antenna minimums for ring loss when they move to 4.1 and 5.5.

Coordinates use board units and identify sockets, apertures or device centres as labelled. Optical headings describe the direction of travel. These are reference routes. Loose parts can also occupy any free grid position.

**Tutorial 09 · Antenna Test, revised 4.1.** The near lead reaches both reference broadcaster positions. Its two-unit reach leaves no position inside coverage nearer than four steps. Patching at the starting position powers the broadcaster at 60 u while the antenna is out of coverage. Moving the broadcaster to a position four steps from the antenna without repatching delivers 40 u on channel 12. Removing the lead quiets both devices.

**Endless 1.1 · Corner Mirror, revised 5.1.** The fixed feed supplies 60 u on channel 12. Issue two one-unit leads. The mirror steers light from the emitter into the pickup, where the second cable carries it to the exact 60 u target.

| Element | Position or setting |
| --- | --- |
| Feed output → emitter input | (0.87,1) → (1.87,1) |
| Emitter aperture | (2.60,1), eastbound |
| Mirror reference positions | Starts at (6,1). Turn the beam south from (4,1). |
| Pickup aperture | (4,4), accepts a southbound beam |
| Pickup output → load input | (4.37,4.36) → (5.37,4.36) |

The direct lead needs 7.86 units. Check wrong orientation, a missed aperture and each disconnected lead independently.

**Endless 1.2 · Edge of Coverage, revised 5.5 Over the Fence.** Keep the feed and emitter and issue the same two leads. A full-height mesh fence at x = 9 stops light and passes radio. The pickup stays on the emitter side, so its one-unit lead keeps the broadcaster at least four steps from the antenna. The pickup and broadcaster have open placement. These two reference layouts isolate cable reach and radio coverage.

| Element | Upper example | Lower example |
| --- | --- | --- |
| First mirror turns eastbound beam south | (4,1) | (6,1) |
| Second mirror turns southbound beam east | (4,3) | (6,5) |
| Pickup aperture accepts eastbound beam | (8,3) | (8,5) |
| Pickup output → broadcaster input | (8.73,3) → (9.73,3) | (8.73,5) → (9.73,5) |
| Broadcaster centre | (10.10,3) | (10.10,5) |
| Radio distance to antenna at (14.10,5) | 4.47 | 4 |
| Antenna reading | Out of coverage | 40 u, accepted |

Pairing the pickup in one row with the broadcaster in the other needs a three-unit lead. The lower route works once both existing leads return to reach. Turning either mirror away from the active path or removing either lead breaks the solve. Equivalent successful placements of the two-turn topology earn the same star.

The opening puzzle hints explain what the emitter and pickup do and how to check radio coverage. The selected output or dragged part shows its cable or radio reach. Refer to the Parts guide for symbol and port details.

### How a routing lesson plays

1. Show the objective and starting readings before the first move. Anchor the equipment the player needs to read or compare. Leave the new control or part editable and keep its first action reversible.
2. Let the player make one change and compare the two states. On an on-commit board, dropping, rotating or connecting updates the readings immediately. On a Send board, use inline readouts to preview what the player is about to send. Label the destination’s observed result after the send. Put the current and target readings together so the effect is visible on a still screen.
3. Give the player a target that requires the new rule. Include a plausible near miss that fails for one reason, such as a correctly keyed receiver just outside reach. Show the reason at the first failed hop or port. In the campaign version, write the rule to Vale’s notebook after the solve.
4. In the application, combine the new rule with a known device that solves a distinct problem. A relay can bring a feed to a broadcaster, then the broadcaster’s placement determines which receivers get it. Make both decisions inspectable. In a challenge, tighten a specific limit and verify the required solve and any optional record with saved replays.

### Point-to-point delivery and reach

For a reach demonstration, use a 30 u source on channel 12, with reach 3, and a test lamp that accepts exactly 30 u on channel 12. Lighting the test lamp leaves the board open for further edits. Put the source’s output at `(1,1)` and the lamp input at `(3,2)`. Tapping the output selects it and shows its reach diamond. Tapping the input commits a cable at distance `|3−1| + |2−1| = 3`. The lamp reads **30 u · accepted**. Give the source a second placement dot that puts its output at `(0,1)`. Moving it there keeps the cable attached, changes the distance to 4 and leaves the lamp quiet. Inspecting the dashed cable shows **Needs 4 length units. Output reaches 3.** Moving back restores 30 u without a new cable. Trying to create the connection from the distant dot reports the same distance and leaves the arrangement as it was.

For an occupied-port check, use a second in-range source and a standard lamp input. Selecting the second source and tapping the lamp replaces the existing cable in one edit. Undo restores the first cable. A source output already attached to an input has no free connector for a second lead. Use a splitter or another output to branch. A visible cable crossing leaves the two routes electrically independent. Draw an overpass gap so the two leads can be followed to their endpoints. These actions use the same gestures when a Test Line hub door feeds a room’s socket on the Station Map.

For a relay lesson, fix the source output at `(1,2)` and the lamp input at `(6,2)` with the same 30 u delivery and reach 3. The direct route needs 5. Place a relay so its input sits at `(3,2)` and its output at `(4,2)`, with output reach 3. Cable the source to the relay input and the relay output to the lamp. Each leg needs 2. The lamp sees the original source, 30 u, channel 12 and any payload carried by the feed. Inspect each leg separately. Remove the first lead and the relay output goes quiet even though the second lead is still within reach. The application should require at least one such extra origin through the placement and reach of its ports.

### Sharing a feed, choosing a branch and checking the delivery

Use a 30 u source on channel 12, two loads that each need exactly 30 u and **Send** to evaluate. Give both loads an in-range cable route from each comparison device. With a two-way splitter, one connected load reads 15 u after Send. Add a cable to the other output and send again. The first reading stays at 15 u and the second matches it. Both are weak. Replace the splitter with a selector and cable both branches. On **Send** with A selected, A accepts 30 u and B is quiet. Switch the lever to B and send again to reverse the readings. In a board that requires the sequence A then B, show one accepted step after A and complete the sequence after B. The lever can change between sends. A wiring edit, source value change, Reset or unexpected send clears the sequence.

To isolate a channel mismatch, put a channel-12 source opposite the channel-9 socket and a channel-9 source opposite the channel-12 socket. Both emit 30 u, both sockets require 30 u and every pairing is within reach. The straight leads reach both sockets. Their inspectors show the carried and expected channels. Cross the two cables and send again to accept both feeds. In 9.6 Two Channels, fix the only source on channel 12 with a lit zero. A target keyed 7 rejects a direct send. Through a converter with input 12 and output 7, the same source identity, strength and zero reach the target on channel 7. Show the converter’s input and output labels together.

For the two-input archive gate, use sources A and B and a separate latch keyed `KEY`. The gate’s A and B inputs accept only their labels. Show the input states independently. Sending A alone leaves B quiet and the gate output quiet. Sending both with the sockets swapped shows two mismatches and still yields no Key. Sending both correctly in one evaluation produces Key. The latch remains closed until its own input is cabled to the gate output and receives Key on a send. In the archive application, use the reachable placement dots and port offsets to make one input leg too long without a relay. Test every direct placement for a shortcut.

For data fan-out, use a fixed 40 u source carrying `[0]` on channel 12. Both receivers require at least 35 u, channel 12 and a zero. The two-way splitter gives each 20 u of the right bit. The powered repeater emits two independent 40 u copies. Let each cable check reach and each receiver show its own zero and strength.

### Light paths, radio paths and barriers

Use an east-facing 100 u laser at `(0,2)` and an optical splitter at `(2,2)`, with its turned exit pointing south. The straight 50 u branch reaches the local light sensor at `(5,2)` from the west. Put a mirror at `(2,3)` with the diagonal that turns the southbound ray east. The resulting 50 u branch enters the converter at `(4,3)` from the west. Set the converter to accept 50 u and emit east toward the trial antenna at `(8,3)` with reach 4. The goal is the local 50 u reading and an accepted radio arrival. Show the converter’s optical input reading and the radio hop separately.

Put a wall between the converter and the antenna, crossing the path at `(6,3)`. Concrete stops the radio hop at its face, so the local sensor still reads 50 u and the antenna is quiet. With mesh in the same place, the radio hop reaches the antenna. For the material comparison, send light down that same lane in a separate fixture and show it stopping at both walls. Turning the mirror away in the combined fixture leaves the converter without optical input, and the antenna goes quiet even with mesh. Use a distinct line pattern for radio, mark blocked paths at the barrier and name the material and blocked medium in the inspector.

For a wired-to-radio trial, place the two antennas at `(2,2)` and `(8,2)` with radio reach 6. Set each local cable output’s reach to 2. The gap prevents a direct cable between sides. Each side has its own wired source and receiver. Put their ports within 2 length units of the transceiver’s corresponding cable ports. For the request-and-reply fixture, cable both directions during setup and keep each inactive port quiet in the current mode.

Set the left unit to **Transmit** and aim east. Set the right unit to **Receive** and accept from the west. On Send, the right receiver gets the left source’s 30 u channel-12 request `[1]`. For the reply, swap the modes and the directional settings, then Send. The left receiver gets the right source’s 30 u channel-12 reply `[0]` over the existing cables. Inspect the sender, strength, channel and bit before and after each hop. Two units in Transmit mode give the hop no eligible receiving endpoint. Two in Receive mode leave it without a radio origin.

For the repeater application, anchor the sending antenna at `(1,2)` and the target at `(5,2)`. Place a shield across the direct path at column 3, spanning rows 1 through 3. Give the sender and repeater reach 5. Provide a repeater dot at `(3,5)` and authored headings for the direct and relayed paths. The direct eastward hop is in range and stops at the shield. Aim the sender southeast along the line to the repeater and the repeater northeast along the line to the target. Each leg fits the reach limit and passes below the shield. Feed the sender 30 u on channel 12 with a lit zero. Author the repeater output at 40 u. With both legs valid on one Send, the target sees the original source, channel 12 and `[0]` at 40 u. Show each hop’s reach and blocker state. Disable the first hop and verify that the repeater output goes quiet while the second path is still clear.

### One feed to an area and two local cells joined by a fixed link

For an isolated Quiet Sector comparison, use a 30 u channel-12 source with its output at `(2,0)` and cable reach 3. Feed a broadcaster with wireless radius 2 and allow it to move between `(2,2)` and `(3,2)`. In this fixture the input and the center of the coverage rings use the same position for distance checks. The input cable reaches from both dots. Put intended channel-12 receivers at `(4,2)` and `(3,4)`, a protected channel-12 receiver at `(0,2)` and a channel-9 receiver at `(3,1)`. Use zero radio loss for this isolated comparison so each in-range, matching receiver reads 30 u independently.

| Broadcaster position | Intended at (4,2) | Intended at (3,4) | Protected at (0,2) | Channel 9 at (3,1) |
| --- | --- | --- | --- | --- |
| `(2,2)` | Accepts at distance 2 | Outside at distance 3 | Accepts at distance 2 | In range, wrong channel |
| `(3,2)` | Accepts at distance 1 | Accepts at distance 2 | Outside at distance 3 | In range, wrong channel |

The goal is both intended receivers active and the protected receiver quiet on the same send. Draw the footprint while placing the broadcaster. After Send, show an accepted, outside-coverage or wrong-channel state for each endpoint. Disconnect the feed and send again to confirm the entire area goes quiet. In the application, put the useful placement beyond the source’s cable reach and supply a relay. Both cable legs must reach before the coverage decision matters.

For Long-range Link, anchor a matched bridge pair across a gap wider than any local cable can span. Wire a source to the near bridge input and the far bridge output to a receiver using short local cables. Inspect the local leads and the fixed link individually. In a diagnostic fixture, break each local leg in turn by moving its loose endpoint beyond reach. Restore it and verify the receiver gets the original strength, channel, source and payload again.

For Base Stations, give the near cell a centre at `(2,2)` and the far cell a centre at `(8,2)`, each with a Manhattan radius of 2. Fix the backhaul between that pair. Send from a terminal at `(0,2)` to a matching receiver at `(8,4)` via the stations. Both local paths meet the boundary. A protected matching receiver at `(11,2)` is outside the far cell and stays quiet. As negative checks, move the sender to `(0,1)` to break the near leg, then put it back and move the intended receiver to `(8,5)` to break the far leg. The backhaul stays paired in both cases. Show which cell is missing an eligible endpoint. Inspect the same delivery on all three successful legs.

### Numbered bursts and optional records

For the single-receiver Pulse Timing prototype, use a fixed in-reach path on the correct channel and three source slots. The full 8.14 fixture adds a second keyed receiver whose only arrival must be in slot 2. Start with the receiver’s observed row blank. The player enables or disables each slot and presses **Step** once for each numbered slot, in order. Enabled slots emit a burst through the current route. The receiver records **Arrival** if a valid burst reaches it, or **Quiet** otherwise. Show the next slot, the target row and the observed row. An observed Quiet cell is labelled, while an untested cell is empty. After step 3, compare the entire ordered pattern with the target **Arrival · Quiet · Arrival**. Three arrivals fail, and **Arrival · Arrival · Quiet** fails with the same total as the winning pattern. Reset clears the observed row and starts a fresh run at slot 1. The player advances at their own pace, with the same result whether pulse animation is playing or paused.

In Night Lights, show the required load bands and Solution Star conditions in Hint. Show the optional cable-count goal on the blueprint’s trophy icon. With a 300 u source and three loads accepting 75–150 u, space the ports so both candidate networks fit. One source cable to a two-way, one of its outputs to a load, the other to a second two-way, and two leads to the remaining loads use five cables and give 150, 75 and 75 u. One source cable to a three-way and one from each output to a load use four cables and give 100 u each. Both arrangements complete the board. The trophy fills when all three loads accept with exactly four installed leads. Replaying lets the player earn the record after finding the balanced route.

On the Station Map, use the example in **Station cycles** to show how early wiring affects the next deck. Feed the two-door Corridor with 100 u, restore it and connect a door to the Workroom. It carries 50 u, within the Workroom’s 45–60 u band, and falls short of the Archive’s 90 u minimum. Feed and restore the one-door Passage from another hub door to carry 100 u to the Archive. Make the readings visible before room entry so the player can trace a failed feed back through earlier splits.

## Appendix B · Existing optical bench sequence

These six boards from the original HTML are the source material for optical lessons and optional puzzles. Their “private port” is the campaign’s relay port. **In step** is the starting fixture for the phase-sensitive board in the story prototype.

| Bench | Board | Lesson or challenge |
| --- | --- | --- |
| Bounce | 5 × 5 | Turn light with mirrors. |
| Through the wall | 6 × 5 | Steer light and convert to radio where concrete and mesh make the distinction matter. |
| Share | 5 × 5 | Split a beam to feed two targets. |
| In step | 6 × 5 | Change the delay and watch energy trade between the sensor and the other output. |
| Dark port | 7 × 9 | Rebuild the route, keep the private port dark and deliver radio to the antenna. |
| Two antennas | 7 × 10 | Account for a bolted delay plate, keep the private port dark and divide the useful output again. |

Bolt down unrelated parts in lessons. Let the player continue into the next bench from the result screen and revisit completed benches from the picker. Teach observer marks with a short before-and-after interaction before a bench asks the player to reason about them. Keep hints progressive. The first should direct attention to the relevant part or meter, and the last may identify the move.

## Appendix C · Review of the supplied prototype and mockup

- **HTML simulation.** Replayed one winning arrangement for each of the six supplied benches using the extracted simulation. Removing the movable delay from the tested arrangements for benches 4–6 made each fail. The original PRD reports an exhaustive necessity search for benches 5 and 6. The HTML does not contain that search, and this review did not independently reproduce it.
- **HTML interaction.** The source commits moves and can award a win during `pointermove`. `pointercancel` clears the drag flag and leaves those changes in place. Change that before phone playtests. Tapping a movable part currently also changes it, which makes inspection costly on a dense board. The page uses a CDN for Three.js and remote fonts. The standalone browser save tracks solved indices and Clocks, while Claude’s artifact hook holds in-progress piece positions. This review used source inspection and headless simulation. Rendered layout, physical touch and accessibility remain unverified.
- **HTML optics.** The splitter readout infers the result from two rounded clock positions and omits their strengths. The prototype caps displayed intensity at 100%, and its traversal uses depth and brightness cutoffs. Replace these assumptions before introducing power. Preserve the tested interference behavior as fixtures when extracting the simulator.
- **B2 mockup.** Recreated the pictured split-and-rejoin geometry in the HTML simulator and scaled the source to 400 units as a proxy for the amplifier. The reconstructed route produces the readings in the Power table. That verifies the phase relationship for the reconstructed geometry. Amplification, heat and breakage still need implementation. The mockup documents the reconstructed route.

## Appendix D · Validation of the previous PRD and what changed

### What was checked in revision 2

- **Playable boards against the code.** The Sealed Bay readings (50 on Alarm, 25 per latch), the Test Line bands, splitter reaches of six, four and seven, the 0/10/20 loss steps, the Pilot-only Service check and the handoff totals 30 → 35 → 25 → 35 → 25 → 35 → 25 all match `lib/optical_bay.dart` and `lib/signal_board.dart`. The story text quoted in **Scene script** matches `lib/game_shell.dart` and `lib/game_save.dart`. No playable board changes.
- **Planned arithmetic.** Split Ratings, Bench Pad, Keepalive and the Melody’s 300 ÷ 3 were recomputed by hand. The coherent loop was derived from the stated phase rules and agrees with the Door Cutting table at every plate setting.
- **Dependencies.** Every board’s prerequisites were traced through both branch orders. Each rule a board leans on is taught earlier on every path.
- **Open at that review.** Reach-based necessity had yet to be proved for the planned campaign boards. Revision 4 added coordinate checks for seven Endless reference fixtures. The junction-controller map that this check covered has since been replaced; see Appendix E.

### Problems found and the fix made

| # | Problem in the previous PRD | Fix in this guide |
| --- | --- | --- |
| 1 | **The channel clue was not a discovery.** The Melody revealed channel 12, the same channel on every board since Test Line. A player who skipped the recording would set it by default. | The service bus stays on 12. The private link is **channel 7**. Frequency Check contrasts 12 with 7 and the finale dial has 16 positions. |
| 2 | **The audit bit had a shortcut.** With header `0101`, lanes `b2` and `b0` are both `1`, so wiring the wrong lane passed Audit Lane and Dispatch Code. | The header is **`0100`**. Only `b2` is `1`. It is also the mirror of Draft Header’s `0010`, so a reversed lane order fails visibly. |
| 3 | **The finale could be passed without interference.** A full 100 u beam steered to the bright sensor met “at least 95” with the other port trivially dark. | The first splitter is anchored in front of the laser on every chapter 7 board, so no single ray exceeds 50 u. Stated as a fixture invariant with a test. |
| 4 | **“Keep the private port dark” had no reason in the story,** and “private port”, “private terminal” and “private channel” named three different things. | The port that must be dark is the **relay port**, the bench exit that feeds the faulty public relay. The bright one is the **carrier sensor**. Lighting the relay port would wake the fault. The legacy bench list in Appendix B keeps the old wording. |
| 5 | **The story left gaps.** Why only taps on Service, why the crew could not leave the refuge, why the link was down, and why the player has Vale’s notebook were not stated. | **What happened** fixes one account: Service is a bell line with no payload, the refuge holds for a verified all-clear that must be sent from outside, Vale shut the bench down to isolate the relay, and the notebook is behind the bay flap. |
| 6 | **The finale asked for an untaught skill.** In Step and Interlock Check used a fixed loop, so the capstone was the first time the player built one. | New board **7.2 Two Paths**: plate bolted, mirrors loose. |
| 7 | **Key Check taught three things at once:** the keyed latch, workshop assembly and the AND condition. The Archive branch also had one lesson fewer than the Melody. | Split into **5.1 Key Check** and **5.2 Build a Gate**. Both branches now run check, build, capstone. |
| 8 | **Flipping was required by the Test Line winning replay and taught nowhere.** | **2.3 Bench Pad** teaches double-tap to flip with an Attenuator that starts facing the wrong way. |
| 9 | **When a board evaluates was ambiguous** between chapters 2 and 4. | One table in **Core rules**. Commit through 3.1, Send from 3.2. |
| 10 | **The melody’s note order was recorded and never used.** | It is the private receiver’s acknowledgement in 7.4. |
| 11 | **The ordered pair of sends in Service Corridors had no reason to be ordered.** | The access receiver logs its handshake only while the map terminal’s last send is recorded. |
| 12 | **Marked Sockets was label matching with one channel.** | Two feeds and two sockets, placed so the valid-looking straight wiring is the wrong one. |
| 13 | **Board count.** 25 boards. | 27 boards with 5.2 and 7.2 added. |

### Open questions for the designer

1. **Crew names.** Five placeholder names are used. Only Vale is established.
2. **Channel 7 and header `0100`** are new constants. Any pair works if the channel differs from 12 and exactly one bit of the header matches the audit lane’s value.
3. **Keepalive still carries two ideas,** the adding blocker and source identity. If playtests show the Service step being missed, move source identity to its own short board before the capstone.
4. **Crew and wings.** Which crew member reopens which wing is not yet assigned.
5. **The Interlock** teaches the baffle and the live line together. It is playable and left alone.

## Appendix E · Design history of station cycles

| Before revision 2 | Revision 2 campaign proposal |
| --- | --- |
| A linear campaign of seven chapters | A fixed opening (chapters 1 and 2), then generated cycles. The chapters’ lessons are Benches and their capstones are story rooms. |
| A generated Station Map with a junction controller, powered doors and a hatch shortcut | The Station Map is a wired board whose devices are rooms, regenerated each cycle. The player routes Beacon’s power to it with a kit of pads, relays and blueprints. The junction adds a selector at the hub. The old map design is in the archived PRD. |
| Signal Lab as a separate title-screen mode | Signal Lab’s sets are the mechanic packs that endless mode adds, grouped into wings. |
| One authored board per position | Lessons and story rooms stay single boards. Applications and challenges are templates with solver-verified variants. |
| Progress is the current room | Progress is the notebook, mastery per pack, blueprints and five latches. |
| Seven MVPs | Nine. MVP 3 tests the loop before any story room is built. |

Revision 2 carried forward the story account, component rules and authored fixtures. Revision 3 gives the planned boards Endless slots and schedules campaign integration later. Revision 4 adds the required antenna lesson and respecifies the difficulty and progression of the Endless slots. Revision 5 regroups Endless by medium, folds the Tutorial into the group openings, adds the puzzle design principles, par scores and ring-based radio loss, and recommends a hand-authored Station Map before generated cycles.

**Design history.** The first draft of revision 2 used a three-card room draft at each door with a door-count clock. It was replaced by the station-as-board design so that the game’s own wiring rules, not card luck, drive each cycle.

**Campaign prototype status.** The cycle loop, plan generator and guaranteed line are still design work. Variant counts are estimates.

## Appendix F · Revision 4 Tutorial and Signal Routing catalogue

The revision 4 catalogue records the fixture designs behind revision 5’s *Source* references. Slot numbers and cross-references in these tables use revision 4 numbering.

### Tutorial lessons

| Sheet | Lesson | Teaching fixture and completion |
| --- | --- | --- |
| 01 | First reflection | Move and rotate the loose mirror to turn the anchored mirror’s beam into the latch. Compare the two diagonals. |
| 02 | A divided beam | Use the splitter’s straight and turned outputs to light both latches. The anchored mirror finishes one branch. |
| 03 | The interlock | Branch off the powered alarm line to light both latches. Keep the alarm lit through every edit. Show where a blocked branch stops. |
| 04 | Patch Lead | Move the feed to compare the existing lead inside and outside reach. Select the new sockets to preview the lead type and distance, then tap the second socket again to install. Finish at 90–110 u. The Parts guide explains the two cable attachment modes. |
| 05 | Split Ratings | Use splitter output counts to reach 90–110 u at Load A and 45–60 u at Load B. Show what happens when a share is split again. |
| 05A | Four-way fan-out | Optional practice after Split Ratings. Feed four loads 75 u each. Solving sheet 05 unlocks sheet 06 independently. |
| 06 | Bench Pad | Mount and flip the attenuator as needed. Set a 10 u loss between the 40 u feed and the 30 u meter. |
| 07 | Keepalive | Transfer the alarm blocker to Beacon alone while holding 25–35 u through every edit. Then give Service 30 u from Pilot. Explain that the two inputs add together and that changing power can trip the alarm. |
| 08 | Test Line | Combine splitters, losses and the safe handoff. Finish with Terminal at 45–60 u, Recorder at 90–110 u, Service at 30 u from Pilot and the alarm at 25–35 u from Beacon alone. |
| 09 | Antenna Test | **Required lesson.** Patch a 60 u channel-12 feed to a broadcaster. Both marks are within cable reach. Move from the mark five radio steps from the matching antenna to the one four steps away. The broadcaster reaches four steps and the antenna needs at least 30 u. Show four coverage rings and the accepted 40 u arrival at the boundary. |

### Group 1 · Signal Routing

Start with one mirror across a gap beyond cable reach, then couple two turns to radio coverage. Move through competing routes, split power, guard conditions and reusable assemblies. The final boards test several feed states on the same fitted arrangement.

| Slot | Puzzle | Solve and difficulty |
| --- | --- | --- |
| 1.1 | **Corner Mirror** | Feed a remote wired load through a cable → light → cable bridge. Patch the one-step gaps at each end. Move and rotate one mirror to enter the pickup from its marked approach. The former standalone optical board remains a baseline replay. |
| 1.2 | **Edge of Coverage** | Chain two mirror turns, align the pickup with the chosen lane and patch it to a broadcaster. Only the lower lane puts the antenna at the four-step boundary with 40 u. See [the opening fixtures](#current-build-opening-fixtures). |
| 1.3 | **Blind Corner** | Use a mirror-fed pickup to power a mast around the edge of concrete. Both launch marks are within nominal range. One is screened and a nearer spare feed carries the wrong channel. Require a channel-12 arrival. |
| 1.4 | **Night Lights** | Feed three 75–150 u loads with a 300 u source and five patch leads. The balanced three-way and the two-way cascade offer two power distributions. Award the efficiency record for a four-lead solve. |
| 1.5 | **Fading Signal** | Split a 120 u feed between an exact 60 u local load and a remote mast. Both hops fit radio range. Four steps give the antenna its required 40 u and five give only 35 u. Both cable legs must fit their reach. |
| 1.6 | **Relay Shelf** | Bridge the long gap with light, then restart cable reach at a relay. Find positions for the relay and mast that keep both cable legs in reach, cross the wall through its shielded feedthrough and deliver enough remote strength. |
| 1.7 | **Two Masts** | Share 120 u between two isolated masts. One 60 u branch needs a straight trunk feedthrough. The other needs a short patch route and a mast position that meets its stricter antenna threshold. Issue one trunk and two patch leads. |
| 1.8 | **Quiet Sector** | Reach two channel-12 targets, hold a local wired load in band and keep a protected antenna at zero. The close mast mark exposes the protected receiver. The screened mark needs the right cable feed and enough power for both exposed receivers. |
| 1.9 | **Split Bridge** | Split one beam across two pickups and turn one branch with a mirror. Patch each pickup to its own wired load. Both loads require half power. The remote pickup must line up with the beam and leave its short patch within reach. |
| 1.10 | **Split Around the Baffle** | Deliver two exact 50 u readings from different accepted approaches. The local branch fits a narrow lane. Turn the far branch with a mirror past the baffle. A near miss gets the power right at the wrong approach. |
| 1.11 | **Both Faces** | Turn opposing beams to separate directional sensors with the two sides of one mirror. One mark satisfies only one sensor. Find the shared mark and diagonal that satisfy both. |
| 1.12 | **Two Branches, Two Bends** | Route both halves around one obstruction and recover them on short local leads. The anchored splitter divides the beam before the obstruction. The two branches compete for one mounting position. Find a layout where both ports and both exact half-power loads pass. |
| 1.13 | **First Conversion** | Keep a local sensor at 50 u and convert the other half directly to radio. Enter the converter from its marked approach and choose a launch position that leaves the remote antenna enough power. |
| 1.14 | **Mesh Window** | Feed a converter and local pickup from a common split. Send radio through mesh and light through the open lane. The obvious radio launch is within range but hits concrete. Away from its launch marks, the converter aims through the mesh. |
| 1.15 | **Around the Shield** | Reach two antennas on different sides of a shield using one converter and one wired mast. The closest clear launch position loses an optical branch. The longer legal launch needs the full available share. Away from its launch marks, the converter aims through the mesh. |
| 1.16 | **Split Twice** | Reserve 50 u for a remote converter and divide the other half into two exact 25 u feeds. One quarter takes a short cable detour through a pickup and the other a mirror turn. Accept all three at once. |
| 1.17 | **Crossed Channels** | Steer both optical branches into converters for channels 9 and 12. Both apparent radio pairings can be strong. Only the crossed channel pairing passes both exact-match antennas. |
| 1.18 | **Service and Inspection** | Complete the optical inspection and recover one branch to power wired Service. Keep the guard below 40 u. Award a star for each mast lead that solves under the same optical and guard checks: ordinary, shielded through interference, and trunk through the wall. |
| 1.19 | **One Mirror, Two Windows** | Use both faces of one mirror to match lasers L and R to source-keyed converters. Find the shared position where both radio windows are clear. The swapped route can have the right power and angle at both apertures. |
| 1.20 | **Dual Handoff** | Hold two local 50 u sensors, two keyed antenna arrivals and a protected receiver at zero. Each laser has an anchored splitter that turns in place. Share one mirror between the lasers. A tempting launch position reaches both remotes but exposes the guard. |
| 1.21 | **Diagonal Latch** | Fit the lesson blueprint or a loaner. Choose its mount and flip so the straight and 45° ports reach both latches with 50 u from the right directions. |
| 1.22 | **Twin Latches** | Build a case with two opposing 45° branches. Find the mount where both 50 u beams enter the latches and clear a screen. Reusing the straight-and-diagonal design serves only one latch. |
| 1.23 | **Offset Latch** | Build a 45°/90° case. Feed the diagonal latch and use a mirror to turn the side branch into a pickup within short cable reach of its load. |
| 1.24 | **Return Fold** | Reuse the mixed-angle case. Keep the 50 u diagonal latch lit and fold the side branch round a screen into a converter. Two mirror positions clear the optical screen. Only one also gives a clear radio launch. |
| 1.25 | **Split the Split** | Reserve 50 u for the diagonal latch. Obtain two 25 u branches from the straight output and route them to a wired load and a directional sensor. Splitting the other branch starves its latch. |
| 1.26 | **Split and Dim** | Build a case with an inline half-power filter. Hold the straight latch at 50 u and a reflected pickup at 25 u. Choose a case mount that clears the straight screen and lines up the reflected aperture. |
| 1.27 | **Twin Release** | Bring the enable feed through a mirror bridge and fit an interlock and fan-out. Both live inputs give two 50 u outputs. Test each input alone on the same layout, with both outputs quiet. |
| 1.28 | **Dimmed Release** | Fold a light bridge around a barrier to give the interlock 20 u. Gate the 100 u leg, pad it to 75 u and feed a mast that delivers at least 55 u at the intended antenna while screening the guard. Either feed alone must leave the mast unpowered. Test all feed states on the same arrangement. |
