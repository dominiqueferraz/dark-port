# Switchback maze plan

## Group 1 · Fiber mazes

Build up to a maze in which the pulse crosses two plates and returns to the first through a different port. Use the same four player parts throughout the group: straight fiber, elbow, directional NOT and directional CLK. Introduce them as needed. The player lays out the entire route before launch. Play runs it, Step follows one beat, Pause allows inspection and Rewind restores the build in its starting orientation.

Switchback is the playable prototype on `codex/rotating-junction-maze`. It occupies **1.2** in the proposed group because a player can win on their first visit without understanding a clock. The other four sheets below are design targets.

| Sheet | What the player builds | What a win teaches |
| --- | --- | --- |
| **1.1 · First light** | A fixed board, a source emitting 1 and a receiver that lights on 1. Leave two or three gaps within sight of both ends. Supply only straights and elbows. Let a missing elbow send the pulse to a visible open joint. | Trace one strand through a fixed crossing. Choose a short passage through it or join a longer passage around it. Both reach the same receiver. Turning an elbow before launch is the only rotation here. |
| **1.2 · Switchback** | Keep the existing board, tray and three reference builds. The first objective is to register a 0 at B. T loads a token on a 1, either before or after B. A accepts the returning 1 with the token once B has registered. | Choose where the two NOT clips change the bit. A player can solve with the plate still, then try the CLK to open a different return passage. |
| **1.3 · Quarter turn** | One plate, one directional CLK and a simple receiver. Prefit most fiber. The entry passage leads to a fixed outer return. On re-entry the exit passage must occupy a port it could not reach at launch. | Predict the port after one clockwise quarter-turn. Try a short return with the clock on its outbound leg or a longer return with the clock on its inbound leg. Both must turn the plate before re-entry. |
| **1.4 · Handoff** | Two independently clocked plates, West and East. Give each a marked outer clock site. West must first turn to feed the transfer strand. East must then turn to receive the pulse from its outer return and send it home. | Trace a handoff with one turn per plate. Leave a choice of transfer passage. From either one, the player should be able to point to the waiting East port and explain when it will move. |
| **1.5 · Return passage** | Reuse both plates and their clock sites. Route the pulse back across West after East has sent it around a return. The outer return approaches the West clock in its active direction for a second time. Include a NOT placement choice that determines whether that pass carries a 1. | Plan at least three consequential turns across two plates. The reference sequence is **West → East → West**. West's first turn opens the transfer. Its second exposes the home passage. Aim for two builds that differ in how they restore the 1 before the final West clock. |

### How the second plate works

A CLK remains a directional clip on a straight outer fiber. On the two-plate sheets, mark the eligible clock sites with the name or symbol of the plate they drive. Show the same mark on the plate and in the Parts guide. The site fixes the target. The player chooses whether to fit the clip and which way it faces. An aligned 1 turns that plate clockwise by 90° on that beat. An aligned 0 holds its orientation. The pulse continues along the outer strand. On its next encounter with a rim it follows the connection now facing that port.

### Switchback reference builds

The prototype starts with six loose ends and two fixed crossings on a 7×7 turntable. At a crossing the pulse stays on its strand. Count each installed piece once, however many times the player taps it to set its direction.

| Build | Straights | Elbows | NOT | CLK | Installed | Outcome recorded in the prototype tests |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Dock first | 2 | 7 | 2 | 0 | 11 | B at beat 35, token at 59, A at 71. |
| Token first | 6 | 7 | 2 | 0 | 15 | Token at beat 35, B at 67, A at 79. |
| Clock loop | 5 | 5 | 2 | 1 | 13 | Turn at beat 17, B at 35, token at 59, lower loop to A at 93. |

### Implementation and playtest order

1. **Extract a sheet definition and build 1.1 alongside Switchback.** Move the board strands, source, receiver conditions, tray and plate geometry out of the single-board constants. Let each sheet specify fixed or turnable build areas. Open the group from **Maze prototype**, reuse the shared console, viewport and tray, and show only the current sheet's parts and objectives. Replay all three 1.2 builds through the tray and Play controls against the recorded beats.
2. **Playtest 1.1 → 1.2 without a walkthrough.** On 1.1, ask the player to trace the crossing, find their first missed joint and repair it after Rewind. On 1.2, ask them to predict the bit at B and T, then find a second build after their first win. If filling obvious straights overwhelms those decisions, try prefitting common pieces and replay all three routes. Retain the reversed-NOT and missing-CLK failure cases.
3. **Prove one compulsory turn on 1.3 before adding another plate.** Sketch both routes, then replay each from a finished build. With the plate held still, check every legal connection at the return inlet and rule out a route to the receiver. At the first failed re-entry, the player should be able to see which ports missed.
4. **Generalize to independent plates for 1.4.** Store fiber in each plate's local coordinates and track an orientation per plate in routing, drawing, loop detection and Rewind. Check all sixteen orientation pairs, including a Step that moves only the targeted plate. Replay both handoffs and hold each plate still in turn to check that both turns matter.
5. **Lay out 1.5 from its return journey backward.** Draw the home port, West's second approach and East's return before filling the outbound passage. Record each clock input, target, orientation and next rim port for both candidate builds. Try a reversed clip, a 0 on the final West pass and every shorter rotation sequence the layout permits. Revise any layout that can bypass the second West turn. Keep the first failed joint or wrong exit visible when stepping.

For each new sheet, record two distinct winning builds and the first divergence of a near miss. A route becomes a reference solution once it replays from launch with no further input. Update the PRD, Parts guide and lesson text with each playable change. The prototype's existing evidence is in `test/support/switchback_solutions.dart`, `test/junction_maze_test.dart` and `integration_test/junction_maze_test.dart` on the maze branch.
