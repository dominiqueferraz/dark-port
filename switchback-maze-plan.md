# Switchback maze plan

Keep level one accessible from **Maze prototype** while we test whether players enjoy constructing and debugging an optical route. The decision before adding a second maze is whether players can predict what their build will do and discover another way to win.

## What the player constructs

The existing level starts with six loose ends on a 7×7 turntable. The player places and turns straight fibers and elbows, then fits directional NOT and optional CLK clips on straight outer fibers. Corners guide the pulse. At a crossing the pulse stays on its strand. Once the player presses Play or Step, the build locks. Pause lets them inspect it, and Rewind restores their layout for another attempt.

The pulse starts at 1. An aligned NOT flips its bit. Dock B accepts a 0, passes it onward and arms the final dock A. The token station T loads a token on a 1. A accepts a 1 carrying that token after B has registered. This leaves a choice about when to collect the token. A second choice is physical: an aligned CLK receiving a 1 turns the entire plate a quarter-turn, bringing different ends of the installed fibers into contact with the outer maze.

## Three reference solutions on the branch

Count each piece the player installs once, including pieces they turn several times. The docks, token station and fixed crossings are part of the board.

| Solution | Straights | Elbows | NOT | CLK | Pieces to configure | What the pulse does |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Dock first | 2 | 7 | 2 | 0 | **11** | Arms B, collects the token, then reaches A. |
| Token first | 6 | 7 | 2 | 0 | **15** | Crosses the plate to collect the token, then carries it through B to A. |
| Clock loop | 5 | 5 | 2 | 1 | **13** | Turns the plate, arms B and collects the token. The new connections route it through the lower loop to A. |

## Next iteration

1. **Playtest the first build without a walkthrough.** Ask the player to point out their intended route and predict the bit at B and T before pressing Play. Observe their first failure and what they change after Rewind. If repeated placement of obvious straights dominates the session, prefit those pieces and replay all three solutions.
2. **Test whether the alternatives are discoverable.** After a first win, ask for a different solution. Check whether the player can explain how collecting the token earlier changes the required NOT positions, or predict which two ports will meet after a turn. Use that observation to decide whether the board needs clearer markings.
3. **Validate each revision through the player controls.** Replay all three finished builds from launch to A. Check an open joint, a reversed NOT and a missing clock on the clock-loop build. Verify the player can inspect the first divergence and retry with their construction intact. Use the [reference builds](test/support/switchback_solutions.dart), [simulation tests](test/junction_maze_test.dart) and [playable-screen test](integration_test/junction_maze_test.dart).
4. **Use the results to design level two.** Sketch two or three winning routes before fixing its layout. Give each a distinct connection, objective order or use of a bit-controlled part. Add a misleading branch where the player can trace why it fails, and specify the input and effect of any new element. Judge complexity by the routing decisions the player makes.
