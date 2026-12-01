# Machine sheet register

Choose **Play** to see the four groups in Endless Mode. Each completion opens the next sheet, including across group boundaries. A winning run can also earn a star for collecting the token and a star for the sheet challenge. The table compares the standard solution with a verified challenge solution. Beats count simulation steps at every playback speed.

| Sheet | Objective | Tray | Sheet challenge | Standard finish beat | Challenge finish beat |
| --- | --- | --- | --- | ---: | ---: |
| 1.1 · Bend | Fill A. | 2 Turn | Route a bit through G4 | 7 | 9 |
| 1.2 · Behind | Fill A. | 4 Turn | Finish by beat 7 | 13 | 7 |
| 1.3 · In Line | Fill A and B. | 4 Turn, 1 Copy | Finish by beat 8 | 10 | 8 |
| 1.4 · Side by Side | Fill A and B. | 4 Turn, 1 Copy | Finish by beat 6 | 12 | 6 |
| 1.5 · Narrow Way | Fill A. | 5 Turn | Finish by beat 13 | 15 | 13 |
| 1.6 · Two Faces | Fill A and B. | 3 Mirror | Fill A before B | 10 | 10 |
| 1.7 · Exchange | Fill A with 1 and B with 0. | 3 Mirror, 3 Turn | Route a bit through B2 | 5 | 7 |
| 2.1 · Again | Fill A with three bits. | 5 Turn, 1 Copy | Finish by beat 14 | 22 | 14 |
| 2.2 · One Way In | Fill A with three bits. | 2 Turn, 3 Mirror, 1 Copy | Finish by beat 14 | 22 | 14 |
| 2.3 · Around the Sink | Fill A with one bit and B with two. | 6 Turn, 2 Copy | Finish by beat 8 | 10 | 8 |
| 2.4 · Opposite | Fill A with 1 and B with 0. | 3 Turn, 1 Copy, 1 NOT | Finish by beat 11 | 16 | 11 |
| 2.5 · Alternate | Fill A with 1 0 1 0. | 4 Turn, 1 Copy, 1 NOT | Finish by beat 24 | 36 | 24 |
| 2.6 · Return Feed | Fill A with one bit and B with eight. | 5 Turn, 3 Copy | Finish by beat 20 | 36 | 20 |
| 3.1 · Reach | Fill A and B. | 4 Turn, 1 Copy, 1 Repeater | Finish by beat 6 | 8 | 6 |
| 3.2 · Keep Going | Fill A with four bits. | 3 Turn, 1 Copy, 1 Repeater | Route a bit through C5 | 24 | 30 |
| 3.3 · Last Charge | Fill A. | 3 Turn, 1 Repeater | Route a bit through B2 | 8 | 8 |
| 3.4 · Shared Charge | Fill A and B. | 1 Copy, 1 Turn, 1 Repeater | Route a bit through D2 | 7 | 7 |
| 4.1 · Over the Wall | Fill A. | 2 Turn, 2 Antenna | Route a bit through F4 | 4 | 5 |
| 4.2 · Broadcast | Fill A, B and C. | 2 Turn, 4 Antenna, 1 Copy | Use at most three Antennas | 4 | 6 |
| 4.3 · Standing By | Fill A with 1 1 and B with 0 0. | 4 Turn, 1 Copy, 3 Antenna, 1 NOT | Finish by beat 7 | 9 | 7 |
| 4.4 · Relay Bay | Fill A. | 4 Antenna, 1 Turn | Route a bit through H2 | 3 | 4 |
| 4.5 · Paired Channels | Fill A with 1 and B with 0. | 4 Antenna, 3 Turn | Route a bit through F5 | 7 | 6 |

On **Narrow Way**, the five-Turn token route takes the top passage through F1 and returns before the wall at B1. The 13-beat route cuts across the row below it. On **Two Faces**, the token route fills both sinks on beat 8. For the challenge, the right-hand source feeds A on beat 6 and the left-hand source feeds B on beat 10.

On **One Way In**, the token route returns a copy every six beats. The challenge shortens the return loop to four beats. On **Broadcast**, the three-cell radio range lets the standard transmitter reach three receivers from C3. The challenge uses two receivers and splits one receiver’s output to serve the remaining sink. The four-antenna token route sends a bit south through E4.

**Exchange** brings a 0 and a 1 to the same mirror from perpendicular directions. **Return Feed** recalls 1.3, In Line. Split before A consumes the direct feed. The return leg sends repeated bits around A to B. The six-part loop delivers one bit per lap and wins on beat 36. Adding a Copy and a Turn to the delivery branch feeds B from two sides on the same beat and earns the 20-beat challenge.

**Last Charge** fixes the recharge at the midpoint of an eight-step detour. **Shared Charge** puts the recharge before the fork so each copy can finish. **Relay Bay** requires a receiver to aim across the middle compartment into another transmitter. **Paired Channels** asks where receivers can pick up the right source digit across the wall.

The [catalog](assets/machine/levels.json) defines the boards and goals. The [standard and token routes](test/fixtures/sheet-replays.json) record the two reference solutions for every sheet beat by beat. The [challenge routes](test/fixtures/bonus-routes.json) record a winning arrangement for every sheet challenge. The [engine checks](test/machine_test.dart) replay all three and verify their awards.
