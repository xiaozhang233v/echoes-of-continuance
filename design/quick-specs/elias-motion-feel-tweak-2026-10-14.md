# Quick Design Spec: Tightening Elias's movement and combat timing

**Type**: Tweak
**System**: Elias's actions (sprite timing and player control cancellation)
**GDD Reference**: No GDD (`workflow: minimal`). Based on `design/game-brief.md` (Elias's fixed kit: move, jump, dodge, short attack, shove, ranged pulse, interact) and `assets/characters/elias_final/godot/manifest.json`.
**Date**: 2026-10-14
**Status**: Approved by the lead 2026-10-14

## Change Summary

Shorten frame holds for run starts, braking, the three-hit combo, shove, pulse, slide, hurt and heavy landing, and give attacks a forward step. The manifest specifies the cancel and chain ticks for each clip. Add 4 aerial drawings and supplement the thrust blade on the effects layer. Keep all 131 v6 source drawings intact.

## Motivation

Feedback from the [playtest page](https://claude.ai/artifact/55xSsDW3GkKFXnyKs1JjSF): movement feels "slow" and airtime "flat". Art durations do not align with the `game/player/player.gd` prototype (0.4 s per attack, active at 0.09–0.20 s, 0.22 s dodge, 0.32 s shove, 0.18 s hurt). Bring the two toward a midpoint. The manifest becomes the sole data source and gameplay reads it, following the data-driven tuning standard.

## Design Delta

**Current:** The manifest has frame durations, phases, root motion and events but no cancel information. Attack hits occur at ticks 16/14/13 and begin with zero root motion. `player.gd` hard-codes attack, dodge, shove and hurt durations.

**Change to:**

### 1. Durations

See the appendix for per-frame ticks. Keyframes last at least 1 tick and no drawing is removed.

| Clip | Total, old→new | Hit/fire, old→new | `chain_from` (next hit) | `cancel_from` (interrupt with movement/jump/dodge) |
|---|---|---|---|---|
| run_start | 16→11 ticks (0.27→0.18 s) | – | – | 0 |
| run_stop | 19→14 ticks (0.32→0.23 s) | – | – | 6 (speed has reached zero) |
| turn | 10→8 ticks | – | – | Cannot cancel |
| attack_1 | 31→22 ticks (0.52→0.37 s) | 16→9 (0.15 s) | 15 | 15 |
| attack_2 | 35→24 ticks (0.58→0.40 s) | 14→7 (0.12 s) | 14 | 14 |
| attack_3 | 46→34 ticks (0.77→0.57 s) | 13→9 (0.15 s) | – | 20 |
| push | 29→23 ticks (0.48→0.38 s) | 9→6 (0.10 s) | – | 19 (= prototype 0.32 s) |
| pulse | 33→25 ticks (0.55→0.42 s) | Fire 14→9 | – | 14 |
| slide | 46→33 ticks (0.77→0.55 s) | Invulnerable for 18→12 ticks (ticks 4–15, 0.20 s) | – | 19 (0.32 s) |
| hurt | 18→14 ticks (0.30→0.23 s) | – | – | 11 (= prototype 0.18 s) |
| heavy_land | 32→23 ticks (0.53→0.38 s) | – | – | 16 |
| jump_takeoff | 7→4 tick | – | – | – |

- Buffer attack input from tick 6 (0.10 s) of the current hit. Execute the next hit at `chain_from`.
- Full combo duration: about 1.9 s → about 1.05 s. All three hits land within the prototype's 0.09–0.20 s window.
- Unlisted clips (idle, idle_armed, run, crouch_*, double_jump_*, air_slash, stow, plunge_*, death, interact_*, jump_apex, jump_land) keep their durations. Use the first recovery frame for `cancel_from`, or 0 for idle/run clips.

### 2. Attack advancement (root motion)

Accelerate in the last two startup frames, peak at the hit tick and reach zero by the end of the active phase. Advance in art pixels: attack_1 = 8, attack_2 = 6, attack_3 = 14. Keep push at about 11.

### 3. Braking

Reduce speed from 540 to 0 screen px/s in 6 ticks. Braking travel ≤ 12 art pixels (currently about 20). Play the settling pose in place afterward, allowing interruption.

### 4. Landing rules

- Direction held on landing: go straight to `run` and still play landing dust.
- No direction held: play `jump_land`.
- Fall ≥ 3 body heights (264 art pixels) after the apex: play `heavy_land`.

### 5. Airborne (4 new drawings, originals unchanged)

- `jump_1b` and `jump_3b` are scarf/hair motion variants of `jump_1` and `jump_3` respectively. Body pixels match their originals exactly. Replace only scarf/hair regions.
- `jump_rise` loops jump_1 → jump_1b, 3 ticks each.
- `jump_fall` loops jump_3 → jump_3b, 3 ticks each.
- New clip `jump_fall_long` loops `fall_long_0` → `fall_long_1`, 3 ticks each. Arms lift slightly for balance, legs prepare to absorb landing and scarf rises. Enter after falling more than 1.5 body heights (132 art pixels) past the apex to foreshadow a heavy landing.

### 6. Heavy landing

Reduce the hold on `heavy_land_0` (the drawing with the blurry outline) from 12 to 7 ticks without changing the drawing.

### 7. Thrust blade glint

On attack_3 thrust frames (thrust3_2 through thrust3_3 including in-betweens), draw a 1-pixel highlight along the leading edge of the Arc Cutter's crescent blade on the foreground effects layer. On the first active frame add a star glint at the tip and fade it on subsequent frames.

> Implementation correction (2026-10-14): The draft originally said "paste in the blade from `slash2a_3`". Magnification showed the weapon was already in the thrusting hand. Its short, broad blade looked like a fist when held horizontal, and pasting another would give him two weapons. Implemented the lead-approved "blade glint" option.

### 8. Hard constraints

- All 131 v6 source drawings remain pixel-identical. Keep all 243 in-betweens, changing only hold ticks.
- Retain the 48-frame run cycle.
- New drawings use the v6 palette. Head size differs from the corresponding original by ≤ 2%.
- Generate new drawings with sprite-gen (codex), about 4–6 runs using the lead's approved ChatGPT quota.

## Affected Systems

| System | Impact | Required work |
|---|---|---|
| `assets/characters/elias_final/source` (`actions_final.py`, `export_godot.py`) | Timeline, root motion, new clip and blade effect | Modify source and rebuild. Retain byte-level verification of v6 originals |
| `manifest.json` structure | Add `cancel_from`, `chain_from`, `jump_fall_long` | Export these fields and update `godot/readme.md` |
| `game/player/player.gd` | Read attack, dodge, shove and hurt durations from manifest | Include in the Godot integration story. **No changes in this pass** |
| Level scale | Prototype collider 24×48 px, Elias displayed at 176 px (about 3.7 times). Run 250 vs. 540, jump height 82 px vs. 158 px | **Decide separately before Godot integration**, beyond this spec |
| Playtest page | Read new manifest and cancel fields | Republish after updates |
| `design/art/art-bible.md`, `design/assets/specs/elias-assets.md`, `design/art/elias-motion-design.md` | Still describe the retired puppet approach | Ask the lead separately |

## Acceptance Criteria

- [ ] After rebuild, every changed clip's tick sequence and hit/fire/invulnerability ticks match the duration table and appendix (script check)
- [ ] All 131 v6 source images are pixel-identical in new strips
- [ ] Braking travel ≤ 12 art pixels. Run start reaches 540 screen px/s in 11 ticks
- [ ] Support-foot sliding during attack advancement ≤ 2 art pixels in active frames (frame-by-frame screenshots)
- [ ] New aerial drawings use the v6 palette with ≤ 2% head-size difference. Flutter variants match the original pixel-for-pixel outside the mask
- [ ] Thrust blade visible on active frames with the effects layer enabled
- [ ] Save changed-clip screenshots and GIFs in `production/qa/evidence/`. Lead playtests and confirms "it no longer feels slow"
- [ ] No regressions: idle, idle_armed, run (48 frames), double_jump, crouch, interact and death preserve frames and timing

## GDD Update Required?

No. There is no GDD and the brief needs no changes.

## Appendix: Per-frame ticks (old → new)

| Clip | Old | New |
|---|---|---|
| run_start | 2,2,3,1,3,1,3,1 | 1,1,2,1,2,1,2,1 |
| run_stop | 1,2,1,3,1,4,1,4,1,1 | 1,2,1,2,1,2,1,2,1,1 |
| turn | 1,3,1,5 | 1,2,1,4 |
| attack_1 | 2,2,4,1,3,1,3,5,1,1,4,4 | 1,1,2,1,2,1,1,4,1,1,3,4 |
| attack_2 | 1,3,1,6,3,6,1,3,1,4,1,1,4 | 1,2,1,2,1,4,1,2,1,3,1,1,4 |
| attack_3 | 8,1,1,3,6,1,1,6,1,1,5,1,1,8,1,1 | 5,1,1,2,5,1,1,4,1,1,3,1,1,5,1,1 |
| push | 2,2,5,4,1,1,4,1,1,6,1,1 | 1,1,4,4,1,1,3,1,1,4,1,1 |
| pulse | 2,2,3,1,6,3,1,1,4,1,1,6,1,1 | 1,1,2,1,4,3,1,1,3,1,1,4,1,1 |
| slide | 1,4,10,8,4,2,2,5,1,1,6,1,1 | 1,3,7,5,3,1,1,4,1,1,4,1,1 |
| hurt | 2,2,1,1,4,1,1,4,1,1 | 2,2,1,1,2,1,1,2,1,1 |
| heavy_land | 2,2,8,2,2,6,1,1,6,1,1 | 2,2,3,1,1,5,1,1,5,1,1 |
| jump_takeoff | 2,2,2,1 | 1,1,1,1 |
