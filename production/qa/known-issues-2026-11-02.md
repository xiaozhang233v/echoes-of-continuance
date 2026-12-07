# Known issues (2026-11-02, deferred)

On 2026-11-02 the lead deferred unresolved issues to the next round. This list records observations and clues without a final diagnosis.

| # | Issue | How to reproduce | Clues | Status |
|---|---|---|---|---|
| 1 | During hitstop on a moving object, position becomes NaN and Elias teleports to x≈4108 | Trigger hitstop while standing on a moving platform such as the rising bridge in R7 | Hitstop in `core/feel/feel_fx.gd` sets `Engine.time_scale` to `0.0`. Disabling hitstop during video capture yielded 0 NaN warnings, as did changing it to 0.001. Found while recording the 10-29 demo video | Unfixed. A draft regression test exists only in the recording session's temp directory |
| 2 | R2 hint text conflicts with the new rules | When the R2 hound pounces, the hint says "Shift slide through the pounce" | Enemies are solid now. Sliding into the pounce gets the player pinned. Sliding backward avoids it. Text is in `slice/rooms/r2_corridor.gd:88` | Unchanged |
| 3 | Sprites still overlap by about 7–20 px on body contact | Stand against the hound or Bulwark | Colliders are narrower than the artwork: Elias is 32 px wide, and the hound's head and Bulwark's shield extend past their colliders. Suggested widening enemy `body_ratio` while leaving Elias unchanged | Awaiting lead decision |
| 4 | No actual-window screenshot evidence for cannon-shot reactions | — | `tests/capture_shot_reaction.gd` is ready but `production/qa/evidence/elias-shot-reaction/` has not been captured | Capture pending |
| 5 | Asset overview still shows the old floor hatch | Two overview images in `assets/environment/kit_v1/previews/` | The hatch was redone during seam cleanup but the overviews were not regenerated | Not updated |
| 6 | v0.28 opening foreground freight check fails 2/9 | `tests/foreground_freight_checks.gd` | Failures: "freight moves left at a constant speed without stopping or reversing" and "all freight resets outside visibility." A clean adcb120 copy gives the same result, showing this predates the changes | Unfixed |
| 7 | v0.28 opening foreground motion check hangs | `tests/foreground_motion_checks.gd` was forcibly stopped after 10 minutes without results | A clean adcb120 copy also hangs, showing this predates the changes | Unfixed |
