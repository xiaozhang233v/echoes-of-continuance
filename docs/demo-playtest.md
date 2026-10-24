# Opening Demo verification record

Date: 2026-10-02. Engine: Godot 4.7.2.stable.official.ed1daf0bf. Windows x86-64; graphical viewport rendered by NVIDIA GeForce RTX 4070 Laptop GPU, OpenGL 3.3 Compatibility.

## Verified so far

- Movement checks: press/release, grounded jump, rejected air jump, landing and wall collision.
- Layer checks: device/data/access/cooldown gates, preserved physical state, live geometry change, blocked destination, ground contact and death lockout.
- Interaction checks: distance, active-layer filtering, one-time device/circuit and preserved puzzle state.
- Combat checks: 1→2→3 sequence, buffer timeout, 1/1/2 damage, per-target-per-strike hit set, layer filtering, switch cancellation and damage invulnerability.
- Checkpoints: JSON roundtrip, existing-file replacement, malformed/missing/unsupported saves, write failure, six checkpoint/layer restore combinations, completed-save continuation and new-game reset.
- Pause freezes physics and cooldown, and resumes without an overlay.
- Real-input route test walked from pod to exit without teleportation or granting progression flags.
- Source viewport images inspected: Present, Memory, and the Anchor record. No clipping or missing glyphs in those reviewed screens.

## Defects found and addressed during implementation

1. Test wall tolerance initially expected a 13px offset for a 24px-wide body; corrected to actual geometry, measured 12.022px contact.
2. Shape overlap query treated exact floor contact as penetration; a 0.02px per-side probe tolerance now accepts contact while solid obstruction is refused.
3. Continue after completion reopened the scene with an unavailable exit; completed saves now return to the ending.
4. Maintenance units were absent from destination collision queries; living units now block their own layer and destruction removes that collision.

## Remaining verification

The final independent code review and the packaged executable runs are recorded after they finish. This document does not claim human first-playtest timing or usability validation. The current route's intended length has not been measured with a first-time player.

## Suggested human playtest

Start a new game, find the device without instructions, deliberately try returning inside the collapsed wall, notice the unchanged injury after a layer switch, try all three attacks against the maintenance unit, fall into a gap, reload a checkpoint, reach the exit, and select Continue after completion. Record time, unclear prompts and any point requiring outside help.

## Final verification and review

Final source suite: `ALL CHECKS PASSED (88)`, exit 0. Source real-input route: `PLAYTHROUGH PASSED`, exit 0. Official release EXE route via `--headless --fixed-fps 60 -- --verify-route`: `PLAYTHROUGH PASSED`, exit 0, ending position (3573.379, 585.9252), health 5. Export/import and release stderr have no reported script errors. The release route uses the compiled packaged scenes and scripts, not the editor's source resources.

A separate read-only code reviewer inspected b401186..409bc61. The important finding (New Game overwrites SAVE_FAILED) was reproduced by a failing integration test and fixed; the 88-check suite includes that regression. No critical gameplay blocker was found. The reviewer did not independently run Godot; execution evidence is from the implementer's runs.

Deferred visual refinement: rejected-transition feedback currently outlines the target body footprint rather than tracing the obstructing geometry. It correctly refuses the transition without revealing hidden rooms. Human first-playtest clarity, exact 30–45-minute pacing, M3 content and full-game accessibility remain future work. Specific untested edges include two simultaneous attack targets and every combination of focus loss/held keys/low ceilings; no passing claim is made for those combinations.

Verification method correction: Windows release templates ignore the editor-only `--script` option. Two early attempts using that option remained at the title screen and were stopped; they do not count as passes. The subsequent explicit `--verify-route` run completed and exited 0, and is the release evidence above.

## Implementation decisions

The native worktree and a PowerShell-maintained progress ledger replace Bash-only bookkeeping on this Windows host. Procedural native drawing supplies temporary art and animation, and the first map is generated in GDScript; both can be replaced by authored scene assets after playtesting. Only the required official Windows templates were fetched, not the full cross-platform archive. Dates are advisory, and expansion length is not claimed from automated runs. Source remains on `codex/opening-demo`; no remote publishing was performed.
