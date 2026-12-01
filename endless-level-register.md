# Machine sheet register

Choose **Play** to see the four groups in Endless Mode. Each completion opens the next sheet, including across group boundaries. A winning run can also earn a star for collecting the token and a star for the sheet challenge. The table compares the standard solution with a verified challenge solution. Beats count simulation steps at every playback speed.

| Sheet | Objective | Tray | Sheet challenge | Standard finish beat | Challenge finish beat |
| --- | --- | --- | --- | ---: | ---: |
| 1.1 · Bend | Fill A. | 2 Turn | Route a bit through G4 | 7 | 9 |
| 1.2 · Behind | Fill A. | 4 Turn | Finish by beat 7 | 13 | 7 |
| 1.3 · In Line | Fill A and B. | 4 Turn, 1 Copy | Finish by beat 8 | 10 | 8 |
| 1.4 · Side by Side | Fill A and B. | 4 Turn, 1 Copy | Finish by beat 6 | 12 | 6 |
| 1.5 · Narrow Way | Fill A. | 5 Turn | Finish by beat 13 | 17 | 13 |
| 1.6 · Two Faces | Fill A and B. | 3 Mirror | Finish by beat 8 | 10 | 8 |
| 2.1 · Again | Fill A with three bits. | 5 Turn, 1 Copy | Finish by beat 14 | 22 | 14 |
| 2.2 · One Way In | Fill A with three bits. | 2 Turn, 3 Mirror, 1 Copy | Use at most one Mirror | 22 | 18 |
| 2.3 · Around the Sink | Fill A with one bit and B with two. | 6 Turn, 2 Copy | Finish by beat 8 | 10 | 8 |
| 2.4 · Opposite | Fill A with 1 and B with 0. | 3 Turn, 1 Copy, 1 NOT | Finish by beat 11 | 16 | 11 |
| 2.5 · Alternate | Fill A with 1 0 1 0. | 4 Turn, 1 Copy, 1 NOT | Finish by beat 24 | 36 | 24 |
| 3.1 · Reach | Fill A and B. | 4 Turn, 1 Copy, 1 Repeater | Finish by beat 6 | 8 | 6 |
| 3.2 · Keep Going | Fill A with four bits. | 3 Turn, 1 Copy, 1 Repeater | Route a bit through C5 | 24 | 30 |
| 4.1 · Over the Wall | Fill A. | 2 Turn, 2 Antenna | Route a bit through F4 | 4 | 5 |
| 4.2 · Broadcast | Fill A, B and C. | 2 Turn, 4 Antenna | Finish by beat 3 | 4 | 3 |
| 4.3 · Standing By | Fill A with 1 1 and B with 0 0. | 4 Turn, 1 Copy, 3 Antenna, 1 NOT | Finish by beat 7 | 9 | 7 |

The [catalog](assets/machine/levels.json) defines the boards and goals. The [standard and token routes](test/fixtures/prototype-replays.json) record both original solutions beat by beat. The [challenge routes](test/fixtures/bonus-routes.json) record a winning arrangement for every sheet challenge. The [engine checks](test/machine_test.dart) replay all three and verify their awards.
