# Dark Port · Machine

## Current build

Dark Port is an offline landscape puzzle for iPhone and Android. **Play** opens the 16 authored prototype sheets in their original order. Every sheet can be selected from the beginning. The [register](endless-level-register.md) records each sheet’s objective, tray, par and finishing beat.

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

Every committed edit restarts the run. When the last bit disappears, wait 0.9 seconds and send again. Slow, Normal and Fast run at two, three and five beats per second. Fill every sink to win. The star cell earns credit when a bit visits it during a winning run. Par counts placed parts. Stars accumulate across solves. The result leaves the machine visible and offers the next sheet.

## Shared puzzle layout

Use a Paper drafting sheet with Schematic symbols. The shared console holds a zoomable board on the left and the goal, sheet note, Parts guide, stars, collapsible tray and controls on the right. Use the same symbol in the tray, on the board and in the guide. Source arrows, sink slots, bit values and part directions must be readable without sound. An empty reach counter causes the bit to disappear on the next attempted step.

Players can tap to place, drag from the tray, aim a new part by dragging from an empty cell, tap to rotate and drag to move. Dropping a deployed part outside the board or onto a body returns it to stock. An occupied part cell keeps the original placement. Undo and Redo restore stock and geometry together. Persist committed layouts, stars and pace locally in `machine-v1.json`. Retain language, audio, text size and stored appearance preferences separately.

## 2 · Callbacks

The prototype catalog is a single set. For later groups, sheets .1–.5 teach the defining mechanic. From .6 onward, record which earlier group and sheet taught each required callback and where it changes the solve. Where there is a shortcut, replay the longer and efficient routes, then award par for the measured saving.

## Further development

The [Machine concept](prd-machine.md) and [redesign plan](machine-redesign-plan.md) describe the slower Route and Loop progression, future parts, playtests and full theme adaptation.
