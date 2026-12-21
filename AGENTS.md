# Project instructions

- Respond in English unless the user asks for another language.
- Keep changes within the user’s request. Ask for explicit approval before adding any extra feature, control or behavior, even if it seems useful or closely related.
- Treat requests about a puzzle component as applying wherever that component appears, even when the request names a single puzzle. Refactor shared behavior and presentation so the component works consistently across puzzles.
- When changing a puzzle component, update the affected documentation and in-game help in the same change, including the PRD, Parts guide, and lesson instructions where applicable.
- Apply the [shared puzzle layout](prd.md#shared-puzzle-layout) across all puzzle groups and themes. Reuse the puzzle console, board viewport, and tray, and cover layout changes in the all-puzzle checks.
- Leave visible space between every external fitting (including its arrow or label) and the plate rim throughout the plate’s travel. Check both themes at Fit.

## Puzzle progression

- Give every puzzle, including teaching sheets, a meaningful routing choice. Replay a different passage or a different traversal order. Award Full Coverage where the build must choose how to cover the field.
- For each routing fix, replay the pre-fix build and confirm the source-route audit flags the problem. If the audit misses it, extend it in the same change so it catches the same pattern on other sheets. Run it across the campaign, then replay the corrected sheet’s intended routes.
- Verify what the player’s decision changes. Compare two builds and name the choice that changes delivery, the digit or receiver reached, traversal order, beats, or an earned star. When retaining a fixed lead or shortcut as a reviewed exception, cite a replay that shows where the remaining choice affects the solve.
- For a suspected pacing problem, replay two builds and inspect the signal where their routes differ. Check the bit, the receiving inlet, the token or receipt, the operands that meet, or the plate passage that opens. A longer trip alone is insufficient. Add the observed counterexample to the route harness when an existing check misses it.
- Use slots .1–.5 to teach the group’s defining mechanics. Starting at .6 in a group with predecessors, require a meaningful [callback](prd.md#2--callbacks) to an earlier group in every new or redesigned puzzle. Record which earlier sheet taught it and where it affects the solve.
- Vary the earlier part or rule, the group it comes from and the decision it changes. Count elements that materially affect a winning route.
- Where the layout supports distinct approaches, keep a longer completion route and let an additional earlier part simplify it. Both routes must use the current group’s insight and an earlier-group callback. Replay both routes and offer par for a verified efficiency gain.

## Local storage

- Use `bin/storage apk` for local ARM64 debug APKs. Keep cross-architecture checks and releases on their normal build commands.
- Share a pool of test simulators and emulators across games. Leave the user's playtest device free. Reuse the same compatible test device across runs, preferring one already booted and idle. Boot an existing one in the background before creating another. Create one only if none is suitable. Avoid simultaneous tests on one device. Shut down only devices you started and only when idle. Preserve saved games.
- For each completed app feature or visible fix, include one clear, legible screenshot from the running app inline in the final response. Show the change in use. Keep the image accessible after worktree cleanup. Use the writable output directory provided for the task when available.
- Leave bulk capture flags off. Only save additional visualisations when explicitly requested or strictly necessary. Report tooling-only changes in text. Preserve existing linked files and regression baselines.
- If a file is essential for a check, run the check in disposable scratch with `bin/storage capture -- COMMAND`. Clean up device-side copies as well. Do not persist intermediate frames, videos, HTML reports, galleries, contact sheets or ZIP files unless they are required deliverables. Reference shared artwork once instead of embedding it in every page.
- Keep original art, recovery files, signed archives, symbols and build history safe outside disposable directories. Use existing writable locations for routine checks. Skip optional cleanup if it would need extra access. Preview caches with `bin/storage clean` before retiring a checkout. Run `bin/storage clean --apply` only on an idle checkout after inspecting the candidates. Check ignored and untracked files before removing a worktree. Never clear a whole build tree or shared cache indiscriminately.

## Commits

- Write each commit message with a subject of at most 80 characters. Add a body only when necessary to explain the change beyond the title, and limit it to at most three sentences. Separate any body from the subject with a blank line and keep every body line at most 80 characters. Use concise, concrete language matching repository terminology. Validate every line of the exact message before each commit or amend. Use a message file for multiline messages so the validated text is the text Git receives. Never add `Co-Authored-By` or other attribution trailers.
- Preserve unrelated work in every checkout and commit only paths you changed for the task.
- Make one commit per cohesive, reviewable outcome. Keep its source, tests, documentation and plan progress together under a subject that names the outcome. Amend the unpromoted commit to fix defects found during verification or review. Once a commit is on `main`, use a new commit for later fixes.
- Commit a plan or its progress on its own only when the user asks for it or when the plan is itself the change.
- Include version changes in the related source commit. Leave version-only archive updates uncommitted for the next related source change.
- Commit documentation-only changes directly on `main`. Include documentation that accompanies a code change in the same commit as the code.
- Make other changes in a separate `codex/*` branch or worktree unless the user explicitly authorizes work directly on `main`. Get explicit authorization before promoting to `main` or opening a pull request.
