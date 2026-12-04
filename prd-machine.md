# Dark Port: Machine · Product requirements

Draft 1 · 29 November 2026

**Status.** This concept is the basis of the current 90-sheet Machine build. The [active PRD](prd.md) and [register](endless-level-register.md) describe the implemented game. The proposed teaching groups and full theme adaptation remain in the [redesign plan](machine-redesign-plan.md).

**How to read this.**

- **Decided** came from the owner.
- **Proposed** is a recommendation to confirm.
- **Prototype** describes the playable page: [Dark Port Machine](https://claude.ai/artifact/LoS8d4aiVeXkc3fasTUJHW). It has 16 levels.

## Product

Route bits through the instruments aboard the Dark Port orbital station. Place parts on a small board to carry bits from sources to sinks. A new sheet runs as you build. Sources and sinks are solid, so the things you connect are also the things in your way.

| | |
|---|---|
| Player | Casual, likes to tinker, dislikes being rushed |
| Session | 30 seconds to three minutes a level |
| Platforms | iPhone and Android, landscape |
| Online | Not needed |

### Pillars

1. **Place objects.** The player builds by putting parts on the board. There are no lines to draw.
2. **Everything is in the way.** Sources, sinks and the player's own parts take up space.
3. **Live editing.** Every sheet waits at beat zero until you place a part or edit a saved arrangement. Clearing the last part, Retry and Reset return to the same waiting state. Earned stars carry over. Undo, Redo and Erase are available while preparing or running a board.
4. **Nothing to lose.** An incomplete run explains which sinks still need bits. Keep the layout and try again.
5. **Few parts, many uses.** A new part must change what the old ones can do.

### Decisions so far

| Requirement | Status |
|---|---|
| Dark Port becomes a machine-building puzzle with solid sources and sinks | Decided |
| Players place objects | Decided |
| Sources and sinks are in the way and can't be crossed | Decided |
| Start small, then expand to antennas, mirrors, repeaters and more | Decided |
| The first levels mix these concepts | Decided |
| Slower beats and easy recovery | Decided for earlier prototypes, kept here |
| Computing terms. Goals state a result and never a recipe. One short sentence per note | Decided earlier, kept here |

## How to play

1. The source sends a bit. Dots show every route bits take.
2. Put a part on the board. The run starts over with the new part in place.
3. A sink keeps each bit it needs.
4. Fill every sink to finish.

**Controls**

| Action | Result in the app | Prototype |
|---|---|---|
| Drag from the tray | Places a part in its tray orientation | Yes |
| Tap an empty cell | Places the chosen part in its tray orientation | Yes |
| Drag from an empty cell at fit | Places the chosen part pointing that way | Yes |
| Tap a part | Rotates it once per tap when it can turn | Yes |
| Drag a placed part back to the tray | Returns that part to the tray in one undoable edit | App |
| Drag empty space while zoomed in | Scrolls the board | App |
| Drag a part to a free board cell | Moves it at its current orientation | Yes |
| **Undo**, **Redo** | Step through edits during play | App |
| **Erase** | Returns all placed parts to stock in one undoable edit | App |
| **Reset** | Starts at beat zero with a fitted, empty board and empty history. Preserves stars and unlocks | App |
| Tap the speed below the tray | Cycles through Slow (2), Normal (3) and Fast (5 beats a second) | App |

## Rules

The prototype's `src/rules.js` is the reference. The Dart port must match it on every level before any rule changes.

### Board and time

- Parts, sources, sinks and walls each take one cell.
- One beat moves a bit one cell, in a straight line.
- Each source sends **one bit** per run.
- Bits pass through each other. Two bits with the same cell, direction and value count as one.
- A bit that leaves the board or hits a solid face is gone.
- When no bits are left, the run starts over after 0.9 seconds and sinks empty.
- Changing any part starts the run over.

### Bodies

| Body | Rule |
|---|---|
| **Source** | Solid on every side. Sends its bit the way it points |
| **Sink** | Solid on every side, and takes bits from any side. Keeps a bit when it matches its next open slot. Refuses the rest. Stays solid when full |
| **Wall** | Solid |

### Parts in the prototype

| Part | Rule | What it opens up |
|---|---|---|
| **Turn** | Sends a bit the way it points. Solid from the front | Two routes can join at one Turn, so loops can be entered |
| **Copy** | One bit goes straight on and one goes the way it points. Solid from the front | Branches, and a loop that keeps sending |
| **Mirror** | Reflects a bit off either face | One part serves two routes. It can't join them |
| **NOT** | Flips a bit | 0 and 1. In a loop it makes 1 0 1 0 |
| **Repeater** | Restores a bit's full reach | Long routes and lasting loops |
| **Antenna** | Passes a bit to every other antenna in range. Each sends it the way it points, at full reach | Crosses walls and bodies. Copies to many places |

**Reach.** Some levels give bits a reach in cells. A bit fades after that many. Bits shrink as they run out.

**Range.** Antennas link within the level's range, measured between cell centers.

### Finishing and stars

A level ends on the beat the last slot fills. Its completion star opens the next sheet, including across group boundaries. The play screen and the completion dialog offer separate Home and group controls.

| Star | Condition |
|---|---|
| **Finish** | Fill every sink |
| **Data token** | A bit passes through the glowing square during that run. The token cell stays reserved for the whole sheet. |
| **Sheet challenge** | Meet the stated routing, reception, reach, part budget or delivery timing goal during a win. |

The info panel pairs a short objective with live, labeled sink rows. Tapping the three stars beside the readings opens the Solution stars dialog with the full objective, the completion condition, the sheet challenge and the token. Each earned star fills red. The running beat count occupies the status position beside the title. Every cell in row 0 accepts parts and carries bits. Zoom / Fit is the last control below the tray. The main objective names the receiving sinks and shows their ordered digits. A delivery timing star measures something the player can change with the route. A shorter feedback loop reduces the gaps between accepted bits. Extra delivery branches can fill two slots on the same beat. Separate paths can bring the last bit into two sinks together or determine which sink fills first. Measure reach after the bit enters the sink. A named broadcast square earns credit when its antenna sends a bit to another antenna within range.

Stars are permanent. A winning run can earn both optional stars. Every sheet has a completion-only replay, a token replay and a separate challenge-only replay. The [sheet register](endless-level-register.md) lists their finishing beats for comparison.

## The moments to design for

Each of these comes from combining parts, with no new rule. A group should be built around one.

| Moment | Parts | Level |
|---|---|---|
| The thing I need to reach is blocking the other thing | Sinks in line | In Line, Side by Side |
| The source blocks its own bit | Source, Turn | Behind, Narrow Way |
| One bit can become many | Loop + Copy | Again |
| A mirror can shape a loop and can't let you in | Loop + Mirror + Turn | One Way In |
| A loop can count in 1 0 1 0 | Loop + Copy + NOT | Alternate |
| A loop dies without help | Loop + Copy + Repeater | Keep Going |
| One loop can feed both sides of a wall | Loop + Antenna + NOT | Standing By |

## Levels

### Prototype

| | Level | Parts | Idea |
|---|---|---|---|
| 1 | Bend | Turn | Leave the straight line |
| 2 | Behind | Turn | Go around the source |
| 3 | In Line | + Copy | A sink blocks the next one |
| 4 | Side by Side | Turn, Copy | Two sinks shield each other |
| 5 | Narrow Way | Turn | Source and walls block the short route |
| 6 | Two Faces | Mirror | One mirror serves two bits |
| 7 | Again | Turn, Copy | Three bits from one |
| 8 | One Way In | Turn, Copy, Mirror | Enter a loop of mirrors |
| 9 | Around the Sink | Turn, Copy | Feed one sink, then go around it |
| 10 | Opposite | + NOT | One value becomes two |
| 11 | Alternate | Turn, Copy, NOT | 1 0 1 0 from one bit |
| 12 | Reach | + Repeater | Bits fade |
| 13 | Keep Going | Turn, Copy, Repeater | A loop that lasts |
| 14 | Over the Wall | + Antenna | Cross a wall |
| 15 | Broadcast | Antenna, Copy, Turn | Divide a receiver’s output to serve three sinks with two receivers |
| 16 | Standing By | Turn, Copy, NOT, Antenna | Everything together |

It introduces six parts in sixteen levels to show the range quickly. **The release should go slower.**

### Release plan

**Proposed teaching progression.** The Route and Loop groups use Turn, Copy, sources, sinks and walls, and nothing else. It must be fun before more parts go in.

| Group | Adds | Built around | Levels |
|---|---|---|---|
| **1 · Route** | Turn, Copy | Bodies in the way | 12 |
| **2 · Loop** | Sinks with several slots | One bit becomes many | 12 |
| **3 · Reflect** | Mirror | One part, two routes | 12 |
| **4 · Value** | NOT, 0 slots, ordered slots | Patterns from a loop | 14 |
| **5 · Range** | Reach, Repeater | Keeping a loop alive | 12 |
| **6 · Air** | Antenna | Going over things | 14 |
| **7 · Memory** | Buffer, Queue | Holding a bit until it is wanted | 14 |
| **8 · Logic** | AND, XOR | Two bits, one answer | 14 |

That is 104 levels. Ship groups 1 to 6 first if 7 and 8 need more time.

**In each group**, following the existing [project rules](AGENTS.md):

- Slots .1 to .5 teach the group's part. From .6, every level needs an earlier group's part or rule to matter.
- Completing a level opens its immediate successor, including the first level of the next group. Optional stars can be earned on later visits.
- The last level is open-ended, with a large tray and several good machines.

### Later parts

The table records the original proposals. Buffer, Toggle, AND, XOR, Delay and Queue now have playable lessons. The active catalog also includes Register, Sorter, OR, Relay, Edge Detector and Coincidence Gate.

| Part | Proposed rule | Dark Port part it draws on |
|---|---|---|
| **Buffer** | Holds one bit. A bit arriving pushes the held one out | Register |
| **Queue** | Takes bits from two sides and sends them out in turn | Join |
| **AND, XOR** | Waits for one bit from each side, then sends the answer | Gates |
| **Toggle** | Sends bits straight and to the side by turns | Selector, Alternate in the first Machine |
| **Filter** | Passes 1s and stops 0s, or the reverse | Data matcher |
| **Delay** | Holds every bit for a set number of beats | Delay |
| **Channel** | Antennas link only on the same channel | Radio channels |
| **Guarded cell** | A bit passing here empties every sink | Guard |
| **Opening sink** | Its wall opens once it is full | Latch |
| **Cable** | Two ends anywhere on the board, joined | Cable and ports |
| **Interference** | Two antennas sending opposite bits on one beat cancel | Coherent light |

**A part earns its place if:** nothing already in the game can do its job in the space of a board, it changes how at least two earlier parts are used, and one short sentence explains it.

## Level requirements

`npm run check` in the prototype measures those marked **auto** and fails a level on the first three.

| Requirement | Auto | Target | Prototype |
|---|---|---|---|
| Stored solutions win, fit the tray, and match par and the star | Yes | Every level | 16 of 16 |
| The solver finds nothing below par | Yes | Every level | 14 of 14 it can measure |
| **Every part kind is needed** for par or the star | Yes | Every level | 14 of 14 measured |
| **Bodies are in the way:** par drops if sources and sinks let bits through | Yes | Two thirds of levels | 7 of 13 measured |
| At least three different machines reach par or par + 1 | Partly | Every level after a group's third | 12 of 14 reach three at par alone |
| Star and par need different machines | Yes | Half the levels | 9 of 14 measured |
| Clears itself with no parts | Yes | Never | Never |
| Every level asks for a decision the last one didn't | By review | Every level | Not yet |

The prototype solver could place only one receiving antenna, so Broadcast and Standing By used hand-made references. The current harness replays the authored reference paths across all 90 sheets.

### Findings from the 16-sheet prototype

- One Way In, Alternate and Keep Going originally used the same straight source-to-sink layout. The current One Way In adds a separate delivery bend. Keep Going revisits the feedback shape after the Reach lessons so the player has to budget each lap.
- **Too open:** One Way In has at least 120 machines at par.
- **Bodies don’t change par** in Bend, Behind, Two Faces, One Way In, Keep Going and Over the Wall.
- **Only one machine at par:** Bend and Over the Wall.

## Feedback and recovery

- **Prototype:** dots show every route, a refused bit ripples red at the sink, and the run repeats until it works.
- **Implemented:** after two exhausted runs on an edited layout, or a repeating live loop, name the remaining digits in a sentence containing each unfinished sink’s schematic symbol. The upper-right × returns to editing with the reported beat and sink readings held. Winning also stops the simulation on the finishing beat. An edit restarts the run, and Reset starts a fresh attempt.
- **Hints (proposed):** first the sink to look at, then the part kind that matters, then one placed part.
- Keep the player's last machine for each level. Reopening a level restores it. Completed levels open stopped and keep their earned stars.
- A refused or stray bit is information. It never costs anything.

## Look, sound and feel

- Use Dark Port's existing look, the shared puzzle layout, console, board viewport and tray.
- A body must read as solid and a part as passable, at a glance and without color.
- 1 is a lit ball. 0 is a dark ball in a ring. Slots show the digit they need.
- **Sound (proposed):** each sink has a note. A loop becomes a rhythm, so a finished machine plays a short phrase. Everything reads with sound off.
- After a level clears, let the machine run while the result panel is open.
- **Reduced motion:** bits step from cell to cell and ripples stop. Not in the prototype.
- Keep the goal to one sentence. Teach equipment rules in the Bend tutorial and in first-use introductions on later sheets.

## What happens to the current game

**Proposed:**

| Current | Plan |
|---|---|
| 112 boards in Light, Bits, Wire and Radio | Retired when the 16 prototype sheets became the playable catalog |
| Parts art | Reuse for Mirror, NOT, Repeater, Antenna and later parts |
| Strengths, bands, shares, pads, State tab | Not used |
| Workbench and Fabrication | Parked. A saved machine could become a part later |
| Par, stars, results, undo, tray, viewport, console, localization, audio, Parts guide | Reuse |
| Saves | Start over. The game is unreleased, so no migration |

## Technology

- Put the rules in a pure Dart library with no Flutter import. Run the board at a fixed beat and draw between beats.
- Port the solver as a test tool. Reuse the stored solutions as replay tests.
- Store levels in one file with stable ids.
- Draw with the existing painters. The prototype's Three.js is not carried over.

**Checks:** 60 frames per second with 40 bits on a mid-range Android phone, and no visible wait between dropping a part and the new run.

## Milestones

| | Build | Continue if |
|---|---|---|
| **0 · Play it** | The prototype with 5 to 8 casual players on phones | Players find the loop in Again without help, or enjoy being shown it. They want another level |
| **1 · Small core** | Groups 1 and 2 in Flutter, on a `codex/*` branch | It is fun with two parts. Players describe bodies as being in the way |
| **2 · Two more parts** | Groups 3 and 4 | Mirrors and values change how players build |
| **3 · Range and air** | Groups 5 and 6, solver for antennas | Players combine parts unprompted |
| **4 · Replace** | Finish feedback, hints and saves on the replacement path | Every level meets the requirements |
| **5 · Memory and logic** | Groups 7 and 8 | Each part passes the three tests |

**If milestone 1 isn't fun with Turn and Copy, stop.** More parts won't fix it.

### Measures (proposed)

| Measure | Target |
|---|---|
| Players who finish group 1 in a test | 80% |
| Median changes to clear a level | 5 to 15 |
| Players who build a loop before the tutorial explains it | One in three |
| Levels where a player quits the session | Under 5% each |
| Different machines seen for a level, across eight players | At least three on half the levels |

## Out of scope

- Drawing links or cables between bodies
- Timed input, lives, energy or fail states
- Bits that collide
- Player-made levels and sharing, until after release

## Risks

| Risk | What to do |
|---|---|
| It feels like programming | Start with two parts. Judge by whether players watch and adjust, or plan and compute |
| Body placement feels incidental | Ask players to point out a body that changed their route. Rework layouts where the direct path always succeeds |
| Too open, so levels feel alike | Bodies in the way, the data token, small trays |
| Six parts arrive too fast, as in the prototype | One part a group in the release |
| Boards are hard to read with many bits | Cap the board size. Test Standing By on a phone |

## Open decisions

| | Question | Recommendation |
|---|---|---|
| 1 | Does a full sink stay solid? | Yes. It keeps the rule to one sentence |
| 2 | What happens to a wrong bit? | Refused, at no cost. The alternative, emptying the sink, is harsher and makes patterns stricter |
| 3 | Does a source send one bit a run, or keep sending? | One. It makes the loop worth finding |
| 4 | Do bits collide? | No |
| 5 | Are Turn and Mirror both needed? | Yes. Only a Turn can join two routes |
| 6 | When do the old boards go? | Complete with the prototype catalog cutover |
| 7 | Is the data token better than other bonus goals? | Test against “no Copy” and “no Turn” in milestone 1 |
