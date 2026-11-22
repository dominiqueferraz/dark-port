# Dark Port Endless Level Register

This register records the playable fixtures. [PRD revision 5](prd.md#slot-catalogue) groups the puzzles by medium. Each group records its board insights, par values, failure checks and solver proofs.

## Light

Loose optics can move between the grid and the shared tray. Stowed optics occupy no grid space and contribute zero active Parts.

**1.1 First Reflection** · `light.first-reflection` r1 · Section A intro · Parts par 1.

- **Insight and fixture.** One 100 u laser, one directional latch and one loose mirror. Each diagonal turns the beam 90°. The latch accepts the northbound turn.
- **Reference replay.** Move the mirror to `(1.05, -2.37)` and tap it once. The latch receives 100 u. The starting layout and the other diagonal leave the latch dark.
- **Search.** The [Light fixture test](test/light_group_test.dart) checks the open-grid placements and both diagonals. One winning arrangement uses the mirror, and no route reaches the latch with the mirror removed.

**1.2 Around the Baffle** · `light.around-the-baffle` r1 · Section A test · Parts par 2.

- **Insight and fixture.** One 100 u laser, one latch, two loose mirrors and one baffle. The ray must turn across the board below the baffle, then turn back up.
- **Reference replay.** Put mirrors at `(2, 2)` and `(9, 2)`, both on the rising diagonal. The latch receives 100 u. Crossing on row 4 strikes the baffle and leaves the latch dark.
- **Search.** Three solved geometries across rows 1–3, or six arrangements with distinct mirror IDs.

**1.3 Back Door** · `light.back-door` r1 · Section A twist · Parts par 2.

- **Insight and fixture.** One 100 u laser, one latch and two loose mirrors. A beam hitting the back of the latch stops there. The opening faces east, so the ray must overshoot before returning west.
- **Reference replay.** Put a rising diagonal at `(9, 2)` and a falling diagonal at `(9, 6)`. The latch receives 100 u. Feeding it from the west through turns at `(5, 2)` and `(5, 6)` hits the housing and leaves it dark.
- **Search.** Four solved geometries, or eight arrangements with distinct mirror IDs. Every winning ray enters from the east.

**1.4 Long Way Round** · `light.long-way-round` r1 · Section A review · Parts par 3.

- **Insight and fixture.** One 100 u laser, one latch, three loose mirrors and two staggered baffles. One route threads between the baffles. The bonus route turns down to pass around the lower end of the first baffle, then climbs to the latch.
- **Reference replay.** Put rising diagonals at `(3, 2)`, `(3, 5)` and `(10, 5)`. The latch receives 100 u. Row 4 hits the first baffle and row 6 hits the second.
- **Bonus replay.** Put falling diagonals at `(3, 2)` and `(3, 1)`, then a rising diagonal at `(10, 1)`. The latch receives 100 u and the lower passage earns a bonus star. Opening the gap preserves earlier layouts and their par.
- **Search.** Three solved geometries on each crossing row, for 36 arrangements with distinct mirror IDs. Only row 1 earns the bonus star.

For 1.2–1.4, the [Light fixture tests](test/light_group_test.dart) exhaust the beam-changing positions among the free grid’s centers and intersections, with both diagonals and each mirror identity. Every win meets the registered Parts par.

**1.5 Straight and Turned** · `light.straight-and-turned` r1 · Section B intro · Parts par 1.

- **Insight and fixture.** One 100 u laser, two latches and one loose splitter. The straight output already lines up with Latch A. The row of Latch B determines the split.
- **Reference replay.** Put a rising splitter at `(3, 3)`. Both latches receive 50 u. The falling diagonal sends the turned branch away from Latch B.
- **Search.** One winning arrangement. An empty layout feeds only Latch A.

**1.6 A Divided Beam** · `light.divided-beam` r1 · Section B test · Parts par 2.

- **Insight and fixture.** One 100 u laser, two latches, one loose splitter and one loose mirror. The straight half powers Latch A while the mirror returns the turned half toward Latch B.
- **Reference replay.** Tap the splitter at `(3, 2)` to direct its turned branch right. Move the mirror to `(9, 2)` on the rising diagonal. Each latch receives 50 u. Putting the mirror before the splitter consumes the straight path to Latch A.
- **Search.** Six solved geometries on crossing rows 1–6. The free-grid search checks beam-changing centers and intersections in both diagonals. Every win meets Parts par and puts the splitter first.

**1.7 Half Power** · `light.half-power` r1 · Section B twist · Parts par 1.

- **Insight and fixture.** One 100 u laser, one exact 50 u latch, one mirror and one splitter. The starting mirror delivers 100 u. State shows `100 / 50 u` and the puzzle stays unsolved.
- **Reference replay.** Park the mirror at `(6.5, 2.5)`. Replace it with a rising splitter at `(3, 4)`. The latch receives 50 u. A splitter at `(6, 4)` after the starting mirror also delivers 50 u and uses two parts.
- **Search.** One winning geometry at par and 22 beam-changing arrangements above par. All wins halve the feed.

**1.8 Quarter Shares** · `light.quarter-shares` r1 · Section B test · Parts par 2. Opens after Half Power.

- **Insight and fixture.** One 100 u laser, two loose splitters and three exact latches. Preserve the straight 50 u branch and split the turned branch again.
- **Reference replay.** Put rising splitters at `(3, 3)` and `(7, 3)` for 50, 25 and 25 u. A second splitter at `(3, 5)` drops Latch A to 25 u and leaves Latch B at 50 u.
- **Search.** One winning geometry, or two arrangements with distinct splitter IDs. Both wins meet par.

**1.9 Two Branches, Two Bends** · `light.two-branches-two-bends` r1 · Section B review · Parts par 3. Opens after Quarter Shares.

- **Insight and fixture.** One 100 u laser, one splitter, two loose mirrors, two directional latches and one baffle. Turn the upper half across above the baffle. Send the lower half across first and then turn it up.
- **Reference replay.** Put a rising splitter at `(3, 2)` and rising mirrors at `(3, 6)` and `(9, 2)`. Each latch receives 50 u. The starting splitter at `(3, 4)` sends the lower branch into the baffle.
- **Search.** Two winning geometries, one on each lower crossing row, or four arrangements with distinct mirror IDs. All wins bend both branches and meet par.

**1.10 Crossing Lanes** · `light.crossing-lanes` r1 · Section C intro · Parts par 1.

- **Insight and fixture.** Two 100 u lasers, two directional latches and one loose mirror. Laser A already lights Latch D. Laser B crosses its beam before turning toward Latch E.
- **Reference replay.** Put a rising mirror at `(4, 6)`. Both latches read 100 u. A falling mirror at the crossing `(4, 4)` intercepts both beams and leaves both latches dark.
- **Search.** One winning layout leaves the intersection at `(4, 4)` unobstructed.

**1.11 Both Faces** · `light.both-faces` r1 · Section C twist · Parts par 1.

- **Insight and fixture.** One 100 u laser and one opposing 50 u laser share a row. Both strike the same loose mirror from opposite sides. One diagonal sends the stronger beam up and the weaker beam down along the latches’ shared column.
- **Reference replay.** Put a rising mirror at `(6, 4)`. Latch D reads 100 u and Latch E reads 50 u. Turning that mirror swaps the readings while both latches still receive light.
- **Search.** One winning layout. Both arrivals leave the same mirror, one from each laser.

**1.12 One Mirror, One Splitter** · `light.one-mirror-one-splitter` r1 · Section C review · Parts par 2.

- **Insight and fixture.** Split Laser A’s 100 u feed so the straight half powers Latch F. Turn Laser B’s 50 u feed into the same opening as A’s turned half. This seeds 6.16.
- **Reference replay.** Put a rising splitter at `(3, 4)` and a rising mirror at `(8.5, 3.5)`. Both beams meet the centers of their optics. They enter Latch E at y = 4 and y = 3.5, giving 100 u together. Latch F reads 50 u.
- **Failure checks.** Remove the mirror and Latch E drops to 50 u. Remove the splitter and Latch F rises to 100 u. Turning all of Laser A’s power into Latch E with the mirror leaves Latch F dark.
- **Search.** One winning layout feeds Latch E with one 50 u beam from each laser and meets Parts par. Saved wins at the previous alternate splitter position load with the splitter centered.

**1.13 The Interlock** · `light.interlock` r1 · Section D intro · Parts par 3.

- **Insight and fixture.** Tutorial 03’s two loose splitters, loose mirror and baffle. The same 100 u laser can hold the alarm and feed both latches. Keep half on the direct line and split the other half again.
- **Reference replay.** Place rising splitters at `(-3.15, .78)` and `(-1.05, .78)`, then a rising mirror at `(3.15, .78)`. The Alarm reads 50 u and each latch reads 25 u.
- **Failure and search.** Putting the mirror in the original alarm line interrupts the feed. The Light walkthrough trips the alarm, undoes the edit and completes the sheet. Two crossing rows and two splitter assignments give four live replays.

**1.14 Hold the Line** · `light.hold-the-line` r1 · Section D twist · Parts par 2.

- **Insight and fixture.** Laser A starts by feeding the alarm with 100 u. The latch needs all of A’s beam, so first hand the alarm over to Laser B’s 50 u beam.
- **Reference replay.** Turn a mirror to the falling diagonal while it is clear of the live line. Set it at `(3, 5)` to feed the alarm from B. Put a rising mirror at `(3, 3)` to turn A into Latch F.
- **Failure and search.** The latch mirror trips the alarm if placed first. The wrong diagonal at the crossing fails the handoff. Both mirror assignments have a live replay.

**1.15 Alarm Watch** · `light.alarm-watch` r1 · Section D review · Parts par 3.

- **Insight and fixture.** Laser A starts by feeding the alarm. Laser B starts by feeding 50 u into a 25 u latch. Split B first, transfer the alarm to its turned half, then divert A.
- **Reference replay.** Put a falling splitter at `(9, 5)`, a falling mirror at `(3, 5)` and a rising mirror at `(3, 2)`, in that order. The Alarm and Latch H each read 25 u. Latch G reads 100 u.
- **Failure and search.** Installing the handoff mirror before the split breaks the live line. Turning A before the handoff trips the alarm even with both latches satisfied. Four split rows and two mirror assignments give eight live replays.

**1.16 Keep It Dark** · `light.keep-it-dark` r1 · Section E intro · Parts par 2.

- **Insight and fixture.** Two 100 u lasers and two loose splitters. The latches already receive 50 u each. The right splitter sends its other half into Guard G, which must read 0 u before completion.
- **Reference replay.** Turn the splitter at `(9, 3)` to the falling diagonal. Both latches stay at 50 u and the guard goes dark. The player can make the edit while the guard is lit.
- **Search.** Eleven winning geometries, or 22 layouts with distinct splitter IDs. The right splitter can turn either way on five rows. On the guard row it must send the spare beam left.

**1.17 Own Shadow** · `light.own-shadow` r1 · Section E twist · Parts par 2.

- **Insight and fixture.** One beam feeds Latch E through a mirror. A second beam runs beside a baffle toward Guard F. The baffle excludes grid points on which a mirror could turn the guard beam. The nearest legal placement catches it at the housing.
- **Reference replay.** Put a rising mirror at `(3, 4)` to feed Latch E with 100 u. Park the other mirror at `(8, 4)` so its housing stops Laser B before it reaches Guard F. Either diagonal works on the parked mirror.
- **Search.** Six rows for screening, two orientations of the screen and two mirror assignments give 24 layouts at par. Every winning trace hits the screening mirror’s body.

**1.18 Sealed Bay** · `light.sealed-bay` r1 · Section E capstone · Parts par 3.

- **Insight and fixture.** Two 100 u lasers, two splitters and a mirror. Split Laser B twice to feed Latch G and take over the alarm. Send the spare quarter past Guard I. Laser A can then turn into Latch H.
- **Reference replay.** Put falling splitters at `(9, 5)` and `(3, 5)`, then a rising mirror at `(3, 2)`. The Alarm reads 25 u, Latch G reads 50 u, Latch H reads 100 u and Guard I reads 0 u.
- **Failure and search.** The mirror trips the alarm if placed before the handoff. Splitting across y = 4 lights Guard I with 25 u even though the alarm and both latches pass. Three clear rows and two splitter assignments give six live replays at par. Latch H sits between the two laser lanes, which prevents a shared mirror from bypassing the handoff.

### Side puzzles

Four Lamps branches from Quarter Shares. Hall of Mirrors branches from Long Way Round. Sealed Bay opens all three Vale’s Notebook challenges.

| Sheet | Reference replay and failure check | Parts par and lower bound |
| --- | --- | --- |
| 1.A **Four Lamps** | Rising splitters at `(3, 3)`, `(3, 5)` and `(9, 3)` deliver 25 u to each latch. Splitting only one branch leaves the other at 50 u. | **3**. A single beam needs three binary splits to make four terminal feeds. |
| 1.B **Hall of Mirrors** | Rising mirrors at `(3, 2)`, `(3, 5)` and `(10, 5)` feed the latch. Leave the spare at `(11, 5)`. Row 1 hits the lower right baffle. | **3**. The east-to-north route requires an odd number of turns and the middle baffle rules out the one-turn route. |
| 1.C **Return Signal** | Rising mirrors at `(6, 4)` and `(6, 6)` feed 100 u east and 50 u south. Reversing the shared mirror sends the feeds to the wrong routes. | **2**. Laser A needs two turns to reach the higher east-facing latch. |
| 1.D **Spare Quarter** | Rising splitters at `(3, 3)` and `(3, 4)` keep both guards dark. The second splitter lights one guard in either orientation at `(3, 5)`. | **2**. A quarter share needs two splits. |
| 1.E **Dark Handoff** | Put a falling mirror at `(3, 5)` to transfer the alarm, then a rising mirror at `(3, 2)` to clear the guard and feed the latch. Diverting the first beam too early trips the alarm. | **2**. The two routes reach different receivers through separate turns. |

The [Light fixture tests](test/light_group_test.dart) search beam-changing placements on the open grid for the main puzzles and verify the side-puzzle reference solutions. The [Light walkthrough](test/support/light_walkthrough.dart) replays the main and side puzzles from a fresh save.

### Light callback ledger

| Idea | Taught in | Later sections using it | Weight |
| --- | --- | --- | --- |
| Route a turn around a baffle | 1.2 | 1.9 uses both ends of one baffle | 1 |
| Trace a directional latch back from its opening | 1.3 | 1.5 fixes the split row, 1.9 uses different approaches and 1.12 aligns two arrivals with one opening | ½ after 1.9 |
| Use the straight and turned halves | 1.5 | 1.12 adds the turned half to a second beam. 1.13 keeps the alarm on the straight half. 1.15 uses both to stage a handoff | ½ after 1.13 |
| Match an exact power target | 1.7–1.8 | 1.11 distinguishes the two mirror exits, and 1.12 checks the sum and the spare half | ½ after 1.12 |
| Add two arrivals at one latch | 1.12 | 2.5 revisits joined arrivals carrying bits. 2.6–2.7 extend it. | 1 |
| Keep a live line powered through edits | 1.13 | 1.18 stages and transfers the live line while routing spare power past the guard | 1 |

## Bits

Bits opens after Light’s intros and twists. Every routing optic can move between the grid and tray. Parts par counts the loose optics touching beams in the solved layout. The tray opens below the information panel and can be collapsed from its label. Only deployed equipment appears in State, with the same reference letters used on the grid and tray.

| Sheet | Reference replay | Failure check | Parts par |
| --- | --- | --- | --- |
| 2.1 **One Bit** · `bits.one-bit` r1 | Tap the laser to change its bit from `[1]` to `[0]` at the same 100 u. | The white `[1]` dot is 5 V and the matcher shows a slash. The disk fills when the black `[0]` dot at 0 V arrives. | **0** · Fixed route |
| 2.2 **A Lit Blank** · `bits.lit-blank` r1 | Move the mirror to `(7, 6)` to reflect the upper feed down. | The lower beam delivers 100 u with no data and leaves the ring open. | **1** · One turn |
| 2.3 **Send Again** · `bits.send-again-powered` r2 | Turn the power mirror to capture `[0]`. Return both mirrors to the tray, then tap the register to send. | Live data alone leaves the unpowered slot empty. The matcher must accept while the data input is quiet. Undo restores the previous layout and saved bit. | **0** · Resend after clearing both inputs |
| 2.4 **Copy Light** · `bits.copy-light` r1 | Move the splitter to `(3, 2)` and mirror to `(3, 5)`. The straight and turned routes each deliver `[0]` at 50 u. | A lone mirror cannot produce two beams. A splitter needs a second turn to reach the far aperture. | **2** · One split and a second turn |
| 2.5 **Same Bit Twice** · `bits.same-bit-twice` r2 | Turn the loose mirror to feed the matcher from both 100 u lasers. | The first lane shows a slashed disk at 100 u. The second arrival raises it to 200 u and removes the slash. | **1** · Fold in the second arrival |
| 2.6 **Conflicting Light** · `bits.conflicting-light` r1 | Slide the mirror to `(6.5, 4.5)` to replace the lit `[1]` feed with plain light. | Both layouts deliver 200 u. Only the plain beam preserves `[0]`. | **1** · One turn |
| 2.7 **Shared Supply** · `bits.shared-supply` r1 | Move the splitter to `(5, 3)` and rotate to send 50 u of plain light up and 50 u straight. | The wrong turn leaves the upper matcher at its original 100 u. Both need 150 u. | **1** · One split |
| 2.8 **Branch Out** · `bits.branch-out` r1 | Turn the splitter at `(4, 4)` so the second copy reaches the far right matcher. | The lower and upper matchers accept one, but the turned copy initially misses the middle matcher. | **2** · Copy one branch again |
| 2.9 **Wrong Lane** · `bits.wrong-lane` r1 | Split the upper beam at `(4, 5)` and turn its lower share at `(4, 3)`. Callback to 1.7 and 1.10. | The lower input starts at 100 u with the wrong bit. The matcher needs a zero at 50 u. The correctly oriented mirror gives that aperture the zero copy. | **2** · Replace the lower delivery |
| 2.10 **Audit Pair** · `bits.audit-pair-lanes` r1 | Turn the shared mirror at `(6, 4)`. The one from the west goes up and the zero returning from the east goes down. Callback to 1.11 and 2.2. | The starting diagonal swaps the two bits at equal strength. | **3** · Return one bit and use both mirror faces |
| 2.11 **Bit Inverter** · `bits.inverter` r1 | Place the mirror at `(4, 2)` to turn the zero up through the bolted inverter. | The inverter and matcher start quiet. | **1** · Turn the input in |
| 2.12 **Before or After** · `bits.before-or-after` r1 | Add the mirror at `(4, 5)` and move the inverter to `(6, 5)`. Callback to 1.6 and 2.4. | Inverting before the split gives two ones. | **3** · Split, turn, and invert one branch |
| 2.13 **A Quiet Input** · `bits.quiet-input` r1 | Move the inverter to `(6, 3)` and rotate it to take the vertical beam. Put the mirror at `(6, 5)`. | The incoming beam hits the starting inverter housing and leaves the matcher quiet. | **2** · Invert and turn |
| 2.14 **Audit Register** · `bits.audit-register-bit` r1 | Place splitters in order at `(3, 2)` and `(3, 4)`. Put the north-facing inverter at `(3, 5)`. Callback to 1.13, 1.15 and 2.12. | A mirror in place of the first splitter cuts the alarm. Undo restores the live line. | **3** · Split twice and invert one copy |
| 2.15 **Only One** · `bits.only-one` r2 | After Branch and Return and Invert, take the third splitter from the tray and put it at `(3, 5)` and move the inverter to the b1 branch at `(6, 4)`. | The common-path inverter leaves every arrival as one. Adding the splitter alone gives `[1 1 1 1]`. | **5** · Three splits, one mirror and one inverter |
| 2.16 **Two for One** · `bits.two-for-one` r2 | Mount the tray mirrors at `(4, 6)` and `(7, 4)`. Mount the inverter vertically at `(4, 3)` so the upper lanes split after inversion. | An inverter on the final b2 leg flips only b2. A horizontal inlet across the shared branch also fails. | **6** · Three splits, two mirrors and one inverter |
| 2.17 **Alternating Bits** · `bits.alternating` r2 | Build from the first split. Place the left splitter and mirror at `(3, 4)` and `(3, 6)`, the right pair at `(7, 2)` and `(7, 5)`, and the inverter at `(5, 2)`. The turned branch carries zeros into b3 and b1. The straight branch is inverted and supplies b2 and b0. | Completing the four routes without the inverter supplies four zeros. Inverting before the first split supplies four ones. | **6** · Three splits, two mirrors and one inverter |
| 2.18 **Powered Copy** · `bits.powered-copy` r1 | Stow the splitter and install the repeater at `(4, 2)`. | The two initial 50 u copies fall below the 75 u minimum. The repeater outputs 100 u per branch. | **1** · Regenerate both outputs |
| 2.19 **Two Copies, One Reading** · `bits.two-copies-one-reading` r1 | Keep the repeater at `(3, 2)` and the first turn at `(3, 5)`. Place the other turns at `(7, 2)` and `(7, 5.5)`. Callback to 1.10, 1.12 and 2.5. | One delivery reads 100 u and carries a one. Two agreeing deliveries are needed at the aperture, with the beam crossing clear. | **4** · Join agreeing copies |
| 2.20 **Boost One Branch** · `bits.boost-one-branch` r1 | Keep the split at `(4, 2)`. Move the repeater to `(4, 4)` and rotate its inlet to face down. | Repeating before splitting gives 50 u to each matcher. The far matcher needs at least 75 u. | **2** · Regenerate the far branch only |
| 2.21 **Around Both Sides** · `bits.around-both-sides` r1 | Move the repeater to `(3, 2)` and the mirror to `(3, 5)`. Callback to 1.9 and 1.16. | The starting column lights the guard, intercepting the upward copy. | **2** · Align the extra outlet with a clear column |
| 2.22 **Both Ones** · `bits.both-ones` r1 | Place the mirror at `(3.5, 2.5)` to feed B. | A alone reads `1` with a quiet output. | **1** · Complete the AND pair |
| 2.23 **Dark Is Missing** · `bits.dark-is-missing` r1 | Move the mirror to `(3.5, 2.5)` so A receives `0` and B receives `1`. Callback to 1.3. | The starting turn leaves B quiet. | **1** · Address the empty inlet |
| 2.24 **Shared Permit** · `bits.shared-permit` r1 | Split at `(3.5, 2.5)` and turn the far share at `(3.5, 5.5)`. Callback to 1.9 and 2.4. | A missing permit branch fails the corresponding request cases on the same layout. | **2** · Share the permit across separate request gates |
| 2.25 **Exactly One** · `bits.exactly-one` r1 | Turn the descending reference feed at `(3.5, 3.5)`. | A quiet B leaves XOR quiet. | **1** · Compare unlike bits |
| 2.26 **Compare Copies** · `bits.compare-copies` r1 | Split at `(3.5, 2.5)` and turn the upper share at `(3.5, 3.5)`. Callback to 1.12 and 2.5. | One equal copy by itself cannot generate the zero. | **2** · Compare separate copies of one bit |
| 2.27 **Change Detector** · `bits.change-detector` r1 | Split at `(2.5, 2.5)` and turn at `(2.5, 4.5)`, beyond the reference crossing. Callback to 1.10, 2.4 and 2.22. | Turning the copy at the crossing interrupts the reference. | **2** · Copy locally and compare remotely |
| 2.28 **Same Bit, Two Stops** · `bits.same-bit-two-stops` r1 | With A selected, tap the register. Select B and send again. | B first leaves the send record empty, even though the B desk receives a zero. | **0** · Send two copies in order |
| 2.29 **Send to One** · `bits.send-to-one` r1 | A starts ready. Place the rising mirror at `(9.5, 4.5)` and falling mirror at `(9.5, 5.5)` to return B into its west-facing aperture. Send on A, then B. | An early A send works. The first routing edit clears it and explains why. Undo restores the accepted send. | **2** · Return B to its marked side |
| 2.30 **Two Saved Copies** · `bits.two-saved-copies` r1 | Split at `(3.5, 2.5)` and turn the share at `(3.5, 5.5)`. Once both slots hold zero, stow all the routing parts and tap either register. Callback to 1.9, 2.3 and 2.4. | One saved slot leaves the other desk quiet. Both data inputs must be quiet on Send. | **0** · Remove the capture route before sending |
| 2.31 **Three Desks** · `bits.three-desks-bit` r1 | Turn the mirror at `(4, 6)` to store a one, stow it, then switch the laser to zero. Deploy the repeater at `(7.5, 4.5)` and mirror at `(7.5, 5.5)`. Send on A, then B. Callback to 1.9, 2.3, 2.20 and 2.29. | Live capture power, the wrong stored bit, or a blocked live bit input rejects the first step. Missing a copy rejects the second. | **2** · Repeat only on B and keep the earlier bit |

The send checks replay the reference routes, reject wrong order, missing routes and mismatched stored bits, and test independent capture, Undo, and reloading the first accepted send. Parts par covers the optics touched across the accepted sequence.

| Sheet | Reference replay | Failure check | Parts par |
| --- | --- | --- | --- |
| 2.A **Compact Copy** · `bits.compact-copy` r1 | Invert at `(5, 2)`, split beyond the baffle at `(7, 2)`, and turn at `(7, 4)`. | Inverting before the first split changes the upper zeros too. | **6** · Share one inversion |
| 2.B **Mirror Register** · `bits.mirror-register` r1 | Turn the middle mirror at `(5, 4)` to send one arriving bit to each return turn. Bits + Light. Opens after Audit Pair. | The starting diagonal swaps the two middle lanes. | **3** · Reflect on both faces |
| 2.C **Dark Audit** · `bits.dark-audit-bit` r1 | Split at `(4, 2)`. The bolted splitter makes a copy for the upper matcher and a spare at `y = 4`. Place the falling mirror at `(6, 4)` so the spare misses both guards. Bits + Light. | Each diagonal of the bolted splitter sends the spare to a guard without a diversion. | **2** · Divert the unused outlet |
| 2.D **Live Copy** · `bits.live-copy` r1 | Split at `(4, 2)` without interrupting the alarm. Move the mirror to `(4, 5)` to turn the copy. Bits + Light. | A mirror at the first turn cuts the alarm line. | **2** · Split before diverting |
| 2.E **Brownout** · `bits.brownout` r1 | Slide the plain-light splitter from `(5.5, 5.5)` to `(6, 5.5)`. | The starting spare share lights the guard. Stowing the plain splitter raises the far reading from 100 u to 150 u. | **3** · Split plain light and divert the spare |
| 2.F **Either Input** · `bits.either-input` r1 | Invert the inputs at `(3.5, 3.5)` and `(3.5, 2.5)`. Invert the AND output at `(8, 3)`. | With any inverter removed, at least one of the four OR cases fails. | **3** · Compose OR from AND and NOT |
| 2.G **Live Handoff** · `bits.live-handoff` r1 | Opens after Live Copy. Place falling mirrors at `(9, 5)` and `(3, 5)` to feed the alarm from standby. Turn the bit east with a rising mirror at `(3, 2)` and split at `(6, 2)`. | Diverting the bit first trips the alarm. The two matchers consume both halves of the only beam carrying a bit. The standby beam must take over the alarm before the turn. The reference replay verifies every committed edit. | **4** · Three turns and a split |

The side walkthrough opens all seven puzzles from the picker through their parent unlocks. The fixture checks replay the listed layouts, remove each part in turn, and check the guard, live edit, strength and logic cases. The trace-changing snap-grid search found 36 wins in 103,189 layouts for Mirror Register, 12 in 682 for Dark Audit, 7 in 329 for Live Copy, and 96 in 4,951 for Either Input. Every Mirror Register win sends opposing feeds through both faces of the same mirror. The bounded Compact Copy search allowed the west column at x = 2–4, the east column at x = 6–8, the inverter on the source row at x = 4–6, both turns and the tray. It found 16 wins in 14,229 layouts at a minimum of six Parts. The bounded Brownout search allowed the split and turn at x = 2–4, the spare splitter at half-unit intervals from x = 4.5 to 7, both turns and the tray. It found 33 wins in 486 layouts at a minimum of three Parts.

The gate search covers both turns and trace-changing snap placements for all six main logic sheets. Shared Permit checks eight permit and request combinations. Change Detector checks the monitor and XOR output for all four pairs.

The repeater checks search both turns and trace-changing snap placements of every issued part for 2.18, 2.20 and 2.21. In 2.19 the bounded check replays the reference crossings and removes each part in turn.

The [fixture tests](test/bits_group_test.dart) search the legal snap grid for 2.5–2.7 and verify alternate legal routes for 2.15–2.17. The Branch and Return checks cover trace-changing snap placements, both turns and stowing eligible parts. They found 2 wins in 333 layouts for Branch Out, 7 in 1,009 for Wrong Lane and 18 in 14,719 for Audit Pair. Every win uses the listed par. Audit Pair requires both faces of one mirror in each winning layout. The tests also cover all 16 words at the four-input matcher, single-bit propagation, optical feedback and save reload. The [walkthrough](test/support/bits_walkthrough.dart) checks the actual controls, register sequence and all 38 solved layouts.

## Wire

Wire is group 3 and opens after the required Bits puzzles. Earlier saves retain any Wire access already earned. Its five sections cover leads, relays, walls, shielded leads and trunk leads. Boards with stowable parts use the shared tray. Returning a part to the tray frees its attached leads, and Undo restores them with the part.

| Sheet | Insight and reference replay | Failure check | Leads par |
| --- | --- | --- | --- |
| 3.1 **Patch Lead** · `wire.patch-lead` r1 | Drag Feed C to `(2.5, 1.5)` so its attached lead lights Lamp A. Detach it, move the feed to `(3.5, 2.5)` and patch it to Lamp B. Confirm the preview. Lamp B reads 100 u. | The starting lead stays attached but is dashed and Lamp A is quiet. Moving the feed into range makes the same lead live. | **1** · Lamp B needs one input lead. |
| 3.2 **Right Socket** · `wire.facing-sockets` r1 | Double-tap the bodies of Feed A and Lamp B so their sockets face each other, then run the lead. The ports end up 2.76 units apart within a reach of 3. | The obvious direct lead needs 4.24 units. Mirroring only one part still needs 3.5. Every win mirrors both parts. | **1** · Lamp B needs one lead. |
| 3.3 **Swap the Feed** · `wire.free-the-long-feed` r1 | Connect Feed D to Lamp A’s occupied input to free Feed C’s output, then connect C to Lamp B. Both transmitters supply 100 u. Every win reserves C for B. | D falls short of Lamp B. C’s output is already occupied. Undoing the swap restores C’s original lead. Detaching it first also frees C for B. | **2** · One lead per lamp. |
| 3.4 **Two Lamps** · `wire.overlapping-reach` r1 | Put Feed C at `(4, 4)`. Patch its upper socket to Lamp A and its other socket to Lamp B. Both read 100 u. | Swapping the two outputs leaves the leads out of reach at the reference spot. The search found two winning positions and every win uses the upper output for A. | **2** · One lead per lamp, from different outputs. |
| 3.5 **Long Reach** · `wire.long-reach` r1 | Move Relay B to `(5.5, 2.5)`. Patch Feed A to Relay B and Relay B to Lamp C. Both legs carry 30 u on channel 12 from Feed A. | The direct lead is out of reach. The start position admits the first leg but puts the second outside reach. An unpowered relay sends nothing. | **2** · Both legs are needed to reach Lamp C. |
| 3.6 **Dead Relay** · `wire.dead-relay` r1 | Keep the two installed leads. Patch Feed C’s free output to Relay D’s input. | Lamp B’s existing lead is within reach. It only carries power after Relay D receives an input. | **3** · Two lamp leads and the relay’s feed. |
| 3.7 **Relay Chain** · `wire.relay-chain` r1 | Place Relay B at `(4.5, 1.5)` and Relay C at `(7.5, 1.5)`. Connect Feed A through B and C to Lamp D. | Even facing inward, one relay can span at most 8.48 units in two legs. The endpoints are 10 units apart. | **3** · Both relays are needed. |
| 3.8 **Feedthrough** · `wire.feedthrough` r1 | Preview and confirm the patch lead from Feed A to Lamp B. It bends through the opening above their row. | The lead measures 5.76 units through the opening. Its unobstructed socket distance would be 3.76 units. | **1** · One patch lead. |
| 3.9 **Close but Walled** · `wire.close-but-walled` r1 | Patch Feed B through the lower opening to Lamp C. | The nearer Feed A needs at least 7.26 units through the opening. Its rejected route is drawn with the distance and four-unit limit. | **1** · One patch lead. |
| 3.10 **Two Rooms** · `wire.two-rooms` r1 | Place Relay D at `(5.5, 3.5)`. Feed C’s upper output goes to Lamp A. Its other output goes through the opening to Relay D, then to Lamp B. | Feed C can reach the near lamp and the opening. The far lamp needs a relay on its side. | **3** · One local lead and two far legs. |
| 3.11 **Shielded Lead** · `wire.shielded-lead` r1 | Place Feed C at `(4.5, 3.5)`. Patch its upper output to Lamp A and shield its other output to Lamp B. | The two fixed lamps straddle the strip. With one of each lead, one leg must stay clear while the other crosses. | **2** · One patch and one shielded lead. |
| 3.12 **Shield Cap** · `wire.shield-cap` r1 | Place Relay B at `(4.5, 2.5)`. Patch Feed A to B. Connect B to Lamp C with a shielded lead. | The direct lead’s 6.26 units fit the transmitter’s reach and exceed the shielded lead’s four-unit cap. | **2** · One clear and one shielded leg. |
| 3.13 **Noisy Corridor** · `wire.noisy-corridor` r1 | Place Relay B at `(5.5, 3.5)`. Connect Feed A through the wall to B, then B to Lamp C. Both legs are shielded. | One shielded lead cannot span both strips from a fixed endpoint. The relay has to divide the crossing. | **2** · Two shielded leads. |
| 3.14 **Trunk Line** · `wire.trunk-line` r1 | Use Feed A’s lower socket for the trunk to Lamp B. | The upper output is offset vertically, so it would require a bend at the opening. | **1** · One trunk lead. |
| 3.15 **Out of Line** · `wire.out-of-line` r1 | Put Relay B at `(7.5, 2.5)`. Connect A to B with a trunk, then B to Lamp C with a patch lead. | Relay B starts closer to Lamp C, with its input off the trunk’s row. | **2** · One trunk and one patch lead. |
| 3.16 **Mixed Leads** · `wire.mixed-leads` r1 | Put Relay B at `(4.5, 2.5)` and Relay C at `(7.5, 3.5)`. Use a patch from Feed A to B, a shielded lead from B to C and a trunk from C to Lamp D. | The west wall admits patch only, the strip needs shielding, and the east wall admits trunk only. | **3** · One of each lead type. |

The bit-matching pickups share their received power with the Wired view when the Optical view accepts the bit. The cable carries strength. Earlier optical and wired solves keep their stable IDs.

| Sheet | Reference replay | Failure check | Leads par |
| --- | --- | --- | --- |
| 3.17 **Lit Zero** · `wire.lit-zero` r1 | Tap the laser to change `[1]` to `[0]`. The installed lead carries 100 u from Pickup A to Lamp B. | The starting bit lights the pickup’s inlet without energizing the cable. | **1** |
| 3.18 **Across the Gap** · `wire.across-the-gap` r1 | Use a falling mirror at `(2, 2)` to turn the lit zero into Pickup A, then connect its cable to Lamp B. | Plain light supplies 100 u at the inlet and the cable stays quiet. | **1** |
| 3.19 **Split Dispatch** · `wire.split-dispatch` r1 | Keep the split at `(3, 2)`. Turn the upper copy at `(3, 5)` and invert it at `(6, 5)`. Connect A across the wall by trunk to Lamp C and B to Lamp D by patch. | Without the inverter, Pickup B sees a lit zero at 50 u and its cable stays quiet. Each lead is needed. | **2** |

### Side puzzles

| Sheet | Reference replay and failure check | Par |
| --- | --- | --- |
| 3.A **Cable Golf** · `wire.cable-golf` r1 | Opens after Two Rooms. Move Feed F to `(6.5, 2.5)`. Mirror Feed E and Lamps A, B and C. E’s upper socket goes to A and its other socket to B. F’s upper socket goes to C and its other socket to D. Longer successful layouts earn completion credit. | **5.22 Cable** · 0.98 + 2.26 + 0.72 + 1.26, verified over gameplay snap points, socket flips and legal connections. |
| 3.B **Long Corridor** · `wire.long-corridor` r1 | Use Feed C’s upper output to power Lamp A. Place Relay D at `(4.5, 1.5)` and Relay E at `(9.5, 1.5)`. Shield C→D through the west wall, trunk D→E through the east wall, then patch E→B. The local lamp needs its own output. | **4 Leads** |
| 3.C **Borrowed Reach** · `wire.borrowed-reach` r1 | Patch Feed A to Emitter B. Put Mirror C at `(7.5, 4.5)` on its rising diagonal to turn the beam north. Patch Pickup D to Lamp E. The starting mirror position leaves the pickup quiet. | **2 Leads** |
| 3.D **Two Exits** · `wire.two-exits` r1 | Patch Feed C to Emitter D. Put Splitter E at `(7.5, 3.5)` on its rising diagonal. Patch Pickup F to A and Pickup G to B. The straight and turned halves supply 50 u each. The straight beam alone cannot satisfy both bands. | **3 Leads** |

Borrowed Reach opens after Two Rooms. Long Corridor and Two Exits open after Mixed Leads. Borrowed Reach revisits Light’s directional apertures and reflection. Two Exits revisits its straight and turned halves.

The [Wire fixture tests](test/wire_group_test.dart) exhaust the opening boards and Cable Golf’s wiring possibilities, check every registered solve and replay all 23 sheets through the game UI. The later replay checks cover reach, cable stock and types, undo, optical dependencies, and the side paths. The replacement boards for 3.2–3.4 have new fixture IDs. Earlier saves retain progress on compatible boards.
