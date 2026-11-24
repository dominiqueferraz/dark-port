# Dark Port Endless Level Register

This register records the playable fixtures. [PRD revision 5](prd.md#slot-catalogue) groups the puzzles by medium. Each group records its board insights, reference counts, failure checks and solver proofs.

All stowable parts begin in the tray on a fresh attempt. Bolted parts and supported prewired circuits define the opening conditions.

Par stars are available on **1.8 Half Power**, **2.3 Send Again**, **2.17 Audit Register**, **2.23 Powered Copy**, **2.37 Two Saved Copies**, **2.38 Three Desks**, **3.11 Cable Golf**, **3.24 Night Lights**, **4.12 Relay Mast** and **4.16 Coverage Golf**. The [par regression test](test/par_challenges_test.dart) checks a clear at par and a clear above par for each of these boards. It also checks that older saves retain completion and route stars when their obsolete par scores are removed. Other reference counts below are used for fixture verification.

## First-clear difficulty

The grades estimate the reasoning required in the current path order. A higher grade reflects more decisions or a stricter edit sequence. 1 is a guided action, 2 is one inference, 3 is linked decisions, 4 is a multi-step plan, and 5 is synthesis. A new section can start with an easier sheet to teach its rule in isolation.

| Group and section | Sheets | Grades in path order |
| --- | --- | --- |
| Light A · Mirrors | 1.1–1.5 | 1, 2, 2, 3, 3 |
| Light B · Splitters | 1.6–1.11 | 1, 2, 2, 3, 3, 3 |
| Light C · Two beams | 1.12–1.15 | 1, 2, 3, 3 |
| Light D · Alarms | 1.16–1.18 | 3, 4, 4 |
| Light E · Guards | 1.19–1.23 | 1, 3, 3, 4, 5 |
| Bits A · One bit | 2.1–2.4 | 1, 2, 3, 2 |
| Bits B · Shared arrivals | 2.5–2.8 | 2, 2, 2, 2 |
| Bits C · Branch and return | 2.9–2.12 | 1, 2, 2, 2 |
| Bits D · Invert | 2.13–2.18 | 1, 2, 2, 3, 4, 4 |
| Bits E · Build a word | 2.19–2.22 | 3, 4, 5, 4 |
| Bits F · Repeat a signal | 2.23–2.27 | 1, 3, 3, 3, 3 |
| Bits G · AND | 2.28–2.30 | 1, 2, 3 |
| Bits H · XOR | 2.31–2.34 | 1, 2, 3, 4 |
| Bits I · Send it again | 2.35–2.38 | 1, 3, 4, 5 |
| Wire A · Leads | 3.1–3.4 | 1, 2, 2, 3 |
| Wire B · Relays | 3.5–3.7 | 2, 2, 3 |
| Wire C · Walls and reach | 3.8–3.12 | 1, 2, 3, 2, 3 |
| Wire D · Shielded leads | 3.13–3.15 | 2, 3, 3 |
| Wire E · Trunk leads | 3.16–3.19 | 1, 3, 4, 4 |
| Wire F · Optical and wired splits | 3.20–3.24 | 3, 1, 2, 3, 3 |
| Wire G · Bit-matching pickups | 3.25–3.27 | 1, 2, 4 |
| Wire H · Pads, feed states and live handoffs | 3.28–3.31 | 1, 2, 4, 5 |
| Radio A · Coverage | 4.1–4.4 | 1, 2, 2, 3 |
| Radio B · Channels | 4.5–4.8 | 1, 2, 3, 3 |
| Radio C · Walls | 4.9–4.12 | 2, 2, 3, 4 |
| Radio D · Guards and Notebook | 4.13–4.20 | 2, 3, 2, 4, 3, 3, 4, 5 |

The lower service gap in **1.4 Long Way Round** is grade 4. The one-part route in **1.8 Half Power** is grade 2. The zero-Parts routes in **2.3 Send Again** and **2.37 Two Saved Copies** are grades 3 and 4. The shortest circuit in **3.11 Cable Golf** is grade 5. Both routes in **3.24 Night Lights** earn stars. The four-lead balanced route is grade 3 and the five-lead cascade is grade 4.

The register records authored replays and automated checks. Fresh-player difficulty still needs playtesting.

## Light

Loose optics can move between the grid and the shared tray. Stowed optics occupy no grid space and contribute zero active Parts.

**1.1 First Reflection** · `light.first-reflection` r1 · Section A intro · One part · Completion star.

- **Insight and fixture.** One 100 u laser, one directional latch and one loose mirror. Each diagonal turns the beam 90°. The latch accepts the northbound turn.
- **Reference replay.** Drag the mirror from the tray to `(1.05, -2.37)` and tap it once. The latch receives 100 u. The starting layout and the other diagonal leave the latch dark.
- **Search.** The [Light fixture test](test/light_group_test.dart) checks the open-grid placements and both diagonals. One winning arrangement uses the mirror, and no route reaches the latch with the mirror removed.

**1.2 Around the Baffle** · `light.around-the-baffle` r1 · Section A test · Reference Parts 2.

- **Insight and fixture.** One 100 u laser, one latch, two loose mirrors and one baffle. The ray must turn across the board below the baffle, then turn back up.
- **Reference replay.** Put mirrors at `(2, 2)` and `(9, 2)`, both on the rising diagonal. The latch receives 100 u. Crossing on row 4 strikes the baffle and leaves the latch dark.
- **Search.** Three solved geometries across rows 1–3, or six arrangements with distinct mirror IDs.

**1.3 Back Door** · `light.back-door` r1 · Section A twist · Reference Parts 2.

- **Insight and fixture.** One 100 u laser, one latch and two loose mirrors. A beam hitting the back of the latch stops there. The opening faces east, so the ray must overshoot before returning west.
- **Reference replay.** Put a rising diagonal at `(9, 2)` and a falling diagonal at `(9, 6)`. The latch receives 100 u. Feeding it from the west through turns at `(5, 2)` and `(5, 6)` hits the housing and leaves it dark.
- **Search.** Four solved geometries, or eight arrangements with distinct mirror IDs. Every winning ray enters from the east.

**1.4 Long Way Round** · `light.long-way-round` r1 · Section A review · Reference Parts 3.

- **Insight and fixture.** One 100 u laser, one latch, three loose mirrors and two staggered baffles. One route threads between the baffles. The bonus route turns down to pass around the lower end of the first baffle, then climbs to the latch.
- **Reference replay.** Put rising diagonals at `(3, 2)`, `(3, 5)` and `(10, 5)`. The latch receives 100 u. Row 4 hits the first baffle and row 6 hits the second.
- **Bonus replay.** Put falling diagonals at `(3, 2)` and `(3, 1)`, then a rising diagonal at `(10, 1)`. The latch receives 100 u and the lower passage earns a bonus star. Opening the gap preserves earlier layouts and their par.
- **Search.** Three solved geometries on each crossing row, for 36 arrangements with distinct mirror IDs. Only row 1 earns the bonus star.

For 1.2–1.4, the [Light fixture tests](test/light_group_test.dart) exhaust the beam-changing positions among the free grid’s centers and intersections, with both diagonals and each mirror identity. Every win uses the same number of active parts.

**1.5 Hall of Mirrors** · `light.hall-of-mirrors` r1 · Reference Parts 3.

- **Reference replay and failure check.** Rising mirrors at `(3, 2)`, `(3, 5)` and `(10, 5)` feed the latch. Leave the spare in the tray. Row 1 hits the lower right baffle.
- **Lower bound.** The east-to-north route requires an odd number of turns and the middle baffle rules out the one-turn route.

**1.6 Straight and Turned** · `light.straight-and-turned` r1 · Section B intro · Reference Parts 1.

- **Insight and fixture.** One 100 u laser, two latches and one loose splitter. The straight output already lines up with Latch A. The row of Latch B determines the split.
- **Reference replay.** Put a rising splitter at `(3, 3)`. Both latches receive 50 u. The falling diagonal sends the turned branch away from Latch B.
- **Search.** One winning arrangement. An empty layout feeds only Latch A.

**1.7 A Divided Beam** · `light.divided-beam` r1 · Section B test · Reference Parts 2.

- **Insight and fixture.** One 100 u laser, two latches, one loose splitter and one loose mirror. The straight half powers Latch A while the mirror returns the turned half toward Latch B.
- **Reference replay.** Place and turn the splitter at `(3, 2)` so its side branch goes right. Place the mirror to `(9, 2)` on the rising diagonal. Each latch receives 50 u. Putting the mirror before the splitter consumes the straight path to Latch A.
- **Search.** Six solved geometries on crossing rows 1–6. The free-grid search checks beam-changing centers and intersections in both diagonals. Every win uses both parts and puts the splitter first.

**1.8 Half Power** · `light.half-power` r1 · Section B twist · Parts par 1.

- **Insight and fixture.** One 100 u laser, one exact 50 u latch, one mirror and one splitter. A mirror alone delivers 100 u. The board shows `100 u` beside the latch, State shows `100 / 50 u`, and the puzzle stays unsolved.
- **Reference replay.** Leave the mirror in the tray and place a rising splitter at `(3, 4)`. The latch receives 50 u. A mirror at `(3, 4)` followed by a splitter at `(6, 4)` also delivers 50 u and uses two parts.
- **Search.** One winning geometry at par and 22 beam-changing arrangements above par. All wins halve the feed.

**1.9 Quarter Shares** · `light.quarter-shares` r1 · Section B test · Reference Parts 2. Opens after Half Power.

- **Insight and fixture.** One 100 u laser, two loose splitters and three exact latches. Preserve the straight 50 u branch and split the turned branch again.
- **Reference replay.** Put rising splitters at `(3, 3)` and `(7, 3)` for 50 u at Latch A and 25 u each at Latches B and C. A second splitter at `(3, 5)` drops Latch A to 25 u and leaves Latch B at 50 u.
- **Search.** One winning geometry, or two arrangements with distinct splitter IDs. Both wins use two splitters.

**1.10 Four Lamps** · `light.four-lamps` r1 · Reference Parts 3.

- **Reference replay and failure check.** Rising splitters at `(3, 3)`, `(3, 5)` and `(9, 3)` deliver 25 u to each latch. Splitting only one branch leaves the other at 50 u.
- **Lower bound.** A single beam needs three binary splits to make four terminal feeds.

**1.11 Two Branches, Two Bends** · `light.two-branches-two-bends` r1 · Section B review · Reference Parts 3. Opens after Quarter Shares.

- **Insight and fixture.** One 100 u laser, one splitter, two loose mirrors, two directional latches and one baffle. Turn the upper half across above the baffle. Send the lower half across first and then turn it up.
- **Reference replay.** Put a rising splitter at `(3, 2)` and rising mirrors at `(3, 6)` and `(9, 2)`. Each latch receives 50 u. Placing the splitter at `(3, 4)` sends the lower branch into the baffle.
- **Search.** Two winning geometries, one on each lower crossing row, or four arrangements with distinct mirror IDs. All wins bend both branches using three parts.

**1.12 Crossing Lanes** · `light.crossing-lanes` r1 · Section C intro · Reference Parts 1.

- **Insight and fixture.** Two 100 u lasers, two directional latches and one loose mirror. Laser A already lights Latch D. Laser B crosses its beam before turning toward Latch E.
- **Reference replay.** Put a rising mirror at `(4, 6)`. Both latches read 100 u. A falling mirror at the crossing `(4, 4)` intercepts both beams and leaves both latches dark.
- **Search.** One winning layout leaves the intersection at `(4, 4)` unobstructed.

**1.13 Both Faces** · `light.both-faces` r1 · Section C twist · Reference Parts 1.

- **Insight and fixture.** One 100 u laser and one opposing 50 u laser share a row. Both strike the same loose mirror from opposite sides. One diagonal sends the stronger beam up and the weaker beam down along the latches’ shared column.
- **Reference replay.** Put a rising mirror at `(6, 4)`. Latch D reads 100 u and Latch E reads 50 u. Turning that mirror swaps the readings while both latches still receive light.
- **Search.** One winning layout. Both arrivals leave the same mirror, one from each laser.

**1.14 Return Signal** · `light.return-signal` r1 · Reference Parts 2.

- **Reference replay and failure check.** Rising mirrors at `(6, 4)` and `(6, 6)` feed 100 u east and 50 u south. Reversing the shared mirror sends the feeds to the wrong routes.
- **Lower bound.** Laser A needs two turns to reach the higher east-facing latch.

**1.15 One Mirror, One Splitter** · `light.one-mirror-one-splitter` r1 · Section C review · Reference Parts 2.

- **Insight and fixture.** Split Laser A’s 100 u feed so the straight half powers Latch F. Turn Laser B’s 50 u feed into the same opening as A’s turned half. This seeds 6.16.
- **Reference replay.** Put a rising splitter at `(3, 4)` and a rising mirror at `(8.5, 3.5)`. Both beams meet the centers of their optics. They enter Latch E at y = 4 and y = 3.5, giving 100 u together. Latch F reads 50 u.
- **Failure checks.** Remove the mirror and Latch E drops to 50 u. Remove the splitter and Latch F rises to 100 u. Turning all of Laser A’s power into Latch E with the mirror leaves Latch F dark.
- **Search.** One winning layout feeds Latch E with one 50 u beam from each laser using both parts. Saved wins at the previous alternate splitter position load with the splitter centered.

**1.16 The Interlock** · `light.interlock` r1 · Section D intro · Reference Parts 3.

- **Insight and fixture.** Tutorial 03’s two loose splitters, loose mirror and baffle. The same 100 u laser can hold the alarm and feed both latches. Keep half on the direct line and split the other half again.
- **Reference replay.** Place rising splitters at `(-3.17, .78)` and `(-1.05, .78)`, then a rising mirror at `(3.17, .78)`. The Alarm reads 50 u and each latch reads 25 u.
- **Failure and search.** Putting the mirror in the original alarm line interrupts the feed. The Light walkthrough trips the alarm, undoes the edit and completes the sheet. Two crossing rows and two splitter assignments give four live replays.

**1.17 Hold the Line** · `light.hold-the-line` r1 · Section D twist · Reference Parts 2.

- **Insight and fixture.** Laser A starts by feeding the alarm with 100 u. The latch needs all of A’s beam, so first hand the alarm over to Laser B’s 50 u beam.
- **Reference replay.** Turn a mirror to the falling diagonal while it is clear of the live line. Set it at `(3, 5)` to feed the alarm from B. Put a rising mirror at `(3, 3)` to turn A into Latch F.
- **Failure and search.** The latch mirror trips the alarm if placed first. The wrong diagonal at the crossing fails the handoff. Both mirror assignments have a live replay.

**1.18 Alarm Watch** · `light.alarm-watch` r1 · Section D review · Reference Parts 3.

- **Insight and fixture.** Laser A starts by feeding the alarm. Laser B starts by feeding 50 u into a 25 u latch. Split B first, transfer the alarm to its turned half, then divert A.
- **Reference replay.** Put a falling splitter at `(9, 5)`, a falling mirror at `(3, 5)` and a rising mirror at `(3, 2)`, in that order. The Alarm and Latch H each read 25 u. Latch G reads 100 u.
- **Failure and search.** Installing the handoff mirror before the split breaks the live line. Turning A before the handoff trips the alarm even with both latches satisfied. Four split rows and two mirror assignments give eight live replays.

**1.19 Keep It Dark** · `light.keep-it-dark` r1 · Section E intro · Reference Parts 2.

- **Insight and fixture.** Two 100 u lasers and two loose splitters. Each latch needs 50 u. The right splitter’s spare half can light Guard G if aimed the wrong way.
- **Reference replay.** Place a rising splitter at `(3, 3)` and a falling splitter at `(9, 3)`. Both latches receive 50 u and the guard stays dark. If the right splitter lights the guard, the player can turn it to clear the fault.
- **Search.** Eleven winning geometries, or 22 layouts with distinct splitter IDs. The right splitter can turn either way on five rows. On the guard row it must send the spare beam left.

**1.20 Own Shadow** · `light.own-shadow` r1 · Section E twist · Reference Parts 2.

- **Insight and fixture.** One beam feeds Latch E through a mirror. A second beam runs beside a baffle toward Guard F. The baffle excludes grid points on which a mirror could turn the guard beam. The nearest legal placement catches it at the housing.
- **Reference replay.** Put a rising mirror at `(3, 4)` to feed Latch E with 100 u. Park the other mirror at `(8, 4)` so its housing stops Laser B before it reaches Guard F. Either diagonal works on the parked mirror.
- **Search.** Six rows for screening, two orientations of the screen and two mirror assignments give 24 winning layouts with two parts. Every winning trace hits the screening mirror’s body.

**1.21 Spare Quarter** · `light.spare-quarter` r1 · Reference Parts 2.

- **Reference replay and failure check.** Rising splitters at `(3, 3)` and `(3, 4)` keep both guards dark. The second splitter lights one guard in either orientation at `(3, 5)`.
- **Lower bound.** A quarter share needs two splits.

**1.22 Dark Handoff** · `light.dark-handoff` r1 · Reference Parts 2.

- **Reference replay and failure check.** Put a falling mirror at `(3, 5)` to transfer the alarm, then a rising mirror at `(3, 2)` to clear the guard and feed the latch. Diverting the first beam too early trips the alarm.
- **Lower bound.** The two routes reach different receivers through separate turns.

**1.23 Sealed Bay** · `light.sealed-bay` r1 · Section E capstone · Reference Parts 3.

- **Insight and fixture.** Two 100 u lasers, two splitters and a mirror. Split Laser B twice to feed Latch G and take over the alarm. Send the spare quarter past Guard I. Laser A can then turn into Latch H.
- **Reference replay.** Put falling splitters at `(9, 5)` and `(3, 5)`, then a rising mirror at `(3, 2)`. The Alarm reads 25 u, Latch G reads 50 u, Latch H reads 100 u and Guard I reads 0 u.
- **Failure and search.** The mirror trips the alarm if placed before the handoff. Splitting across y = 4 lights Guard I with 25 u even though the alarm and both latches pass. Three clear rows and two splitter assignments give six live replays with three parts. Latch H sits between the two laser lanes, which prevents a shared mirror from bypassing the handoff.

### Light callback ledger

| Idea | Taught in | Later sections using it | Weight |
| --- | --- | --- | --- |
| Route a turn around a baffle | 1.2 | 1.11 uses both ends of one baffle | 1 |
| Trace a directional latch back from its opening | 1.3 | 1.6 fixes the split row, 1.11 uses different approaches and 1.15 aligns two arrivals with one opening | ½ after 1.11 |
| Use the straight and turned halves | 1.6 | 1.15 adds the turned half to a second beam. 1.16 keeps the alarm on the straight half. 1.18 uses both to stage a handoff | ½ after 1.16 |
| Match an exact power target | 1.8–1.9 | 1.13 distinguishes the two mirror exits, and 1.15 checks the sum and the spare half | ½ after 1.15 |
| Add two arrivals at one latch | 1.15 | 2.5 revisits joined arrivals carrying bits. 2.6–2.7 extend it. | 1 |
| Keep a live line powered through edits | 1.16 | 1.23 stages and transfers the live line while routing spare power past the guard | 1 |

## Bits

Bits opens after Light’s intros and twists. Loose routing optics can move between the grid and tray. The Parts measure counts the loose optics touching beams in the solved layout. The tray opens below the information panel and can be collapsed from its label. Only deployed equipment appears in State, with the same reference letters used on the grid and tray.

| Sheet | Reference replay | Failure check | Reference Parts |
| --- | --- | --- | --- |
| 2.1 **One Bit** · `bits.one-bit` r1 | Tap the laser to change its bit from `[1]` to `[0]` at the same 100 u. | The white `[1]` dot is 5 V and the matcher shows a slash. The disk fills when the black `[0]` dot at 0 V arrives. | **0** · Fixed route |
| 2.2 **A Lit Blank** · `bits.lit-blank` r1 | Move the mirror to `(7, 6)` to reflect the upper feed down. | The lower beam delivers 100 u with no data and leaves the ring open. | **1** · One turn |
| 2.3 **Send Again** · `bits.send-again-powered` r2 | Place and turn the power mirror above the register to capture `[0]` from the clear data beam. Stow the power mirror. With both mirrors in the tray, tap the register to send. | Live data alone leaves the unpowered slot empty. The matcher must accept while the data input is quiet. Undo restores the previous layout and saved bit. | **0** · Resend after clearing both inputs |
| 2.4 **Copy Light** · `bits.copy-light` r1 | Move the splitter to `(3, 2)` and mirror to `(3, 5)`. The straight and turned routes each deliver `[0]` at 50 u. | A lone mirror cannot produce two beams. A splitter needs a second turn to reach the far aperture. | **2** · One split and a second turn |
| 2.5 **Same Bit Twice** · `bits.same-bit-twice` r2 | Place and turn the mirror at `(4, 4.5)` to feed the matcher from both 100 u lasers. | The first lane shows a slashed disk at 100 u. The second arrival raises it to 200 u and removes the slash. | **1** · Fold in the second arrival |
| 2.6 **Conflicting Light** · `bits.conflicting-light` r1 | Place the mirror at `(6.5, 4.5)` to add plain light to the direct zero. | Both layouts deliver 200 u. Only the plain beam preserves `[0]`. | **1** · One turn |
| 2.7 **Shared Supply** · `bits.shared-supply` r1 | Move the splitter to `(5, 3)` and rotate to send 50 u of plain light up and 50 u straight. | The wrong turn leaves the upper matcher at its original 100 u. Both need 150 u. | **1** · One split |
| 2.8 **Brownout** · `bits.brownout` r1 | Split the zero at `(3, 2)` and turn its upper copy at `(3, 5)`. Place the plain-light splitter at `(6, 5.5)`. | Splitting the plain beam at `(5.5, 5.5)` sends its spare share into the guard. Stowing the plain splitter raises the far reading from 100 u to 150 u. | **3** · Split plain light and divert the spare |
| 2.9 **Branch Out** · `bits.branch-out` r1 | Place the first splitter at `(4, 2)` and the second at `(4, 4)`. Aim the second splitter toward the far right matcher. | The lower and upper matchers accept one, but the wrong turn on the upper splitter misses the middle matcher. | **2** · Copy one branch again |
| 2.10 **Wrong Lane** · `bits.wrong-lane` r1 | Split the upper beam at `(4, 5)` and turn its lower share at `(4, 3)`. Callback to 1.8 and 1.10. | The lower input starts at 100 u with the wrong bit. The matcher needs a zero at 50 u. The correctly oriented mirror gives that aperture the zero copy. | **2** · Replace the lower delivery |
| 2.11 **Audit Pair** · `bits.audit-pair-lanes` r1 | Turn the shared mirror at `(6, 4)`. The one from the west goes up and the zero returning from the east goes down. Callback to 1.13 and 2.2. | The other diagonal swaps the two bits at equal strength. | **3** · Return one bit and use both mirror faces |
| 2.12 **Mirror Register** · `bits.mirror-register` r1 | Turn the middle mirror at `(5, 4)` to send one arriving bit to each return turn. Bits + Light. | The other diagonal swaps the two middle lanes. | **3** · Reflect on both faces |
| 2.13 **Bit Inverter** · `bits.inverter` r1 | Place the mirror at `(4, 2)` to turn the zero up through the bolted inverter. | The inverter and matcher start quiet. | **1** · Turn the input in |
| 2.14 **Before or After** · `bits.before-or-after` r1 | Add the mirror at `(4, 5)` and move the inverter to `(6, 5)`. Callback to 1.7 and 2.4. | Inverting before the split gives two ones. | **3** · Split, turn, and invert one branch |
| 2.15 **A Quiet Input** · `bits.quiet-input` r1 | Move the inverter to `(6, 3)` and rotate it to take the vertical beam. Put the mirror at `(6, 5)`. | The incoming beam hits the housing if the inlet faces away, leaving the matcher quiet. | **2** · Invert and turn |
| 2.16 **Live Copy** · `bits.live-copy` r1 | Split at `(4, 2)` without interrupting the alarm. Move the mirror to `(4, 5)` to turn the copy. Bits + Light. | A mirror at the first turn cuts the alarm line. | **2** · Split before diverting |
| 2.17 **Audit Register** · `bits.audit-register-bit` r1 | Place splitters in order at `(3, 2)` and `(3, 4)`. Put the north-facing inverter at `(3, 5)`. Callback to 1.16, 1.18 and 2.12. | A mirror in place of the first splitter cuts the alarm. Undo restores the live line. | **3** · Split twice and invert one copy |
| 2.18 **Live Handoff** · `bits.live-handoff` r1 | Place falling mirrors at `(9, 5)` and `(3, 5)` to feed the alarm from standby. Turn the bit east with a rising mirror at `(3, 2)` and split at `(6, 2)`. | Diverting the bit first trips the alarm. The two matchers consume both halves of the only beam carrying a bit. The standby beam must take over the alarm before the turn. The reference replay verifies every committed edit. | **4** · Three turns and a split |
| 2.19 **Only One** · `bits.only-one` r2 | Place splitters at `(3, 2)`, `(3, 4)` and `(3, 5)`, and turn the top branch at `(3, 6)`. Place the inverter on the b1 branch at `(6, 4)`. | The common-path inverter leaves every arrival as one. Adding the splitter alone gives `[1 1 1 1]`. | **5** · Three splits, one mirror and one inverter |
| 2.20 **Two for One** · `bits.two-for-one` r2 | Place the splitters at `(4, 2)`, `(7, 2)` and `(4, 5)`. Mount the mirrors at `(4, 6)` and `(7, 4)`. Mount the inverter vertically at `(4, 3)` so the upper lanes split after inversion. | An inverter on the final b2 leg flips only b2. A horizontal inlet across the shared branch also fails. | **6** · Three splits, two mirrors and one inverter |
| 2.21 **Alternating Bits** · `bits.alternating` r2 | Split the source at `(3, 2)`. Place the left splitter and mirror at `(3, 4)` and `(3, 6)`, the right pair at `(7, 2)` and `(7, 5)`, and the inverter at `(5, 2)`. The turned branch carries zeros into b3 and b1. The straight branch is inverted and supplies b2 and b0. | Completing the four routes without the inverter supplies four zeros. Inverting before the first split supplies four ones. | **6** · Three splits, two mirrors and one inverter |
| 2.22 **Compact Copy** · `bits.compact-copy` r1 | Invert at `(5, 2)`, split beyond the baffle at `(7, 2)`, and turn at `(7, 4)`. | Inverting before the first split changes the upper zeros too. | **6** · Share one inversion |
| 2.23 **Powered Copy** · `bits.powered-copy` r1 | Leave the splitter in the tray and place the repeater at `(4, 2)`. | A splitter alone produces two 50 u copies below the 75 u minimum. The repeater outputs 100 u per branch. | **1** · Regenerate both outputs |
| 2.24 **Two Copies, One Reading** · `bits.two-copies-one-reading` r1 | Place the repeater at `(3, 2)` and the first turn at `(3, 5)`. Place the other turns at `(7, 2)` and `(7, 5.5)`. Callback to 1.12, 1.15 and 2.5. | One delivery reads 100 u and carries a one. Two agreeing deliveries are needed at the aperture, with the beam crossing clear. | **4** · Join agreeing copies |
| 2.25 **Boost One Branch** · `bits.boost-one-branch` r1 | Split at `(4, 2)`. Place the repeater to `(4, 4)` and rotate its inlet to face down. | Repeating before splitting gives 50 u to each matcher. The far matcher needs at least 75 u. | **2** · Regenerate the far branch only |
| 2.26 **Around Both Sides** · `bits.around-both-sides` r1 | Move the repeater to `(3, 2)` and the mirror to `(3, 5)`. Callback to 1.11 and 1.16. | Placing the repeater in the guard’s column intercepts the upward copy. | **2** · Align the extra outlet with a clear column |
| 2.27 **Dark Audit** · `bits.dark-audit-bit` r1 | Split at `(4, 2)`. The bolted splitter makes a copy for the upper matcher and a spare at `y = 4`. Place the falling mirror at `(6, 4)` so the spare misses both guards. Bits + Light. | Each diagonal of the bolted splitter sends the spare to a guard without a diversion. | **2** · Divert the unused outlet |
| 2.28 **Both Ones** · `bits.both-ones` r1 | Place the mirror at `(3.5, 2.5)` to feed B. | A alone reads `1` with a quiet output. | **1** · Complete the AND pair |
| 2.29 **Dark Is Missing** · `bits.dark-is-missing` r1 | Move the mirror to `(3.5, 2.5)` so A receives `0` and B receives `1`. Callback to 1.3. | Turning toward the wrong row leaves B quiet. | **1** · Address the empty inlet |
| 2.30 **Shared Permit** · `bits.shared-permit` r1 | Split at `(3.5, 2.5)` and turn the far share at `(3.5, 5.5)`. Callback to 1.11 and 2.4. | A missing permit branch fails the corresponding request cases on the same layout. | **2** · Share the permit across separate request gates |
| 2.31 **Exactly One** · `bits.exactly-one` r1 | Turn the descending reference feed at `(3.5, 3.5)`. | A quiet B leaves XOR quiet. | **1** · Compare unlike bits |
| 2.32 **Compare Copies** · `bits.compare-copies` r1 | Split at `(3.5, 2.5)` and turn the upper share at `(3.5, 3.5)`. Callback to 1.15 and 2.5. | One equal copy by itself cannot generate the zero. | **2** · Compare separate copies of one bit |
| 2.33 **Change Detector** · `bits.change-detector` r1 | Split at `(2.5, 2.5)` and turn at `(2.5, 4.5)`, beyond the reference crossing. Callback to 1.12, 2.4 and 2.22. | Turning the copy at the crossing interrupts the reference. | **2** · Copy locally and compare remotely |
| 2.34 **Either Input** · `bits.either-input` r1 | Invert the inputs at `(3.5, 3.5)` and `(3.5, 2.5)`. Invert the AND output at `(8, 3)`. | With any inverter removed, at least one of the four OR cases fails. | **3** · Compose OR from AND and NOT |
| 2.35 **Same Bit, Two Stops** · `bits.same-bit-two-stops` r1 | With A selected, tap the register. Select B and send again. | B first leaves the send record empty, even though the B desk receives a zero. | **0** · Send two copies in order |
| 2.36 **Send to One** · `bits.send-to-one` r1 | A starts ready. Place the rising mirror at `(9.5, 4.5)` and falling mirror at `(9.5, 5.5)` to return B into its west-facing aperture. Send on A, then B. | An early A send works. The first routing edit clears it and explains why. Undo restores the accepted send. | **2** · Return B to its marked side |
| 2.37 **Two Saved Copies** · `bits.two-saved-copies` r1 | Turn the source into the lower register with a mirror at `(2.5, 2.5)`. Split at `(3.5, 2.5)` and turn the share at `(3.5, 5.5)`. Once both slots hold zero, stow all the routing parts and tap either register. Callback to 1.11, 2.3 and 2.4. | One saved slot leaves the other desk quiet. Both data inputs must be quiet on Send. | **0** · Remove the capture route before sending |
| 2.38 **Three Desks** · `bits.three-desks-bit` r1 | Place and turn the mirror at `(4, 6)` to store a one, stow it, then switch the laser to zero. Deploy the repeater at `(7.5, 4.5)` and mirror at `(7.5, 5.5)`. Send on A, then B. Callback to 1.11, 2.3, 2.25 and 2.29. | Live capture power, the wrong stored bit, or a blocked live bit input rejects the first step. Missing a copy rejects the second. | **2** · Repeat only on B and keep the earlier bit |

The [Bits fixture tests](test/bits_group_test.dart) replay the current numbered path and verify the registered near misses, both logic gate inputs, word lane order, custody of stored bits and live alarm edits. The former practice branches keep their original puzzle IDs.

## Wire

Wire is group 3 and opens after the required Bits puzzles. Earlier saves retain any Wire access already earned. Its eight sections cover cable routing, Light and Bits pickups, divided power and live handoffs. Boards with stowable parts use the shared tray. Returning a part to the tray frees its attached leads, and Undo restores them with the part.

| Sheet | Reference replay | Failure check or route proof | Par |
| --- | --- | --- | --- |
| 3.1 **Patch Lead** · `wire.patch-lead` r1 | Take the feed from the tray and place it at `(3.5, 2.5)`. Patch it to Lamp B and confirm the preview. Lamp B reads 100 u. | Install a lead to Lamp A from a nearby position and move the feed out of reach to see the dashed lead. Moving back into range restores power. | **1** · Lamp B needs one input lead. |
| 3.2 **Right Socket** · `wire.facing-sockets` r1 | Double-tap the bodies of Feed A and Lamp B so their sockets face each other, then run the lead. The ports end up 2.76 units apart within a reach of 3. | The obvious direct lead needs 4.24 units. Mirroring only one part still needs 3.5. Every win mirrors both parts. | **1** · Lamp B needs one lead. |
| 3.3 **Swap the Feed** · `wire.free-the-long-feed` r1 | Connect Feed D to Lamp A’s occupied input to free Feed C’s output, then connect C to Lamp B. Both transmitters supply 100 u. Every win reserves C for B. | D falls short of Lamp B. C’s output is already occupied. Undoing the swap restores C’s original lead. Detaching it first also frees C for B. | **2** · One lead per lamp. |
| 3.4 **Two Lamps** · `wire.overlapping-reach` r1 | Put Feed C at `(4, 4)`. Patch its upper socket to Lamp A and its other socket to Lamp B. Both read 100 u. | Swapping the two outputs leaves the leads out of reach at the reference spot. The search found two winning positions and every win uses the upper output for A. | **2** · One lead per lamp, from different outputs. |
| 3.5 **Long Reach** · `wire.long-reach` r1 | Move Relay B to `(5.5, 2.5)`. Patch Feed A to Relay B and Relay B to Lamp C. Both legs carry 30 u on channel 12 from Feed A. | The direct lead is out of reach. Placing the relay too close to the feed puts the second leg outside reach. An unpowered relay sends nothing. | **2** · Both legs are needed to reach Lamp C. |
| 3.6 **Dead Relay** · `wire.dead-relay` r1 | Keep the two installed leads. Patch Feed C’s free output to Relay D’s input. | Lamp B’s existing lead is within reach. It only carries power after Relay D receives an input. | **3** · Two lamp leads and the relay’s feed. |
| 3.7 **Relay Chain** · `wire.relay-chain` r1 | Place Relay B at `(4.5, 1.6)` and Relay C at `(7.5, 1.6)`. Connect Feed A through B and C to Lamp D. | Even facing inward, one relay can span at most 8.48 units in two legs. The endpoints are 10 units apart. | **3** · Both relays are needed. |
| 3.8 **Feedthrough** · `wire.feedthrough` r1 | Preview and confirm the patch lead from Feed A to Lamp B. It bends through the opening above their row. | The lead measures 5.76 units through the opening. Its unobstructed socket distance would be 3.76 units. | **1** · One patch lead. |
| 3.9 **Close but Walled** · `wire.close-but-walled` r1 | Patch Feed B through the lower opening to Lamp C. | The nearer Feed A needs at least 7.26 units through the opening. Its rejected route is drawn with the distance and four-unit limit. | **1** · One patch lead. |
| 3.10 **Two Rooms** · `wire.two-rooms` r1 | Place Relay D at `(5.5, 3.5)`. Feed C’s upper output goes to Lamp A. Its other output goes through the opening to Relay D, then to Lamp B. | Feed C can reach the near lamp and the opening. The far lamp needs a relay on its side. | **3** · One local lead and two far legs. |
| 3.11 **Cable Golf** · `wire.cable-golf` r1 | Move Feed F to `(6.5, 2.5)`. Mirror Feed E and Lamps A, B and C. E’s upper socket goes to A and its other socket to B. F’s upper socket goes to C and its other socket to D. Longer successful layouts earn completion credit. | See replay for the routing constraint. | **5.22 Cable** · 0.98 + 2.32 + 0.72 + 1.26, verified over gameplay snap points, socket flips and legal connections. |
| 3.12 **Borrowed Reach** · `wire.borrowed-reach` r1 | Patch Feed A to Emitter B. Put Mirror C at `(7.5, 4.5)` on its rising diagonal to turn the beam north. Patch Pickup D to Lamp E. A misplaced mirror leaves the pickup quiet. | See replay for the routing constraint. | **2 Leads** |
| 3.13 **Shielded Lead** · `wire.shielded-lead` r1 | Place Feed C at `(4.5, 3.5)`. Patch its upper output to Lamp A and shield its other output to Lamp B. | The two fixed lamps straddle the strip. With one of each lead, one leg must stay clear while the other crosses. | **2** · One patch and one shielded lead. |
| 3.14 **Shield Cap** · `wire.shield-cap` r1 | Place Relay B at `(4.5, 2.5)`. Patch Feed A to B. Connect B to Lamp C with a shielded lead. | The direct lead’s 6.26 units fit the transmitter’s reach and exceed the shielded lead’s four-unit cap. | **2** · One clear and one shielded leg. |
| 3.15 **Noisy Corridor** · `wire.noisy-corridor` r1 | Place Relay B at `(5.5, 3.5)`. Connect Feed A through the wall to B, then B to Lamp C. Both legs are shielded. | One shielded lead cannot span both strips from a fixed endpoint. The relay has to divide the crossing. | **2** · Two shielded leads. |
| 3.16 **Trunk Line** · `wire.trunk-line` r1 | Use Feed A’s lower socket for the trunk to Lamp B. | The upper output is offset vertically, so it would require a bend at the opening. | **1** · One trunk lead. |
| 3.17 **Out of Line** · `wire.out-of-line` r1 | Put Relay B at `(7.5, 2.5)`. Connect A to B with a trunk, then B to Lamp C with a patch lead. | Placing Relay B off the trunk’s row prevents a trunk connection. | **2** · One trunk and one patch lead. |
| 3.18 **Mixed Leads** · `wire.mixed-leads` r1 | Put Relay B at `(4.5, 2.5)` and Relay C at `(7.5, 3.5)`. Use a patch from Feed A to B, a shielded lead from B to C and a trunk from C to Lamp D. | The west wall admits patch only, the strip needs shielding, and the east wall admits trunk only. | **3** · One of each lead type. |
| 3.19 **Long Corridor** · `wire.long-corridor` r1 | Use Feed C’s upper output to power Lamp A. Place Relay D at `(4.5, 1.6)` and Relay E at `(9.5, 1.6)`. Shield C→D through the west wall, trunk D→E through the east wall, then patch E→B. The local lamp needs its own output. | See replay for the routing constraint. | **4 Leads** |
| 3.20 **Two Exits** · `wire.two-exits` r1 | Patch Feed C to Emitter D. Put Splitter E at `(7.5, 3.5)` on its rising diagonal. Patch Pickup F to A and Pickup G to B. The straight and turned halves supply 50 u each. The straight beam alone cannot satisfy both bands. | See replay for the routing constraint. | **3 Leads** |
| 3.21 **Split Ratings** · `wire.split-ratings` r1 | Connect the two-way output to Load B. The existing circuit holds Load A at 100 u and Load B receives 50 u. | The three-way delivers 100 u before any second split. That share is too high for Load B. | **4 Leads** |
| 3.22 **Four-way Fan-out** · `wire.four-way-fan-out` r1 | Connect the remaining splitter outputs to South and West. All loads read 75 u. | East and North keep their 75 u while the remaining leads are disconnected or installed. | **5 Leads** |
| 3.23 **Unused Share** · `wire.unused-share` r1 | Detach the two starting leads. Feed the three-way and connect its upper output to Load A and straight output to Load B. | The starting two-way output is 150 u with its other socket empty. Both 100 u shares hold when the other socket is connected. | **3 Leads** |
| 3.24 **Night Lights** · `wire.night-lights` r1 | Feed the three-way and cable the upper, straight and lower outputs to A, B and C. The cascade uses the first two-way to feed A and the second splitter, then its outputs feed B and C. | The balanced route supplies 100, 100 and 100 u. The cascade supplies 150, 75 and 75 u and earns a separate route star on five leads. | **4 Leads** |
| 3.25 **Lit Zero** · `wire.lit-zero` r1 | Tap the laser to change `[1]` to `[0]`. The installed lead carries 100 u from Pickup A to Lamp B. | The starting bit lights the pickup’s inlet without energizing the cable. | **1** |
| 3.26 **Across the Gap** · `wire.across-the-gap` r1 | Use a falling mirror at `(2, 2)` to turn the lit zero into Pickup A, then connect its cable to Lamp B. | Plain light supplies 100 u at the inlet and the cable stays quiet. | **1** |
| 3.27 **Split Dispatch** · `wire.split-dispatch` r1 | Keep the split at `(3, 2)`. Turn the upper copy at `(3, 5)` and invert it at `(6, 5)`. Connect A across the wall by trunk to Lamp C and B to Lamp D by patch. | Without the inverter, Pickup B sees a lit zero at 50 u and its cable stays quiet. Each lead is needed. | **2** |
| 3.28 **Bench Pad** · `wire.bench-pad` r1 | Hold the pad and set its loss to 10 u. Its installed 20 u feed delivers 10 u to Meter. | Zero loss delivers 20 u. A 20 u loss makes the meter quiet. | **2 Leads** |
| 3.29 **Either Feed** · `wire.either-feed` r1 | With both leads installed, set both feeds to 35 u. State shows 35, 35 and 70 u. | 25 and 35 u add to 60 u but the 25 u feed fails its own case. | **2 Leads** |
| 3.30 **Keepalive** · `wire.keepalive` r1 | Set Pilot to 20 u, pad loss to 10 u, Pilot to 10 u, then pad loss to zero. Disconnect Pilot from the alarm, restore 30 u and connect Service. | Lowering pad loss first makes the sum 45 u. The valid totals from the installed circuit are 35, 25, 35, 25, 35 and 25 u. | **3 Leads** |
| 3.31 **Test Line** · `wire.test-line` r1 | Move the two-way to (7.5, 2.5). Wire Beacon to the three-way. Send its upper share to Recorder, straight share through the two-way to Terminal, and lower share through the four-way and pad to alarm input B. Use the Keepalive handoff, then wire Pilot to Service. | Recorder reads 100 u, Terminal 50 u and the pad first supplies 5 u. Removing Pilot early drops the alarm. The final alarm takes 25 u from Beacon. | **8 Leads** |

### Difficulty of the new Wire puzzles

These grades estimate first-clear reasoning after the preceding lessons. The scale runs from 1 (guided action) to 5 (synthesis). Par and alternate routes can ask for a different decision.

| Sheet | First clear | Decision |
| --- | --- | --- |
| 3.21 Split Ratings | 1 | Read the existing output and add one lead. |
| 3.22 Four-way Fan-out | 2 | Predict that both remaining sockets keep the same share, then finish two leads. |
| 3.23 Unused Share | 3 | Diagnose the already overfed load and rebuild around a splitter with an empty output. |
| 3.24 Night Lights | 3 | Pick a splitter and route three loads in band. The cascade route is grade 4 because it needs a second split and an assignment of unequal shares. |
| 3.28 Bench Pad | 1 | Change the loss once on a complete circuit. |
| 3.29 Either Feed | 2 | Choose outputs that pass alone and in combination on one layout. |
| 3.30 Keepalive | 4 | Predict each edit in a live handoff, then repurpose the original feed. |
| 3.31 Test Line | 5 | Build three strength branches, account for cable reach and reuse the live handoff. |

The [Wire fixture and walkthrough tests](test/wire_group_test.dart) replay all 31 boards from the numbered path. They check lead validity, par, both Night Lights routes, the three feed cases on one layout, pickup gating and committed handoff edits. The three meter cases and both alarm circuits use the same joined-input rule.

## Radio

Coverage opens after Wire. Each sheet starts with a broadcaster in the tray and one available patch lead. Tap or drag the powered broadcaster to see ring values, and compare the antenna’s live reading with its target in State.

| Sheet | Reference replay | Failure check and earlier insight | Reference leads |
| --- | --- | --- | --- |
| 4.1 **Antenna Test** · `radio.antenna-test` r1 | Deploy the broadcaster at `(3.5, 2.5)` and patch it. A 60 u feed arrives at the four-step rim as 20 u. | At five steps the antenna is out of range although the mast is powered. Recalls 3.1 Patch Lead. | **1 Lead** |
| 4.2 **Fading Signal** · `radio.fading-signal` r1 | Deploy the broadcaster at `(4.5, 2.5)` and patch it. Both antennas read 30 u. | A powered mast at `(3.5, 2.5)` covers both antennas. West has 40 u and East has 20 u against its 30 u minimum. One mast must serve both, recalling 3.4 Two Lamps. | **1 Lead** |
| 4.3 **Too Close** · `radio.too-close` r1 | Deploy and patch the broadcaster at `(4.5, 2.5)` for 30 u. | A powered mast two steps from the antenna overfeeds it at 40 u. Every winning placement is farther away. Recalls 1.8 Half Power and 3.21 Split Ratings. | **1 Lead** |
| 4.4 **Cable and Coverage** · `radio.cable-and-coverage` r1 | Deploy and patch the broadcaster at `(4.5, 2.5)` to satisfy cable reach and deliver 30 u. | The cable falls short at `(5.5, 2.5)`. At `(3.5, 2.5)` the cable fits and the antenna reads too weak. Recalls 3.1 Patch Lead and 3.4 Two Lamps. | **1 Lead** |

The [Coverage tests](test/radio_group_test.dart) replay the path using the game’s drag controls and verify the registered failures, unlocks and saved stars. The arrangement search covers all legal snap positions for the mast, feed socket orientations, and legal patch-lead choices. The only stowable part is the mast, which every win needs.

### Channels

State labels the feed and mast channels. Inspect an antenna to see the source mast and strength of each counted or ignored arrival above the readings. Each sheet has exactly enough patch leads for its reference route.

| Sheet | Reference replay | Failure check and earlier insight | Reference leads |
| --- | --- | --- | --- |
| 4.5 **Edge of Coverage** · `radio.edge-of-coverage` r1 | Replace the installed lead with one from the 60 u channel-12 feed above the broadcaster. The antenna accepts 30 u at the three-step rim. | The installed feed sends 70 u on channel 9 and the antenna counts 0 u. The mast is bolted to hold distance constant across the comparison. | **1** |
| 4.6 **Two Masts, One Feed** · `radio.two-masts-one-feed` r1 | Deploy a second mast at `(5.5, 2.5)` and patch the upper splitter socket to it. The two 50 u shares arrive as 20 and 30 u and add to 50 u. | Either hop on its own falls short. The fixed splitter and first mast keep the first hop visible. Recalls 1.15 joined arrivals, 2.5 Same Bit Twice and 3.21 Split Ratings. | **3** |
| 4.7 **Shared Air** · `radio.shared-air` r1 | Deploy a second mast at `(6.5, 3.5)` and patch the eastern feed. West holds at 40 u while East reaches 40 u. | Every solve overlaps West with an arrival its channel rejects. The tempting spot at `(6.5, 4.5)` is only one ring from East, but its patch lead falls short. Applies the cable reach check from 3.1 Patch Lead. | **2** |
| 4.8 **Channel Map** · `radio.channel-map` r1 | Patch channel 12 to a mast at `(4.5, 2.5)` for 30 u at North and South. Patch channel 9 to a mast at `(6.5, 2.5)` for 50 u at East. | A channel-12 mast at `(3.5, 1.5)` covers North but leaves South with only a channel-9 arrival. Every win uses one mast for both channel-12 targets. Recalls 3.4 Two Lamps and 4.2 Fading Signal. | **2** |

The [Channels checks](test/radio_group_test.dart) replay every sheet in order and search legal snap positions, socket orientations and supplied patch leads. The four boards award completion stars. Their reference lead counts verify the intended circuit.

### Walls

Each sheet uses a different way past a barrier. The [Walls tests](test/radio_group_test.dart) replay them through the console and search gameplay snap positions, both orientations, the supplied lead choices and every pad setting.

| Sheet | Reference replay | Failure check and earlier insight | Reference leads |
| --- | --- | --- | --- |
| 4.9 **Blind Corner** · `radio.blind-corner` r1 | Deploy and patch the mast at `(2.5, 3.5)` for 10 u. Its hop passes the end of the wall. | At `(2.5, 1.5)` the antenna is equally far away and within the rings, but concrete blocks the direct hop. Every win launches from the feed side past the wall’s lower end. Recalls 3.9 Close but Walled. | **1** |
| 4.10 **Two Masts** · `radio.two-masts` r1 | Patch the straight splitter output to the east mast with a trunk through the wall. Both receive 60 u and both antennas read 40 u. | West starts online. Its radio is in range of East but hits concrete. A patch lead cannot use the trunk feedthrough. The two bolted masts and prewired split isolate the crossing decision. Recalls 3.16 Trunk Line and 4.6 Two Masts, One Feed. | **3** |
| 4.11 **Through the Mesh** · `radio.through-the-mesh` r1 | Place the mirror at `(5.5, 4.5)` and turn it north into the pickup. The prewired pickup powers the mast and radio crosses the mesh for 70 u. | Without the mirror, the beam stops at the mesh. The other diagonal misses the pickup. Every win needs the mirror and the optical handoff. Fixed ports keep the different paths readable. Recalls 1.1 First Reflection and 3.12 Borrowed Reach. | **2** |
| 4.12 **Relay Mast** · `radio.relay-mast` r1 | Patch feed → relay → pad through the upper opening using the relay at `(4.5, 3.5)`. For par, leave the relay in the tray and connect feed → pad through the straight trunk opening. Both routes set the pad to 10 u and deliver 70 u. | A direct patch would detour 7.26 units against a reach of six. The trunk fits at 5.26 units. On either circuit, zero loss gives 80 u and 20 u loss gives 60 u. The longer route recalls 3.5 Long Reach, the shortcut recalls 3.16 Trunk Line, and both require the adjustment from 3.28 Bench Pad. | **3 clear · 2 par** |

The Relay Mast walkthrough finishes with the grade-4 relay route, then replays with the grade-3 trunk route and verifies its par star. The arrangement search checks that every win reaches the pad by relay or by direct trunk and keeps its setting at 10 u.

### Guards

| Sheet | Reference replay | Failure check and earlier insight | Reference leads |
| --- | --- | --- | --- |
| 4.13 **Quiet Antenna** · `radio.quiet-antenna` r1 | Patch the mast at `(3.5, 4.5)`. The target gets 20 u and Guard stays outside coverage. | A mast at `(4.5, 2.5)` serves the target and also delivers 40 u to Guard. Every win leaves Guard out of range. Recalls 1.19 Keep It Dark. | **1** |
| 4.14 **Quiet Sector** · `radio.quiet-sector` r1 | Patch the mast at `(2.5, 1.5)`. The target reads 60 u and concrete screens Guard. | At `(2.5, .5)` the target is online but Guard gets 60 u. All wins screen a guard that remains in range. Recalls 1.20 Own Shadow. | **1** |
| 4.15 **Padded Mast** · `radio.padded-mast` r1 | Set the installed pad to 20 u loss. The target receives 20 u and Guard receives 0 u. | At 0 loss, the readings are 40 and 20 u. At 10 loss they are 30 and 10 u. Both receivers stay in range. Every win uses the pad, recalling 3.28 Bench Pad. | **2** |
| 4.16 **Coverage Golf** · `radio.coverage-golf` r1 | Patch the split shares to masts at `(3.5, 2.5)` and `(7.5, 2.5)`. Each mast supplies two corners and their arrivals add to 60 u at Center. The par route uses a 20 u pad and just one mast at `(5.5, .5)`. | No legal mast site meets all five bands at either 50 or 100 u. The split route recalls 3.21 Split Ratings. The single-mast route uses 3.28 Bench Pad to reach the corners and keep Center in band. | **3 clear · 2 par** |
| 4.17 **Crowded Air** · `radio.crowded-air` r1 | Set the optical source to `[0]`, then patch the channel-6 feed to the east mast. West and East get 40 u each, and Center gets 30 u. | A bright `[1]` leaves the channel-9 mast quiet. Guard ignores channel 6 in its coverage. Recalls 2.1 One Bit and 3.25 Lit Zero. | **3** |
| 4.18 **Twin Returns** · `radio.twin-returns` r1 | Put a rising mirror at `(5.5, 2.5)`. Both faces turn their beams into pickups, powering North on channel 12 and South on channel 9. | The falling diagonal swaps channels. Removing the mirror stops both deliveries. Recalls 1.13 Both Faces and 3.12 Borrowed Reach. | **4** |
| 4.19 **On Watch** · `radio.on-watch` r1 | Put a mast at `(5.5, 1.5)`. Patch Standby to the alarm’s spare input, then remove Pilot’s alarm lead and patch Pilot to the mast. | Removing Pilot first would interrupt the alarm. A mast at `(6.5, 2.5)` serves the antenna but exposes Guard. Recalls the live handoff from 3.30 Keepalive. | **2** |
| 4.20 **Cell Plan** · `radio.cell-plan` r1 | Add the free channel-12 share at `(6.5, 3.5)` to bring Middle to 50 u. Patch the channel-9 feed through the relay at `(8.5, 4.5)` to the east mast. West and East read 40 u and Guard stays quiet. | A middle mast at `(7.5, 4.5)` meets the target but exposes Guard to 30 u. Each reference lead matters. Recalls 1.20 Own Shadow, 3.5 Long Reach and 3.21 Split Ratings. | **5** |

Fixed mounts keep the radio distances constant in Padded Mast and keep Crowded Air focused on the feed and channel choices. Twin Returns anchors the ports so the shared mirror decides both routes. In Cell Plan, the west circuit gives Middle a visible first arrival and the east mast fixes the far end of the relay route.

The guard and twist tests check the registered near misses on the playable fixtures. The quiet placements and pad proofs search legal snap positions, available leads and settings. Coverage Golf checks every one-mast site at both unpadded ratings. The Notebook and Cell Plan checks verify the reference replays, failure cases and the live handoff sequence. [Guard tests](test/radio_guard_test.dart) · [Twist tests](test/radio_twist_test.dart)

The [Radio walkthrough](test/radio_group_test.dart) plays all 20 sheets and both par replays through the numbered path.
