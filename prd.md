# Dark Port · Machine

## Current build

Dark Port is an offline landscape puzzle for iPhone and Android. The title sheet pairs a watercolour of the Dark Port orbital station and a solved drawing of Bend with the DARK PORT wordmark and the Play, How to play and Settings controls. **Play** opens **Endless Mode**, where the 16 authored prototype sheets appear in their original order. Each card shows the group’s earned and available stars. Opening an unlocked group shows only its sheets, numbered by group and position (for example, 2.1). The four groups are Routing (1–6), Feedback (7–11), Reach (12–13) and Antennas (14–16). A group opens when its first sheet unlocks. Groups containing an accessible sheet from an older save also open. The first sheet is open, and the completion star on each sheet unlocks its immediate successor across group boundaries. Previously completed sheets remain available for replay. Home returns to the title and Back to group selects the current sheet’s group. Reopened completed sheets wait at beat zero. A committed board edit, Undo, Redo, Reset or Play starts the beats from the current arrangement. The [register](endless-level-register.md) records each sheet’s objective, tray, par and finishing beat.

## Rules

A source emits one bit per run. Each beat moves it one cell in its current direction. Sources, walls and sinks occupy solid cells. A sink accepts the next digit in its sequence from any side. A wrong digit is refused. Every arriving bit stops there, including arrivals after the sink fills. Bits can cross. Identical arrivals with the same cell, direction and value merge.

| Part | Effect |
| --- | --- |
| Turn | Sends the bit in the arrow direction. Its front face blocks incoming bits. |
| Copy | Continues straight and sends a copy in the arrow direction. The front face blocks. A copy traveling in the same direction merges with the original. |
| Mirror | Reflects from either side of one diagonal. Tap to switch diagonals. |
| NOT | Inverts the bit value. |
| Repeater | Restores the bit’s full travel distance on sheets with limited reach. |
| Antenna | Sends to every other antenna within the sheet’s center-to-center range. Each receiver emits at full reach along its arrow. Walls do not obstruct that hop. |

Every committed edit restarts the run. When the last bit disappears, wait 0.9 seconds and send again. Slow, Normal and Fast run at two, three and five beats per second. Fill every sink to win. Each sheet has one collectible data token, drawn as a softly glowing green square. Its cell is reserved for the entire run. A bit picks it up by passing through it. It disappears for the rest of the run and returns when a new run starts. Completing a run with the token earns its star. A faint square outline marks the reserved cell after pickup. Dropping a deployed part there leaves it in its original position. The other bonus requires a winning route that leaves the token untouched and meets the sheet’s limit on deployed parts or elapsed beats. A single win can earn completion and one route star. Stars accumulate across solves. On completion, list the three conditions and fill every star the player has earned on this sheet across all solves. The × in the upper-right corner returns to the machine. Retry clears the arrangement and keeps earned stars. Home returns to the title. Next advances one sheet and is disabled on the last sheet.

After two exhausted runs of the same edited layout, show a full sentence for each unfinished sink, with its board symbol inline and its remaining digits in order. Also show this report if the complete bit and sink state repeats on a live loop. Show it once per layout and keep the machine and its earned stars when the player returns to editing.

## Shared puzzle layout

Paper uses an ivory watercolour sheet with ultramarine and teal margins. Each of the six parts has a pale instrument face with a narrow painted rim and a shallow shadow. Ink arrows, mirror diagonals and radio marks rotate on their faces. Source digits and sink sockets are live overlays, including in the Parts guide and result dialogs. The wall is a flush bulkhead with pale blue diagonal hatching and the reserved token is green glass. On Endless Mode and its sheet selection screens, Routing shows the station and its docking hub, Feedback the coolant circuit, Reach the transfer arm, and Antennas the communications array.

The framed playing area uses about two thirds of the safe landscape width. Keep room for the controls on short phones. Extend the Paper frame to the top and bottom of the screen. Keep controls inside the safe area. Leave the drawing field unruled, with a continuous ink outline and coordinates outside the frame. Use the original Paper drawing margins. Letters run across the top. Numbered rows divide the full board height evenly, with each number alongside its row center. Both margins track the cells while zooming or panning. The same paper texture continues through the board and console. Keep dots for active routes and a snap preview while dragging. Draw each source as a ring with its outgoing arrow. Draw each sink as an amber ring with a letter and ordered sockets. Fill each accepted socket with amber ink. Reuse the same drawing in failure messages.

Reserve a fixed strip inside the top of the playing area for the three tappable stars and beat controls. Keep all board cells and their hit areas below the strip at every zoom. Put the live beat count opposite them at the upper right, beside the round Zoom / Fit control that straddles the top border. Put the speed control next to the beat count. List the token route and the bypass route’s part or beat limit under the sink goal in the info panel. Mark each optional objective with its saved star. The same zoom control and pinch gestures are available during the tutorial. The count starts at zero on every edit or new run. Tapping the stars shows the sheet’s accumulated awards and their conditions. The right panel gives the brief and parts tray their own space between navigation and editing controls. Set the objective below an amber rule. Pair the delivery target with the live sink sockets so accepted digits are visible in the panel. Keep the tray open, with rules separating it from the objective and the editing buttons. Each tray tile shows its symbol, name and available stock. An empty reach counter causes the bit to disappear on the next attempted step.

Players can tap to place, drag from the tray, aim a new part by dragging from an empty cell, tap to rotate and drag to move. Dropping a deployed part outside the board or onto a body returns it to stock. An occupied part cell keeps the original placement. Save Undo and Redo history with each sheet so both restore stock and geometry after leaving or completing it. Reset restores the empty starting arrangement at beat zero, keeps earned stars and can be undone. Resetting an already empty board preserves Redo. Persist committed layouts, stars, pace, tutorial step and previously introduced equipment locally in `machine-v1.json`. Retain language, audio, text size and stored appearance preferences separately.

## First-use lessons

Bend teaches a working route in five steps. The player taps the highlighted source, taps sink A, selects Turn in the tray, places it on the marked square and taps the source to send the bit. A speech bubble points to each target. The machine stays at beat zero until the final tap. The last step ends when the simulation verifies the solve. Leaving and returning resumes the lesson. Undoing the placement restores its prompt.

Each sheet introduces unfamiliar equipment, including sources, sinks and walls, in the order the player encounters it. The introduction pairs the board glyph with its rule. The Parts guide remembers introduced equipment across sheets. Show only categories with revealed items, organized under Board, Routing and Signals. Each entry pairs its schematic symbol with its name and rule. Both help dialogs keep a fixed frame within the safe area. Their bodies scroll while the tabs, close control and walkthrough navigation stay in place. The question mark beside the guide and How to play on the title both open the same five illustrated steps, from reading a source to filling a sink and earning stars. One sentence names all target sinks, keeps each live symbol with its name when wrapping and shares the bit count when it applies to every sink. Its sockets show the required digits in order. All dialogs share an upper-right close control and the same style for actions such as Next.

## 2 · Callbacks

The prototype catalog is a single set. For later groups, sheets .1–.5 teach the defining mechanic. From .6 onward, record which earlier group and sheet taught each required callback and where it changes the solve. Where there is a shortcut, replay the longer and efficient routes, then award par for the measured saving.

## Further development

The [Machine concept](prd-machine.md) and [redesign plan](machine-redesign-plan.md) describe the slower Route and Loop progression, future parts, playtests and full theme adaptation.
