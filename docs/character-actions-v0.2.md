# Character actions and interactions v0.2

2026-10-02 user direction: defer scene/character modeling and music; prioritize action logic and interaction. This iteration modifies the existing playable core without adding abilities, new locations or audiovisual assets.

## Behavior implemented

- Jump: 0.10s coyote grace, 0.12s landing buffer, variable height via 45% release speed, no held-key auto-jump, no double jump.
- Movement: acceleration retained; grounded movement during an attack is 65% speed. Facing stays fixed within a strike; the next buffered strike may face the new input direction.
- Combo: one follow-up queue per strike, opens at 0.10s, max three strikes, existing hit windows and 1/1/2 damage retained.
- Damage: nonlethal hit interrupts a combo; 0.18s hurt reaction blocks attacks/interactions; existing immunity retained; contact knockback uses normal collision movement.
- Layer switch: still preserves physical and damage states; switching during hurt is permitted, and does not erase hurt or immunity.
- Interaction: same-layer range and line-of-sight checks, unavailable during attack/hurt/death/pause, records can be reread without clearing progress.
- Input arbitration: successful interaction > switch > attack. Pause/focus loss and recovery synchronize held keys and clear pending jump/combo actions.
- Animation contract: explicit idle/run/rise/fall/attack/hurt/dead states, no new model or animation assets.

## Verification

`tests/action_checks.gd` first reported 18 failures out of 32 checks on v0.1; after implementation and review fixes all 38 checks pass (two checks exercise the new action-state API, and four cover review regressions). Existing `tests/run_checks.gd` passes 88 checks. The real-input route still completes without teleports/progression grants.

New checks cover variable-height jump, actual edge departure and grace expiry, pre-landing jump and stale-buffer expiry, attack-facing lock, forgiving combo buffer without auto-chain, hurt interruption/recovery, hurt preservation during switching, two enemies per swing, terrain-blocked attacks and interactions, reread, simultaneous input arbitration, focus-loss pause, held keys at modal resume and actual death-timer recovery.

All tuning values are initial defaults. Human playtesting is needed for preferred responsiveness; automated checks establish the rules, not a subjective claim that the final combat feel is settled.

## Independent review fixes

The reviewer found that a first strike could use stale facing when direction and attack started in the same frame, and that releasing jump while paused failed to shorten ascent on resume. Added four checks, reproduced three failures, then fixed initial strike direction sampling and jump-release reconciliation. Final source verification: 38 action checks, 88 baseline checks, and the real-input route pass.

## Development state

Continue the attached worktree on `codex/opening-demo`. The v0.1 package is preserved; A separate local v0.2 Windows package was exported after review; its compiled real-input route passed with exit code 0 and no stderr. Package ZIP integrity and copied executable SHA256 match were verified. No GitHub publishing is part of this change.
