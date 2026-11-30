# Machine sheet register

Play presents four groups in prototype order: Routing (1–6), Feedback (7–11), Reach (12–13) and Antennas (14–16). Play opens the group register. Select an unlocked group to see its own sheets. Each completion star opens the next sheet, including across group boundaries. All sheets use the same engine, console and Paper/Schematic symbols. Each sheet has two verified winning routes. One picks up the token. The other leaves it untouched and meets the listed limit. Beat limits count simulation steps at every playback speed. The final two antenna sheets have hand-authored par references. Their minimum cost has yet to be established.

| Sheet | Objective | Tray | Bypass limit | Bypass finish beat | Parts on token route |
| --- | --- | --- | ---: | ---: | ---: |
| 1.1 · Bend | Fill A. | 2 Turn | 1 part | 7 | 2 |
| 1.2 · Behind | Fill A. | 4 Turn | 3 parts | 13 | 4 |
| 1.3 · In Line | Fill A and B. | 4 Turn, 1 Copy | 3 parts | 10 | 4 |
| 1.4 · Side by Side | Fill A and B. | 4 Turn, 1 Copy | beat 12 | 12 | 5 |
| 1.5 · Narrow Way | Fill A. | 5 Turn | 4 parts | 17 | 5 |
| 1.6 · Two Faces | Fill A and B. | 3 Mirror | 3 parts | 10 | 3 |
| 2.1 · Again | Fill A with three bits. | 5 Turn, 1 Copy | beat 22 | 22 | 6 |
| 2.2 · One Way In | Fill A with three bits. | 2 Turn, 3 Mirror, 1 Copy | 4 parts | 22 | 4 |
| 2.3 · Around the Sink | Fill A with one bit and B with two. | 6 Turn, 2 Copy | 5 parts | 10 | 5 |
| 2.4 · Opposite | Fill A with 1 and B with 0. | 3 Turn, 1 Copy, 1 NOT | 4 parts | 16 | 5 |
| 2.5 · Alternate | Fill A with 1 0 1 0. | 4 Turn, 1 Copy, 1 NOT | 5 parts | 36 | 5 |
| 3.1 · Reach | Fill A and B. | 4 Turn, 1 Copy, 1 Repeater | 5 parts | 8 | 6 |
| 3.2 · Keep Going | Fill A with four bits. | 3 Turn, 1 Copy, 1 Repeater | 5 parts | 24 | 5 |
| 4.1 · Over the Wall | Fill A. | 2 Turn, 2 Antenna | beat 4 | 4 | 3 |
| 4.2 · Broadcast | Fill A, B and C. | 2 Turn, 4 Antenna | beat 4 | 4 | 5 |
| 4.3 · Standing By | Fill A with 1 1 and B with 0 0. | 4 Turn, 1 Copy, 3 Antenna, 1 NOT | beat 9 | 9 | 9 |

The [catalog](assets/machine/levels.json) contains the playable rows, goals, sink slots, stock and token locations. The [reference fixtures](test/fixtures/prototype-replays.json) store the bypass and token arrangements and their per-beat outputs. Each collectible lies on a straight stretch with room for parts on either side. The [engine checks](test/machine_test.dart) verify every bit’s cell, direction, value and reach, the ordered sink fills, token pickups and exact completion beat.
