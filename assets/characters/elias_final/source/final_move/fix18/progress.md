# CODEX_TASK_move-fall-run-2026-11-15.md

- Scope: write only to fix18. No network, image generation, browser, computer-use, game changes, commits, pushes or branch switches.
- The current branch, HEAD and game/source inventories and SHA256 hashes are frozen in baseline.json.
- Plan: verify pipeline and baseline → ja1 fall/cap/ramp if needed → source-resolution run corrections → reuse preview/GIF encoding → numerical acceptance, frame review and protected hash recheck.
- Scope decision: all output belongs under fix18, as requested. No extra worktree or .superpowers working directory. Existing uncommitted changes are preserved.
- fix17 lacks a double-jump timeline. Reuse fix16 Euler with current physics, current R1–R8/D5 sequence and fix17 takeoff/landing in-betweens. The report records the post-apex input and shared-trajectory comparison.
- RED baseline: original run maximum y target error 4.1320, x range 4.0346, maximum adjacent y 5. Original F1/F2 fall does not meet the ja1 requirement.
- GREEN path: resampling the 48 originals reproduces the current game. Final y target error 0.440565, x range 0.664256, adjacent y 1 and x 0.657710. Source fixed region and final soles match.
- Visual correction: a single hand rectangle accidentally covered trousers at different source x positions. Replaced it with per-frame source hand contours. Regression for internal transparent holes in source legs on run17/19 changed from failing to passing. No new deformation algorithm or painted pixels.
- Final review correction: restored airborne gravity on the double-jump input tick and reused original velocity-based run phase progression during start. Gravity assertion RED→GREEN. Final single/double landing drops are 23/13px, matching fix17 on the same trajectories.
- Scope decision: the six-tick ramp follows the fix15 seven-interval method exactly. Continuous hip step is 1.964504px, above 1.5 as recorded. The task uses 1.5 as the trigger for a ramp; timing was not extended.
- The prior fix17 brightness failures fall outside the two changes here. The frames are unchanged and the report records the source and limitation.
- Reviewed all 37 pages: run 96 ticks, jump 74 and dj 119. See visual-review.md. Preview delivery only, with game feel unconfirmed.
