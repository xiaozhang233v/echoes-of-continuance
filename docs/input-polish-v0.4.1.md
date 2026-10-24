# Input polish v0.4.1 — 2026-10-03

User constraint: polish existing actions and interactions without additional features. No new skills, levels, art, music, balance changes or dependencies.

## Reproduced defect and fix

Holding a direction, tapping J/K/Shift, and releasing the direction before the next physics tick kept the action but lost its direction. All three actions could execute toward the old facing. Added real physical-key event regressions: three direction failures reproduced on v0.4, while the actions themselves started successfully.

The existing pending-action collection now retains press-time direction (or current facing with no direction input). Action entry points consume that value only after their normal availability checks. Direct calls and polling retain the prior fallback. Combo follow-up timing/direction rules and all tuning values remain unchanged. Existing modal/pause/checkpoint clearing also clears the captured direction.

## Verification

45 combat/input + 38 movement/action + 51 defense + 88 baseline checks pass (222 total). Updated the actual release route to exercise brief directional input for push, dodge and attack before completing the opening. Independent audit of enemy collision/layer and HUD/pause/recovery paths found no confirmed additional defect. Final read-only review found no confirmed defects in direction capture, action priority, state gates or cache clearing. Exported Windows EXE passed the directional-input route with full health, exit code 0 and empty stderr. Separate v0.4.1 folder and ZIP delivered; ZIP CRC and copied executable SHA256 match verified.
